## PART 5 — Data model

Conventions for **every** new table: `id uuid pk default gen_random_uuid()`, `organization_id uuid not null → organizations(id) on delete cascade` (except global reference tables), `created_at/updated_at timestamptz default now()`, index on `(organization_id, …)`. Existing tables keep their current columns; migrations convert their `timestamp` columns to `timestamptz` (`USING col AT TIME ZONE 'UTC'`). `ENABLE ROW LEVEL SECURITY` on every table (no policies) and revoke `anon/authenticated` privileges.

Postgres extensions: `pg_trgm` (name search), `pgcrypto` not needed (`gen_random_uuid()` is built in).

### 5.1 Tenancy, users, security
```
organizations  (EXTEND)  + legal_name, trade_name, gstin, pan, state_code char(2), address_line1/2, city, pincode,
                           phone, email, logo_path, signature_path, fy_start_month smallint default 4,
                           books_start_date date null, books_locked_until date null, business_type text default 'RETAIL',
                           settings jsonb default '{}'   -- typed by Pydantic FirmSettings (see 5.9)
users          (EXTEND)  + phone, pin_hash null, failed_logins int default 0, locked_until timestamptz null, last_login_at
memberships               user_id, organization_id, role text, is_active  — unique(user_id, organization_id)
                          (users.organization_id stays as the user's home firm; JWT carries the active firm)
role_permissions          organization_id, role, module text, can_view, can_create, can_edit, can_delete, can_export — unique(org, role, module)
auth_sessions             id, user_id, organization_id, refresh_token_hash, user_agent, ip, created_at, last_seen_at, expires_at, revoked_at
audit_logs     (EXTEND)  + before jsonb, after jsonb, ip, user_agent, request_id ; trigger blocks UPDATE/DELETE
idempotency_keys          organization_id, key text, request_hash, response jsonb, status_code, created_at — unique(org, key)
feedback                  organization_id, user_id, category, message, created_at
```
Roles: existing `ADMIN`, `MANAGER`, `BUYER` stay. Add `ACCOUNTANT`, `BILLER`, `STOCK_KEEPER`, `VIEWER`. ADMIN always has everything and its row is read-only in the matrix.
Modules (permission keys): `sales, purchases, expenses, parties, items, inventory, banking, accounting, reports, gst, marketing, store, procurement_ai, settings, users, backup, audit`.

### 5.2 Reference & master data
```
states               code char(2) pk, name                                  -- global, seeded (GST state codes incl. 97 other territory, 96 other country)
hsn_codes            org null (global), code, description, kind GOODS|SERVICE -- optional CSV import; do NOT bundle the full HSN list
units                organization_id, name, symbol                            -- seeded: PCS, KG, G, L, ML, BOX, DOZEN, MTR, BAG, PKT …
tax_rates            organization_id, name, rate numeric(6,3), kind GST|CESS, is_active, valid_from date null, valid_to date null
                     -- seeded GST: 0, 0.25, 3, 5, 18, 40; historic 12 and 28 seeded is_active=false
item_categories      organization_id, name, parent_id null, sort_order
party_groups         organization_id, name
godowns              organization_id, name, address, is_default bool
price_lists          organization_id, name, is_default
document_series      organization_id, doc_type, fy text, prefix text, next_number int, padding smallint, suffix text null  — unique(org, doc_type, fy)
custom_field_defs    organization_id, entity ('PARTY'|'ITEM'|'VOUCHER'), key, label, field_type, options jsonb, is_required
```

### 5.3 Parties
```
parties  organization_id, party_type CUSTOMER|SUPPLIER|BOTH, name (trigram index), display_code null,
         phone, email, gstin (validated), pan, gst_type REGISTERED|UNREGISTERED|COMPOSITION|CONSUMER|OVERSEAS|SEZ,
         state_code char(2), billing_address jsonb, shipping_addresses jsonb[] , group_id, price_list_id,
         credit_limit numeric(16,2) null, credit_days int null, opening_balance numeric(16,2) default 0,
         opening_type TO_COLLECT|TO_PAY, balance numeric(16,2) default 0 (cached; + = receivable, − = payable),
         loyalty_points numeric(12,2) default 0, notes, custom_fields jsonb, is_active bool
suppliers (EXTEND, same UUID as parties.id via joined-table inheritance) keeps: rating, reliability_score, delivery_score, quality_score,
         payment_terms, risk_score, negotiation_style, min_order_qty, lead_time_days, categories …
         (name/location move to `parties`; ORM `Supplier` keeps working through inheritance)
```
Migration rule: for every existing `suppliers` row create a `parties` row with **the same id**, `party_type='SUPPLIER'`; then `suppliers.id` becomes a FK to `parties.id`. All existing FKs to `suppliers.id` stay valid.

### 5.4 Items
```
products (EXTEND — keep `title`, `sku`, `selling_price`, `cost_price`, `description`, `category` for the existing UI)
   + item_type GOODS|SERVICE, category_id null, unit_id (primary), secondary_unit_id null,
     hsn_sac text, gst_rate numeric(6,3) default 0, cess_rate numeric(6,3) default 0,
     tax_category TAXABLE|NIL|EXEMPT|NON_GST|ZERO_RATED default TAXABLE,
     price_includes_tax bool default false, mrp numeric(16,4) null, wholesale_price numeric(16,4) null,
     barcode text null (unique per org), min_stock numeric(14,3) default 0, opening_stock numeric(14,3) default 0,
     opening_rate numeric(16,4) default 0, track_batches bool, track_serials bool, allow_negative bool null,
     show_in_store bool, is_active bool, custom_fields jsonb
   `products.category` (text) is kept and back-filled into `item_categories`; new UI writes `category_id` and keeps `category` = category name.
unit_conversions   organization_id, product_id, from_unit_id, to_unit_id, factor numeric(14,6)   -- 1 BOX = 12 PCS
price_list_items   price_list_id, product_id, price numeric(16,4), price_includes_tax bool
stock_batches      organization_id, product_id, batch_no, mfg_date, expiry_date, mrp, — unique(org, product_id, batch_no)
stock_serials      organization_id, product_id, serial_no, status IN_STOCK|SOLD|RETURNED, godown_id, batch_id — unique(org, product_id, serial_no)
```

### 5.5 Inventory
```
inventory (EXTEND)   current_stock, reserved_stock, expected_inbound, reorder_point, safety_stock, suggested_reorder_qty → numeric(14,3)
                     -- stays 1:1 with product = TOTAL across godowns; updated in the same transaction as movements
stock_levels         organization_id, product_id, godown_id, batch_id null, qty numeric(14,3) — UNIQUE NULLS NOT DISTINCT (org, product_id, godown_id, batch_id)  (Postgres 15+)
inventory_movements (EXTEND, append-only)
                     quantity & previous_stock & new_stock → numeric(14,3); + godown_id, batch_id null, voucher_id null, voucher_item_id null,
                     unit_cost numeric(16,4) null, movement_date date, movement_type extended:
                     SALE, SALE_RETURN, PURCHASE, PURCHASE_RETURN, TRANSFER_OUT, TRANSFER_IN, ADJUSTMENT_IN, ADJUSTMENT_OUT,
                     OPENING, PRODUCTION_CONSUME, PRODUCTION_OUTPUT   (old INBOUND/OUTBOUND/ADJUSTMENT values are mapped)
boms                 organization_id, product_id (finished), output_qty numeric(14,3), extra_cost numeric(16,2)
bom_lines            bom_id, component_product_id, qty numeric(14,3)
production_runs      organization_id, bom_id, qty numeric(14,3), run_date, voucher_id
```
D11 fix: PO creation must **only** change `inventory.expected_inbound` (and never write `inventory_movements`). On-hand stock changes only through posted vouchers.

### 5.6 Accounting core
```
accounts        organization_id, code, name, type ASSET|LIABILITY|EQUITY|INCOME|EXPENSE, parent_id null,
                system_key null (unique per org), is_system bool, is_active bool
                -- seeded system accounts (system_key): CASH, DEBTORS, CREDITORS, SALES, SALES_RETURN, PURCHASES, PURCHASE_RETURN,
                --   INPUT_CGST, INPUT_SGST, INPUT_IGST, INPUT_CESS, OUTPUT_CGST, OUTPUT_SGST, OUTPUT_IGST, OUTPUT_CESS,
                --   RCM_OUTPUT_CGST, RCM_OUTPUT_SGST, RCM_OUTPUT_IGST, TCS_PAYABLE, TDS_PAYABLE, TDS_RECEIVABLE,
                --   ROUND_OFF, DISCOUNT_ALLOWED, DISCOUNT_RECEIVED, OTHER_INCOME, OWNER_CAPITAL, OPENING_BALANCE_EQUITY, KHATA_CLEARING,
                --   CHEQUES_IN_HAND, CHEQUES_ISSUED, OPENING_STOCK   (stock itself is NOT a ledger account — periodic method, see 6.3/6.10)
                -- plus a default expense tree (Rent, Salaries, Electricity, Transport, Repairs, Office, Misc …)
bank_accounts   organization_id, account_id → accounts, display_name, bank_name, account_number, ifsc, upi_id null, opening_balance,
                include_on_invoice bool, is_active
vouchers        organization_id, voucher_type (see 6.3), series_id, number text (≤16 for GST docs), fy text, voucher_date date, due_date null,
                party_id null, party_snapshot jsonb, place_of_supply char(2), supply_type INTRA|INTER|EXPORT|SEZ,
                is_rcm bool, price_mode EXCL|INCL, default_godown_id, price_list_id null,
                status DRAFT|OPEN|CANCELLED|CONVERTED|CLOSED, payment_status UNPAID|PARTIAL|PAID|NA,
                subtotal, discount_total, invoice_discount, taxable_total, cgst_total, sgst_total, igst_total, cess_total, charges_total,
                tcs_rate, tcs_amount, tds_rate, tds_amount, round_off, total, paid_amount, balance_due  (all numeric(16,2)),
                reference_no, notes, terms, transport jsonb, custom_fields jsonb, salesperson_id null,
                source_voucher_id null, currency text default 'INR', exchange_rate numeric(14,6) default 1,
                e_invoice jsonb null, eway jsonb null, version int default 1,
                created_by, cancelled_at, cancelled_by, cancel_reason
                unique(organization_id, voucher_type, fy, number)
voucher_items   voucher_id, line_no, product_id null, description, hsn_sac, qty numeric(14,3), unit_id, base_qty numeric(14,3), free_qty,
                unit_price numeric(16,4), discount_pct numeric(6,3), discount_amount numeric(16,2), taxable_value numeric(16,2),
                gst_rate numeric(6,3), cess_rate numeric(6,3), tax_category, cgst_amount, sgst_amount, igst_amount, cess_amount,
                line_total numeric(16,2), godown_id, batch_id null, serial_nos text[], mrp null, cost_snapshot numeric(16,4) null,
                itc_eligible bool default true, source_item_id null, converted_qty numeric(14,3) default 0
voucher_charges voucher_id, name, amount, gst_rate, taxable_value, cgst_amount, sgst_amount, igst_amount   -- freight, packing …
ledger_entries  organization_id, voucher_id, entry_date, line_no, account_id, party_id null, debit numeric(16,2) default 0,
                credit numeric(16,2) default 0, narration     CHECK (debit>=0 AND credit>=0 AND (debit=0 OR credit=0))
                indexes: (org, account_id, entry_date), (org, party_id, entry_date), (voucher_id)
payment_allocations organization_id, settling_voucher_id (PAYMENT_IN/OUT or a return note), target_voucher_id (the invoice/bill), amount numeric(16,2) > 0
voucher_revisions   voucher_id, version, snapshot jsonb, changed_by, changed_at, reason   (append-only)
cheques         organization_id, direction RECEIVED|ISSUED, cheque_no, cheque_date, bank_name, party_id, amount,
                status PENDING|CLEARED|BOUNCED|CANCELLED, payment_voucher_id, bank_account_id null, cleared_on null
bank_statement_lines organization_id, bank_account_id, txn_date, description, debit, credit, matched_ledger_entry_id null, import_batch text
loans           organization_id, name, lender, principal, rate_pct, tenure_months, start_date, emi numeric(16,2), account_id
loan_schedule   loan_id, due_date, principal_part, interest_part, status
recurring_templates organization_id, kind EXPENSE|INVOICE|…, payload jsonb, frequency, next_run date, is_active
```
`purchase_orders` (EXTEND): + `party_id` alias of supplier, `subtotal/discount/taxable/cgst/sgst/igst/cess/round_off` numeric(16,2), `terms`, `notes`, `place_of_supply`, `converted_voucher_id null`, `source` (`AI`|`MANUAL`). `purchase_order_items` (EXTEND): + `hsn_sac, gst_rate, cess_rate, discount_pct, taxable_value, tax_amount, unit_id`, quantity → numeric(14,3). `payments` (existing, simulated) → **deprecated**: stop writing; migrate real ones to `PAYMENT_OUT` vouchers if any exist; drop in a later migration.

### 5.7 Marketing, loyalty, store
```
loyalty_settings  organization_id (unique), enabled, earn_amount numeric, earn_points numeric, redeem_value_per_point numeric, min_redeem_points
loyalty_ledger    organization_id, party_id, voucher_id, points numeric(12,2), kind EARN|REDEEM|ADJUST
campaigns         organization_id, name, segment jsonb, template text, created_at
store_settings    organization_id (unique), enabled, slug (unique), title, whatsapp_number, upi_id
store_orders      organization_id, customer jsonb, items jsonb, total, status NEW|ACCEPTED|CONVERTED|REJECTED, converted_voucher_id null
```

### 5.7a Attachments and public share links
```
attachments          organization_id, entity_type ('VOUCHER'|'PARTY'|'ITEM'), entity_id, kind PHOTO|VOICE|FILE, storage_path, mime, size_bytes, created_by
                     -- private bucket only; MIME sniffed, images ≤ 2 MB, voice ≤ 1 MB / 60 s, files ≤ 10 MB; served via signed URLs
invoice_share_links  organization_id, voucher_id, token_hash (sha-256 of a 32-byte random token; token itself is never stored), expires_at, revoked_at null, created_by, last_viewed_at
                     -- public read-only invoice view; unique(token_hash); default expiry 30 days
```

### 5.8 Indexes and constraints checklist
- `pg_trgm` GIN on `parties.name`, `products.title`, `products.sku`, `products.barcode`.
- `(organization_id, voucher_type, voucher_date desc)`, `(organization_id, party_id, voucher_date)`, `(organization_id, status)` on `vouchers`.
- Unique: `(organization_id, voucher_type, fy, number)`; `(organization_id, barcode)` where barcode not null; `(organization_id, sku)`.
- CHECK: `qty > 0` on voucher items except adjustments; `payment_allocations.amount > 0`; sum of allocations per invoice ≤ invoice total (enforced in service + data-health check).
- Trigger: block UPDATE/DELETE on `audit_logs`, `voucher_revisions`.
- `SELECT … FOR UPDATE` on `document_series` (numbering) and on `stock_levels` rows (ordered by id) during posting.

### 5.9 `organizations.settings` (Pydantic `FirmSettings`)
```
negative_stock: ALLOW|WARN|BLOCK (default BLOCK)      valuation_method: WAVG|FIFO (default WAVG)
round_off_enabled: bool (true)                        discount_mode: PER_LINE|INVOICE|BOTH (BOTH)
default_price_mode: EXCL|INCL (EXCL)                  credit_limit_mode: OFF|WARN|BLOCK (WARN)
challan_reduces_stock: bool (false)                   hsn_digits: 4|6|8 (4)
multi_godown: bool (false)  batch_tracking: bool (false)  serial_tracking: bool (false)  loyalty_enabled: bool (false)
print_theme: text ('classic_a4')   print_margins_mm: {top,right,bottom,left}   show_powered_by: bool (true)
invoice_terms: text   invoice_footer: text   extra_document_fields: [{key,label,applies_to[]}]
tcs_enabled: bool  tds_enabled: bool  einvoice_enabled: bool  business_type: RETAIL|PHARMA|MANUFACTURING|SERVICES|WHOLESALE
gst_scheme: REGULAR|COMPOSITION|UNREGISTERED (REGULAR)  -- non-REGULAR firms issue a 'Bill of Supply' with no tax lines
```

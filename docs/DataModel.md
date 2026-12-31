---
name: DataModel.md
---
# VendoAI — Data Model (human-readable)

The exact DDL-level spec (every column, type, constraint, index) that Kilo Code builds against is `docs/kilo/parts/PART_05_data_model.md`. This file is the readable map — if the two disagree, `PART_05_data_model.md` wins.

## Conventions
Every table: `id uuid` primary key, `organization_id` (tenant, except global reference tables), `created_at`/`updated_at timestamptz`. Row Level Security is **on** with **no policies** everywhere — the API's service-role connection is the only way in (`docs/SecurityGuidelines.md` §3–4). Money `numeric(16,2)`, unit rates `numeric(16,4)`, quantities `numeric(14,3)` — never floating point.

## Table groups
- **Tenancy & security:** `organizations`, `memberships`, `role_permissions`, `auth_sessions`, `audit_logs` (append-only), `idempotency_keys`.
- **Reference/masters:** `states`, `hsn_codes`, `units`, `tax_rates`, `item_categories`, `party_groups`, `godowns`, `price_lists`, `document_series`, `custom_field_defs`.
- **Parties:** `parties` (customers/suppliers, one table, `party_type`), `suppliers` (extends `parties` by shared id — procurement fields).
- **Items & stock:** `products`, `unit_conversions`, `price_list_items`, `stock_batches`, `stock_serials`, `inventory`, `stock_levels`, `inventory_movements` (append-only), `boms`, `bom_lines`, `production_runs`.
- **Accounting core:** `accounts` (chart of accounts, seeded system accounts), `bank_accounts`, `vouchers`, `voucher_items`, `voucher_charges`, `ledger_entries`, `payment_allocations`, `voucher_revisions` (append-only), `cheques`, `bank_statement_lines`, `loans`, `loan_schedule`, `recurring_templates`.
- **Attachments & sharing:** `attachments` (photo/voice/file metadata; bytes live in the private Storage bucket), `invoice_share_links` (hashed, expiring, revocable tokens behind the "view invoice online" QR).
- **Marketing/loyalty/store:** `loyalty_settings`, `loyalty_ledger`, `campaigns`, `store_settings`, `store_orders`.

## The one relationship that matters most
`vouchers` is the single family behind every document type (`SALE_INVOICE`, `PURCHASE_BILL`, `PAYMENT_IN`, `JOURNAL`, `QUICK_ENTRY` for the OkCredit-style khata "You Gave", …) — not a separate table per document type. `voucher_items` are its lines, `ledger_entries` are the double-entry postings it produces, `inventory_movements` are the stock effects. One posting transaction touches all four (plus `parties.balance` and `inventory.current_stock`, kept as caches) or none of them. Full posting matrix: `PART_06_business_rules.md` §6.3.

## Extending the schema
New tables/columns are always Alembic migrations, never hand-edited SQL; every migration calls the shared `enable_rls()` helper (`PART_05_data_model.md` intro). Never edit an applied migration — add a new one.

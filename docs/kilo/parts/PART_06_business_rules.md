## PART 6 — Business rules (the engines must implement exactly this)

### 6.1 Money and rounding
- `Decimal` everywhere. `q2(x) = x.quantize(Decimal("0.01"), ROUND_HALF_UP)`.
- Rates (per-unit prices) keep 4 decimals; quantities 3; percentages 3.
- Rounding happens **per line** on `taxable_value`, then on each tax amount. Nothing else is rounded until the invoice total.
- Currency is INR unless the voucher has another currency (Phase 13); amounts are stored in INR, foreign amount kept in `custom_fields`.

### 6.2 GST determination and calculation

**Supply type.** `place_of_supply` defaults to: the party's shipping-address state if present, else `party.state_code`, else the firm's state (walk-in customers). Then:
- `gst_type = OVERSEAS` → `EXPORT`; `SEZ` → `SEZ`; both charge **IGST** (or nothing if "supply under LUT", a voucher flag).
- else `place_of_supply == firm.state_code` → `INTRA` (CGST + SGST); otherwise `INTER` (IGST).
- Firm `gst_scheme != REGULAR` → no tax lines; document title becomes **Bill of Supply**.

**Line calculation (price_mode = EXCL, the default):**
```
gross           = qty × unit_price
line_discount   = gross × discount_pct / 100      (or discount_amount)
pre_tax         = gross − line_discount
(invoice-level discount, if any, is allocated to lines proportionally to pre_tax; the LAST line takes the remainder so allocations sum exactly)
taxable_value   = q2(pre_tax − allocated_invoice_discount)
INTRA: cgst = sgst = q2(taxable_value × rate / 200)        (equal halves, always)
INTER/EXPORT/SEZ: igst = q2(taxable_value × rate / 100)
cess            = q2(taxable_value × cess_rate / 100)
line_total      = taxable_value + cgst + sgst + igst + cess
```
**Tax-inclusive lines (price_mode = INCL, MRP pricing):**
```
inclusive_amount = qty × unit_price − line_discount
taxable_value    = q2(inclusive_amount × 100 / (100 + rate + cess_rate))
then taxes exactly as above; line_total = taxable + taxes (may differ from inclusive_amount by ≤ 0.02 → absorbed by round-off)
```
`tax_category ∈ {NIL, EXEMPT, NON_GST}` → all tax = 0 (still reported under "nil/exempt/non-GST" in GSTR-1). `ZERO_RATED` → IGST 0 (LUT) or normal IGST if "with payment".

**Additional charges** (`voucher_charges`: freight, packing…) carry their own `gst_rate`; the same INTRA/INTER split applies.

**Invoice totals:**
```
total_before_round = Σ line_total + Σ charge totals + tcs_amount
round_off          = round_to_rupee(total_before_round) − total_before_round      (if round_off_enabled, else 0)
total              = total_before_round + round_off
```
`tcs_amount = q2(base × tcs_rate/100)` where base = taxable_total (default) or total (setting). TCS/TDS **rates and section names are entered by the user**; never hard-code sections. `tds_amount` reduces what the party owes (sales) or what you pay (purchases) — it does not change `total`.

**GSTIN**: 15 chars, regex `^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$`, first 2 digits must exist in `states`, and the check character must match:
```
charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
sum = Σ over first 14 chars i=0..13 of  (v//36 + v%36)  where v = charset.index(ch) × (1 if i even else 2)
check = charset[(36 − sum % 36) % 36]
```
Test vectors (synthetic): valid `24ABCDE1234F1Z6`, `27ABCDE1234F1Z0`, `29ABCDE1234F1ZW`; invalid `24ABCDE1234F1Z5`, `24ABCDE1234F1`, `99ABCDE1234F1Z0`.
Selecting/typing a GSTIN auto-fills the state. No online GSTIN lookup (needs a paid API) — leave an interface `GstinLookupProvider` returning "not configured".

**Rates are data.** Read from `tax_rates`; default pickers show only `is_active` rates but existing documents keep the rate they were saved with. Never hard-code 12 or 28.

### 6.3 Document types, numbering prefix, stock effect, posting

`T` = taxable_total incl. taxable charges. "Tax lines" = CGST/SGST/IGST/CESS by head. Debit/credit shown per document. Party postings use account `DEBTORS` for customer documents and `CREDITORS` for supplier documents, always with `party_id`.

| Type | Default prefix | Stock | Ledger entries |
|---|---|---|---|
| `SALE_INVOICE` | INV | OUT at sale | **Dr** Party (total − tds) · **Dr** TDS_RECEIVABLE (tds) · **Cr** SALES (T) · **Cr** OUTPUT tax lines · **Cr** TCS_PAYABLE (tcs) · round-off: Cr ROUND_OFF if +, Dr if − . Walk-in cash sale (no party): Dr CASH/BANK instead of Party and the invoice must be paid in full. |
| `SALE_RETURN` (credit note) | CN | IN (at the linked line's `cost_snapshot`, else current avg) | Mirror of the invoice using `SALES_RETURN` instead of `SALES`; Cr Party. |
| `SALE_ORDER` | SO | none; raises `reserved_stock` | none |
| `ESTIMATE` | EST | none | none |
| `DELIVERY_CHALLAN` | DC | OUT only if `challan_reduces_stock` | none |
| `PURCHASE_BILL` | PUR | IN at landed unit cost | **Dr** PURCHASES (T + non-creditable tax) · **Dr** INPUT tax lines (only lines with `itc_eligible`) · **Cr** Party (total − tds) · **Cr** TDS_PAYABLE (tds) · round-off: Dr ROUND_OFF if +, Cr if −. **RCM** (`is_rcm`): Party is credited only T; additionally **Dr** INPUT tax (if eligible) and **Cr** RCM_OUTPUT tax. |
| `PURCHASE_RETURN` (debit note) | DN | OUT at original cost | Mirror of the bill using `PURCHASE_RETURN`; Dr Party. |
| `PAYMENT_IN` | RCPT | none | **Dr** CASH / bank ledger / CHEQUES_IN_HAND (cheque not yet cleared) (amount) · **Dr** DISCOUNT_ALLOWED (settlement discount) · **Cr** Party (amount + discount). Allocations via `payment_allocations`; the unallocated remainder stays on the party as an advance. |
| `PAYMENT_OUT` | PAY | none | **Dr** Party (amount + discount) · **Cr** CASH / bank / CHEQUES_ISSUED · **Cr** DISCOUNT_RECEIVED. |
| `QUICK_ENTRY` (khata "You Gave") | KHT | none | **Dr** Party · **Cr** KHATA_CLEARING (clearing/liability account, not income). "Convert to invoice" posts the real `SALE_INVOICE` and reverses the clearing entry. "You Got" is just `PAYMENT_IN`. |
| `EXPENSE` | EXP | none | **Dr** expense account (net of eligible tax) · **Dr** INPUT tax (if `itc_eligible`) · **Cr** CASH/bank (paid) or Party (on credit). |
| `OTHER_INCOME` | INC | none | **Dr** CASH/bank · **Cr** income account (+ **Cr** OUTPUT tax if GST applies). |
| `JOURNAL` | JV | none | User lines; Σdebit = Σcredit enforced; party lines allowed. |
| `CONTRA` | CNT | none | **Dr** to-account · **Cr** from-account (cash ↔ bank, bank ↔ bank, cheque clearance). |
| `STOCK_ADJUSTMENT` | ADJ | IN or OUT (reason required) | none (periodic method) |
| `STOCK_TRANSFER` | TRF | OUT godown A, IN godown B | none |
| `PRODUCTION` | PRD | consume components, output finished good | none |
| `OPENING` (system, hidden) | — | OPENING movements | party: Dr/Cr Party vs OPENING_BALANCE_EQUITY · bank: same · stock: **Dr** OPENING_STOCK · **Cr** OPENING_BALANCE_EQUITY |

Cheques: received cheque pending → Dr CHEQUES_IN_HAND / Cr Party. Cleared → CONTRA Dr Bank / Cr CHEQUES_IN_HAND (dated the clearing date). Bounced → Dr Party / Cr CHEQUES_IN_HAND. Issued cheques mirror this with CHEQUES_ISSUED.

Landed unit cost for stock-in = (`taxable_value` of the line + non-creditable tax + proportional share of taxable charges) ÷ `base_qty`.

### 6.4 Numbering
- `document_series` per `(organization, doc_type, fy)`. Format: `prefix + [FY like 26-27] + zero-padded number + suffix`. Example `INV/26-27/0001` (14 chars).
- **Tax invoice, credit note, debit note numbers must be ≤ 16 characters**, alphanumeric plus `/` and `-`. Validate when the user edits a series.
- Number is assigned when the voucher goes from DRAFT to OPEN, inside the posting transaction, with `SELECT … FOR UPDATE` on the series row. **Gapless, never reused**; cancelled documents keep their number.
- FY = 1 Apr – 31 Mar from `voucher_date`. Changing a posted voucher's date into another FY is not allowed.

### 6.5 Stock
- Movement sign: IN types are `+`, OUT types `−`. `base_qty = qty × factor(unit → primary unit)`; stock is always kept in the primary unit.
- Every posting writes `inventory_movements` (append-only), updates `stock_levels` (per godown/batch) and `inventory.current_stock` (sum) **in the same transaction**, locking `stock_levels` rows ordered by id.
- `negative_stock`: BLOCK → error `INSUFFICIENT_STOCK` with the item and available qty; WARN → allowed if the request has `confirm_negative=true`; ALLOW → silent. Item-level `allow_negative` overrides when not null.
- Service items and `SERVICE` lines never touch stock.
- `available = current_stock − reserved_stock`.
- Batches: FEFO suggestion (earliest expiry first); selling an expired batch is blocked unless the request has `confirm_expired=true`. Serial items: `serial_nos` count must equal `qty`; a serial can be sold only if `IN_STOCK`.
- **Valuation (periodic method).** `WAVG`: replay movements chronologically (date, then id): on IN `avg = (q_old×avg_old + q_in×cost_in)/(q_old+q_in)`; OUT uses current avg; if stock is negative use the last positive avg. `FIFO`: consume oldest IN layers first. `Stock(d)` = Σ qty × cost as of the end of day `d`. Reports compute valuation on demand (no stored COGS), so back-dated edits need no revaluation. `voucher_items.cost_snapshot` records the average at posting time for bill-wise profit only.

### 6.6 Parties, balances, credit, allocation
- `party.balance = Σ(debit − credit)` of `ledger_entries` where `party_id = party`. Positive = the party owes you; negative = you owe the party. Cached on `parties.balance`, updated in the posting transaction; the data-health check re-derives and compares.
- Credit limit at invoice posting: if `credit_limit` is set and mode ≠ OFF and `balance + invoice.balance_due > credit_limit` → WARN: error `CREDIT_LIMIT_EXCEEDED` unless `confirm_credit=true`; BLOCK: always error.
- Payment allocation: request may list `allocations: [{target_voucher_id, amount}]` or `auto=true` (oldest due first). `Σ allocations ≤ payment amount`; each allocation ≤ target's `balance_due`. `invoice.paid_amount = Σ allocations targeting it`; `payment_status` derived. Return notes can be allocated against invoices the same way.
- Paying at the time of sale (`paid_now`, `payment_mode`) creates a linked `PAYMENT_IN` in the same transaction.

### 6.7 Edit, cancel, delete, lock
- **DRAFT**: no number, no ledger, no stock. May be hard-deleted.
- **Edit an OPEN voucher** (one transaction): check `books_locked_until`; write `voucher_revisions` snapshot; reverse its stock movements and delete its derived ledger entries/allocations; apply new data; re-post; `version += 1`; `audit_logs` gets `before`/`after`. Number and FY stay.
- **Cancel**: status `CANCELLED`, reason required; delete derived ledger entries, movements and allocations (payments that were allocated become unallocated advances). Header/items stay for audit; number stays consumed.
- Period lock: any create/edit/cancel dated on or before `books_locked_until` → HTTP 409 `PERIOD_LOCKED` (ADMIN may override with `override_lock=true`, audited).
- Party/item edits never change existing documents: vouchers keep `party_snapshot` and per-line description/HSN/rates.
- Convert (estimate/order/challan → invoice, bill ← PO): creates a new voucher with `source_voucher_id`; per-line `converted_qty` supports partial conversion; source becomes `CONVERTED` when fully converted.

### 6.8 Golden test vectors (copy into `tests/golden/tax_cases.json`; Python **and** TypeScript engines must reproduce them exactly)

| # | Setup | Expected |
|---|---|---|
| G1 | INTRA, EXCL, qty 2 × ₹500, discount 10 %, GST 18 % | taxable 900.00 · CGST 81.00 · SGST 81.00 · total 1062.00 |
| G2 | INTER, EXCL, qty 3 × ₹99.99, GST 5 %, round-off on | taxable 299.97 · IGST 15.00 (14.9985 rounds up) · pre-round 314.97 · round-off +0.03 · total 315.00 |
| G3 | INTRA, INCL, qty 1 × ₹118, GST 18 % | taxable 100.00 · CGST 9.00 · SGST 9.00 · total 118.00 |
| G4 | INTRA, INCL, qty 1 × ₹100, GST 18 %, round-off on | taxable 84.75 · CGST 7.63 · SGST 7.63 · pre-round 100.01 · round-off −0.01 · total 100.00 |
| G5 | INTRA, EXCL, invoice discount ₹100; line A ₹600 @5 %, line B ₹400 @18 % | allocation A 60.00 / B 40.00 · taxable A 540.00, B 360.00 · CGST/SGST A 13.50 each, B 32.40 each · line totals 567.00 / 424.80 · pre-round 991.80 · round-off +0.20 · total 992.00 |
| G6 | Invoice discount ₹100 across 3 equal lines of ₹100 | allocations 33.33 / 33.33 / 33.34 (remainder to last) |
| G7 | INTRA, EXCL, ₹1,000 @5 % + cess 12 % | CGST 25.00 · SGST 25.00 · cess 120.00 · total 1170.00 |
| G8 | INCL with cess: ₹1,170 @5 % + cess 12 % | taxable 1000.00 · CGST 25.00 · SGST 25.00 · cess 120.00 |
| G9 | Ledger for G1 as credit sale to a customer | Dr Party 1062.00 · Cr SALES 900.00 · Cr OUTPUT_CGST 81.00 · Cr OUTPUT_SGST 81.00 |
| G10 | Purchase bill ₹10,000 @18 % INTRA with **RCM**, ITC eligible | Dr PURCHASES 10000 · Dr INPUT_CGST 900 · Dr INPUT_SGST 900 · Cr Party 10000 · Cr RCM_OUTPUT_CGST 900 · Cr RCM_OUTPUT_SGST 900 |
| G11 | Purchase bill ₹10,000 @18 % INTRA, ITC **not** eligible | Dr PURCHASES 11800 · Cr Party 11800 |
| G12 | Customer pays ₹1,000 against a ₹1,062 invoice + ₹62 settlement discount | Dr CASH 1000 · Dr DISCOUNT_ALLOWED 62 · Cr Party 1062 · invoice PAID |

### 6.9 Amount in words (Indian system)
`1062.00 → "Rupees One Thousand Sixty Two Only"`; `1234567.50 → "Rupees Twelve Lakh Thirty Four Thousand Five Hundred Sixty Seven and Fifty Paise Only"`. Units: Thousand, Lakh, Crore. Ship the function in both Python and TypeScript with shared vectors.

### 6.10 Reports formulas (periodic method)
- `COGS(a,b) = Stock(a−1) + OPENING_STOCK[a,b] + PURCHASES[a,b] − PURCHASE_RETURN[a,b] − Stock(b)`
- `Net profit(a,b) = SALES − SALES_RETURN − COGS + other income − expenses (+ round-off)`
- Balance sheet at `d` (cumulative from `books_start_date`): Assets = cash + banks + cheques-in-hand + debtors (positive party balances) + input tax credit + TDS receivable + `Stock(d)`; Liabilities = creditors (negative party balances, shown positive) + output tax + TCS/TDS payable + loans + KHATA_CLEARING; Equity = capital + OPENING_BALANCE_EQUITY + cumulative net profit. **Must balance** — test it.
- Trial balance = ledger accounts only (balances by construction).
- GST liability (GSTR-3B 3.1) = output tax + RCM output; ITC (4A) = input tax + RCM input eligible; net = difference.

### 6.11 Invariants (write property-based tests with `hypothesis`)
1. For each voucher Σdebit = Σcredit. 2. `total = Σ line_total + Σ charges + tcs + round_off`. 3. Σ allocations ≤ each settling voucher amount and each target's total. 4. `inventory.current_stock = Σ stock_levels = Σ signed movement qty`. 5. `party.balance = Σ ledger` for that party. 6. `cancel(post(v))` returns ledger, stock, balances to the prior state. 7. Re-saving a voucher with identical data changes nothing. 8. 20 concurrent invoice creations produce 20 consecutive numbers with no duplicates or gaps. 9. Balance sheet balances for random generated books. 10. Cross-tenant reads return 404.

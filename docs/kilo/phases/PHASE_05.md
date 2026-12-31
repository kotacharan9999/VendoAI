> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_06_business_rules.md`, `docs/kilo/parts/PART_07_api.md`, `docs/kilo/parts/PART_08_ui_lock.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 5 — Parties & Items
**Read:** Part 5.2–5.4, Part 6.2 (GSTIN, rates), Part 7 (MASTERS, PARTIES, ITEMS), Part 8.7, 8.2.

Backend: routers + services for units, tax rates, HSN (search + CSV import), states, categories (tree), party groups, price lists, parties (CRUD, ledger, statement data, import/export), items (extend `/products`: new fields, barcode lookup, stock/ledger endpoints, import/export), opening balances and opening stock through the posting engine (`OPENING` voucher), GSTIN validate endpoint, generic CSV/XLSX import with **dry-run** (row-level errors, downloadable error file) and template download (`openpyxl` — justify in PROGRESS.md).
Frontend: `/parties` (list with type/balance/group filters, create/edit modal in the existing modal style, detail page tabs Overview · Ledger · Transactions), `/products` modal → tabs (Basic · Pricing & Tax · Stock · More), category tree manager, Settings new tabs **Firm Profile · Taxes & HSN · Units · Price Lists · Numbering**, `/onboarding` wizard after register (firm profile → GSTIN/state → FY + books-start date → import or skip), `Suppliers` page reads from parties (procurement columns preserved).

**Acceptance**
- [ ] Bad GSTIN shows field error; valid GSTIN auto-selects state.
- [ ] Item with HSN, GST 18 %, MRP-inclusive toggle saves and reloads.
- [ ] 500-row CSV: dry-run report → fix → commit; duplicates handled by SKU/phone rule shown in the report.
- [ ] Party opening balance (To Collect ₹5,000) appears as the first ledger row and `parties.balance = 5000.00`; opening stock creates an `OPENING` movement.
- [ ] Cross-tenant tests for every new router; existing procurement pages unaffected.

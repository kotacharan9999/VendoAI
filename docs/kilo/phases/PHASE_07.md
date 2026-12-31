> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_06_business_rules.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 7 — Purchases & Expenses
**Read:** Part 6.3 (purchase, payment-out, expense rows), Part 5.6 (PO extension), D11, D12.

Tasks: `PURCHASE_BILL` (landed cost, RCM, ITC flag), `PURCHASE_RETURN`, `PAYMENT_OUT` (allocations, issued cheques), `EXPENSE` (paid/credit, ITC), `OTHER_INCOME`; extend `/purchase-orders` with manual create/edit, statuses, partial conversion PO → bill, print (real firm data); **delete `MockPaymentProvider`**, stop writing `payments`, remove the "Payment Simulation" step from `/workflow/run`, derive PO payment status from linked payments-out; pages `/purchases/*`, `/expenses`, `/other-income`; recurring-template table + endpoint (scheduler in Phase 13).

**Acceptance**
- [ ] Bill of ₹10,000 + 18 % INTRA increases stock at landed cost and updates WAVG; payables ledger correct.
- [ ] G10 (RCM) and G11 (ITC not eligible) postings exact.
- [ ] Payment-out with discount (mirror of G12) correct; PO → bill conversion links documents.
- [ ] AI workflow still runs end-to-end and creates a PO **without** any simulated payment.

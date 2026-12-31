> Files to read for this phase: `docs/kilo/parts/PART_04_features_and_gaps.md`, `docs/kilo/parts/PART_06_business_rules.md`, `docs/kilo/parts/PART_07_api.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 11 — GST compliance
**Read:** Part 6.2, Part 7 (COMPLIANCE), Part 4.2 rows 74–77, 98–99.

**MANUAL:** download the current **e-invoice JSON schema** and the **GSTR-1/3B offline-tool formats** from the official GST portals and place them in `apps/api/engine/gst_schemas/` (Kilo has no network). Formats and thresholds change — every export function carries a `SCHEMA_VERSION` constant and a test against the file you provide.

Tasks: GSTR-1 tables (B2B, B2CL, B2CS, CDNR/CDNUR, EXP, nil/exempt/non-GST, HSN summary, documents issued) as Excel and portal JSON; B2CL threshold is a firm setting, **not hard-coded**; GSTR-3B summary (3.1, ITC 4, exempt inward, liability); GSTR-2B JSON import + reconciliation (match by supplier GSTIN + invoice no + date + value tolerance → Matched / Mismatch / Missing in books / Missing in 2B) and ITC report; e-invoice JSON and e-way bill JSON downloads from the invoice screen (manual upload to the portals — no paid GSP), fields to record IRN/ack no./date and render the QR when present; Tally XML export (ledgers + vouchers); Compliance pages `/gst/*`.

**Acceptance**
- [ ] For a fixed scenario, GSTR-3B liability and ITC equal the ledger tax accounts.
- [ ] E-invoice JSON for a sample invoice validates against the provided schema file.
- [ ] GSTR-1 B2B row count = registered-party invoices in the period; credit notes appear in CDNR.
- [ ] 2B reconciliation classifies a prepared sample file into all four statuses.

> Files to read for this phase: `docs/kilo/parts/PART_06_business_rules.md`, `docs/kilo/parts/PART_07_api.md`, `docs/kilo/parts/PART_08_ui_lock.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 6 — Sales
**Read:** Part 6 (all), Part 7 (VOUCHERS, PAYMENTS), Part 8.5–8.6.

Backend: vouchers for `SALE_INVOICE, SALE_RETURN, ESTIMATE, SALE_ORDER, DELIVERY_CHALLAN` (create/preview/post/edit/cancel/convert/revisions), payments-in with allocation and pending cheques, credit-limit and stock policies, `pdf-data`, share-text builder, idempotency. **Quick khata entry** (`PART_04...` G23): `POST /parties/{id}/quick-entry {direction: GAVE|GOT, amount, note?, attachment_id?}` — `GOT` creates a normal `PAYMENT_IN`; `GAVE` creates a `QUICK_ENTRY` voucher (Dr Party / Cr `KHATA_CLEARING`, `PART_06` §6.3) plus a "Convert to invoice" action; photo/voice attachments are uploaded first to `POST /attachments` (Storage + `attachments` row, same MIME/size rules as any upload, `SecurityGuidelines` §1) and linked by id. Also `POST /vouchers/{id}/share-link` and public `GET /public/invoices/{token}` for the "view online" QR (`invoice_share_links`, `PART_05` §5.7a).
Frontend: `VoucherListPage`, `VoucherDetail`, invoice editor (Part 8.6), `PartyPicker`, `ItemPicker` (barcode/QR scan via the shared scanner from Phase 9, Enter to add), payment dock with UPI QR (via `lib/qr.ts`, Part 8/G26), conversions, five print templates + Noto Sans (`public/fonts`), PDF download + Web Share, invoice PDF also carries a small "view/pay online" QR (`lib/qr.ts`) linking to a signed, read-only invoice page, `wa.me` / `sms:` / `mailto:` share, **POS** page, a one-tap **"Give/Get"** quick-khata sheet reachable from a party's row and from the mobile `+` sheet (Part 8.4), Settings tab **Invoice & Print** (theme, terms, footer, signature upload, round-off, discount mode, price mode, extra fields, margins).

**Acceptance (scripted API test + one Playwright flow)**
- [ ] Party + item (opening stock 10) → invoice qty 3 → stock 7, party balance = invoice total, Σdebit = Σcredit.
- [ ] Partial payment allocates; invoice becomes PARTIAL then PAID; overpayment remains as advance.
- [ ] Cancel invoice → stock 10, balance 0, number stays consumed; edit invoice → revision row + updated stock/ledger.
- [ ] G1–G5 reproduced through the API; credit limit BLOCK, negative-stock BLOCK, `PERIOD_LOCKED` each return the specified codes.
- [ ] PDF shows ₹ correctly, amount in words, HSN table, UPI QR; thermal 80 mm template prints in one page.
- [ ] Mobile 390 px: editor usable; totals bar sticky; bottom nav hidden on the editor.
- [ ] Quick khata entry ("You Gave ₹500" to a party) posts in under 3 taps, shows immediately in that party's ledger, raises the party balance by 500 without appearing in sales/GST reports, and the trial balance still balances; "You Got" reduces it; "Convert to invoice" clears the `KHATA_CLEARING` amount; an attached photo/voice note is retrievable via a signed URL.
- [ ] The invoice PDF's "view online" QR opens a read-only page showing that exact invoice (no login required; token stored only as a hash, expiring, revocable, rate-limited, exposes that one invoice only — never the party ledger).

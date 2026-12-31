## PART 4 — Feature map (all 130 blueprint features) and gaps

### 4.1 How to read the blueprint
Use the blueprint for **what** to build (features, table shapes). Do **not** copy its technology claims (Electron/C#, Kotlin/Swift, Node+Go microservices, CRDTs/vector clocks). VendoAI keeps its own stack (AGENTS.md §2). The blueprint also contradicts itself on sync (CRDT + vector clocks in Part I, "last-write-wins" in Part IV). For accounting data neither is acceptable: VendoAI is **server-authoritative** — the server assigns numbers, checks stock and posts entries; offline clients only queue drafts with an `Idempotency-Key` (Phase 13).

Legend — **P0** core MVP · **P1** important · **P2** advanced/optional · **X** deliberately not built (reason given).
Totals: **P0 35 · P1 55 · P2 37 · X 3 = 130**. Every feature has a home; nothing is silently dropped.

### 4.2 Feature map

| # | Feature | Where / how | Pri | Notes |
|---|---|---|---|---|
| 1 | Sidebar drawer toggle | EXISTS: Header hamburger + Sidebar. Extend with grouped nav | P0 | Keep look; add collapsible groups |
| 2 | Firm selector | Header firm switcher; `memberships`; `POST /auth/switch-firm` | P1 | Firm = organization. One firm works first |
| 3 | Global identity card | Settings > Firm Profile; header shows firm name (replace hard-coded 'Acme Retail') | P0 | name, GSTIN, logo, state |
| 4 | Privacy shield (mask amounts) | Header eye toggle + `<Money/>` component reads PrivacyContext | P0 | UI-only; persists in localStorage |
| 5 | Sync / connectivity trigger | Header status chip: online / waking / offline + manual refresh | P1 | Offline draft queue comes in Phase 13 |
| 6 | Date-range filter bar | Shared `DateRangeFilter` (Today…This FY, Custom) | P0 | FY = Apr–Mar |
| 7 | Sales revenue tile | Dashboard tile from `/api/dashboard/summary` | P0 | Real data only |
| 8 | Purchases outlay tile | Dashboard tile | P0 |  |
| 9 | Expenses tile | Dashboard tile | P0 |  |
| 10 | Cash & bank balance tile | Dashboard tile from ledger | P0 | Cash + each bank |
| 11 | Stock value tile | Dashboard tile (existing 'Inventory Value' made real) | P0 | Valuation per setting |
| 12 | Low-stock alert | Dashboard badge + Notifications; uses `min_stock` | P0 | Reuse existing risk logic |
| 13 | Quick-add (+) button | Desktop: header '+ New' menu. Mobile: centre FAB in bottom nav | P0 | AI bot FAB stays; shifted up on mobile |
| 14 | Sale invoice workspace | `/sales/invoices/new`, `/sales/invoices/[id]` | P0 | Part 8.6 editor spec |
| 15 | Customer picker / autocomplete | `PartyPicker` (debounced, trigram search, shows balance) | P0 |  |
| 16 | HSN/SAC on lines | Item field + line field; HSN master import | P0 | Digits per setting (4/6/8) |
| 17 | Multi-tier tax engine | `engine/tax.py` + `lib/tax-engine.ts` | P0 | CGST+SGST vs IGST by place of supply |
| 18 | Row discount | Line discount % or ₹ | P0 |  |
| 19 | Invoice totals block | Sticky summary bar in editor | P0 | Server-authoritative on save |
| 20 | Estimate / proforma | `/sales/estimates` (non-posting voucher) | P1 | No ledger/stock effect |
| 21 | Estimate → invoice | Convert action; links `source_voucher_id` | P1 |  |
| 22 | Payment in (collect) | Payment modal in invoice + `/sales/payments-in`; Cash/Bank/UPI/Cheque | P0 | UPI QR via `upi://pay` link, free |
| 23 | Share after save (WhatsApp/SMS/email) | Share sheet: `wa.me` link, `sms:`, `mailto:`, Web Share API with PDF | P1 | No paid messaging API |
| 24 | Sale order (advance) | `/sales/orders` non-posting; reserves stock (`reserved_stock`) | P1 |  |
| 25 | Order → invoice | Convert action, partial conversion allowed | P1 |  |
| 26 | Delivery challan | `/sales/challans` (no prices optional) | P1 | Setting: challan reduces stock (default off) |
| 27 | Challan → invoice | Convert action | P1 |  |
| 28 | Credit note / sale return | `/sales/returns` | P0 | Stock in, party credit, GST reversal |
| 29 | Other income | `/other-income` voucher | P1 |  |
| 30 | Income categories | Income accounts tree (Accounting > Chart of Accounts) | P1 |  |
| 31 | Purchase bill | `/purchases/bills` | P0 | Updates stock + payables |
| 32 | OCR bill scanner | Camera capture → Tesseract.js (browser) → prefill draft bill | P2 | Gemini free tier optional |
| 33 | Import bill from PDF/image | Upload → same OCR pipeline → draft bill | P2 | Always a draft the user reviews |
| 34 | Payment out | `/purchases/payments-out` | P0 |  |
| 35 | Purchase order (manual) | Extend EXISTING `/purchase-orders` with manual create + GST fields | P1 | One PO table for AI + manual |
| 36 | Purchase return / debit note | `/purchases/returns` | P0 |  |
| 37 | Expenses | `/expenses` | P0 | Category = expense account |
| 38 | ITC eligibility flag | Per line / per expense checkbox `itc_eligible` | P1 | Feeds GSTR-3B ITC |
| 39 | Recurring expenses | `recurring_templates` + cron job endpoint | P2 | GitHub Actions daily |
| 40 | Item profile form | EXTEND `/products` create/edit modal into tabbed form (Basic / Pricing & Tax / Stock / More) | P0 | Keep modal style |
| 41 | Service item | `item_type = SERVICE` skips stock | P0 |  |
| 42 | Batch tracking | `stock_batches`; batch picker on lines | P1 | FEFO suggestion |
| 43 | Expiry tracking | Expiry on batch; `/inventory/batches` + alerts | P1 |  |
| 44 | Serial numbers | `stock_serials`; scan/enter per line | P2 |  |
| 45 | Multi-godown | `godowns`, `stock_levels`; `/inventory/godowns` | P1 | Default godown always exists |
| 46 | Godown transfer | `/inventory/transfers` (STOCK_TRANSFER voucher) | P1 | Net stock unchanged |
| 47 | Barcode generation & labels | Code128/EAN13 via JsBarcode; label sheet print | P1 | Camera scan via BarcodeDetector API/zxing |
| 48 | Printer hub | Browser print with 58/80 mm thermal CSS + A4/A5. WebUSB/Serial ESC-POS = later | P1 | Hardware direct = P2 |
| 49 | Bulk item/party import | CSV/XLSX upload → validate → preview → commit | P1 | Template download |
| 50 | Bulk export | CSV/XLSX export on every list | P1 | openpyxl on server |
| 51 | Loyalty earn | `loyalty_settings`, `loyalty_ledger` | P2 |  |
| 52 | Loyalty redeem | Redeem field on payment dock | P2 |  |
| 53 | Bill of materials | `/inventory/bom` | P2 |  |
| 54 | Production run | `/inventory/production` consumes components, adds finished item | P2 |  |
| 55 | Alternate units | `unit_conversions`; primary/secondary unit on lines | P1 | Stock kept in primary unit |
| 56 | Price lists | `price_lists`; party default; picker on invoice | P1 |  |
| 57 | Party directory | `/parties`, `/parties/[id]` (ledger tab) | P0 | Customers + suppliers in one table |
| 58 | Credit limit | `parties.credit_limit`; setting OFF / WARN / BLOCK | P0 |  |
| 59 | Campaign directory | `/marketing/campaigns` segments + templates | P2 | Opens `wa.me` links one by one |
| 60 | Broadcast composer | Template with `{{name}}`, `{{balance}}` placeholders | P2 | No bulk API on free tier |
| 61 | Balance statement sender | Party statement PDF + share link | P1 |  |
| 62 | Smart ads generator | Canvas poster from item (+ optional Gemini caption) | P2 |  |
| 63 | Field-sales GPS tracking | NOT BUILT | X | Needs native app + user consent; revisit after launch |
| 64 | Bank accounts | `/banking/accounts`; each has a ledger account | P0 |  |
| 65 | Import bank statement | CSV upload → `bank_statement_lines` | P2 | Bank CSV formats vary |
| 66 | Reconciliation grid | `/banking/reconcile` two-column match | P2 |  |
| 67 | Post-dated cheques | `/banking/cheques` | P1 | Cheques-in-hand accounts |
| 68 | Cheque clear / bounce | Action on cheque row posts/reverses | P1 |  |
| 69 | Loans | `/banking/loans` + EMI schedule | P2 |  |
| 70 | Profit & Loss | `/reports/profit-loss` | P0 | Periodic-stock method |
| 71 | Balance sheet | `/reports/balance-sheet` | P1 |  |
| 72 | Bill-wise profit | `/reports/bill-profit` using `cost_snapshot` | P1 |  |
| 73 | Trial balance | `/reports/trial-balance` | P1 |  |
| 74 | GSTR-1 data | `/reports/gstr1` + JSON/Excel export | P1 | Match current portal offline-tool format |
| 75 | GSTR-2 → replaced by GSTR-2B reconciliation + ITC report | `/reports/gstr2b-recon` | P2 | GSTR-2 is not a live return; import 2B JSON and match bills |
| 76 | GSTR-3B summary | `/reports/gstr3b` | P1 |  |
| 77 | Tally XML export | `/reports/tally-export` | P2 |  |
| 78 | Batch / lot trace | `/reports/batch-trace` | P2 |  |
| 79 | Receivable ageing | `/reports/ageing` | P1 | 0-30-60-90+ |
| 80 | Stock velocity | `/reports/stock-velocity` | P2 | Fast / slow movers |
| 81 | Payables report | `/reports/payables` | P1 |  |
| 82 | Online store switch | `/store` settings + public `/s/[slug]` | P2 |  |
| 83 | Publish items to store | Item checkbox `show_in_store` | P2 |  |
| 84 | Web order inbox | `store_orders` list | P2 |  |
| 85 | Web order → invoice | Convert action | P2 |  |
| 86 | Print themes | 3–5 templates: Classic GST A4, Modern A4, A5, Thermal 58, Thermal 80 | P1 | @react-pdf/renderer, embedded Noto Sans (₹ glyph) |
| 87 | Hide 'Powered by VendoAI' | Simple settings toggle | P2 | No paid tiers |
| 88 | Invoice numbering series | `document_series` editor (prefix, start, padding, FY reset) | P0 | Max 16 chars |
| 89 | Round-off toggle | Setting + engine | P0 |  |
| 90 | Custom document fields / transport | `transport` + `custom_fields` on voucher | P1 | Covers driver/vehicle (#123) |
| 91 | Terms & footer text | Setting, printed on every document | P0 |  |
| 92 | Signature upload | Canvas draw / image upload → Storage | P1 |  |
| 93 | Exempt / nil / non-GST items | `tax_category` on item and line | P0 |  |
| 94 | Reverse charge (RCM) | Purchase bill flag `is_rcm` | P1 | Posting in Part 6 |
| 95 | Discount mode (per line vs invoice) | Setting; engine allocates proportionally | P1 |  |
| 96 | Cess | Item `cess_rate`; engine + reports | P1 | Ad-valorem only |
| 97 | Item categories tree | `item_categories` (parent_id); migrate existing `category` strings | P1 |  |
| 98 | E-way bill JSON | Invoice action → downloads NIC-format JSON | P1 | Manual upload on portal (free). API via GSP = later |
| 99 | E-invoice JSON | Invoice action → downloads NIC schema JSON; store IRN/ack fields manually | P1 | Live IRN API needs paid GSP → interface only |
| 100 | GST calculator | `/tools/gst-calculator` (client only) | P1 |  |
| 101 | Import contacts | Contact Picker API (Android Chrome) + vCard/CSV | P1 |  |
| 102 | Database reset switch | REPLACED by 'Delete all firm data': ADMIN, forced backup download, typed confirmation | P2 | No one-click reset |
| 103 | Role permission grid | Settings > Users & Permissions matrix | P1 | `role_permissions` |
| 104 | Edit/delete permission toggles | Same matrix: view/create/edit/delete/export per module | P1 |  |
| 105 | Active sessions | Settings > Security; `auth_sessions`; revoke | P1 |  |
| 106 | Backups | In-app full export (encrypted zip) + scheduled `pg_dump` via GitHub Actions | P1 | Free Supabase has NO daily backups |
| 107 | Restore | Upload export → validate → restore into empty firm | P1 |  |
| 108 | TCS | Invoice fields `tcs_rate`, `tcs_amount`; account TCS Payable | P2 | Rate/section entered by user |
| 109 | TDS | Bill/invoice fields `tds_rate`, `tds_amount`; TDS Payable/Receivable | P2 |  |
| 110 | Journal entries | `/accounting/journal` | P1 | Must balance |
| 111 | Print margins | Print settings sliders (mm) applied to templates | P2 |  |
| 112 | App PIN lock | Lock screen after idle/wake; `POST /auth/pin/verify` | P1 |  |
| 113 | Audit register | `/audit` viewer over append-only `audit_log` | P0 |  |
| 114 | Version history | `voucher_revisions` + side-by-side diff on voucher detail | P1 |  |
| 115 | Update tool | NOT BUILT (web app updates itself). Show build version in About | X |  |
| 116 | Remote access code generator | NOT BUILT (security risk; not needed for a web app) | X |  |
| 117 | Helpline shortcut | Help page link to WhatsApp/email support | P2 |  |
| 118 | Tutorial directory | Help page with static video links | P2 |  |
| 119 | Feedback form | `feedback` table + Help form | P2 |  |
| 120 | Clear local cache | Settings action clears IndexedDB/Cache Storage | P2 |  |
| 121 | Multi-currency | Currency + rate on voucher; base INR | P2 | Rates entered manually |
| 122 | Custom field designer | `custom_field_defs` for party/item/voucher; values in JSONB | P2 |  |
| 123 | Driver / vehicle form | Folded into #90 `transport` | P1 |  |
| 124 | Delivery confirmation | Challan status DELIVERED (+ optional signature capture) | P2 |  |
| 125 | Valuation method | Setting: WAVG or FIFO | P1 | Engine in `engine/stock.py` |
| 126 | Payment reminders | Overdue list + share links; scheduled digest notification | P2 |  |
| 127 | POS console | `/sales/pos` barcode-first, keyboard-driven | P1 |  |
| 128 | Weighing scale | Web Serial (Chrome desktop only) | P2 | Optional |
| 129 | Tax-inclusive (MRP) pricing | `price_includes_tax` on item/voucher; engine | P0 |  |
| 130 | Business-type presets | Retail / Pharma / Manufacturing presets toggle batch, expiry, serial, BOM | P2 |  |

### 4.3 Required but missing from the blueprint (build these too)

| ID | Gap | Why it matters | Phase |
|---|---|---|---|
| G1 | **Sign-up + onboarding wizard** (firm name, GSTIN, state, FY, logo, first items/parties import). Today there is no register endpoint. | Real users cannot start | 1, 5 |
| G2 | **Financial year + books lock** (`books_locked_until`) | Audit safety, GST filing | 2, 12 |
| G3 | **Invoice numbering rules**: ≤ 16 chars, gapless, FY reset, no reuse | GST rule for tax invoices | 3 |
| G4 | **Tax rates as data, not code.** GST 2.0 (from 22 Sep 2025) is 0 / 5 / 18 / 40 (+ 3 and 0.25 for special goods) — confirm on the GST portal before seeding. Old 12 % and 28 % must remain usable on **old-dated** documents. State-code table with GSTIN checksum validation. HSN master import. | Rates changed once already; hard-coding breaks | 2, 5 |
| G5 | **Payment allocation & advances** (receipt against specific invoices, unallocated advance, discount on settlement, return adjusted against invoice) | Party ledger correctness | 3, 6 |
| G6 | **Edit-after-post, cancel, revision history** with stock and ledger regeneration | Users edit invoices all the time | 3, 6 |
| G7 | Stock policy: negative-stock setting, opening stock, adjustment reasons, physical count | Stock accuracy | 3, 9 |
| G8 | **Print/PDF engine**: A4/A5/thermal, amount in words (lakh/crore), UPI QR, bank details, signature, terms; ₹ glyph needs an embedded font | Invoices are the product | 6 |
| G9 | **Import from Excel/Tally/Vyapar exports** (parties, items, opening balances) | Nobody re-types 2,000 items | 5 |
| G10 | **Data export, delete-my-data, privacy policy, terms** (India's DPDP Act 2023 expects consent, access, erasure). Legal text needs a lawyer; ship placeholders + hooks. | Legal exposure | 12, 15 |
| G11 | **Notifications from real events**: low stock, due payments, cheque maturity, expiry, backup failed | Existing page is empty of real data | 10 |
| G12 | **Global search (Ctrl+K)** and billing keyboard shortcuts | Speed at the counter | 4, 6 |
| G13 | Language scaffold (English first; Hindi/Gujarati/Telugu later via `next-intl`-style JSON) | India market | 13 |
| G14 | Password reset & e-mail sending (SMTP env; free providers exist). If SMTP is unset, ADMIN can reset a user's password in-app | Account recovery | 1 |
| G15 | Error tracking & logs: request-id middleware, structured JSON logs; Sentry free tier optional | Debugging production | 15 |
| G16 | Rate limiting (login, OTP-like endpoints), upload limits, MIME sniffing | Abuse | 1 |
| G17 | Timezone rules: business dates are `date` (IST); timestamps are `timestamptz` UTC; UI shows Asia/Kolkata | Wrong-day invoices | 2 |
| G18 | DB size budget (500 MB): paginate everything, no base64 blobs in DB, images ≤ 2 MB and resized, archive strategy note | Free tier cap | 2, 15 |
| G19 | Payments for **your** subscription (Stripe appears in your reference stack). Skip for now. Stripe's availability for Indian businesses has been limited in the past — check its current status; Razorpay is the usual India choice. No plan/tier code until you decide. | Scope control | — |
| G20 | Landing page (Framer in your reference) and legal pages. Replace root `index.html` credentials portal with a simple marketing page or redirect to `/login`. | Public face | 15 |
| G21 | Demo firm that is **real rows in the real DB** (read-only role) instead of fake fallbacks | Showcase without lies | 15 |
| G22 | Shared golden test vectors for tax engine (Python + TypeScript) | Prevents UI/server drift | 3 |
| G23 | **OkCredit-style quick khata entry**: a two-tap "You Gave / You Got ₹___" against a party with an optional photo or short voice-note (`attachments` table). **You Got** = a normal `PAYMENT_IN` (allocated or left as advance). **You Gave** = a `QUICK_ENTRY` voucher: Dr Party / Cr `KHATA_CLEARING` (a system clearing account, not income) — so credit given without an invoice raises what the party owes but is *not* silently counted as GST sales; a "Convert to invoice" action turns it into a real `SALE_INVOICE` later. Also: per-party WhatsApp/SMS reminder link and a shareable statement (#61, #126). | Vyapar covers GST billing; OkCredit's whole product is this one fast flow | 6 |
| G24 | **Live updates without a manual refresh** via a **server-sent event stream from our own API** (`GET /api/events`, authenticated with the normal Bearer token, one in-process event bus — valid because production runs a single worker). Events are *invalidate signals only* (`{type:"voucher"|"stock"|"notification", id}`, org-scoped, no business data); the client then refetches through the normal permission-checked API. Heartbeat ~20 s, auto-reconnect with backoff, 45 s poll fallback. **Why not Supabase Realtime from the browser:** our database is deny-all (RLS on, no policies) so a browser subscription would receive nothing — opening it up would weaken the core security design. Upgrade path if you ever run >1 worker: publish the same invalidate-only signals through Supabase Realtime *Broadcast*. | Multiple staff/devices on one firm must see the same numbers | 10 |
| G25 | **Barcode *and* QR, camera-based, tuned for speed**: the browser `BarcodeDetector` API reads 1D barcodes and QR in one call on Chrome/Android; **iOS Safari and most desktop browsers lack it, so `@zxing/browser` is the path iPhones actually use** — write one scanner component with both back-ends and test the ~200 ms target on *both* (small crop region, `requestVideoFrameCallback`, torch toggle, permission-denied and no-camera states, works only over HTTPS). Manual-entry fallback always visible. | "Superfast" is a per-platform perf target | 9 |
| G26 | **QR *generation*, beyond the UPI payment QR already planned**: a small reusable `lib/qr.ts` generates — invoice "view/pay online" QR, item barcode/QR labels (extends #47), e-invoice IRN QR once an IRN exists (Phase 11), and (P2) a "scan this code on your phone to sign in" QR for quick multi-device login. | One QR utility, four uses, instead of four one-off implementations | 6, 9, 11, 13 |
| G27 | **Tablet breakpoint, explicitly.** The UI lock (Part 8) specifies mobile (< 640 px, bottom nav) and desktop (≥ 1024 px, sidebar); add a named tablet check at 768–1024 px (sidebar collapsed to icons only, or the mobile bottom nav — pick one and test it) so "phone, tablet, web" is actually verified, not assumed. | Explicitly asked for; easy to silently skip | 4 |

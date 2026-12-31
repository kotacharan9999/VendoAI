## PART 8 — UI/UX lock and page inventory

### 8.0 Pre-auth flow: splash → onboarding → register/login (replaces the old login page)
The old login page (role picker, "verification question", client-side demo bypass) is deleted, not patched (Phase 1 Task E). It is replaced by a short first-run sequence, built with the same design tokens as the rest of the app (§8.1) so it doesn't look like a different product:
- **`/welcome`** — full-height, centred: brand tile + "VendoAI" wordmark (same style as the sidebar brand tile), one-line tagline, single primary button "Get started" → `/onboarding`. A small "Already have an account? Log in" link goes straight to `/login`, skipping onboarding.
- **`/onboarding`** — 3–4 full-screen swipeable cards (dot indicator, swipe or Next/Back), each: one big lucide icon, a short headline, one supporting sentence. Suggested cards: (1) GST billing in seconds, (2) stock, parties and GST reports in one place, (3) an AI copilot that watches stock and drafts purchase orders, (4, optional) works on your phone. "Skip" (top-right) and "Next"/"Get started" (last card) both lead to `/register`. Store `localStorage.onboarding_seen = "1"` once reached; `/welcome` and `/onboarding` redirect straight to `/login` (or `/dashboard` if a valid session exists) on repeat visits.
- **`/register`** — same card/modal styling as the rest of the app: firm name, your name, email, password, confirm password, a consent checkbox (DPDP hook, Part 4.3 G10) → creates the firm and owner ADMIN user → the onboarding wizard from Part 5 (Phase 5) for GSTIN/state/FY → `/dashboard`.
- **`/login`** — email, password, "Forgot password", "Create an account" link. This screen **must still exist and must still require real credentials** — replacing the old login means replacing its bypasses and framing (Task E), not removing authentication from a multi-tenant financial app.
- Routing: a valid session always skips straight to `/dashboard` from any of the above. No session + no `onboarding_seen` → `/welcome`. No session + `onboarding_seen` → `/login`.

### 8.1 Existing design tokens (extracted from the current code — reuse verbatim)
```
Page wrapper      <AppShell> → main: p-3 sm:p-5 md:p-6 lg:p-8 ; page body: space-y-6 sm:space-y-8
Page header       h1 "text-xl sm:text-2xl font-bold tracking-tight text-slate-900" · sub "text-xs sm:text-sm text-slate-500 mt-1"
                  wrapper "flex flex-col sm:flex-row sm:items-center justify-between gap-3"
Card              "rounded-xl border bg-card p-4|p-5 shadow-xs"          (product cards: "rounded-2xl … hover:border-blue-300 hover:shadow-md")
KPI tile          card + row "flex items-center justify-between text-slate-500 text-xs" (label · 4×4 icon coloured 500)
                  value "mt-2 text-xl font-bold text-slate-900" (amber-600 / emerald-600 for signal) · note "mt-1 text-[11px] text-slate-500"
KPI grid          "grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-3 sm:gap-4"
Section title     "text-sm font-semibold text-slate-900" + "text-xs text-slate-500"; link "text-xs font-semibold text-blue-600 hover:text-blue-700"
Primary button    "rounded-lg bg-blue-600 px-3 sm:px-4 py-2 text-xs sm:text-sm font-semibold text-white shadow-sm hover:bg-blue-700 active:scale-95 disabled:opacity-50"
Secondary button  "rounded-lg border bg-white px-3 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-50 shadow-xs"
Soft button       "rounded bg-blue-50 px-3 py-1.5 font-semibold text-blue-700 hover:bg-blue-100" (tinted: bg-blue-50 border-blue-200 text-blue-700)
Danger button     "rounded-lg bg-red-600 px-4 py-2 text-xs font-semibold text-white hover:bg-red-700"
Icon button       "rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"  (edit hover:bg-blue-50 hover:text-blue-600, delete hover:bg-red-50 hover:text-red-600)
Label             "font-semibold text-slate-700 block mb-1 text-xs" (+ <span class="text-red-500">*</span>)
Input / select    "w-full rounded-xl border bg-white px-3 py-2 text-xs focus:border-blue-500 focus:outline-none" (mono for SKU/codes: font-mono)
Tinted panel      "rounded-xl border bg-slate-50/70 p-3.5 space-y-3"
Error box         "rounded-lg border border-red-200 bg-red-50 p-3 text-xs text-red-700 flex items-center gap-2" + AlertTriangle 4×4
Toast             "fixed top-20 right-6 z-50 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-xs font-semibold text-emerald-800 shadow-xl …" (auto-hide 3.5 s)
Modal             overlay "fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-xs animate-in fade-in-50"
                  panel "w-full max-w-lg rounded-2xl border bg-card p-6 shadow-2xl space-y-4 max-h-[90vh] overflow-y-auto"
                  header "flex items-center justify-between border-b pb-3" with 8×8 blue-600 rounded-lg icon tile
Confirm/destroy   same overlay, "max-w-md", red icon tile "h-10 w-10 rounded-xl bg-red-100", "Irreversible Action" in red-600 xs
Table             wrapper card overflow-x-auto · "w-full text-left text-xs min-w-[640px]" · thead "border-b bg-slate-50 text-slate-500 font-semibold"
                  th "px-4 sm:px-5 py-3" · tbody "divide-y text-slate-700" · tr "hover:bg-slate-50/80 transition-colors" · td "px-4 py-3.5"
                  columns collapse with "hidden sm:table-cell / md: / lg:" ; numbers bold ; codes "text-[10px] text-slate-400 font-mono"
Badge             "inline-flex items-center gap-1 rounded-md px-2 py-0.5 text-[10px] font-bold uppercase tracking-wider border"
                  colours: red-50/700/200 critical · amber-50/700/200 warn · emerald-50/700/200 ok · blue-50/700/200 info · violet-50/700/200 admin · slate-50/600/200 neutral
Tabs (settings)   container "flex border-b border-slate-200 overflow-x-auto gap-1 pb-px scrollbar-none"; tab "flex items-center gap-2 px-3 sm:px-4 py-2.5 text-xs font-semibold border-b-2 shrink-0"
                  active "border-blue-600 text-blue-600 bg-blue-50/50" · idle "border-transparent text-slate-500 hover:text-slate-900"
Empty state       "rounded-2xl border border-dashed p-12 text-center bg-white space-y-3" + 10×10 slate-300 icon + h3 "text-sm font-bold text-slate-800" + p "text-xs text-slate-500"
Loading           <RefreshCw class="h-6 w-6 animate-spin text-blue-600"> + "text-sm text-slate-500" text ; table: same inside a colSpan row
Sidebar           w-64, "fixed inset-y-0 left-0 z-50 border-r bg-card"; brand tile "h-9 w-9 rounded-lg bg-blue-600 text-white font-bold" + "Vendo AI" + "text-[10px] font-semibold uppercase tracking-wider text-blue-600"
                  nav item "rounded-lg px-3 py-2 text-sm font-medium" active "bg-blue-50 text-blue-700 font-semibold" idle "text-slate-600 hover:bg-slate-100/80 hover:text-slate-900" ; icon 4×4
                  section label "px-3 py-1 text-[10px] font-bold uppercase tracking-wider text-slate-400"
Header            "sticky top-0 z-20 h-16 border-b bg-card/95 backdrop-blur" ; content px-3 sm:px-6 lg:px-8
Colours           primary hsl(221 83% 53%) = blue-600 · slate neutrals · emerald positive · amber warning · red danger · violet admin
Charts            recharts, grid stroke #f1f5f9 dashed "3 3" vertical=false, axis stroke #94a3b8 fontSize 11, blue #3b82f6, green #10b981, gradient stopOpacity .2→0
Formatting        formatINR (0 dp) for KPIs; formatINRDecimals (2 dp) for every document, ledger and table amount
Bot FAB           bottom-4 right-4 sm:bottom-6 sm:right-6 z-40 (AI copilot)
```
No new fonts, no new colours, no dark-mode work in this project (the CSS variables exist; do not build against them).

### 8.2 Shared primitives to extract first (Phase 4) — `apps/web/src/components/ui/`
`PageHeader, Card, KpiTile, Button (variants primary|secondary|soft|danger|ghost), IconButton, Field(label,error), Input, Select, Textarea, MoneyInput, QtyInput, Modal, ConfirmDialog, Drawer/Sheet (mobile), Tabs, DataTable (+ column collapse, sticky header, pagination, empty/loading), Badge/StatusPill, Toast/useToast, EmptyState, Skeleton, ErrorState (with Retry), ServerWakingBanner, DateRangeFilter, SearchInput, PartyPicker, ItemPicker, Money (privacy-aware), Pagination`. Rule: extraction must **not change pixels** of existing pages; after extraction, Kilo lists the pages it migrated and the user compares them.

### 8.3 Layout and navigation
- Move `AppShell` into `app/(app)/layout.tsx` (route group) with an **auth guard** (no valid token → `/welcome`/`/login`, per §8.0). Existing pages drop their own `<AppShell>` wrapper (mechanical codemod). Pre-auth routes stay outside the group.
- Sidebar keeps its look; navigation becomes **collapsible groups** using the existing section-label style. Role filtering stays (`roles` on each item, later replaced by permission keys). **Tablet (768–1024 px):** sidebar collapses to icon-only (tooltip on hover/long-press for the label) rather than either the full desktop sidebar or the phone's bottom nav — this is a named breakpoint, not something to leave unverified.

| Group | Items → route |
|---|---|
| Overview | Dashboard `/dashboard` |
| Sales | Invoices `/sales/invoices` · Estimates `/sales/estimates` · Orders `/sales/orders` · Challans `/sales/challans` · Returns `/sales/returns` · Payments In `/sales/payments-in` · POS `/sales/pos` |
| Purchases | Bills `/purchases/bills` · Purchase Orders `/purchase-orders` (existing) · Returns `/purchases/returns` · Payments Out `/purchases/payments-out` · Expenses `/expenses` |
| Parties | All Parties `/parties` · Suppliers (procurement view) `/suppliers` (existing) |
| Inventory | Items `/products` (existing) · Stock `/inventory` (existing) · Godowns · Transfers · Adjustments · Batches & Expiry · Barcodes · Manufacturing · Import/Export (`/inventory/*`) |
| Accounting | Cash & Bank `/banking/accounts` · Cheques · Reconciliation · Loans · Journal `/accounting/journal` · Chart of Accounts · Other Income `/other-income` |
| Reports | Reports hub `/reports` |
| GST | GSTR-1 · GSTR-3B · 2B Reconciliation · HSN Summary · E-Invoice · E-Way (`/gst/*`) |
| Marketing | Campaigns · Smart Ads · Online Store · Loyalty (`/marketing/*`, `/store`) |
| AI Procurement | Opportunities · Negotiations · Approvals · Agent Control · Analytics · Activity Log (all existing routes) |
| Admin | Users & Roles · Settings `/settings` (existing) · Backup · Audit Log `/audit` · Data Health · Notifications · Help `/help` |

Default-open groups: Overview, Sales, Purchases, Inventory. Group open/closed state is remembered in localStorage.

### 8.4 Header, privacy, quick-add, mobile bottom navigation
- **Header** (same height/style): left = hamburger (< lg) + brand tile (< lg) + **firm switcher** (replaces hard-coded "Acme Retail / Autonomous Procurement": firm name, GSTIN chip, chevron dropdown of memberships + "Add firm"); right = **`+ New` split button** (Sale invoice, Purchase bill, Payment in, Payment out, Expense, Estimate, Add party, Add item) · **privacy eye** · **connectivity chip** (Online / Waking / Offline) · existing **Run Autonomous Procurement** button (unchanged). Global search opens with **Ctrl/⌘+K**.
- **Privacy shield**: `PrivacyProvider` in the layout; `<Money value>` renders `••••` when hidden; hover/tap does **not** reveal; state in localStorage.
- **Mobile bottom nav** (reference: your "Mobile Bottom Menu" screenshot → style **Centre FAB**; colours from VendoAI, not the screenshot's purple gradient):
  - `fixed bottom-0 inset-x-0 z-30 lg:hidden border-t bg-card/95 backdrop-blur pb-[env(safe-area-inset-bottom)]`; 5 slots: **Home** `/dashboard` · **Sales** `/sales/invoices` · **＋** (centre 48 px circle, `bg-blue-600 text-white shadow-lg ring-4 ring-white`, raised −16 px; opens a bottom **Sheet** with Sale · Purchase · Payment in · Payment out · Expense · **Give/Get (quick khata)** · Party · Item, plus a **Scan** shortcut that opens the shared barcode/QR scanner directly) · **Parties** `/parties` · **More** (opens the existing sidebar drawer).
  - Active slot: icon + label `text-blue-600`, small dot below (as in the screenshot's "Minimal Clean" style); idle `text-slate-500`; label `text-[10px] font-semibold`.
  - Main content gets `pb-24 lg:pb-8`. The AI bot FAB moves to `bottom-20` on mobile. Hide the bar on invoice/POS editors (they have their own sticky totals bar) and while an input is focused (keyboard open).
- **Connectivity chip** uses `GET /health` every 30 s (and on `online/offline` events). "Waking" = last request failed with `SERVER_WAKING`; shows the banner from 8.8.

### 8.5 Page inventory (each = list + create/edit + detail where it applies)
Sales/purchase document lists share one `VoucherListPage` (filters: date range, party, status, payment status; totals row; export). Detail pages share `VoucherDetail` (actions: edit, cancel, convert, receive/make payment, print, PDF, share, e-way/e-invoice JSON, history).
Reports hub tiles (slug → title): `sale-summary, purchase-summary, day-book, cash-flow, party-statement, ageing, payables, item-sales, stock-summary, stock-movement, low-stock, expiring-stock, stock-velocity, batch-trace, bill-profit, profit-loss, balance-sheet, trial-balance, expense-summary, tax-summary, hsn-summary, gstr1, gstr3b, gstr2b-recon, tally-export`. Every report: date-range filter, party/item filters where relevant, table with totals, CSV/XLSX export, print.

### 8.6 Invoice / bill editor (`/sales/invoices/new`, `/purchases/bills/new`) — the most important screen
- Two-column on desktop (header fields | lines), single column on mobile. Header fields: party (`PartyPicker`, shows balance and credit status), date, due date (auto from party credit days), invoice no. (read-only preview "will be assigned on save"), place of supply (auto), price mode (Excl/Incl), price list, godown, reference no., salesperson, transport panel (collapsible), custom fields.
- **Lines table**: item picker (name / SKU / barcode; Enter on a scanned barcode adds the line), qty, unit (dropdown if secondary unit exists), rate, discount % / ₹, tax % (from item; editable), amounts; batch / serial pickers when tracking is on; delete row; keyboard: Enter → next cell, `Alt+N` add row, `F2` focus party, `Ctrl+S` save, `Ctrl+Enter` save & print.
- **Sticky totals bar** (bottom of the card): Subtotal · Discount · Taxable · CGST/SGST/IGST/Cess · Charges · TCS · Round-off · **Total** · Received / Balance. Values come from `POST /vouchers/preview` (debounced 300 ms) with the local `lib/tax-engine.ts` used for instant feedback; server response is final.
- Footer actions: **Save draft**, **Save**, **Save & print**, **Save & new**, **Share**. After save: success toast + `VoucherDetail`.
- Payment dock (sales): "Received now" amount, mode (Cash / UPI / Bank / Cheque), bank account, UPI QR (`upi://pay?pa=<vpa>&pn=<firm>&am=<balance>&tn=<invoice no>` rendered client-side) — free.
- Print/PDF: `@react-pdf/renderer` templates in `components/print/*` (Classic GST A4, Modern A4, A5, Thermal 58 mm, Thermal 80 mm) with **Noto Sans embedded** (₹ glyph) from `public/fonts`. Contents: firm header/logo, GSTIN, title (Tax Invoice / Bill of Supply / Credit Note …), party block, place of supply, items table with HSN, tax summary by rate, amount in words, bank details + UPI QR, terms, signature, "Powered by VendoAI" (unless disabled), page numbers.
- **POS** (`/sales/pos`): full-height, barcode-first, big touch targets, quick-cash buttons, hold/resume bills, walk-in customer default, one-key payment, thermal print.

### 8.7 Forms for masters
Party form: type, name, phone, email, GSTIN (live validate + auto state), PAN, GST type, billing/shipping addresses, group, price list, credit limit/days, opening balance (To Collect / To Pay), custom fields. Item form is the existing modal turned into **tabs** (Basic · Pricing & Tax · Stock · More) with the existing look; GST rate dropdown from `tax_rates`; HSN autocomplete; price-incl-tax toggle; unit + secondary unit + conversion; batch/serial toggles (only when enabled in settings); barcode field with "Generate".

### 8.8 States every screen must handle
Loading (existing spinner style) · Empty (existing dashed card + primary CTA) · Error (`ErrorState` with message + Retry) · **Server waking** (blue info bar under the header: "Server is waking up — this can take up to a minute on the free plan. Retrying automatically…" with a progress dot; disappears on success) · Offline (amber bar; drafts still editable) · Forbidden (existing `AccessRestricted` component) · Session expired (redirect to `/login?next=`).

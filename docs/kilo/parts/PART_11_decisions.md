## PART 11 — Decisions I made (change any you disagree with), and what is unverified

### 11.1 Defaults chosen
| # | Decision | Why | Alternative |
|---|---|---|---|
| A1 | **Keep** the AI procurement modules (agents, opportunities, negotiations, approvals, PO pages); **remove** the three dashboard widgets with invented data | They are VendoAI's identity and overlap with purchases; fake market data is misleading in a billing app | Delete procurement AI entirely (say so and Phase 14 disappears) |
| A2 | Responsive web + PWA, not native Android/iOS | Your frontend is Next.js; free hosting | Later wrap with Capacitor |
| A3 | Firm = `organization`; many firms per login via `memberships` | Reuses existing tenancy | — |
| A4 | Periodic stock valuation (computed on demand) with GL for everything else | No fragile COGS revaluation on back-dated edits | Perpetual inventory GL |
| A5 | Server-authoritative posting; offline = draft queue with idempotency keys | CRDT/last-write-wins is unsafe for accounts | — |
| A6 | PDFs generated in the browser (`@react-pdf/renderer`, embedded Noto Sans) | No heavy server deps on a 512 MB free instance | Server-side WeasyPrint |
| A7 | WhatsApp/SMS/e-mail = share links and Web Share; no paid messaging API | Free | Meta Cloud API / SMS gateway later (interface only now) |
| A8 | E-invoice / e-way = **JSON export for manual upload** | Live IRN API needs a paid GSP | GSP integration behind the existing interface |
| A9 | Stripe, n8n, Framer from your reference stack are **not used**: payments → UPI QR; automation → GitHub Actions; landing → simple Next page | Free, India-appropriate, fewer moving parts | Razorpay for your own subscriptions later |
| A10 | Mobile bottom nav = **Centre FAB** style in VendoAI blue | It carries the quick-add (+) feature (#13) | Minimal Clean / Bottom Line if you prefer |
| A11 | English UI first; i18n scaffold in Phase 13 | Scope | Hindi/Gujarati next |
| A13 | Live updates use an **SSE-style stream from our API**, not Supabase Realtime in the browser | The DB is deny-all; browser Realtime would receive nothing unless we open RLS | Broadcast via Supabase Realtime if >1 worker |
| A14 | Khata "You Gave" posts to a **clearing account**, not sales | Avoids silently creating GST-reportable sales without an invoice; convertible later | Post as unregistered cash-memo sales (accountant's call) |
| A12 | Supabase (matches your reference) | Postgres + Storage in one free tier | Neon if the 7-day pause hurts (keep-alive mitigates) |

### 11.2 Not verified by me
- I read the zip's code and configuration only. I did **not** run the app, connect to any database, or execute the tests (no network or credentials here). Line references (for example the client-side login bypass in `login/page.tsx`) come from reading the files.
- Free-tier limits (Supabase, Render, Vercel, GitHub Actions) are from my knowledge of the vendors' documentation. My live lookups this session returned no readable results, so none of them was re-confirmed today. Vendors change these terms — re-check each before launch.
- GST specifics (slab structure after 22 Sep 2025, B2CL threshold, e-invoice turnover threshold, portal JSON formats) change often. The prompt therefore keeps rates and thresholds as **data/settings** and asks you to supply the official schema files (Phase 11). Have a chartered accountant review the GST outputs before real filing.
- Legal text (privacy policy, terms) is placeholder only.

### 11.3 Your MANUAL checklist (in order)
1. Follow `docs/kilo/START_HERE.md` (git baseline first).
2. Disable GitHub Pages if enabled (Phase 0) and rotate anything real that was committed.
3. Create the Supabase project, bucket and keys (Phase 1 / Part 10.1).
4. Provide official GST schema files (Phase 11).
5. Create Render and Vercel projects (Part 10.2–10.3) when Phase 15 starts (or earlier if you want a live preview).
6. Decide A1 (keep procurement AI?) before Phase 14 and tell Kilo if you want it removed.

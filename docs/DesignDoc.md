---
name: DesignDoc.md
---
# VendoAI — Technical Design Doc

This is the index. Each section is a short summary; the linked Part has the full spec Kilo Code must follow exactly.

## 1. Architecture
Next.js PWA (Vercel, works on phone/tablet/desktop from one codebase) → FastAPI (Render, Docker, 1 worker) → Supabase Postgres (RLS on, service role only) + Supabase Storage (signed URLs) + an authenticated event stream from the API (live dashboard/notification updates, no manual refresh; the browser never queries the database directly). GitHub Actions cron hits `/internal/jobs/*` for keep-alive and weekly encrypted backups. Diagram and component responsibilities: `docs/Architecture.md`. Full env-var and cold-start spec Kilo builds against: `docs/kilo/parts/PART_03_architecture.md`.

## 2. Data model
Tenancy (`organizations`/`memberships`), parties, items, inventory (godowns/batches/serials), the accounting core (`vouchers`/`voucher_items`/`ledger_entries`/`accounts`), banking, and extras. Every table has `organization_id`, RLS enabled with no policies (deny-by-default; the API's service-role connection is the only door in). Full DDL-level spec: `docs/kilo/parts/PART_05_data_model.md`.

## 3. Business rules (the part that must never be "roughly right")
GST calculation (CGST/SGST/IGST/CESS, inclusive/exclusive pricing, GSTIN checksum), the full posting matrix (which ledger accounts move for every document type), numbering, stock valuation (WAVG/FIFO), payment allocation, edit/cancel/period-lock rules, and 12 golden test vectors both the Python and TypeScript tax engines must reproduce exactly. Full spec: `docs/kilo/parts/PART_06_business_rules.md`. **Every write to money or stock goes through this engine — no shortcuts, no client-side-only totals.**

## 4. Key flows
- **First run:** `/welcome` (splash) → `/onboarding` (swipeable feature cards) → `/register` (firm + owner account) → onboarding wizard (GSTIN/state/FY) → `/dashboard`. Returning users with a valid session skip straight to `/dashboard`; users without one land on `/login`. Full spec incl. exact screens and skip logic: `docs/OnboardingFlow.md` and `docs/kilo/parts/PART_08_ui_lock.md` §8.0.
- **Post a document** (invoice, bill, payment, …): one DB transaction — number assigned, ledger lines written, stock moved, party balance updated, audit row written, or nothing happens. `PART_06_business_rules.md` §6.3, §6.7.
- **Quick khata entry** (OkCredit-style "You Gave/You Got"): a two-tap alternative to a full invoice for a fast credit-book entry against a party, optional photo/voice note. `PART_04_features_and_gaps.md` G23, built in Phase 6.
- **Scan and pay/identify:** one shared camera component reads both barcodes and QR codes (item lookup, POS, quick-add); the app also *generates* QR codes for UPI payment, "view this invoice online", printable item labels, and (once available) e-invoice IRN. `PART_04_features_and_gaps.md` G25–G26.
- **AI assistant:** see §6 below.

## 5. API and UI
Endpoint list, conventions and error shape: `docs/kilo/parts/PART_07_api.md`. Design tokens (exact Tailwind classes already in the app, which must not change) and the full page inventory: `docs/kilo/parts/PART_08_ui_lock.md`.

## 6. AI assistant access model
The in-app assistant (existing procurement bot, extended in Phase 14) gets **broad access across the whole app — every module a REST endpoint exists for — not a narrow hand-picked whitelist.** It reads through the same service layer as the REST API, so it automatically inherits:
- the caller's **role permissions** (`role_permissions` — a VIEWER-role assistant call can't do more than a VIEWER's UI can),
- **tenant isolation** (only the caller's organization, always),
- the **posting engine** for any write (an "assistant-created" invoice is validated, taxed and posted exactly like a UI-created one — never a raw insert).

**Hard-restricted regardless of role** (the assistant must refuse and say why): reading or changing security settings, users, roles, sessions, PIN; reading secrets/API keys/storage keys; raw SQL or direct DB access; bypassing a books-lock; anything cross-tenant. **Requires explicit user confirmation in the UI before executing** (the assistant drafts, the user approves — same as a human typing it): cancel, delete, edit-after-post, any payment/bank transfer, anything over a configurable amount threshold. Everything else — "what do I owe X", "create a draft sale for these items", "show low stock" — the assistant can just do, bounded by the caller's own permissions. Full tool list and test plan: Phase 14 (`docs/kilo/phases/PHASE_14.md`).

## 7. Security architecture
`docs/SecurityGuidelines.md` is authoritative and mandatory reading alongside `AGENTS.md` for every phase. It covers input validation, secrets handling, deployment/monitoring, access control (tenant + row-ownership), abuse/rate-limiting and authentication — the same six areas as any "is my AI-built app secure" checklist, made concrete for this codebase.

## 8. Deployment
Supabase / Render / Vercel / GitHub Actions setup, exact env vars, launch checklist, restore drill: `docs/kilo/parts/PART_10_deploy_runbook.md`.

## 9. Decisions and open items
`docs/kilo/parts/PART_11_decisions.md`.

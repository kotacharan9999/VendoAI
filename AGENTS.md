# VendoAI — Agent Rules (always apply, every task)

> Save this file at the **repo root** as `AGENTS.md`. Kilo Code reads `AGENTS.md` from the project root; if your version does not, paste it into Kilo's custom instructions or save it as `.kilocode/rules/vendoai.md`.
> Plan files: `docs/kilo/phases/PHASE_NN.md` (one per phase) and reference parts in `docs/kilo/parts/`: 02 audit · 03 architecture · 04 features & gaps · 05 data model · 06 business rules · 07 API · 08 UI lock · 10 deploy runbook · 11 decisions. "Part N" anywhere means `docs/kilo/parts/PART_NN_*.md`. Read only what the current phase lists.
> Product/design context: `docs/PRD.md`, `docs/DesignDoc.md`, `docs/TechStack.md`. **`docs/SecurityGuidelines.md` is mandatory reading for every phase, not just Phase 1** — it is the detailed version of §3.6 below.

## 1. What this product is
VendoAI (also written "Vendo AI" — **never rename it**) is a **GST billing, inventory and accounting web app for Indian small businesses** (Vyapar-class feature set) **plus the existing AI procurement copilot**. It is a responsive web app + PWA, not a native app. Currency INR, financial year 1 Apr – 31 Mar, dates shown dd/mm/yyyy, Indian digit grouping (₹12,34,567.00). First run is a splash/onboarding carousel, not a bare login screen (`PART_08_ui_lock.md` §8.0). The in-app AI assistant gets broad, permission-bounded access across the whole app rather than a narrow hand-picked whitelist (`docs/DesignDoc.md` §6, Phase 14).

## 2. Stack — free tier only. Do not add paid services.
| Layer | Choice |
|---|---|
| Web | Next.js 14 (App Router), TypeScript strict, Tailwind 3 with the existing CSS variables, lucide-react, recharts, framer-motion. Hosted on Vercel. |
| API | FastAPI, SQLAlchemy 2 async, Alembic, Pydantic v2, Python 3.12. Hosted on Render free web service (Docker). |
| Database | Supabase Postgres (free). Files in Supabase Storage. **No Redis.** |
| Jobs | GitHub Actions cron calling authenticated `/internal/jobs/*` endpoints. |
| AI | Existing provider abstraction (`apps/api/integrations/ai_provider.py`). Gemini free tier via env var. Every AI feature must degrade gracefully when no key is set. |

## 3. Non-negotiable rules

### 3.1 UI/UX LOCK
The current look and feel is the design system. New screens must be visually indistinguishable in style from the existing ones (exact classes: `docs/kilo/parts/PART_08_ui_lock.md`).
- Do **not** change colours, radii, shadows, spacing, typography, sidebar/header layout, or existing page layouts.
- Additive changes only: new pages, new sidebar groups, new header controls, mobile bottom nav.
- Extract repeated markup into `apps/web/src/components/ui/*` **without changing rendered output**, then reuse it.

### 3.2 NO FAKE DATA, NO FAKE SUCCESS
- Never return demo/mock/fallback data from the API or the web client. Never return "success" for a write that did not happen.
- If the database or API is unreachable, show an honest error state with Retry. Render free instances sleep: show a "Server is waking up (up to ~1 min)" state while polling `/health`.
- Seed/demo data exists only in `scripts/seed_dev.py` and is written to the real database, guarded by `APP_ENV != production`.

### 3.3 MONEY AND NUMBERS
- Backend: Python `Decimal` only. Never `float`. Rounding = `ROUND_HALF_UP`.
- DB: money `NUMERIC(16,2)`, unit rates `NUMERIC(16,4)`, quantities `NUMERIC(14,3)`, percentages `NUMERIC(6,3)`.
- API returns money as **strings** (`"1062.00"`), never JSON floats.
- All persisted totals and taxes are computed by the server engine. The client may preview with `lib/tax-engine.ts`, but both engines must pass the same golden vectors in `tests/golden/tax_cases.json`.

### 3.4 TENANCY
- Every business table has `organization_id NOT NULL`. Every query filters by the caller's active organization. No exceptions, including reports and jobs.
- Every new router gets a cross-tenant test (user of firm A cannot read/write firm B's rows → 404).

### 3.5 LEDGER INTEGRITY
- Posting a document (invoice, bill, payment, expense, journal, …) is **one database transaction**: voucher + lines + stock movements + ledger entries + allocations + audit row, or nothing.
- Double entry: for every voucher, Σdebit = Σcredit. Enforced in code and verified by a data-health check.
- Document numbers are gapless per series/financial year and are never reused; cancelled documents keep their number.
- `audit_logs` and `voucher_revisions` are append-only (DB trigger blocks UPDATE/DELETE).
- Respect `organizations.books_locked_until`: no create/edit/cancel on or before that date (ADMIN override is audited).

### 3.6 SECURITY
This is the short version — **`docs/SecurityGuidelines.md` is the full spec and is mandatory reading for every phase**, not just Phase 1.
- No anonymous access to business endpoints. No hard-coded users, passwords or tokens anywhere (code, seeds, docs, CI).
- `SECRET_KEY` has no default; the API refuses to start in production without a strong one.
- Supabase: RLS enabled on every table with no policies (deny by default); the API connects with the server role; the service-role key never reaches the browser.
- Validate all input with Pydantic; no raw/string-built SQL; escape user text in print/PDF templates and in anything shown to the AI assistant; check upload MIME and size (≤ 2 MB images).
- Every route checks both tenant (`organization_id`) **and** row ownership after loading the resource — never trust an id from the URL alone (IDOR). Resource ids are UUIDs, not sequential integers.
- Rate limits on login, register, password reset, and by default on every other endpoint; tighter limits on the AI assistant endpoint and on public/unauthenticated routes.
- Passwords hashed (bcrypt/argon2); refresh tokens rotate and reuse-detection revokes all sessions; sessions are listable/revocable.
- Secret scanning (gitleaks) and dependency scanning (pip-audit, npm audit) run in pre-commit **and** CI — set up in Phase 0, never skipped.
- Never log secrets, tokens, full bank numbers or GSTINs of other tenants.

### 3.6a AI ASSISTANT ACCESS
The in-app assistant is **not** limited to a small hand-picked tool whitelist — it can read and act across every module a REST endpoint exists for, through the same service layer and `require_permission` checks as the REST API, so it never exceeds the calling user's own role. Hard-restricted regardless of role: security/users/roles/sessions/PIN, secrets/API keys, raw SQL, cross-tenant data, bypassing a books-lock. Requires explicit user confirmation before executing: cancel, delete, edit-after-post, any payment/bank transfer. Full model: `docs/DesignDoc.md` §6, built in Phase 14.

### 3.7 FREE-TIER REALITY
- Supabase free: 500 MB DB, 1 GB storage, pauses after 7 days idle, no daily backups. Render free: sleeps after 15 min idle, ephemeral disk (never write user files to local disk). Vercel Hobby: non-commercial use only.
- If a requirement cannot be met on the free tier, do not fake it. Write the conflict to `docs/kilo/PROGRESS.md` → "Decisions needed" and continue with the closest honest alternative.

## 4. Code conventions
- **Backend layering:** `routers/` thin (validation, auth, permission, call service) → `services/<domain>/` (business logic, DB access) → `engine/` (pure functions: money, gst, tax, posting, stock valuation — **no DB imports**, 100% unit-tested).
- **Migrations:** Alembic only. Never edit an applied migration; add a new one. Every migration has a working `downgrade()` unless it is a documented data-copy step.
- **Frontend:** pages are thin; data through the typed client in `lib/api.ts` (no raw `fetch` in components); shared UI in `components/ui`; domain components in `components/<domain>`; types in `src/types`. No `any` in new code.
- **API:** prefix `/api`; list endpoints paginated (`limit`, `offset` → `{items, total}`); errors `{detail, code, fields?}`; `Idempotency-Key` header supported on all voucher creates.
- **Names:** DB snake_case plural tables; Python snake_case; TS camelCase in code, API JSON snake_case (keep existing convention).
- **Tests:** pytest for engine/services/routers; Vitest for `lib/*` pure functions; every bug fix adds a regression test.
- **Dependencies:** prefer stdlib and what is already installed. Any new dependency needs a one-line justification in PROGRESS.md.

## 5. Working protocol (every phase)
1. Read the Parts the phase lists. 2. Write a short plan at the top of `docs/kilo/PROGRESS.md` under the phase heading. 3. Implement in small commits. 4. Run: `ruff check`, `pytest`, `npm run lint`, `npm run build` (in `apps/web`). 5. Verify the phase's acceptance checks one by one and tick them in PROGRESS.md. 6. Commit. 7. **STOP** — do not start the next phase.

Do not weaken or delete a failing test to make it pass. Do not rename or delete existing DB columns without a migration that copies the data. Do not touch files outside the phase's scope. Do remove code the phase makes obsolete *within that phase's own scope* (a replaced fallback path, a dead import, an old component nothing calls anymore) — "don't touch files outside scope" bounds *where* you clean up, not whether you do; leaving known-dead code behind because it's easier is not the safe choice, it's clutter with a security-review cost later (`docs/SecurityGuidelines.md`).

## 6. Definition of done (per feature)
API endpoint + schema + permission check + audit entry · unit/integration test · UI with loading, empty, error and mobile states · no fake data · works for a second tenant in isolation · listed in PROGRESS.md.

## 7. Never
Never use floats for money · never compute persisted totals in the browser · never catch-all-and-continue on DB errors · never commit `.env` or keys · never write user files to local disk · never leave `console.log` debugging or `TODO` without an entry in PROGRESS.md · never change existing visual design tokens.

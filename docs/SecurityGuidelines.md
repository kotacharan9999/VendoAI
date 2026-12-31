---
name: SecurityGuidelines.md
---
# VendoAI — Security Requirements (mandatory, every phase)

This file exists because most AI-generated ("vibe-coded") apps ship insecure by default. It turns the six standard risk areas into concrete rules for this codebase. **Read this alongside `AGENTS.md` for every phase — not just Phase 1.** Where a rule below duplicates one in `AGENTS.md` or a `PART_*` file, this file is the fuller version; they must never be relaxed against each other.

## 1. Input validation
- Every place user input enters the system — form fields, API bodies/query params, file uploads, CSV/XLSX import rows, the AI assistant's tool arguments — is validated with **Pydantic v2 schemas** on the backend before it touches the database. The frontend validating too is a UX nicety, never the security boundary.
- All database access goes through **SQLAlchemy's parameterised queries**; raw string-built SQL is forbidden anywhere in `apps/api` (grep-tested in CI: `git grep -n "f\"SELECT\|execute(f\""` must be empty outside test fixtures).
- Uploads: MIME-type sniffed (not trusted from the filename/header alone), size-capped (≤ 2 MB images, ≤ 10 MB import files), images re-encoded with Pillow (strips embedded scripts/EXIF), import files parsed with `openpyxl`/`csv` only (never `eval`/`pickle`).
- User-supplied text that reaches a PDF/print template or the AI assistant's context is treated as data, never as instructions or markup — escape it in templates; the assistant tool router (§ Design Doc §6) never lets tool-returned data change which tools it's allowed to call next.
- Command/shell injection: the backend never builds a shell command from user input; the OCR/barcode/PDF libraries used (Phase 6, 9, 13) run in-process, not via `subprocess` with interpolated strings.

## 2. Secrets and API keys
- `SECRET_KEY`, `DATABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `JOBS_TOKEN`, SMTP/AI provider keys live **only** in environment variables (`.env` locally, host dashboard in production) — never in source, never in a frontend bundle, never in a commit, never in a chat message to the coding agent (see `docs/AgentWorkflow.md`).
- `.env` is git-ignored; `.env.example` ships with placeholder values only. `.kilocodeignore` excludes `.env*` from what the agent reads automatically.
- `SUPABASE_SERVICE_ROLE_KEY` reaches the API server only — never `NEXT_PUBLIC_*`, never returned in any API response, never logged.
- **Secret scanning is automatic, not a manual habit:** a pre-commit hook and a CI job both run **gitleaks** against every commit/PR; a commit containing something that looks like a key is rejected before it reaches GitHub. Setup: Phase 0.
- Rotate any secret immediately if it is ever pasted into a chat, a screenshot, or a public repo by mistake.

## 3. Secure deployment & monitoring
- HTTPS only in production (Vercel and Render both terminate TLS by default; the API refuses to start with a non-`https` `CORS_ORIGINS` entry in production).
- `CORS_ORIGINS` is an explicit list, never a wildcard or regex (`AGENTS.md` §3.6, Phase 1 D6).
- The database is reached **only** through Supabase's pooler with `sslmode=require`; there is no direct public port opened, and the service-role key is the only credential that can write (RLS denies everyone else — Phase 1 B, `PART_05_data_model.md` intro).
- Structured JSON logs with a request-id on every API request; log **authentication attempts (success and failure), 4xx/5xx responses, and rate-limit hits** — never log passwords, tokens, full card/bank numbers or another tenant's data (Phase 15). Optional Sentry via env var for error tracking.
- Security headers on every API response: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, a conservative `Content-Security-Policy` on any HTML the API itself serves (Phase 15).
- Dependency/supply-chain checks in CI: `pip-audit` (Python) and `npm audit --audit-level=high` (web) both run on every PR; a new **high/critical** vulnerability fails the build (Phase 0/15). Keep dependencies to what's already installed unless justified in `PROGRESS.md` (`AGENTS.md` §4).

## 4. Access control — tenant isolation and IDOR
Two layers, both mandatory on every new endpoint:
1. **Tenant layer:** every business table has `organization_id`; every query filters by the caller's active organization (JWT claim → `require_org` dependency). Cross-tenant reads/writes return 404, not 403 (don't reveal that the row exists). Enforced additionally at the database level by RLS (§3) as defence-in-depth.
2. **Ownership/role layer (IDOR proper):** every route that takes a resource id calls `require_permission(module, action)` **and**, for anything scoped below the firm (e.g. "can this BILLER cancel *this* invoice"), re-checks the row actually belongs to the caller's organization after loading it — never trust an id from the URL alone. A CI test enumerates every route and fails if it has no `require_permission` call (Phase 12 acceptance).
- Direct object references (invoice ids, party ids, file paths) are UUIDs, not sequential integers, so they can't be guessed/enumerated even before the ownership check runs.
- Signed URLs for Storage files expire (1 hour) and are scoped to one object; there is no public bucket.
- **Public invoice links** (the "view online" QR) use a 32-byte random token whose SHA-256 hash is all we store; they expire (default 30 days), can be revoked, are rate-limited hard, and expose exactly one invoice — never a ledger, never other documents.
- **The live-update stream** (`GET /api/events`) needs the same Bearer token as any endpoint, is scoped to the caller's organization, and carries invalidate-only signals — no business data ever travels on it.

## 5. Abuse and bot protection
- **Login:** rate-limited 5 attempts/minute per IP+email, account lockout 15 minutes after 10 failures (Phase 1 D).
- **Register / password reset / OTP-like endpoints:** same per-IP rate limit; reset tokens are single-use and expire in 30 minutes.
- **Every other API endpoint:** a default per-IP+per-user rate limit (e.g. 60 requests/minute, configurable) implemented as FastAPI middleware — in-memory counters are fine on the single free instance (Phase 1/15); tightened further on the AI assistant's `/assistant/ask` endpoint specifically, since it can trigger paid-model calls.
- Public, unauthenticated endpoints (the online store `/public/store/{slug}`, `/health`) get their own, stricter limits and basic bot heuristics (reject obviously scripted request patterns) since they have no login to rate-limit against.
- File upload and CSV/XLSX import endpoints are also rate-limited and size-capped (§1) to stop them being used to exhaust storage or CPU.

## 6. Secure authentication
- Passwords hashed with **bcrypt/argon2** (never reversible encryption), minimum 10 characters, checked against a small common-password list.
- Access token 30 minutes; refresh token 30 days, **rotating** — only its SHA-256 hash is stored, and reuse of an already-rotated refresh token revokes every session for that user (replay-attack detection).
- Sessions are listable and individually revocable (`/auth/sessions`); an app-level PIN lock protects a device left unlocked (Phase 12).
- Email verification and password-reset both go through SMTP if configured; if it isn't, the app says so plainly rather than pretending to send an email (`AGENTS.md` §3.2 no-fake-success rule applies here too).
- `SECRET_KEY` has no default and the API refuses to start in production without one ≥ 32 random bytes (Phase 1 D).
- No authentication secret (JWT signing key, refresh token, password hash) is ever sent to or readable by the frontend; the frontend only ever holds the short-lived access token and the opaque refresh token.
- Full auth rewrite spec (endpoints, exact rules): Phase 1 D, `PART_05_data_model.md` §5.1, `PART_07_api.md` AUTH.

## 7. Code-integrity gates (so insecure/broken code can't land quietly)
Set up once in Phase 0, enforced forever after:
- **pre-commit** (Python: `pip install pre-commit`) running `gitleaks`, `ruff check --fix`, `ruff format`, and `bandit -q` on staged files.
- **husky + lint-staged** on the web side running `eslint --fix` and `prettier --write` on staged files.
- **CI (`.github/workflows/ci.yml`)** re-runs all of the above (pre-commit hooks can be skipped locally; CI cannot) plus `pytest`, `npm run build`, `pip-audit`, `npm audit`, and the RLS/permission-enumeration tests from §4. A PR cannot merge with a red check.
- **MANUAL (you), once the repo is on GitHub:** turn on Settings → Branches → a protection rule for `main` requiring the CI checks to pass before merge. Kilo cannot do this from the editor.

## 8. What "done" means for security, per phase
Every phase's acceptance checklist in `docs/kilo/phases/PHASE_NN.md` already encodes the relevant parts of this file (auth tests in Phase 1, RLS tests in Phase 1–2, permission-enumeration in Phase 12, dependency/secret scanning in Phase 0/15). If Kilo proposes skipping a security check "to save time," that is a hard no — say so and point it back to this file.

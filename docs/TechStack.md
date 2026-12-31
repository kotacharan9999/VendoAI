---
name: TechStack.md
---
# VendoAI — Tech Stack & Repo Layout

## 1. Stack (free tier only — see `AGENTS.md` §2 for the non-negotiable version)
| Layer | Choice | Notes |
|---|---|---|
| Web | Next.js 14 (App Router), TypeScript strict, Tailwind 3, lucide-react, recharts, framer-motion | Hosted on **Vercel** (Hobby = non-commercial use); PWA (installable on Android/iOS/desktop) covers phone, tablet, desktop from one codebase — see `docs/DesignDoc.md` §4 and `PART_08_ui_lock.md` for the tablet breakpoint |
| API | FastAPI, SQLAlchemy 2 async, Alembic, Pydantic v2, Python 3.12 | Hosted on **Render** free web service (Docker, 1 worker) |
| Database | **Supabase** Postgres (free) | 500 MB DB, pauses after 7 days idle |
| Live updates | Streaming `GET /api/events` from our own API (in-process bus, single worker) | invalidate-only signals → dashboard/notifications refresh without a manual reload; no browser access to Supabase — `PART_04...` G24, `PART_03` §3.5 |
| File storage | **Supabase Storage**, private bucket + signed URLs | 1 GB free; also holds quick-khata photo/voice attachments (`attachments` table) |
| Barcode/QR | Browser `BarcodeDetector` API (covers 1D barcodes + QR), fallback `@zxing/browser`; `qrcode` npm package for generation (`lib/qr.ts`) | one scanner component, one generator — see `PART_04...` G25–G26 |
| Version control | **GitHub** | branch protection + required CI (`AGENTS.md` §3.6, `docs/SecurityGuidelines.md` §7) |
| Jobs | GitHub Actions cron → `/internal/jobs/*` | keep-alive, weekly backup, reminders |
| AI | Existing provider abstraction; Gemini free tier via env var | Degrades gracefully with no key |
| Testing | pytest + hypothesis (API), Vitest (web pure functions), Playwright (smoke) | |
| Security tooling | gitleaks (secret scanning), ruff + bandit (Python), eslint + npm audit / pip-audit (deps) | see `docs/SecurityGuidelines.md` |

No Redis, no paid messaging API, no paid GSP for e-invoice/e-way (JSON export only), no native Android/iOS build (PWA instead — `PART_11_decisions.md` A2). Full reasoning: `docs/kilo/parts/PART_11_decisions.md`.

### Why these languages, and "low maintenance"
TypeScript and Python were picked because they're the two most widely supported languages for this shape of app — huge ecosystems, first-class support from every free host here, and the pool of people (human or AI) who can maintain the code later is as large as it gets. "Zero maintenance" doesn't exist for any real app, but this stack minimizes routine upkeep on purpose: **managed services** instead of self-run infrastructure (Supabase, Vercel, Render — no servers to patch), **automated CI** (tests + security scans run on every change, not manually), **automated backups and keep-alive** (GitHub Actions, `PART_10_deploy_runbook.md`), and dependency-update bots (enable GitHub's **Dependabot** once the repo is on GitHub — free, one settings toggle) so security patches show up as PRs instead of being missed.

## 2. Repo layout (top level — rename the project folder to `VendoAI`)
```
VendoAI/
  README.md  LICENSE.md  CONTRIBUTING.md  CHANGELOG.md
  AGENTS.md                  ← rules Kilo Code reads every task
  .gitattributes  .gitignore  .kilocodeignore
  docs/
    PRD.md  DesignDoc.md  Architecture.md  TechStack.md  SecurityGuidelines.md
    APIReference.md  SetupInstructions.md  DeploymentGuide.md  TestingPlan.md
    EnvironmentConfig.md  OnboardingFlow.md  DataModel.md  ErrorHandling.md  Validator.md
    AgentWorkflow.md
    kilo/
      START_HERE.md  PASTE_INTO_KILO.md  PROGRESS.md
      parts/   PART_02_audit.md … PART_11_decisions.md
      phases/  PHASE_00.md … PHASE_15.md
  apps/
    web/     ← Next.js app  (apps/web/src/app, /components, /lib, /types)
    api/     ← FastAPI app  (apps/api/routers, /services, /engine, /models, /agents)
  database/
    migrations/            ← Alembic
  scripts/                 ← seed_dev.py, start.sh, backup helpers
  tests/
    backend/  golden/      ← shared JSON vectors used by both engines
  .github/workflows/       ← ci.yml, keep-alive.yml, weekly-backup.yml
```
`README.md`/`LICENSE.md`/`CONTRIBUTING.md`/`CHANGELOG.md` sit at the repo root because that's where GitHub and most tooling look for them; every other doc lives under `docs/` so the root stays uncluttered.

## 3. Naming conventions
- **Folders/routes (web):** kebab-case matching the URL, e.g. `app/purchases/payments-out/page.tsx`.
- **React components:** PascalCase files, one component per file, e.g. `components/ui/MoneyInput.tsx`.
- **TypeScript:** camelCase variables/functions; API JSON stays snake_case (matches the Python side) — do the camel↔snake conversion once, in `lib/api.ts`, nowhere else.
- **Python:** snake_case everywhere; one router/service/model per domain file, e.g. `routers/sales.py`, `services/sales/posting.py`.
- **Database:** snake_case, plural table names (`vouchers`, `voucher_items`); migration files keep Alembic's auto-generated slug plus a short description.
- **Branches:** `phase-N-short-name` (e.g. `phase-6-sales`); commit messages `phase N: <what>`.
- **Docs referenced above as "Part N"** always means `docs/kilo/parts/PART_NN_<name>.md`.

## 4. Environment variables
Full documented list: `docs/EnvironmentConfig.md` (human-readable) and `docs/kilo/parts/PART_03_architecture.md` §3.2 (the spec Kilo builds against). Never commit `.env`; `.env.example` documents the keys with placeholder values only.

## 5. Free-tier limits to design around
| Service | Limit | Design response |
|---|---|---|
| Supabase | 500 MB DB, 1 GB storage, pauses after 7 days idle, **no daily backups** | Paginate everything; weekly `pg_dump` via GitHub Actions (`docs/DeploymentGuide.md`); in-app export |
| Render | Sleeps after 15 min idle (~1 min cold start), ephemeral disk | Cold-start banner + retry in `lib/api.ts`; never write user files to local disk |
| Vercel Hobby | Non-commercial use only | Fine for build/demo; move to Pro before charging customers |
| GitHub Actions | Cron best-effort, workflows disabled after 60 days of repo inactivity | Calendar reminder to keep the repo active |

These are from vendor documentation as I understand it; **re-verify on each vendor's current pricing page before launch** — they change.

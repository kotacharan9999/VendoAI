---
name: Architecture.md
---
# VendoAI — Architecture

Human-readable version of the system. The version Kilo Code builds against, with exact env vars and cold-start handling, is `docs/kilo/parts/PART_03_architecture.md` — this file never overrides that one.

## 1. System diagram
```
┌─────────────────────────────┐
│  Browser / installed PWA     │  phone · tablet · desktop
│  Next.js 14 (Vercel)         │  same codebase, responsive breakpoints
└───────────────┬───────────────┘
                │ HTTPS, Bearer JWT (30 min) + rotating refresh token
                ▼
┌─────────────────────────────┐        ┌──────────────────────────────┐
│  FastAPI (Render, 1 worker)  │◄──────►│ GitHub Actions cron           │
│  routers → services → engine │        │ keep-alive · weekly backup    │
└───────────────┬───────────────┘        │ reminders → /internal/jobs/*  │
                │ SQLAlchemy async,      └──────────────────────────────┘
                │ sslmode=require
                ▼
┌─────────────────────────────┐
│  Supabase                    │
│  • Postgres (RLS on)         │
│  • Storage (private bucket)  │
│  (deny-all: API is the only   │
└─────────────────────────────┘
```
The database is reachable only through the API's service-role connection; RLS with no policies denies every other path (`docs/SecurityGuidelines.md` §3–4).

## 2. Components and responsibilities
- **Web (`apps/web`):** renders UI, holds the short-lived access token in memory and the refresh token in `localStorage`, never talks to Supabase directly — everything goes through the API. Keeps one authenticated event stream (`GET /api/events`) open for live updates; a signal only says "something changed" and the web then refetches through the normal API.
- **API (`apps/api`):** thin routers → domain services → a pure `engine/` (money, tax, posting, stock — no DB imports, the part that must be exactly right). Owns every write to the database; the only thing holding the service-role key.
- **Database:** one Postgres schema, every business table tenant-scoped by `organization_id`. Full model: `docs/DataModel.md`.
- **Storage:** invoice/item images, signatures, quick-khata attachments, encrypted backup exports — private bucket, signed URLs only.
- **Jobs:** GitHub Actions hits authenticated `/internal/jobs/*` endpoints on a schedule — nothing runs unattended inside the API process itself.

## 3. Request lifecycle (a typical write)
1. Web sends the request with the access token.
2. API validates the token, loads the caller + active organization + role.
3. Router calls a service function; the service checks `require_permission(module, action)`.
4. For anything financial, the service calls into `engine/` for the calculation, then opens **one DB transaction**: number assigned, ledger/stock rows written, audit row written — or nothing (`PART_06_business_rules.md` §6.3, §6.7).
5. Response returns; the service also publishes an invalidate-only signal on the in-process event bus, which the streaming endpoint forwards to that firm's connected clients so they refetch without polling.

## 4. Multi-platform note
There is one Next.js codebase, not separate native apps. Responsive breakpoints (phone / tablet / desktop, `PART_08_ui_lock.md` §8.3) plus the PWA manifest (installable "Add to Home Screen" on Android and iOS, and as a desktop app) are what make it work across phone, tablet and web without a second codebase. See `PART_11_decisions.md` A2 for why a native Kotlin/Swift build is explicitly out of scope for now, and what the upgrade path (Capacitor-wrapping this same PWA) looks like if that changes.

## 5. Where the detail actually lives
Data model DDL → `docs/kilo/parts/PART_05_data_model.md` (readable summary: `docs/DataModel.md`). Business rules/engine → `PART_06_business_rules.md`. API endpoints → `docs/APIReference.md` / `PART_07_api.md`. Deployment steps → `docs/DeploymentGuide.md`.

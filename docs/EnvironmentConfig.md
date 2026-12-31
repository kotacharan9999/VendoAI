---
name: EnvironmentConfig.md
---
# VendoAI — Environment Configuration

Every value below goes in `.env` at the repo root (git-ignored; `.env.example` ships with placeholders only, never real values). The canonical list Kilo builds against is `docs/kilo/parts/PART_03_architecture.md` §3.2 — this file explains each one in plain language and how to obtain it.

## How Kilo asks for these (so you know what to expect)
Phase 1 checks whether `.env` has real values before doing anything else. If something's missing, it **stops and asks you in the chat** to go create the Supabase project / fill the value yourself directly in the editor — it will never ask you to paste a secret value into the chat, and you should refuse if it ever does (`docs/SecurityGuidelines.md` §2, `docs/AgentWorkflow.md`).

## Variables
| Variable | What it is | Where to get it |
|---|---|---|
| `APP_ENV` | `development` locally, `production` when deployed | you set it |
| `SECRET_KEY` | signs JWTs; no default allowed | generate: `python -c "import secrets;print(secrets.token_hex(32))"` |
| `DATABASE_URL` | async connection string (API runtime) | Supabase → Connect → **Session pooler**, prefixed `postgresql+asyncpg://`, suffixed `?ssl=require` |
| `DATABASE_URL_SYNC` | sync connection string (Alembic migrations) | same pooler string, `postgresql://` scheme, `?sslmode=require` |
| `SUPABASE_URL` | project URL | Supabase → Project Settings → API |
| `SUPABASE_SERVICE_ROLE_KEY` | server-only key that can bypass RLS | Supabase → Project Settings → API — **never** goes to the browser, never a `NEXT_PUBLIC_*` var |
| `STORAGE_BUCKET_PRIVATE` | bucket name | the private bucket you create, e.g. `vendo-private` |
| `CORS_ORIGINS` | JSON list of allowed frontend origins, no wildcard | your Vercel domain(s) + `localhost:3000` for dev |
| `JOBS_TOKEN` | shared secret for GitHub Actions → `/internal/jobs/*` | generate the same way as `SECRET_KEY` |
| `ACCESS_TOKEN_MINUTES` / `REFRESH_TOKEN_DAYS` | session lifetimes | defaults 30 / 30 are fine |
| `SMTP_*` | optional — password reset / email verification | any provider with a free tier; leave unset to disable email (the app says so plainly instead of faking it) |
| `AI_PROVIDER` / `GEMINI_API_KEY` / `GEMINI_MODEL` | optional — AI features | leave unset and AI features degrade gracefully |
| `NEXT_PUBLIC_API_URL` | (Vercel only, not `.env`) the deployed API URL | your Render service URL |

## Safe handling (see `docs/SecurityGuidelines.md` §2 for the full rule)
Never commit `.env`. Never paste a real value into a chat, a screenshot, or a public repo. Rotate immediately if one ever leaks. `.kilocodeignore` keeps the agent from reading `.env*` automatically.

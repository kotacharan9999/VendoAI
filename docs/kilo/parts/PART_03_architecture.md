## PART 3 — Target architecture (free tier)

```
Browser / PWA (Next.js on Vercel)
      │  HTTPS, Bearer JWT (30 min) + refresh token (rotating; only its hash is stored server-side)
      ▼
FastAPI on Render free (Docker, 1 worker)  ── GitHub Actions cron ──►  /internal/jobs/*  (keep-alive, recurring, backups)
      │  SQLAlchemy async  (Supabase SESSION pooler, IPv4)         │
      ▼                                                             ▼
Supabase Postgres (RLS on, no policies)                  Supabase Storage (private buckets, signed URLs)
```

### 3.1 Free-tier facts (from vendor documentation as I know it; my live lookups in this session returned no readable results, so **re-verify each figure on the vendor's pricing/docs page before relying on it**)
| Service | Free limits that shape the design |
|---|---|
| Supabase | 2 projects, 500 MB DB, 1 GB storage, 5 GB egress, 50k MAU; **project pauses after 7 days of inactivity; no daily backups** |
| Render web service | 750 instance-hours/month; **spins down after 15 min without traffic, ~1 min to wake**; **ephemeral filesystem** |
| Vercel Hobby | **Non-commercial, personal use only.** Fine for development/demo. If you start charging customers, move to Vercel Pro or another host. |
| GitHub Actions | Cron min interval 5 min, best effort; scheduled workflows in a repo with no activity for 60 days get disabled |

Consequences already designed in: keep-alive job, cold-start UX banner, Supabase Storage for files, in-app export + scheduled dump for backups, no Redis, single uvicorn worker, small DB pool.

### 3.2 Environment variables
```
# API (Render) — apps/api reads these via config.py, NO defaults for secrets
APP_ENV=production|development
SECRET_KEY=<random 64 hex chars>            # required, app refuses default
DATABASE_URL=postgresql+asyncpg://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@<pooler-host>:5432/postgres?ssl=require
DATABASE_URL_SYNC=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@<pooler-host>:5432/postgres?sslmode=require
SUPABASE_URL=https://<PROJECT_REF>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<server only>
STORAGE_BUCKET_PRIVATE=vendo-private
CORS_ORIGINS=["https://<your-vercel-domain>"]   # explicit, no wildcard
JOBS_TOKEN=<random>                               # GitHub Actions → /internal/jobs/*
ACCESS_TOKEN_MINUTES=30
REFRESH_TOKEN_DAYS=30
SMTP_HOST= SMTP_PORT= SMTP_USER= SMTP_PASSWORD= SMTP_FROM=   # optional (password reset, invoice email)
AI_PROVIDER=mock|gemini   GEMINI_API_KEY=  GEMINI_MODEL=      # optional; model name always from env

# Web (Vercel) — public values only
NEXT_PUBLIC_API_URL=https://<your-render-service>.onrender.com
```
Copy the pooler host **exactly** from Supabase dashboard → Connect → **Session pooler** (username has the form `postgres.<project-ref>`). The direct connection host is IPv6-only on the free plan; the session pooler works over IPv4. URL-encode special characters in the password.

### 3.3 Backups (because free Supabase has none)
1. In-app **Export everything** (Phase 12): per-firm ZIP (JSON + CSVs), optionally AES-GCM encrypted with a passphrase the user types.
2. GitHub Actions weekly `pg_dump` of the whole DB to a **private** repo artifact / release asset (encrypted with `age` or gpg). Runbook in Part 10.
3. Restore tested once in Phase 12 and Phase 15.

### 3.4 Cold start UX
`apiClient` treats network error / 502 / 503 / 504 as "server waking": show the banner from Part 8.8, poll `GET /health` every 3 s (max 90 s), then retry the original request **once**. Non-idempotent writes are retried only if they carry an `Idempotency-Key`.

### 3.5 Live updates (no manual refresh)
One in-process event bus in the API (production runs a single worker — Part 3.1). `GET /api/events` streams org-scoped **invalidate-only** signals (`{type, id}`; never business data) to authenticated clients with a ~20 s heartbeat; clients refetch through the normal permission-checked endpoints. Client: `lib/live.ts` using a fetch stream (`EventSource` cannot send the Bearer header), backoff reconnect, 45 s poll fallback. The browser never talks to Supabase directly, so the database stays deny-all (RLS, no policies). If you ever run more than one API instance, replace the bus with Supabase Realtime *Broadcast* carrying the same signals.

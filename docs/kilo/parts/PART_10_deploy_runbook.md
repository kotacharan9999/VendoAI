## PART 10 — Deploy & operations runbook (free stack)

### 10.1 Supabase (database + storage)
1. New project (choose the region closest to your users; note the region — put Render in the nearest region to it). Save the DB password in a password manager.
2. **Connect → Session pooler** → copy the URI; build `DATABASE_URL` (`postgresql+asyncpg://…?ssl=require`) and `DATABASE_URL_SYNC` (`postgresql://…?sslmode=require`) from it. URL-encode the password.
3. Storage → new bucket `vendo-private`, **not public**.
4. Project settings → API: copy the **service_role** key into Render only. Never put it in Vercel or in the repo. If the project settings allow it, disable the auto-exposed Data API for the `public` schema — the app does not use it; RLS-without-policies is the second lock.
5. After `alembic upgrade head`, run the RLS test from Phase 1 against this project.

### 10.2 Render (API)
New → Web Service → connect the GitHub repo → **Docker**, Dockerfile path `apps/api/Dockerfile`, context repo root, plan **Free**, health check path `/health`. Env vars from Part 3.2 (`SECRET_KEY`, `DATABASE_URL`, `DATABASE_URL_SYNC`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `CORS_ORIGINS`, `JOBS_TOKEN`, `APP_ENV=production`, optional SMTP/AI). Start command: `scripts/start.sh` (migrations under advisory lock, then uvicorn, 1 worker). First boot after idle takes ~1 min — the UI handles it (Part 8.8).

### 10.3 Vercel (web)
Import the repo → **Root Directory `apps/web`** → env `NEXT_PUBLIC_API_URL=https://<service>.onrender.com`. Add the Vercel domain to `CORS_ORIGINS` on Render, redeploy Render. Remember: Vercel Hobby is non-commercial.

### 10.4 GitHub Actions (secrets: `API_URL`, `JOBS_TOKEN`, `SUPABASE_DB_URL`, `BACKUP_PASSPHRASE`)

`.github/workflows/keep-alive.yml`
```yaml
name: keep-alive
on:
  schedule:
    - cron: "*/10 * * * *"
  workflow_dispatch:
jobs:
  ping:
    runs-on: ubuntu-latest
    steps:
      - name: Ping API and database
        run: |
          curl -fsS --retry 5 --retry-delay 20 --retry-all-errors --max-time 90 "${{ secrets.API_URL }}/health/db"
```

`.github/workflows/weekly-backup.yml` (repo must be **private**; use a `postgres` image whose major version is ≥ your Supabase Postgres major)
```yaml
name: weekly-db-backup
on:
  schedule:
    - cron: "17 2 * * 0"
  workflow_dispatch:
jobs:
  dump:
    runs-on: ubuntu-latest
    steps:
      - name: Dump public schema
        run: |
          docker run --rm postgres:17-alpine pg_dump "${{ secrets.SUPABASE_DB_URL }}" \
            --schema=public --no-owner --no-privileges --format=custom > backup.dump
      - name: Encrypt
        env:
          PASS: ${{ secrets.BACKUP_PASSPHRASE }}
        run: |
          openssl enc -aes-256-cbc -pbkdf2 -salt -pass env:PASS -in backup.dump -out "backup-$(date +%F).dump.enc"
          rm backup.dump
      - uses: actions/upload-artifact@v4
        with:
          name: db-backup
          path: backup-*.dump.enc
          retention-days: 60
```
Restore drill (do it once in Phase 12 and again in Phase 15): download the artifact → `openssl enc -d -aes-256-cbc -pbkdf2 -pass pass:<passphrase> -in backup-….dump.enc -out backup.dump` → `pg_restore --no-owner --no-privileges -d "<empty test database URL>" backup.dump` → run the data-health page.

Scheduled workflows are best-effort and get disabled after 60 days without repo activity — add a calendar reminder to push a commit or re-enable them.

### 10.5 Launch checklist
- [ ] No secret in git history (`git log -p | grep -iE "service_role|SECRET_KEY|password"` reviewed).
- [ ] RLS test green on the production project; Storage bucket private.
- [ ] `SECRET_KEY` ≥ 32 random bytes; `APP_ENV=production`; `DEMO_ENABLED` false unless intended.
- [ ] Keep-alive and backup workflows ran successfully at least once; a restore drill passed.
- [ ] Privacy policy and terms pages contain text reviewed by someone qualified; consent checkbox live.
- [ ] Vercel plan matches your usage (Hobby is non-commercial).
- [ ] Supabase usage < 70 % of 500 MB DB and 1 GB storage (Settings → Usage); alert plan if exceeded.

### 10.6 Context-reset prompt (use when a Kilo task gets long or confused)
> Read `AGENTS.md` and `docs/kilo/PROGRESS.md`. Summarise what is done and what remains for PHASE N. Do not redo finished items. Continue with the first unticked acceptance item.

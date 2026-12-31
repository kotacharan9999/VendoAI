---
name: DeploymentGuide.md
---
# VendoAI — Deployment Guide (free tier)

The exact, copy-pasteable version (YAML workflow files, launch checklist, restore drill) is `docs/kilo/parts/PART_10_deploy_runbook.md`, built in **Phase 15**. This file is the short overview.

## The four services
1. **Supabase** — database + private file storage. Create the project, use the **Session pooler** connection string (not the direct one — that's IPv6-only on the free plan), a private `vendo-private` bucket. Details: `docs/EnvironmentConfig.md`.
2. **Render** — the FastAPI backend, as a Docker web service on the Free plan, health check `/health`, one uvicorn worker. Sleeps after 15 minutes idle; the frontend shows a "waking up" banner instead of pretending nothing happened (`docs/ErrorHandling.md`).
3. **Vercel** — the Next.js frontend, root directory `apps/web`, one env var (`NEXT_PUBLIC_API_URL`). Hobby plan is non-commercial use only — move to Pro before charging real customers.
4. **GitHub Actions** — two scheduled workflows: `keep-alive` (pings `/health/db` every 10 minutes) and `weekly-backup` (encrypted `pg_dump` to a private artifact). Best-effort scheduling; a workflow with no repo activity for 60 days gets disabled, so keep the repo active.

## Order of operations
Supabase project → fill `.env` → Phase 1 built against it locally → once Phase 15 is reached: push to GitHub (private repo, branch protection on `main` requiring CI) → deploy Render → deploy Vercel → add both GitHub Actions workflows with their secrets → run the launch checklist in `PART_10_deploy_runbook.md` → do one restore drill before calling it live.

## What "done" looks like
A fresh visitor gets the onboarding flow, can register a firm, bill a customer, and see it on the dashboard within seconds — all against the real, deployed services, no demo data anywhere (`AGENTS.md` §3.2).

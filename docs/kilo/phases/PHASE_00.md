> Files to read for this phase: `docs/kilo/parts/PART_02_audit.md`, `docs/SecurityGuidelines.md` §7 (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 0 — Repo hygiene & safety net
**Read:** Part 2. **No functional change.** The app must behave exactly as before.

1. Confirm you are on branch `cleanup` (from `git init` + baseline commit + tag, per START_HERE.md). If not done yet, do it first — do not skip straight to deleting.
2. **Delete** (and add to `.gitignore` where relevant): `.kilo/` (stale duplicate worktree, if present), root `node_modules/`, `apps/web/node_modules/`, `apps/web/.next/`, `.venv/`, all `__pycache__/`, `.pytest_cache/`, `.ruff_cache/`, `vendo_ai.egg-info/`, `apps/web/tsconfig.tsbuildinfo`, `VendoAI.notebook/` (mp4 + notes that contain logins — keep a copy **outside** the repo if you want the video), `phase_summary.txt`, `scratch/`, empty `docker/`, `.nojekyll`, `.vscode/settings.json`, root `index.html` (credentials portal), `apps/web/Dockerfile` (references files that do not exist), root `vercel.json`, root `package-lock.json`, `apps/web/.env.production` (hard-coded API URL).
3. `.gitignore`: add `.kilo/`, `*.mp4`, `*.egg-info/`, `.venv/`, `.next/`, `node_modules/`, `.env*` (keep `!.env.example`).
4. **Single JS project:** remove the root npm-workspaces setup (`packages/*` does not exist). `apps/web` is a standalone project with its own `package.json` + lockfile. Root `package.json` is deleted or reduced to convenience scripts. Update `run_dev.bat` to start API and web without workspaces.
5. `apps/web/vercel.json`: keep only `{"framework":"nextjs"}` — the API URL comes from Vercel env vars, never hard-coded.
6. `apps/api/Dockerfile`: install **runtime** deps only (no `[dev]`), single uvicorn worker, listen on `${PORT:-8000}`, non-root user; add `.dockerignore`.
7. `.env.example`: replace with the variables in Part 3.2 (no real values, no default secrets). Remove Redis from `docker-compose.yml` (keep an optional local Postgres 16 service for tests), from `pyproject.toml`, `config.py`, and CI.
8. CI (`.github/workflows/ci.yml`): temporarily reduce to `ruff check`, `pytest` (pure-logic tests only), web `npm ci && npm run lint && npm run build`. Remove the demo-login integration step and Redis services. Full CI returns in Phase 15.
9. **MANUAL (you):** if you ever push this repo to GitHub, check Settings → Pages is off before making it public (older copies of this project published an `index.html` with demo logins). If `vendo-ai-backend.onrender.com` (from `vercel.json`/`.env.production`) is a real, currently running deployment of yours, treat it as compromised by D1 until you redeploy after Phase 1 — suspend it if you're unsure. If any real key/password was ever committed anywhere, rotate it.
10. **Code-integrity tooling** (`docs/SecurityGuidelines.md` §7): add `.pre-commit-config.yaml` running `gitleaks`, `ruff check --fix`, `ruff format` on the Python side; add `husky` + `lint-staged` to `apps/web` running `eslint --fix`/`prettier --write` on staged files; document `pip install pre-commit && pre-commit install` and `npm run prepare` (husky install) in the README. Add `pip-audit` and `npm audit --audit-level=high` as CI steps (non-blocking for now — Phase 15 makes them blocking once real dependencies stabilise).
11. **MANUAL (you), once on GitHub:** Settings → Branches → protect `main`, require the CI checks to pass before merge (Kilo cannot do this from the editor).

**Acceptance**
- [ ] `git status` clean on branch `cleanup`.
- [ ] No tracked file under `.kilo/`, `.next/`, `node_modules/`, `.venv/`, `__pycache__/`; no `*.mp4`; repo (excluding installs) < 15 MB.
- [ ] `cd apps/web && npm ci && npm run build` passes.
- [ ] `pip install -e .` then `python -c "import apps.api.main"` works.
- [ ] `git grep -n "onrender.com"` finds nothing except docs; no hard-coded API URL in any config.
- [ ] `pre-commit run --all-files` passes; a commit containing a fake API key is rejected by gitleaks (test it, then remove the test commit).
- [ ] `docs/kilo/PROGRESS.md` created with Phase 0 summary and the list of deleted paths.

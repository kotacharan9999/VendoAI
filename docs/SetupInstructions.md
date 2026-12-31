---
name: SetupInstructions.md
---
# VendoAI — Setup Instructions

The full, beginner-friendly, click-by-click guide is `docs/kilo/START_HERE.md` — start there. This file is the short version for anyone who's done this kind of setup before.

## Quick path
1. Install VS Code, Git, Node.js LTS (20/22), Python 3.12.
2. Open the project in VS Code, install the **Kilo Code** extension.
3. `git init && git add -A && git commit -m "baseline as received" && git tag baseline-as-received && git checkout -b cleanup`
4. Paste the **PHASE 0** prompt from `docs/kilo/PASTE_INTO_KILO.md` into Kilo. Then `pip install pre-commit && pre-commit install` and `cd apps/web && npm run prepare`.
5. Create a free Supabase project (`docs/EnvironmentConfig.md` has the exact steps and variable names); fill `.env`. Phase 1 also asks for this interactively if you skip ahead — never paste secret values into the chat.
6. Continue phase by phase through `docs/kilo/phases/PHASE_01.md` … `PHASE_15.md`, one new Kilo task per phase, checking each against its acceptance list before moving on.

## Running it locally, once Phase 1 is done
```
# terminal 1 — API
python -m uvicorn apps.api.main:app --reload --port 8000
# terminal 2 — web
cd apps/web && npm run dev
```
Open http://localhost:3000.

## See also
`docs/DeploymentGuide.md` (putting it online), `docs/EnvironmentConfig.md` (every env var explained), `docs/AgentWorkflow.md` (how to work with Kilo day to day).

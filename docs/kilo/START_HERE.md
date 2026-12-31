# START HERE — VendoAI setup for a complete beginner

You will do everything in **VS Code**. Kilo Code (an AI helper inside VS Code) writes the code; you paste prompts and check the results. Take it one step at a time.

## A. Install these once (skip what you already have)
| Tool | Download | Check in a terminal |
|---|---|---|
| VS Code | code.visualstudio.com | — |
| Git | git-scm.com (choose default options; this also installs **Git Bash**) | `git --version` |
| Node.js **LTS** (v20 or v22) | nodejs.org | `node -v` and `npm -v` |
| Python **3.12** | python.org/downloads (tick "Add python.exe to PATH") | `python --version` |

Python 3.14 may break some packages. If `python --version` shows 3.14, install 3.12 and use it.

## B. Prepare the project folder
1. Unzip your project zip (whatever it's named). Rename the inner folder to **`VendoAI`**.
2. Inside it, find `VendoAI.notebook/vendoai.mp4` (198 MB). **Move that file out** of the project (for example to your Desktop). Keep the small `.txt` files there; Phase 0 removes them.
3. Open VS Code → **File → Open Folder…** → choose `VendoAI`. Click "Yes, I trust the authors".

## C. Open the terminal and set your identity
1. Menu **Terminal → New Terminal**. In the terminal panel click the small **▼ next to +** and choose **Git Bash** (if it is not listed, PowerShell also works for the commands below).
2. Tell git who you are (once; use your own name/e-mail):
```
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

## D. Copy the pack into the project
1. Unzip **`VendoAI_Kilo_Pack.zip`** **into the `VendoAI` folder** (right-click the zip → *Extract All…* → browse to `VendoAI`). If Windows asks about replacing files, choose *Skip/Don't replace*.
2. You should now see in VS Code: `AGENTS.md`, `.gitattributes`, `.kilocodeignore` at the top level; `README.md`, `LICENSE.md`, `CONTRIBUTING.md`, `CHANGELOG.md` (repo root); `docs/` with `PRD.md`, `DesignDoc.md`, `Architecture.md`, `TechStack.md`, `SecurityGuidelines.md`, `AgentWorkflow.md`, `APIReference.md`, `SetupInstructions.md`, `DeploymentGuide.md`, `TestingPlan.md`, `EnvironmentConfig.md`, `OnboardingFlow.md`, `DataModel.md`, `ErrorHandling.md`, `Validator.md`; and `docs/kilo/` containing `START_HERE.md`, `PASTE_INTO_KILO.md`, `PROGRESS.md`, and folders `parts/` and `phases/`. Skim `docs/SecurityGuidelines.md` and `docs/AgentWorkflow.md` once now — you don't need to memorise them, just know they exist. `README.md` at the repo root lists what every doc is for.
3. This project has no git history yet. Create the safety checkpoint:
```
git init
git add -A
git commit -m "baseline as received"
git tag baseline-as-received
git checkout -b cleanup
```

## E. Install and open Kilo Code
1. VS Code left bar → **Extensions** (four squares) → search **Kilo Code** → Install.
2. Click the Kilo icon in the left bar → sign in / choose a model. Use the **best model you can** (phases 2, 3, 6, 7 are the hardest). Free models work for easy phases.
3. In the chat box choose the mode **Orchestrator** (or **Code**).
4. Approvals: leave Kilo's default so it **asks before running commands or deleting files**. Read what it wants to delete in Phase 0.

## F. Phase 0 — clean the project (nothing changes in how the app works)
1. Open `docs/kilo/PASTE_INTO_KILO.md`, copy the **PHASE 0** prompt, paste it into Kilo, press Enter.
2. Approve the steps it proposes. When it says it is finished, check in the terminal:
```
git status
cd apps/web
npm ci
npm run build
cd ../..
```
`npm run build` must end without errors. Phase 0 also sets up code-quality tooling — run once:
```
pip install pre-commit
pre-commit install
cd apps/web && npm run prepare && cd ../..
```
Then:
```
git add -A
git commit -m "phase 0 done"
```
3. If you later push this project to GitHub, disable **Settings → Pages** before making the repo public (an old file published demo logins) and consider keeping it **Private** until Phase 1 is done.

## G. Set up the free database (recommended before Phase 1 — Phase 1 will also ask you for this if you skip ahead)
1. Go to supabase.com → sign up → **New project**. Choose a name, a region near you, and a **database password made only of letters and numbers** (avoids special-character problems). Save the password somewhere safe.
2. Wait until the project is ready. At the top of the project page click **Connect** and choose **Session pooler** (menu names may differ slightly). Copy the connection string; it looks like `postgresql://postgres.<ref>:[YOUR-PASSWORD]@aws-…pooler.supabase.com:5432/postgres`.
3. **Storage** (left menu) → **New bucket** → name `vendo-private` → keep it **private**.
4. **Project Settings → API** → copy the **`service_role`** key (secret!) and the Project URL.
5. Create a secret key: in the terminal run `python -c "import secrets;print(secrets.token_hex(32))"` and copy the output.
6. Open the file **`.env`** in VS Code (project root) and set these lines (replace the `<…>` parts; keep everything else):
```
APP_ENV=development
SECRET_KEY=<the long text from step 5>
DATABASE_URL=postgresql+asyncpg://postgres.<ref>:<PASSWORD>@aws-…pooler.supabase.com:5432/postgres?ssl=require
DATABASE_URL_SYNC=postgresql://postgres.<ref>:<PASSWORD>@aws-…pooler.supabase.com:5432/postgres?sslmode=require
SUPABASE_URL=https://<ref>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<service_role key>
STORAGE_BUCKET_PRIVATE=vendo-private
JOBS_TOKEN=<any other long random text>
```
`.env` is never committed and `.kilocodeignore` hides it from the AI. **Never paste these values into a chat or a GitHub page.**

## H. Every next phase (1 to 15) — the loop
1. Start a **new Kilo task** (new chat).
2. Copy that phase's prompt from `PASTE_INTO_KILO.md` and paste it.
3. Kilo works, runs tests, ticks `docs/kilo/PROGRESS.md`, commits, and stops. If it asks for something only you can do (account, key), do it and answer.
4. You check: run the app and click around:
   - Terminal 1 (API): `python -m uvicorn apps.api.main:app --reload --port 8000`
   - Terminal 2 (web): `cd apps/web` then `npm run dev` → open http://localhost:3000
5. If it works: `git add -A` and `git commit -m "phase N done"`. Then go to the next phase.
6. If a phase fails or Kilo loops: start a new task and paste the **Context reset** prompt from `PASTE_INTO_KILO.md`. Still stuck? Copy the exact error text (no secrets) and ask me.
7. Before you commit, glance at the diff — `docs/AgentWorkflow.md` has a short checklist of what to look for and the red flags that mean "stop and ask Kilo to redo it."

## I. Common problems
- **`npm ci` fails:** delete `apps/web/node_modules`, run again; check `node -v` is 20 or 22.
- **`python` not found:** try `py` instead, or reinstall Python 3.12 with "Add to PATH".
- **Port already in use:** close old terminals or change the port.
- **Kilo edits things outside the phase:** say "Undo changes outside PHASE N and stick to its task list."
- **Never** run two phases in one task, and never skip Phase 1 (it removes the fake login and fake data).

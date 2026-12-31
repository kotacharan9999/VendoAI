## PART 2 — What is in the zip today (audit)

### 2.1 Facts
- Monorepo: `apps/web` (Next.js 14.2.35, React 18, Tailwind 3, lucide-react, recharts, framer-motion), `apps/api` (FastAPI, SQLAlchemy 2 async, LangGraph agents, Alembic in `database/migrations`).
- Product today: **autonomous procurement** for retail/agro (inventory risk, suppliers, quotes, negotiations, purchase orders, approvals, forecasts, analytics, agent runs). Pages: dashboard, approvals, opportunities, negotiations, purchase-orders, inventory, products, suppliers, analytics, agents, activity, notifications, data-health, settings, login.
- Backend tables (23): organizations, users, products, product_images, inventory, inventory_movements, suppliers, supplier_products, supplier_quotes, negotiations, negotiation_messages, procurement_opportunities, purchase_orders, purchase_order_items, approvals, payments, sales_history, forecasts, agent_runs, agent_events, audit_logs, notifications, business_rules.
- Multi-tenancy by `organization_id` already exists (keep it).
- **Canonical source tree = the root folder.** `.kilo/worktrees/stripe-plum/` is a stale duplicate (same files, CRLF line endings). `apps/web/src/components/ui`, `components/negotiation`, `src/types` are empty folders — good places for the new shared code.
- The zip has no `.git` folder (no history yet) — Phase 0 starts one. `apps/web/vercel.json` and `.env.production` point at a live-looking deploy (`vendo-ai-backend.onrender.com`); treat that as a possible existing deployment carrying the demo logins in D1 — check it before/while working through Phase 1.
- The zip is ~1.1 GB only because it contains `node_modules` (×2), `.venv`, `.next`, a 198 MB `vendoai.mp4`, and caches. Real source is a few MB.

### 2.2 Keep / Extend / Replace / Delete

| Area | Decision | Detail |
|---|---|---|
| Design system (Tailwind vars, sidebar 64 wide, header 16 high, card/modal/table/badge styles) | **KEEP, lock** | Part 8 lists exact classes |
| Procurement AI: agents, negotiations, opportunities, approvals, forecasts, policy engine, PO pages | **KEEP, re-point to real data** | Phase 14 |
| `products` + `inventory` + `inventory_movements` | **EXTEND** | Decimal qty, GST fields, godown/batch (Phase 2) |
| `suppliers` (+ quotes, negotiations) | **EXTEND** | Become an extension of a new `parties` table, same UUIDs (Phase 2) |
| `purchase_orders` (+ items) | **EXTEND** | One PO table for AI and manual POs; add tax fields; PO → bill conversion |
| `settings` page (tabs REGIONAL / FINANCIAL / AGENTS / SECURITY / DISPATCH) | **EXTEND** | Add tabs; remove hard-coded Andhra Pradesh defaults |
| `apps/api/services/demo_data.py` (1,348 lines), `apps/web/src/lib/fallbackData.ts` (556 lines) | **DELETE** | Fake data layer |
| `database.get_db` yielding `None` + every `if db is None:` branch | **DELETE** | Fail loudly instead |
| `api.ts` fake "Saved locally" success on write failure | **DELETE** | Honest errors |
| Demo login bypasses (see D1) | **DELETE** | Security |
| `scripts/seed_rayalaseema_ap.py`, `database/seeds/seed_data.py`, `scripts/generate_business_data.py` | **REPLACE** | New `scripts/seed_dev.py` (real DB, dev only) |
| `MandiTicker`, `MarketShockSimulator`, `RegionalLogisticsMap` (dashboard widgets with invented data) | **REMOVE from dashboard** | Move files to `components/_archive/` until Phase 14 decides |
| `MockPaymentProvider` / simulated escrow `payments` rows | **REPLACE** | Real payment-out vouchers (Phase 7) |
| `services/storage.py` LocalStorageProvider | **REPLACE** | Supabase Storage (Render disk is ephemeral) |
| Redis (config, compose, CI, pyproject) | **DELETE** | Never used |
| Root `index.html` credentials portal, `.nojekyll`, `VendoAI.notebook/` (mp4 + notes), `phase_summary.txt`, `scratch/`, empty `docker/`, `.vscode/settings.json` (IIS), `apps/web/Dockerfile` (broken), duplicate `vercel.json` files | **DELETE** | Phase 0 |

### 2.3 Defects found (Kilo must fix; each is referenced by phase)

| ID | Defect | Where | Fix in |
|---|---|---|---|
| D1 | **Authentication bypasses.** No token → `get_current_user` returns an ADMIN. `demo@/admin@/manager@/buyer@vendo.ai` log in with `password123`, `admin123`, `admin`, `password` even when the DB is fine. Login page also logs in **client-side** with an empty token. "Copy password123" helper shown in UI. A public GitHub Pages portal and `VendoAI.notebook/VendoAI.txt` publish these logins. | `apps/api/services/auth.py`, `apps/api/routers/auth.py`, `apps/web/src/app/login/page.tsx`, `index.html` | 0, 1 |
| D2 | Default `SECRET_KEY` is in source → anyone can forge JWTs | `apps/api/config.py`, `.env.example` | 1 |
| D3 | DB errors are swallowed; empty real DB shows demo data (`return response if response else get_demo_…`) | all routers | 1 |
| D4 | Web client fakes success on failed writes and serves fallback data on failed reads | `apps/web/src/lib/api.ts` | 1 |
| D5 | Files saved to local disk (lost on every Render restart) | `services/storage.py`, `main.py` static mount | 1 |
| D6 | CORS regex allows every `*.vercel.app`, `*.github.io`, `*.onrender.com` | `main.py` | 1 |
| D7 | Stock is `Integer`; no decimal quantities | `models/inventory.py` | 2 |
| D8 | No customers, sales invoices, GST fields, ledger, real payments, banks, expenses | — | 2–8 |
| D9 | Hard-coded names: "Acme Retail" (Header, PO print modal), "Aarav Sharma"/"Rohan Verma"/"Priya Patel", Andhra Pradesh hubs/GST code in settings + bot | `Header.tsx`, `PrintablePoModal.tsx`, `AiProcurementBot.tsx`, `Sidebar.tsx`, `routers/settings.py` | 1, 4 |
| D10 | Every page wraps itself in `<AppShell>`; no auth guard | all `app/*/page.tsx` | 4 |
| D11 | Procurement agent writes `INBOUND_COMMITTED` rows into `inventory_movements` at PO creation → pollutes the stock ledger | `agents/procurement_agent.py` | 2, 14 |
| D12 | Login "verification question" (manager threshold / buyer zone) is cosmetic security | `login/page.tsx` | 1 |
| D13 | JWT lives 7 days; no refresh, no revocation | `services/auth.py` | 1 |
| D14 | Deployment files inconsistent: 2 `vercel.json`, root workspaces list missing `packages/*`, API Dockerfile installs dev extras and runs 2 workers on a 512 MB free instance, CI tests demo login and Redis | root + `apps/*` | 0, 15 |
| D15 | Dashboard KPIs, inventory value, margins come from demo data | `routers/dashboard.py` | 10 |

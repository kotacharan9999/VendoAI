---
name: PRD.md
---
# VendoAI — Product Requirements Document

## 1. Problem & vision
Indian small/medium businesses need one app to bill customers with GST, track stock, manage parties and cash/bank, and file GST reports — today they use Vyapar/Tally for that and separately try AI tools for procurement. VendoAI is both in one app: **Vyapar-class billing/inventory/accounting** plus an **AI procurement copilot** that watches stock and negotiates/creates purchase orders. Free-tier infrastructure keeps it cheap to run while the business is small (see `docs/TechStack.md`).

## 2. Users
- **Owner/Admin** — one-person or small shop; does everything; cares most about "did I get paid" and "what do I owe".
- **Biller/Cashier** — creates sales, takes payments; no access to reports or settings.
- **Accountant** — reconciles, reports, GST filing; usually not billing.
- **Stock keeper** — inventory, transfers, adjustments.
- (Later) their customers, via the public online store.

## 3. Goals (MVP = phases 0–12 of the build plan)
1. Replace pen-and-paper or WhatsApp billing with proper GST invoices in under 30 seconds per bill.
2. Give an accurate, real-time picture of stock, cash/bank and who-owes-whom.
3. Produce GSTR-1/3B-ready data without a separate accountant tool.
4. Keep the existing AI procurement copilot working on real data instead of demo data.
5. Run entirely on free infrastructure for a single-firm user (see limits in `docs/TechStack.md`).

## 4. Non-goals (explicitly out of scope until stated otherwise)
- Native Android/iOS apps (responsive web + PWA only).
- Direct government e-invoice/e-way API filing (JSON export for manual upload only — needs a paid GSP).
- Payment-gateway-backed subscriptions for VendoAI itself.
- Multi-country tax rules (India/GST only).
- Full offline-first sync (a draft queue only; the server is always authoritative).

## 5. Scope by priority
Full 130-feature breakdown with priority (P0 core / P1 important / P2 optional / X not built) and the reasons for each is `docs/kilo/parts/PART_04_features_and_gaps.md`. Summary: **35 P0, 55 P1, 37 P2, 3 explicitly dropped** (field-sales GPS, in-app updater, remote-access code generator).

## 6. Key user flows (detail in `docs/DesignDoc.md` §4)
1. **First run:** splash → onboarding carousel → register firm → onboarding wizard (GSTIN, state, FY) → dashboard.
2. **Make a sale:** pick/add customer → add items (scan or search) → tax auto-calculates → collect payment → print/share.
3. **Record a purchase:** enter or scan a supplier bill → stock and payables update.
4. **Month-end:** open GSTR-1/3B, review, export, file manually on the GST portal.
5. **AI procurement:** agent notices low stock → gets supplier quotes → negotiates (simulated) → creates a draft PO → owner approves → becomes a real purchase bill on receipt.
6. **Ask the assistant:** "What do I owe Sharma Traders?" — answered from real data, not guessed.

## 7. Success metrics (informal, no analytics infra planned yet)
- A new user can create their firm and their first invoice in under 5 minutes without help.
- Every posted document is correct to the paisa against the golden test vectors (`PART_06_business_rules.md` §6.8) — this is a hard requirement, not a metric to trend.
- Zero fake/demo data ever shown against a real, connected database (`AGENTS.md` §3.2).
- App usable end-to-end within Supabase/Render/Vercel free-tier limits for a single small firm.

## 8. Risks
- Free-tier limits (DB size, cold starts) bite as data grows — mitigations in `docs/TechStack.md` §5 and `PART_10_deploy_runbook.md`.
- GST rules and JSON schemas change; rates are data, not code, and schema files are versioned (`PART_11...`/Phase 11) — still needs a CA's review before real filing.
- "Vibe-coded" security gaps (weak auth, exposed secrets, no rate limits, cross-tenant leaks) — countered directly by `docs/SecurityGuidelines.md`, which is mandatory reading for every phase.

## 9. Open decisions (owner to confirm — see `PART_11_decisions.md`)
Keep the AI procurement modules? Which mobile bottom-nav style? Any i18n before Phase 13? Razorpay for VendoAI's own billing later?

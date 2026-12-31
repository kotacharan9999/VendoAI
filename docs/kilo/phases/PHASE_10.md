> Files to read for this phase: `docs/kilo/parts/PART_04_features_and_gaps.md`, `docs/kilo/parts/PART_06_business_rules.md`, `docs/kilo/parts/PART_07_api.md`, `docs/kilo/parts/PART_08_ui_lock.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 10 — Reports & Dashboard
**Read:** Part 6.10, Part 8.5, Part 7 (REPORTS, DASHBOARD).

Tasks: every report slug in Part 8.5 with filters, totals, CSV/XLSX export, print; dashboard tiles (Sales, Purchases, Expenses, Cash & Bank, To Collect, To Pay, Stock value, Low-stock count, Net profit) + sales trend, top items/customers, dues in next 7 days, expiring stock, and the existing AI cards (Opportunities, Agent Activity) fed by real data; **live updates without a manual refresh** (`PART_04...` G24, `PART_03` §3.5): add `GET /api/events` (authenticated streaming response, in-process event bus, org-scoped, invalidate-signals only, ~20 s heartbeat) that `posting_service`, the notification service and the job endpoints publish to; the web client (`lib/live.ts`, fetch-based stream so the Bearer header can be sent — `EventSource` cannot) invalidates and refetches the dashboard, notification bell and open lists on each signal, reconnects with backoff, and falls back to a 45 s poll — never require a manual refresh to see another device's sale or a new low-stock alert; notification service for low stock / overdue / cheque maturity / expiry / failed backup; **real** data-health checks (unbalanced vouchers, party balance drift, stock drift, negative stock, orphan allocations, duplicate numbers); dev-only `seed_perf.py` (10k vouchers).

**Acceptance**
- [ ] Trial balance balances; **balance sheet balances** (invariant 9 via hypothesis on generated books).
- [ ] Sale summary = Σ invoices; tax summary = ledger output tax; P&L matches formula 6.10 on the fixed FIFO fixture.
- [ ] With 10k vouchers, dashboard and each report respond in < 2 s on your machine (attach `EXPLAIN` notes for any slow query; add indexes).
- [ ] Data-health flags a deliberately corrupted row and is clean otherwise.
- [ ] Posting an invoice in one browser tab updates the dashboard/notification bell in a second logged-in tab within a few seconds, with no manual refresh; killing the stream falls back to polling instead of going stale forever; the stream never carries business data (inspect the payloads) and a user of firm B never receives firm A's signals (test).

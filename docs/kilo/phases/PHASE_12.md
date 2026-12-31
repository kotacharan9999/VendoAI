> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_07_api.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 12 — Admin & security
**Read:** Part 5.1, Part 7 (USERS, FIRM, BACKUP), `AGENTS.md` §3.5–3.6.

Tasks: Users & Roles UI; **permission matrix** and enforcement — every route must declare `require_permission(module, action)` (a test enumerates all routes and fails on any without one); sessions UI; PIN lock (idle lock screen + `POST /auth/pin/verify`); audit viewer with filters and JSON diff; version-history view on vouchers; books-lock setting; firm switcher backend + "Add firm"; **backup export** (ZIP of per-table JSON/CSV for the firm; optional AES-GCM encryption using a user passphrase — add `cryptography`), **restore** (dry-run, into an empty firm, UUID remap); **delete-firm** flow (ADMIN, fresh export first, typed confirmation); DPDP hooks (consent checkbox at register, data export, privacy/terms placeholder pages); password reset e-mail via SMTP if configured; GitHub Actions weekly `pg_dump` workflow (Part 10); feedback endpoint.

**Acceptance**
- [ ] BILLER cannot delete/cancel or open Users; VIEWER cannot write; ACCOUNTANT can post journals but not manage users.
- [ ] Export → restore into a new firm → trial balance, stock summary and party balances are identical (hash compared in a test).
- [ ] Revoking a session invalidates that device's next request within 30 min and its refresh immediately.
- [ ] Route-permission test passes; audit rows cannot be updated or deleted (trigger test).

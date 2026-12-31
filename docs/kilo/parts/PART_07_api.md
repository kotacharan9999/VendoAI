## PART 7 — API contract

**Conventions.** Base `/api`. `Authorization: Bearer <access>`. Lists: `?limit=50&offset=0&q=&from=&to=&sort=` → `{items:[…], total:n}`. Money as strings. Errors: `{detail:"human text", code:"MACHINE_CODE", fields:{name:"msg"}}`. Codes used: `UNAUTHENTICATED, FORBIDDEN, NOT_FOUND, VALIDATION, CONFLICT, PERIOD_LOCKED, INSUFFICIENT_STOCK, CREDIT_LIMIT_EXCEEDED, EXPIRED_BATCH, DUPLICATE_NUMBER, RATE_LIMITED, SERVER_WAKING`. Every write requires a permission check (`require_permission(module, action)`), writes an `audit_logs` row, and (for vouchers) accepts `Idempotency-Key`.

```
SYSTEM     GET /health · GET /health/db (SELECT 1; used by keep-alive) · GET /api/version
AUTH       POST /auth/register {firm, user}            → creates org, ADMIN membership, seeds defaults (accounts, units, tax rates, godown, series, permissions)
           POST /auth/login · /auth/refresh · /auth/logout · /auth/forgot-password · /auth/reset-password
           GET  /auth/me · POST /auth/switch-firm {organization_id}
           POST /auth/pin/set · /auth/pin/verify · GET /auth/sessions · DELETE /auth/sessions/{id}
FIRM       GET/PUT /firm · POST /firm/logo · POST /firm/signature (multipart, ≤2 MB) · GET/PUT /firm/settings
           GET/POST /firms (my firms / create another) · GET/PUT /firm/series · GET/PUT /firm/lock {books_locked_until}
USERS      GET/POST /users · PUT/DELETE /users/{id} · GET/PUT /permissions?role=
MASTERS    /units · /tax-rates · /hsn (search + import) · /states · /godowns · /price-lists(+items) · /item-categories · /party-groups · /custom-fields
PARTIES    GET/POST /parties · GET/PUT/DELETE /parties/{id} · GET /parties/{id}/ledger?from&to · GET /parties/{id}/statement
           POST /parties/import (dry_run=true|false) · GET /parties/export · GET /gstin/validate?gstin=
ITEMS      existing /products extended (+ /products/{id}/stock, /products/{id}/ledger) · POST /products/import · GET /products/export
           GET /products/barcode/{code} (POS lookup) · /batches · /serials
STOCK      GET /inventory (existing) · GET /inventory/levels?godown_id · POST /inventory/adjustments · POST /inventory/transfers
           GET /inventory/movements · GET /inventory/valuation?as_of= · GET /inventory/low-stock · GET /inventory/expiring?days=
           /boms · /production-runs
VOUCHERS   GET /vouchers?type=&status=&party_id=&from=&to=&q=          (one endpoint family for all document types)
           POST /vouchers/preview        {type, party_id, lines, …} → server-calculated totals, no save
           POST /vouchers                {type, …, post:true|false}     → DRAFT or OPEN (number assigned)
           GET/PUT /vouchers/{id} · POST /vouchers/{id}/post · /cancel · /convert {target_type, lines?}
           POST /vouchers/{id}/payments {amount, mode, bank_account_id?, cheque?, allocations?}   (creates PAYMENT_IN/OUT and allocates)
           GET  /vouchers/{id}/revisions · GET /vouchers/{id}/pdf-data (everything a print template needs incl. UPI string, amount in words)
           POST /vouchers/{id}/eway-json · /einvoice-json
PAYMENTS   GET /payments?direction=in|out · POST /payments (standalone, with allocations or auto) · POST /payments/{id}/cancel
BANKING    /bank-accounts · POST /banking/transfer · /cheques (+ POST /cheques/{id}/clear|bounce) · POST /banking/statement/import · GET /banking/reconcile · /loans
ACCOUNTING /accounts (tree) · POST /journal · GET /ledger/{account_id}?from&to · GET /day-book
REPORTS    GET /reports/{slug}?from&to&…&format=json|csv|xlsx      slugs in Part 8.5
DASHBOARD  GET /dashboard/summary?from&to  (replaces old /dashboard)   ·  GET /dashboard/charts
COMPLIANCE GET /gst/gstr1?period=MMYYYY&format=json|xlsx · /gst/gstr3b · POST /gst/gstr2b/import · GET /gst/gstr2b/reconcile · GET /gst/hsn-summary · GET /gst/tally-xml
LIVE       GET /events  (authenticated streaming response; invalidate-only signals; heartbeat ~20 s)
ATTACH     POST /attachments (multipart → Storage + row) · GET /attachments/{id}/url (signed) · DELETE /attachments/{id}
SHARE      POST /vouchers/{id}/share-link · DELETE /vouchers/{id}/share-link · public GET /public/invoices/{token}  (strict rate limit)
KHATA      POST /parties/{id}/quick-entry {direction: GAVE|GOT, amount, note?, attachment_id?} · POST /vouchers/{id}/convert-to-invoice (for QUICK_ENTRY)
LOYALTY / MARKETING / STORE  /loyalty/settings · /campaigns · /store/settings · public GET /public/store/{slug} · POST /public/store/{slug}/orders
BACKUP     POST /backup/export {passphrase?} → job → signed URL · POST /backup/restore (dry_run) · DELETE /firm (typed confirmation + fresh backup token)
AI         existing /agents, /workflow, /forecasts, /opportunities, /negotiations, /approvals, /analytics (re-pointed in Phase 14) · POST /assistant/ask
           (/assistant/ask calls into the same routers/services as everything above — it is not a separate narrow tool whitelist; see `docs/DesignDoc.md` §6 and Phase 14 for the permission and confirmation rules)
INTERNAL   POST /internal/jobs/{keepalive|recurring|reminders|purge-idempotency|integrity-check}   header X-Jobs-Token (JOBS_TOKEN); 404 if token wrong
```
Existing endpoints keep their paths and response shapes so the existing UI keeps working; additions are backward compatible.

---
name: APIReference.md
---
# VendoAI — API Reference (human-readable)

The exact, build-authoritative endpoint list, conventions and error codes are `docs/kilo/parts/PART_07_api.md` — this file is the readable front door to it; if the two ever disagree, `PART_07_api.md` wins (it's what Kilo builds against).

## Conventions
- Base path `/api`. Every request except `/health*` and `/auth/login|register|refresh|forgot|reset` needs `Authorization: Bearer <access token>`.
- Lists are paginated: `?limit=&offset=&q=&from=&to=&sort=` → `{items: [...], total: n}`.
- Money fields are **strings** ("1062.00"), never JSON floats — parse them as decimals in your client, don't `parseFloat`.
- Errors: `{detail: "human text", code: "MACHINE_CODE", fields?: {...}}`. Common codes: `UNAUTHENTICATED, FORBIDDEN, NOT_FOUND, VALIDATION, CONFLICT, PERIOD_LOCKED, INSUFFICIENT_STOCK, CREDIT_LIMIT_EXCEEDED, EXPIRED_BATCH, DUPLICATE_NUMBER, RATE_LIMITED, SERVER_WAKING`.
- Voucher-creating endpoints accept an `Idempotency-Key` header — always send one from a retrying client (`docs/ErrorHandling.md`).

## Endpoint groups (see `PART_07_api.md` for the full path list)
`SYSTEM` (health/version) · `AUTH` (register, login, refresh, sessions, PIN) · `FIRM` (profile, settings, logo, series) · `USERS` · `MASTERS` (units, tax rates, HSN, states, godowns, price lists, categories, custom fields) · `PARTIES` (incl. ledger, statement, import/export, GSTIN validate, quick-khata entry) · `ITEMS` (products, batches, serials, barcode lookup) · `STOCK` (levels, adjustments, transfers, valuation, BOM/production) · `VOUCHERS` (the one family behind every sale/purchase/payment/journal document — create/preview/post/edit/cancel/convert/revisions) · `PAYMENTS` · `BANKING` · `ACCOUNTING` · `REPORTS` · `DASHBOARD`, `LIVE` (event stream), `ATTACH`, `SHARE`, `KHATA` · `COMPLIANCE` (GST) · `LOYALTY/MARKETING/STORE` · `BACKUP` · `AI` (`/agents`, `/assistant/ask`, etc. — see `docs/DesignDoc.md` §6 for the assistant's access model) · `INTERNAL` (`/internal/jobs/*`, cron-only, `X-Jobs-Token`).

## Where to look next
- Building/calling a new endpoint → `PART_07_api.md` for the exact path and shape, `PART_06_business_rules.md` for what it must calculate.
- Field-level validation rules for request bodies → `docs/Validator.md`.
- What an error means and how the client should react to it → `docs/ErrorHandling.md`.

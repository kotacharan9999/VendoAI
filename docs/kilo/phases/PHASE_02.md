> Files to read for this phase: `docs/kilo/parts/PART_05_data_model.md`, `docs/kilo/parts/PART_06_business_rules.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 2 — Schema & data migration
**Read:** Part 5, Part 6.3–6.4, 5.8.

Tasks
1. Alembic revisions, each self-contained, each calling `enable_rls`: `tenancy_security`, `masters`, `parties_suppliers`, `items_inventory`, `accounting_core`, `purchase_orders_ext`, `extras`, `seed_reference` (global `states`). SQLAlchemy models under `apps/api/models/` mirror them exactly (`alembic revision --autogenerate` must then be empty).
2. **Data-preserving steps** (write them as explicit `op.execute` / Python data migrations, tested): suppliers → parties with the **same UUID** and joined-table inheritance so existing `Supplier` code works; products back-filled (`unit` = PCS, `gst_rate` 0, `category_id` from distinct `category`); `inventory` and `inventory_movements` int → `numeric(14,3)`; old movement types mapped (`INBOUND/OUTBOUND/ADJUSTMENT/INBOUND_COMMITTED` → new set; `INBOUND_COMMITTED` rows are deleted after copying their qty into `inventory.expected_inbound` — fixes D11); every `users` row gets a `memberships` row; timestamps → `timestamptz`; SKU duplicates de-duplicated (`-2`, `-3`) before the unique index.
3. `services/firm_defaults.py::seed_firm_defaults(session, org_id)` creating: system + default expense accounts, units, tax rates (Part 5.2), default godown, `document_series` for the current FY for every voucher type, `role_permissions` defaults, item categories. Call it from `register` and from a one-off backfill for existing organizations.
4. Update `procurement_agent` so PO creation only changes `inventory.expected_inbound` (D11).
5. Update `data-health` router to the new schema (it will gain real checks in Phase 10).

**Acceptance**
- [ ] `alembic upgrade head` on an empty DB and on a DB created from the **legacy** revision `d7da74ef3940` + the old seed (test `tests/migrations/test_upgrade_from_legacy.py`); all old rows survive; supplier UUIDs unchanged; row counts asserted.
- [ ] `alembic downgrade -1` works for each new revision that is not a data-copy step (document the ones that are not reversible).
- [ ] `alembic check` shows no drift; RLS test green for every new table.
- [ ] Constraint tests: `ledger_entries` CHECK, unique voucher number per (org, type, FY), unique barcode per org.
- [ ] Existing AI procurement pages still load with real (possibly empty) data.

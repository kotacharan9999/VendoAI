> Files to read for this phase: `docs/kilo/parts/PART_06_business_rules.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 3 — Engines (pure logic, heavily tested)
**Read:** Part 6 (all), `AGENTS.md` §3.3 and §3.5.

Tasks
1. `apps/api/engine/`: `money.py`, `gst.py` (state table helpers, GSTIN validation, supply-type), `tax.py` (`calculate_document(...)`), `numbering.py` (format + ≤16-char validation), `posting.py` (voucher → ledger lines per Part 6.3; pure), `stock.py` (WAVG/FIFO replay, FEFO allocation), `allocation.py` (oldest-first auto-allocation), `words.py` (Indian amount in words). **No DB imports, no floats.**
2. `apps/api/services/`: `posting_service.py` (`post`, `edit`, `cancel` — one transaction, per Part 6.7: idempotency, period lock, numbering lock, stock locks, credit-limit and negative-stock policy, ledger, allocations, revisions, audit), `numbering_service.py`, `stock_service.py`, `party_balance.py`. Router-independent; called by Phases 5–9.
3. TypeScript mirror: `apps/web/src/lib/tax-engine.ts`, `words.ts`, `gstin.ts`. Add **Vitest** (devDependency) and shared vectors in `tests/golden/*.json` (tax G1–G9, GSTIN vectors, amount-in-words, allocation cases). Both suites read the same JSON.
4. Property tests with `hypothesis` for invariants 1–8 and 10 of Part 6.11 (9 needs reports, Phase 10).

**Acceptance**
- [ ] G1–G12 pass in Python and TypeScript from the same JSON files.
- [ ] `git grep -n "float(" apps/api/engine apps/api/services` → nothing.
- [ ] Coverage of `apps/api/engine` ≥ 95 %.
- [ ] Concurrency test: 20 simultaneous `post()` calls on one series → numbers 1..20, no gaps/duplicates.
- [ ] `cancel(post(v))` restores ledger, stock and balances exactly (property test).
- [ ] FIFO vs WAVG fixture: buy 10 @ 100, buy 10 @ 120, sell 15 → WAVG cost of sale 1650.00 / remaining value 550.00; FIFO cost of sale 1600.00 / remaining value 600.00.

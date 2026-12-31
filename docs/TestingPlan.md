---
name: TestingPlan.md
---
# VendoAI — Testing Plan

## Layers
| Layer | Tool | What it covers |
|---|---|---|
| Engine (pure functions) | pytest, ≥ 95% coverage required | tax/GST math, posting matrix, stock valuation, numbering, amount-in-words — `docs/kilo/parts/PART_06_business_rules.md` §6.8's 12 golden vectors, shared with the TypeScript side |
| Web pure functions | Vitest | `lib/tax-engine.ts`, `lib/qr.ts`, `lib/fy.ts` — same golden vectors as the Python engine, so the two never drift |
| Services/routers | pytest + a real test Postgres | permission checks, tenant isolation (cross-tenant → 404), rate limits, RLS |
| Property-based | hypothesis | the invariants in `PART_06_business_rules.md` §6.11 (debits=credits, stock reconciles, cancel reverses exactly, balance sheet balances, …) |
| End-to-end smoke | Playwright | register → onboarding → invoice → payment → report, on both a phone-width and a desktop-width viewport |
| Security | gitleaks, bandit, pip-audit, npm audit — all in CI | `docs/SecurityGuidelines.md` §7 |

## Running tests locally
```
ruff check && pytest                 # backend
cd apps/web && npm run lint && npm run build && npx vitest run
pre-commit run --all-files           # secrets + formatting
```

## What must be tested before a phase is considered done
Every phase file in `docs/kilo/phases/` ends with an **Acceptance** checklist — those are the tests for that phase, not a suggestion. `AGENTS.md` §7 forbids weakening or deleting a failing test to make it pass; a bug fix always adds a regression test.

## CI gates (Phase 15 makes these blocking)
A PR cannot merge if: any test fails, coverage drops below the engine threshold, gitleaks finds a secret, or pip-audit/npm audit finds a new high/critical vulnerability. Branch protection on `main` is a manual GitHub setting — `docs/SecurityGuidelines.md` §7.

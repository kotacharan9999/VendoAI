# Contributing to VendoAI

Most changes to this codebase happen through the Kilo Code agent, phase by phase — see `docs/AgentWorkflow.md` for how that day-to-day loop works and what to check before committing.

## If a human is writing code directly
- Follow the conventions in `docs/TechStack.md` §3 (naming, file layout) — they're not optional style preferences, several are load-bearing for how the agent finds files across phases.
- Business-rule and money-handling changes must match `docs/kilo/parts/PART_06_business_rules.md` exactly, including the golden test vectors in §6.8 — don't hand-tune a tax calculation without updating (and re-passing) those vectors in both the Python and TypeScript engines.
- Read `docs/SecurityGuidelines.md` before touching auth, uploads, or anything that takes user input.
- Install the local tooling once: `pip install pre-commit && pre-commit install`, and in `apps/web`: `npm run prepare` (husky). These block obviously-broken or secret-leaking commits before they happen (`docs/SecurityGuidelines.md` §7).

## Before opening a PR
- `ruff check && pytest` (backend), `npm run lint && npm run build && npx vitest run` (web) all pass.
- No new `TODO` without a matching line in `docs/kilo/PROGRESS.md`.
- If you touched a phase's scope, tick its acceptance checklist in `docs/kilo/PROGRESS.md`.

## Branch/commit convention
`phase-N-short-name` branches, `phase N: <what>` commit messages, matching the build plan even for post-launch work (pick the closest phase number or add a new one after 15).

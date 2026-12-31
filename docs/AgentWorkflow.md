---
name: AgentWorkflow.md
---
# Working with Kilo Code (the coding agent) — practical guide

## Before each phase
- Start a **new task/chat** per phase — don't reuse one long thread. Paste only that phase's prompt from `PASTE_INTO_KILO.md`.
- If a phase has a **MANUAL** step (an account to create, a value only you know), do that first — Kilo will stop and ask if you skip it, but doing it up front is faster.

## While it works
- Approve tool calls one at a time at first (default setting). Once you trust the pattern for routine edits, you can widen auto-approval — but keep **file deletes and anything touching `.env`, migrations, or auth** on manual approval always.
- **Never paste a real secret (API key, password, connection string) into the chat**, even if Kilo asks for one. Secrets go directly into `.env` in the editor. If Kilo asks you to "paste your Supabase key here," instead tell it "I've put it in `.env`" and let it check the file exists / has the right keys — it should never need to see the value.
- If Kilo starts editing files outside the current phase's task list, stop it and say: *"Undo changes outside PHASE N and stick to its task list."* (This exact line is also in `PASTE_INTO_KILO.md`.)
- If a task runs long, stalls, or seems to have lost the thread, don't keep pushing — start a **new task** and paste the "Context reset" prompt from `PASTE_INTO_KILO.md`. It re-reads `PROGRESS.md` and continues from the first unticked item.

## Reviewing what it did (don't skip this)
- Read the diff, at least skimming it — you don't need to understand every line of Python/TypeScript, but check: does the file list match what the phase said it would touch? Are there any `console.log`, `TODO`, or commented-out security checks left in?
- Run the phase's acceptance checks yourself where you can (open the app, click through). Don't just trust "all checks passed" in the chat — actually look.
- `git diff --stat` before committing shows you the shape of the change (which files, how big) even if you don't read every line.
- If something looks wrong, ask Kilo to explain the specific lines before you accept them — a coding agent that can't explain its own change is a red flag.

## Red flags — stop and ask Kilo to redo it
- A new hard-coded password, token, or "test" credential anywhere.
- A test deleted or weakened instead of a bug fixed (`AGENTS.md` §7).
- A security check "temporarily" disabled, commented out, or replaced with `# TODO: fix later`.
- A change to `docs/SecurityGuidelines.md`, `AGENTS.md`, or a `PART_*`/`PHASE_*` file itself (these are your rules for Kilo, not files it should rewrite to make a task easier).
- Anything that silently swallows an error instead of surfacing it (`AGENTS.md` §3.2 — no fake success).

## Committing
- One commit per phase (or a few small ones if the phase is large) with the message format `phase N: <short summary>` — Kilo is told to do this automatically; check it did.
- Keep `docs/kilo/PROGRESS.md` as the source of truth for "what's actually done" — read it before starting the next phase, especially if you're picking this up on a different day.

## If you want to change the plan
The prompt is a plan, not a contract — if you want to drop a feature, change a design choice (`PART_11_decisions.md` lists the ones already made), or reorder phases, just tell Kilo directly in the phase prompt ("skip loyalty points for now") and it should adapt. For a bigger change, edit the relevant `PART_*` or `PHASE_*` file yourself before pasting the prompt, so the change is written down once rather than repeated in every future chat.

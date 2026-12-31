---
name: OnboardingFlow.md
---
# VendoAI — Onboarding Flow (replaces the old login page)

The build spec Kilo follows exactly (routing, redirect logic, exact styling) is `docs/kilo/parts/PART_08_ui_lock.md` §8.0, built in Phase 1 Task E. This file adds the product/content reasoning and screen-by-screen copy suggestions.

## Why this exists
The old login page had a role picker, a fake "verification question", and a client-side bypass with visible demo credentials — a real security problem (`PART_02_audit.md` D1, D12). Rather than patch it, the first-run experience is rebuilt the way real consumer apps (and Vyapar/OkCredit themselves) do it: a splash, a short "what is this" carousel, then account creation — **not** a bare form as the very first screen a stranger sees.

## Screen by screen
1. **`/welcome`** — logo, one-line tagline ("Billing, stock and GST — in one place"), a single primary "Get started" button. Small "Already have an account? Log in" link for returning users on a new device.
2. **`/onboarding`** — 3–4 cards, swipe or Next/Back, dot indicator, Skip always visible:
   - *Bill in seconds* — GST-correct invoices, print or share instantly.
   - *Know your numbers* — stock, parties, cash and bank in one dashboard, updating live.
   - *An AI copilot* — watches stock and drafts purchase orders for you.
   - *(optional) Works everywhere* — phone, tablet, desktop, install it like an app.
   Last card's button reads "Create account"; Skip and "I already have an account" both go straight to `/register`/`/login` respectively.
3. **`/register`** — firm name, your name, email, password, confirm, consent checkbox → creates the firm and owner account, then the Phase 5 onboarding wizard (GSTIN, state, financial year, optional import) before landing on `/dashboard`.
4. **`/login`** — still a real, required login for returning users — email, password, forgot-password link. Removing the *bypasses* is not the same as removing *authentication*, which a multi-tenant app handling other people's money and stock data must keep.

## Skip logic
`localStorage.onboarding_seen` is set once a visitor reaches `/onboarding`; on any later visit with no active session, `/welcome` and `/onboarding` redirect straight to `/login`. A valid session always skips everything and lands on `/dashboard`.

## Platform notes
Cards and buttons use the same design tokens as the rest of the app (`PART_08_ui_lock.md` §8.1) so this doesn't read as a bolted-on landing page. On tablet/desktop widths the carousel can show as a centred card rather than full-bleed — same content, different container.

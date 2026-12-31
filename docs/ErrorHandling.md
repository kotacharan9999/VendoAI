---
name: ErrorHandling.md
---
# VendoAI — Error Handling & Fallback Strategy

## The one rule everything else follows
**No fake success, no fake data — ever** (`AGENTS.md` §3.2). If the database is down, the API returns a real error; if a write fails, the UI says so. An empty, freshly-connected database shows empty lists, not demo rows.

## Error shape (API → web)
Every error is `{detail, code, fields?}`. The web client (`lib/api.ts`) never shows a raw stack trace or a silent `console.error` — it maps `code` to a user-facing state:
| `code` | What happened | UI response |
|---|---|---|
| `VALIDATION` | bad input | inline field errors, from `fields` |
| `UNAUTHENTICATED` | expired/missing session | one silent refresh attempt, then redirect to `/login?next=` |
| `FORBIDDEN` | real permission issue | "you don't have access to this" — no retry |
| `NOT_FOUND` | including cross-tenant | plain 404 page/state — never reveals whether the row exists elsewhere |
| `CONFLICT` / `DUPLICATE_NUMBER` | concurrent edit / numbering race | "someone else changed this — reload and try again" |
| `PERIOD_LOCKED`, `INSUFFICIENT_STOCK`, `CREDIT_LIMIT_EXCEEDED`, `EXPIRED_BATCH` | a real business rule stopped the action | specific message naming the rule, with a confirm-override path where the rule allows one |
| `RATE_LIMITED` | too many requests | "slow down, try again in a bit" |
| `SERVER_WAKING` (network error / 502/503/504) | Render free tier cold start | a calm banner, auto-poll `/health` up to 90 s, retry the original request once (writes only if it carried an `Idempotency-Key`) |

## Backend discipline
No bare `except: pass`; no `if db is None: return demo_data()`. A caught exception either becomes one of the codes above or is re-raised after being logged with a request-id (never with secrets, tokens, or another tenant's data — `docs/SecurityGuidelines.md` §3). Every route that can partially fail (multi-step posting) uses one DB transaction, so a failure midway leaves nothing half-written (`PART_06_business_rules.md` §6.7).

## Frontend discipline
Every screen has four states, not just "loaded": loading, empty, error (with Retry), and the data itself — `PART_08_ui_lock.md` §8.8 has the exact components (`ErrorState`, `ServerWakingBanner`, `EmptyState`). A dropped live-update stream reconnects with backoff and falls back to polling rather than silently going out of date (`PART_04_features_and_gaps.md` G24).

> Files to read for this phase: `docs/kilo/parts/PART_08_ui_lock.md` (plus `AGENTS.md`). "Part N" below means that part file.

### PHASE 4 — UI foundation
**Read:** `AGENTS.md` §3.1, Part 8.1–8.4, 8.8.

Tasks
1. Add Playwright as a **devDependency**; capture "before" screenshots at **390 px (phone), 820 px (tablet, `PART_04...` G27), and 1280 px (desktop)** of dashboard, products, inventory, suppliers, purchase-orders, settings, login into `docs/kilo/screens/before/`.
2. Extract the primitives in Part 8.2 into `components/ui/` by moving existing markup (no visual change); migrate existing pages to use them.
3. `app/(app)/layout.tsx` with `AppShell`, auth guard and providers (`PrivacyProvider`, `ToastProvider`, `ServerWakingProvider`); codemod existing pages to drop their own `<AppShell>` wrapper; `/login` and `/register` stay outside.
4. Sidebar → collapsible groups (Part 8.3). **Only render nav items whose route exists**; each later phase flips its items on via a `ready` flag in `lib/nav.ts`. Keep role filtering.
5. Header additions (Part 8.4): firm switcher (reads `/firms`), `+ New` menu, privacy eye, connectivity chip, Ctrl/⌘+K search modal (searches nav routes for now).
6. Mobile bottom nav (Centre FAB style) + quick-create Sheet; bottom padding; AI-bot FAB raised on mobile. **Tablet (768–1024 px):** icon-only collapsed sidebar (no bottom nav) — verify it explicitly, it is not automatically covered by the phone/desktop cases.
7. `DateRangeFilter` (Today, Yesterday, This week, This month, Last month, This quarter, This FY, Last FY, Custom); FY logic in `lib/fy.ts` (+ Vitest).
8. PWA basics: `manifest.webmanifest`, icons, minimal service worker caching the app shell only (never API responses). This is how the app installs on Android/iOS home screens and tablets without a native build — confirm "Add to Home Screen" works from a phone browser as part of acceptance.
9. Capture "after" screenshots into `docs/kilo/screens/after/` and write a short diff report listing every intentional visual change.

**Acceptance**
- [ ] After-screenshots of migrated pages are pixel-identical to before except header/sidebar additions (list them).
- [ ] `<Money>` hides values everywhere when privacy is on (dashboard, tables).
- [ ] On a 390 px viewport: bottom nav visible, FAB opens the sheet, AI bot not overlapped; at ≥ 1024 px the bottom nav is absent.
- [ ] Ctrl+K opens search; unauthenticated visit to any app route redirects to `/login?next=…`.
- [ ] `npm run lint`, `npm run build`, Vitest pass.

# Zen Monkey UX Facelift — Research and Design Direction

**Date:** 2026-12-31 (America/Mexico_City)
**Status:** Owner-requested research complete; implementation in progress.
**Scope:** modernise navigation and visual hierarchy, restore visible quotes and workout progress,
add purposeful motion, and make starting a workout a dedicated focus mode with app-side session and
rest timers that carry into sharing. Keep the production app offline, zero-`INTERNET`, data-free,
and local-first.

## 1. What the audit found

- **Duplicate navigation headers.** `AppShell` draws a top `AppBar` with the destination name
  (`Home`, `Training`, `Nutrition`, `Wellbeing`, `Profile`) while every destination also draws its
  own page title (`Home`, `Training`, `Meal colors`, `Sleep & water`, `Your profile`). The same
  screen therefore presents two headers and wastes vertical space. The Training tab also leaves a
  large empty area when no plan exists, with no direct start action.
- **Quote library was seeded but effectively invisible.** The accepted 62-quote library exists in
  the local DB after startup seeding, but the UI only shows quotes linked to unlocked milestone
  rows. A fresh/local profile has no milestone rows, so the Zen Awakening section renders no quote
  card even though the quote library is present.
- **Workout progress was hard to reach.** Body composition and cardio live in a secondary
  `ProgressPage` opened from a single Home card; there is no workout-focused statistics/trend view
  and no weekly duration/volume chart. Session `durationMin` exists in schema v4 but new sessions
  can only enter it manually, so most existing rows (including owner imports) show no duration.
- **Motion existed but did not read as motion.** The device's animation scales were enabled
  (`window_animation_scale=1.0`, `transition_animation_scale=1.0`); animations were not being
  suppressed by an obvious OS reduced-motion switch. The prior motion was mostly quiet one-time
  entrance tweens on first data render, with no tab transition, quote transition, workout timer,
  or persistent interactive feedback. That makes the app feel static in normal navigation.
- **Workout logging is not a mode.** Start Workout opens the same long session editor used for
  reviewing history, including manual duration/RPE/notes fields. It has no session timer, no rest
  timer, and no focused full-screen layout.

## 2. Research takeaways

### Navigation and hierarchy

- Material 3 treats the top app bar as the screen's single title/action container; top-level
  destinations belong in a bottom navigation bar (3–5 destinations) rather than in repeated nested
  headers. Our fix: remove the shell-wide `AppBar`, let each destination own exactly one header, and
  keep the existing five-destination `NavigationBar`.
  Source: [Material 3 — Top app bar](https://m3.material.io/components/app-bars/guidelines),
  [Material 3 — Navigation bar](https://m3.material.io/components/navigation-bar/guidelines).
- Modern top-level screens should be scannable at arm's length: one large title, a short subtitle,
  then the most useful actions/content. Empty screens should offer the primary action, not only an
  explanatory sentence. Our fix: Training gets a visible quick-start action in Plans/Log, and Home
  gets a compact "today" header, quick actions, and stats before the deeper dashboard modules.
- A large title plus one bottom navigation bar removes double headers without hiding page identity.
  Keep page keys/semantics expected by existing tests and accessibility.

### Motion

- Flutter's implicit animations are the right tool for state-driven motion: changing a target
  automatically animates opacity, size, slide, and layout. Duration/curve should be short and
  functional. Source: [Flutter — Implicit animations](https://docs.flutter.dev/ui/animations/implicit-animations).
- Motion should communicate state changes (tab change, card press, rest-timer countdown, quote
  cycling, chart change) rather than run decoratively forever. We will use 160–320 ms functional
  transitions, finite entrance reveals for major content, and respect `MediaQuery.disableAnimations`
  so reduced-motion users still get an instant, usable app.
- The workout-specific inspiration is a live, glanceable session surface: a prominent elapsed
  timer, a rest-timer pill/ring that appears after a set, a minimal primary action, numbered metrics
  with tabular figures, and immediate feedback. This is a common pattern in focused training
  products (e.g. the Hevy design analysis at
  [awesome-ios-design-md](https://github.com/Meliwat/awesome-ios-design-md/blob/5d3aeca239caef3ea4080034eb22ab87cc77fa24/design-md/fitness/hevy/DESIGN.md));
  we apply the interaction principles, not the third-party visual identity.
- Apple's Human Interface Guidelines for workouts likewise frame workout sessions as focused,
  glanceable, low-friction flows; see
  [Apple HIG — Workouts](https://developer.apple.com/design/human-interface-guidelines/workouts).
  The device has no extra sensors/permissions; timers use the app's local clock only.

### Workout statistics and sharing

- A useful progress surface needs both **totals** (sessions, sets, duration, volume) and
  **over-time context** (weekly buckets), with a short range selector. The app already stores
  sessions and completed sets; it lacks an aggregated workout view.
- Duration should be measured by the app during the session, not typed after the fact. Persist
  elapsed minutes on finish so history, progress charts, and the existing share card/caption all
  receive the same value. No new schema is required: schema v4 already has
  `workout_logs.duration_min`; the target is to stop relying on manual entry for new sessions.
- Rest timers can use the plan's existing `rest_seconds` target for planned sets, defaulting to
  90 seconds for ad-hoc sets. Timers are derived from wall-clock timestamps so backgrounding the
  app does not drift the clock; the UI updates once per second and stops scheduling frames when
  nothing changed.
- The share card already renders the local stage art and counts sets/exercises. Add the recorded
  session duration to the captured image and caption; no upload, link-preview host, account, or
  new network permission.

### Restoration of the quote system

- The accepted P1.8 quote library is local and already seeded. A **daily reflection** should be
  selected deterministically from the local date and be browsable independently of milestone
  unlock state. Milestones remain the "Zen Awakening" unlock experience.
- Keep source attribution, license text, English-fallback markers, and the open P1.8 gate notice
  visible wherever quotes are shown. Do not claim final legal or Spanish review, and keep all
  content on-device. Source: local `docs/QUOTES.md` and `quote_release_gates.dart`.

## 3. Implementation direction

1. **Shell:** remove the duplicate shell AppBar; use `SafeArea` + an animated, state-preserving tab
   stack; keep `NavigationBar`; add short fade/slide tab transitions and selected-state polish.
2. **Visual system:** extend the theme (cards, buttons, fields, chips, tabs, sheets) to M3 modern
   shapes/depth; keep the Zen palette. Larger page-type hierarchy, one header per destination.
3. **Home:** a compact greeting/date header, a "Today" hero with quick actions and streak/coins,
   a daily quote card, a workout-progress card (link to full Progress), then the existing avatar,
   economy, goals, charts, weekly recap, and insights sections in a visually quieter rhythm.
4. **Training:** quick-start empty workout; start actions enter the dedicated focus mode; history
   cards show duration; section switch animates.
5. **Dedicated Workout Mode:** full-screen, dark timer header + light content sheet, timer/pause,
   rest timer with ring/±15/skip, quick set logging, finish/discard handling; existing history
   editing remains unchanged.
6. **Progress:** add a Workouts tab alongside Body/Cardio with totals, weekly session/duration/set
   bars, range control, and empty states.
7. **Quote system:** deterministic daily quote card on Home with "next"/"browse all"; a local quote
   library page with search and detail; a "browse all" link from Zen Awakening.
8. **Motion audit:** apply tab, card, quote, stat, chart, and timer transitions consistently; add
   reduced-motion behavior; test that animations settle.
9. **Verification:** analyzer, full test suite, emulator screenshots/flow, production-signed local
   candidate. Do **not** tag or publish a new production release without explicit owner approval.

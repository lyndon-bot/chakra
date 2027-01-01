# Phase 8A — Facelift and Gym Mode Evidence

**Date:** 2026-12-31 (America/Mexico_City)
**Plan/research:** [PHASE8_PLAN.md](PHASE8_PLAN.md), [UX_FACELIFT_RESEARCH.md](UX_FACELIFT_RESEARCH.md)
**Status:** Implemented and independently Tester-reviewed (**review** verdict). Local production-signed
candidate only; **no new tag, main push, or production release is authorized by this work.**
**Version:** `1.2.0+12` (versionCode 12) local candidate.
**Owner direction:** D-61/D-62 in [PLAN.md](PLAN.md).

## 1. Delivered

- **Navigation:** removed the shell-wide duplicate `AppBar`; every top-level destination has one
  header. Added a state-preserving, reduced-motion-aware fade/slide tab stack, modern
  `NavigationBar`, explicit status/navigation bar styling, and a 24 dp card/typography refresh.
- **Home:** date eyebrow heading, compact Today hero (streak, Zen coins, last-7-day session count;
  Start workout / Log meal / Add water actions), visible Daily reflection (deterministic daily
  quote, next, commentary, full credit/license/gate copy), Workout momentum (7-day bars, counts,
  progress link), then the retained avatar/economy/goals/charts/recap/insight sections. Unknown
  scoreboard/session data renders “—” rather than a false zero; empty in-progress rows are excluded.
- **Quotes:** quote library page with search, EN/ES, full `QuoteCardView` provenance; browse link in
  Zen Awakening even without milestone rows. Daily selection recomputes from the local date.
- **Progress:** Progress now has Body / Cardio / Workouts. Workouts shows sessions, duration
  coverage (“N of M sessions recorded”), completed sets, external volume, active days, kind
  breakdown, and 4/12/26-week animated charts (sessions/minutes/volume). Empty in-progress rows do
  not count.
- **Gym Mode:** Start workout from Home / Plan / Log opens a full-screen dark timer header + light
  content sheet, with elapsed timer, pause/resume, auto rest timer (plan `restSeconds` or 90 s
  default; ±15 s and Skip), rest-complete cue, and bottom Finish. Finish stores timer-derived
  minutes. System back and the close button both go through the discard confirmation. Existing
  history sessions keep the light editor with manual duration/RPE/notes. Duration flows into the
  existing local share card/caption.
- **Quick start:** Training → Plans has a responsive quick-start card; Home Log meal opens the
  meal editor and Add water logs one cup locally.

## 2. Verification

- `$HOME/fvm/bin/fvm flutter analyze` — **No issues found**.
- `$HOME/fvm/bin/fvm flutter test` (final tree, after the last test-only edit) — **677 tests passed**.
  Log: `/tmp/phase8_final_test_677.log`.
- New/updated test coverage: `workout_progress_test.dart` (empty + aggregation + week buckets),
  `quotes_home_test.dart` (daily stability/cycle/commentary/gate copy; library search/filter/detail),
  `progress_page_test.dart` (Workouts tab empty state), `workout_module_widget_test.dart`
  (rest timer ±15/skip, timer-derived finish, elapsed pause/resume, system-back discard, light
  history editor duration/RPE/notes). Existing avatar, quote, analytics, workout and shell suites
  remain green.
- **Tester role:** independent read-only review confirmed analyzer clean, final 676-test suite green
  at the time (677 after the added history-editor regression), no new permissions/dependencies, no
  code blocker, and recommended status **review**. Findings fixed during verification: back leaking
  an active session, Home unknown-as-zero, quick-start overflow risk, tab-only quick actions,
  empty-row counting, missing duration coverage, missing reduced-motion gates, status-bar style,
  and lost light-editor regression coverage. Remaining low-risk notes: app-resume across midnight
  does not refresh all day-derived glance values; an empty session row orphaned by process death
  can remain in history until a cleanup; weekly bars are ExcludeSemantics (totals remain accessible);
  some integration tests named in the Tester report are still desirable.

## 3. APK audit

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Version: `1.2.0+12` (versionCode 12), package `com.lyndonbot.zen_monkey`
- Size: **80,544,034 bytes**
- SHA-256: **`ff7f427cd5bd3c0b6fa978ccc8f688d7a4b8c776908c12885c5712ce90b2ce28`**
- Production signing certificate:
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: unchanged (legacy Bluetooth/location capped at API 30, `BLUETOOTH_SCAN`
  `neverForLocation`, `BLUETOOTH_CONNECT`, dynamic-receiver permission). **Zero `INTERNET`**; no new
  dependency/permission was added.
- No private owner journal/profile/PDF is bundled. The build was produced before the final
  test-only edit; production code is unchanged.

## 4. Device verification

- Final candidate installed in place on API 34 (`emulator-5554`) with production signing. Owner data
  was restored/verified after removing a test-created empty session row: **103 workout logs / 2,545
  sets / 957 owner-import entries / 2,060 coins / schema v4**, 62 quotes, wiki tables intact.
- Final cold launch on API 34 measured **3.4–4.2 s** after cleanup (one contended install launch
  took longer; no app `FATAL EXCEPTION`/ANR in the final logcat check). B-012 startup/ANR remains an
  owner-phone confirmation item.
- Screenshots reviewed: Home hero + Daily reflection + status/nav bars; Training quick-start card;
  Gym Mode dark timer header/light content sheet/timers; final app left installed and open on
  Home.
- No new release/tag: Phase 8A is committed as **`cc52acf`** on `develop` and pushed there for
  backup. `main` remains `6eea800` and `v1.1.0` is unchanged; no production release/tag was
  created.

## 5. Release/handoff status

Phase 8A is ready for owner review as a **local 1.2.0+12 candidate**. The release handoff gates
remain explicit: P-017 requires the current build installed/open on the emulator (done on API 34);
P-018 review/pre-release publication was not authorized for this wave, so **no GitHub release or
production tag was created**. Phase 8B feature-wave work waits on the owner decisions in
[PHASE8_PLAN.md](PHASE8_PLAN.md).

# Phase 8B — Owner Feature Wave (first batch) Evidence

**Date:** 2026-12-31 (America/Mexico_City)
**Status:** First batch implemented; Tester final verdict **done** (sign-off) after both material findings were fixed; **local candidate only**,
no new tag, main merge, production release, or owner-data migration is authorized by this work.
**Version:** `1.2.0+13` (versionCode 13) local candidate.
**Plan/contracts:** [PHASE8_PLAN.md](PHASE8_PLAN.md), [F023_MUSCLE_PROGRESS_CONTRACT.md](F023_MUSCLE_PROGRESS_CONTRACT.md),
[PHASE8_EVIDENCE.md](PHASE8_EVIDENCE.md).

## 1. Owner decisions applied

On 2026-12-31 the owner approved the safe-first feature sequence and chose:

- local-only daily-wisdom notifications (opt-in, 08:00, inexact; not in this batch);
- local **plate-color** meal-photo scan, no food naming/calories/cloud/stored photo;
- neutral **non-medical** training-load/pace caution (not in this batch) rather than injury-risk
  scores;
- shared dual mode deferred until the physical B-011 two-phone check;
- F-027 timing/schema, F-032 startup loader, and F-034 preferences-only explain mode remain
  deferred.

## 2. Delivered in the first batch

- **F-020 Haptic & audio feedback:** central injectable `FeedbackService` with haptics on by
  default, system sounds off by default, persisted local Preferences toggles that apply immediately,
  and OS-mediated HapticFeedback/SystemSound only inside the service. All direct widget feedback
  calls were removed; Gym Mode rest completion uses the service. `shared_preferences` is the only
  new dependency.
- **F-021 Logged animation & points reveal:** root `ActivityFeedbackOverlay` shows a finite
  “Logged” confirmation and, only for newly appended explicit-action ledger rewards, “+N Zen Coins”
  with a count-up from the ledger's previous balance to `balanceAfter`. Imported/owner-import,
  duplicate, startup/reconcile, spends, and weekly/blind-spot bonuses are excluded via the
  economy-boundary stream and explicit-activity scope. Save paths for meals, sleep, water,
  body composition, cardio, sets, and workout finish call the shared confirmation; zero-coin saves
  still confirm.
- **F-023 Muscle progress analytics:** a Data Analyst-contracted decomposition of M-WRK-04 inside
  the existing analytics engine, with a pure model and post-contract rules (target-only equal split,
  supporting groups set-count only, canonical approved taxonomy, month buckets, unknown ≠ zero,
  coverage gates, D-53 imported labels, all-time earliest query, no schema change). New
  `MuscleProgressView` in a fourth Progress tab with range selector, 24-group list, exercise
  drill-down, monthly bars, text table, accessible states, large-text safety, invalidation reload.
  Both Home progress entry points now pass the production engine.
- **F-029 Local plate-color meal scan:** pure RGBA analyzer maps dominant saturated pixels to the
  five approved meal colors (bounded decode/sampling, transparent/neutral pixels ignored, minimum
  evidence, honest failure/empty states); injectable local file-picker/scanner; `MealPlateScanSheet`
  shows an in-memory preview and user-confirmed suggestions; no photo is stored, uploaded, or sent.
  MealEditor has “Scan colors from photo”, preserves colors on cancel, and replaces only after
  confirmation. No new dependency/permission.
- **F-033 First-use tutorial:** four accessible pages (Home/daily reflection, Training/Gym Mode,
  Nutrition colors, Wellbeing), Skip/Back/Next/Begin, n-of-4 progress, semantics announcements,
  reduced-motion path, 200% text support, no timers/network/fonts. Auto-shown once when a profile is
  created in this session; replay from Settings; no schema/preferences change (in-memory one-shot).
- **Tester fixes:** Home's quick progress card was not receiving the analytics engine (fixed; both
  Home routes now inject it and both were visually checked on device — “See trends” and the
  `Body & cardio progress` quick card).
  Logged confirmations could be dropped while another notice was showing; the fix queues later
  confirmations. A follow-up Tester review found that queued logged checks could duplicate a
  reward card or pair with an unrelated reward. The Router then added an explicit `onSaved`
  callback to `withExplicitActivity` so the logged confirmation is emitted **before** the buffered
  reward flush, and the overlay now upgrades the newest queued logged card for that reward. Two
  regression tests were added (queued pairing and no duplicate Logged after a reward).

## 3. Verification

- `$HOME/fvm/bin/fvm flutter analyze` — **No issues found** on the final tree.
- `$HOME/fvm/bin/fvm flutter test` — **762 tests passed**; log `/tmp/phase8b_final_test2.log`.
- Targeted Tester runs: feedback/reward/save-overlay, muscle model/widget/Drift, tutorial, scan,
  privacy/offline, progress, and production widget tests all green; privacy/offline center tests
  pass.
- Subagent role record (read-only or scoped):
  - **Data Analyst:** F-023 contract; adopted rules recorded above.
  - **Coder A:** F-020/F-021 service, overlay, save-path integration and tests.
  - **Coder B:** F-023 engine decomposition, model, view, tests; no ProgressPage edit.
  - **Coder C:** F-033 tutorial widget/steps/tests; no shared-file edits.
  - **Coder D:** F-029 analyzer/service/sheet/tests; no shared-file edits.
  - **Tester:** independent review; found Home engine wiring and overlay logged-drop issues; both
    fixed with regression coverage. Follow-up re-review found a logged/reward ordering duplication;
    the Router added `onSaved` ordering and newest-queued pairing, after which the Tester gave the
    final verdict **done** for this batch.
  - **Router:** integrated the views into ProgressPage/Home/MealEditor/ZenMonkeyApp/Settings,
    updated first-run test expectations, owner docs, attribution, and evidence.

## 4. APK audit

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Version: `1.2.0+13` (versionCode 13), package `com.lyndonbot.zen_monkey`
- Size: **81,932,132 bytes**
- SHA-256: **`1ea148f07652795c379798059d18a5980520c3340611014dd998511f8a4c8ed7`**
- Production signing certificate:
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: unchanged (legacy Bluetooth/location capped at API 30, `BLUETOOTH_SCAN`
  `neverForLocation`, `BLUETOOTH_CONNECT`, dynamic-receiver permission). **Zero `INTERNET`**; no
  camera/media permission. `POST_NOTIFICATIONS` is **not** in this batch (notifications not yet
  implemented). `shared_preferences` added as a local-only dependency.
- No owner journal/profile/PDF is bundled. Production-signed build log:
  `/tmp/apk_phase8b_v13_final2.log`.

## 5. Device verification

- Final candidate installed in place on API 34 (`emulator-5554`) with production signing and
  cold-launched. App version 13, `com.lyndonbot.zen_monkey`; no app `FATAL EXCEPTION`/ANR in the
  checked logcat.
- Owner data preserved: **103 workout logs / 2,545 sets / 957 owner-import entries / 2,060 coins /
  62 quotes / schema v4** after launch (no owner data mutated for feature verification).
- Device checks: Home hero loads (balance 2060); Settings Feedback section, Guided tour, and Reset
  are present; “Replay app tour” opens the four-page tutorial and Skip dismisses it; Progress
  shows Body/Cardio/Workouts/Muscles; Home “See trends” opens the engine-backed Progress page. The
  tutorial is not auto-shown for the existing owner profile on cold launch. Both Home
  quick-progress entries now pass the engine; after the final install the quick card opened the
  engine-backed Progress page and the Muscles tab showed the owner's local 276 sets / 100% mapping
  coverage for the current month. A dedicated widget test for the quick card is still missing.
  “Log meal” scan sheet and
  actual haptic/sound behavior are covered by automated tests; the real image-picker path and
  device haptic feel remain useful manual checks. Manual UI verification used the current
  candidate family; no owner data was saved/deleted.
- Cold-start timing: `adb shell am start -W` cold launch reported **TotalTime 3,645 ms** (and one
  wall measurement 2,742 ms) after install; no app FATAL/ANR in the checked logcat. B-012 remains
  an owner-device confirmation; `main` now awaits the local preferences load before `runApp`,
  which should be rechecked with the owner's phone/large-history startup measurement.

## 5a. Tester final verdict (2026-12-31)

**done — Tester sign-off for the first batch (F-020/F-021/F-023/F-029/F-033).** The Tester re-ran
analyzer (No issues), the full suite (762 passed) and targeted feedback tests (30 passed),
independently confirmed the APK hash/size/version/permissions, the installed package, the
asserted Home engine routing, and the `withExplicitActivity` action → onSaved → reward-flush order.
No new defect was found. Non-blocking residuals recorded below: real image-picker/haptic QA,
optional extra widget tests (quick-card engine, sleep feedback, tutorial replay/cold start,
invalidation refresh, static haptic guard), B-012 startup confirmation, and tutorial dismissal
persistence as an owner decision.

## 6. Remaining work/gates

- Non-blocking test/QA residuals: real Android image-picker path and device haptic/sound feel
  and persistence remain manual QA; optional extra widget tests for the Home quick-card engine
  route, sleep feedback, tutorial replay/cold-start, F-023 invalidation/read-only, and a static
  direct-haptics guard; B-012 startup confirmation.
- Not implemented in this batch: F-022 local notifications, F-025 previous-performance
  autofill/suggestions, F-026 quick planner/executor, F-028 neutral training-load caution, F-030
  in-session pause/stop, F-035 cross-module consistency audit; F-024 final gym gap review.
- Deferred: F-027 timing persistence/schema, F-031 shared dual mode (B-011), F-032 startup loader
  (B-012), F-034 read-only explain mode (formula stabilization).
- Owner decisions still to confirm/approve if required: notification copy/content review (P1.8
  gate), legal/Exercise Scientist review of F-028 wording, whether tutorial dismissal should be
  persisted across process death (current behavior: in-memory one-shot; Settings replay always
  available), and B-012 startup confirmation on the owner's physical device.
- **No release.** The prior production release remains v1.1.0; `develop` carries the candidate
  commits and this work.

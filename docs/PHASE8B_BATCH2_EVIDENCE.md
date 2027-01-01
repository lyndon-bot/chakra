# Phase 8B — Owner Feature Wave, Batch 2 Evidence

**Date:** 2026-12-31 (America/Mexico_City)
**Status:** Implemented; Tester final verdict **done** after findings were fixed; **local candidate
only**, no tag/main merge/production release is authorized.
**Base:** `fda6795` (Phase 8B batch 1, Tester-signed-off).
**Features:** F-025 previous-performance autofill/suggestions, F-026 quick workout planner/executor,
F-028 neutral training-load/pace caution, F-030 manual pause/stop (in-session slice).
**Plan:** [PHASE8_PLAN.md](PHASE8_PLAN.md), [PHASE8B_EVIDENCE.md](PHASE8B_EVIDENCE.md).
**Version:** `1.2.0+14` (versionCode 14) local candidate.

## 1. Owner-approved scope applied

- F-025: a local form assist, not analytics; recommended apply-last values with clear override.
- F-026: in-memory quick-plan targets; no persistent plan/block/block-item rows; no schema change.
- F-028: neutral non-medical training-load/pace caution only; no injury-risk score, no form/force
  sensor, no medical advice beyond the disclaimer. The **25% threshold**, **Progress → Workouts
  single surface**, and **transient current-week dismissal** are implementation defaults pending
  owner approval; final EN copy and ES localization require legal/Exercise Scientist review (P1.8
  gate). This caution is not a safety claim.
- F-030: in-session only; no schema/timing persistence, no automatic set/rep capture (F-027),
  no sensor/background auto-pause, no nutrition timer. App-kill loses timer state by design.

## 2. Delivered

- **F-025:** repository queries `latestCompletedSetForExercise` and `recentCompletedExercises`
  (completed-only, deterministic recency, current-session exclusion, imported origin preserved);
  new-set autofill of empty reps/duration/load/RPE and load mode/unit; "Last time" card with
  explicit Apply last values; up to 3 recent-exercise suggestions; stale-result guards; editing
  existing sets unchanged; EN/ES vocabulary; large-text dropdown fixes.
- **F-026:** in-memory `QuickExerciseTarget` model/helpers; Training → Plans quick-start opens a
  searchable/filterable multi-select planner using the existing ExerciseBrowser/repository;
  per-exercise target sets 1–10 and optional reps 1–50; summary/start; "Start empty workout"
  secondary; Home and Log starts remain one-tap; focus-mode Quick list with completed/target
  counts, target-met state, over-target allowed, per-row Add set fixed to exercise/suggested index;
  no hidden plan rows; discard/finish semantics preserved.
- **F-028:** pure read-only selector over M-WRK-04 week windows (current Monday→today, matching
  same-weekday prefixes for four prior weeks), all five windows must pass M-WRK-04 gates, exact
  integer 1.25× threshold, imported/manual origin labels, no new metric/schema/recap side effects;
  neutral card above the Workouts weekly trend; explicit insufficient state; no notTriggered card;
  current-week transient dismissal; engine injected from Home → ProgressPage → Workouts tab.
- **F-030:** reusable wall-clock `WorkoutTimer` state machine + `ManualDurationStopwatch` widget
  (Start/Pause/Resume/Stop/Reset, ceil/min-1 seconds, one ticker while running, semantics,
  reduced-motion/large-text support); SetEditor stopwatch fills the existing Duration field and
  Save falls back to running elapsed only when the field is empty; Stop overwrites, Reset clears;
  independent rest pause/resume and Stop/dismiss with rest-complete retained until dismissed;
  session pause banner; cardio log stopwatch uses explicit minutes labels and converts seconds to
  minutes; integration tests cover running-save fallback, stop/reset, pause freeze and
  session-pause independence. No persistence/auto-background behavior.

## 3. Verification

- `$HOME/fvm/bin/fvm flutter analyze` — final integrated tree clean (Router run).
- Full test suite `/tmp/phase8b_batch2_final_test.log` — **855 tests passed** after final Tester fixes.
- Targeted suites for F-025/F-026/F-028/F-030 and existing workout/progress/feedback flows passed.
- Tester review: initial review found one misleading cardio stopwatch hint and F-030 integration test gaps; both were fixed (explicit minutes labels; tests for cardio stop/fallback, set-editor running-save fallback, rest pause/freeze/session-pause independence/paused banner). Follow-up verdict: **done** for F-025/F-026/F-028/F-030 (feature/code sign-off, not release approval).
- Final production-signed APK, installed API 34 owner-data check, and cold-start/device verification
  to be recorded after Tester sign-off. No release/tag/main push.

## 3a. APK audit and device verification

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Version: `1.2.0+14` (versionCode 14), package `com.lyndonbot.zen_monkey`
- Size: **82,243,644 bytes**
- SHA-256: **`5a45c134c2c9490be1b9ebee5e7ca6be2c44cecac903e1cdde2e7aea5e0ec129`**
- Production signing certificate: `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: unchanged; **zero `INTERNET`**, no camera/media permission, no new dependency or schema.
- Build log: `/tmp/apk_phase8b_v14.log`. No source file is newer than the APK.
- Installed on API 34 (`emulator-5554`) and cold-launched: **TotalTime 3,166 ms** (WaitTime 3,221 ms);
  no app `FATAL EXCEPTION`/ANR in the checked logcat.
- Owner data preserved after launch: **103 workout logs / 2,545 sets / 957 owner-import entries /
  2,060 coins / 62 quotes / schema v4**.
- Device checks: Training → Plans quick card opened the new Quick Workout sheet (empty-selection
  hint, disabled Start, “Start empty workout” secondary action, exercise browser/search visible);
  the sheet was closed without writing a session. F-025/F-028/F-030 integration is covered by the
  855-test suite and Tester review; no owner data was mutated for manual checks. Timer/haptic feel
  and legal copy remain manual/owner review items.

## 4. Outstanding gates/limitations

- Owner approval of F-028 exact threshold/surface/dismiss behavior; legal + Exercise Scientist
  review of exact EN/ES caution/insufficient copy; ES localization pending.
- F-026 selected-exercise rows are checked in the selected panel; the existing ExerciseBrowser is
  still single-select (no in-row checkbox visuals). Recent-exercise suggestions are not yet added to
  the planner (F-025 query is available for a follow-up).
- F-030 has no per-exercise saved durations/timing analytics and no app-kill resume by design.
- Remaining feature wave: F-022 local notifications, F-034 read-only explain mode, F-035
  consistency; F-027/F-031/F-032 remain deferred (schema/timing, B-011 physical, B-012).
- F-030 residual test gaps recorded by Tester: rest natural-completion/dismiss, new-rest-
  replacing-paused/complete, and non-empty typed-duration precedence over a running stopwatch.
- Device manual QA still advisable: haptics/sound, real image picker, actual timers, F-028 legal
  copy review.

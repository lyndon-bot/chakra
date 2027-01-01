# Cross-Module Consistency Matrix (F-035)

**Date:** 2027-01-01 (America/Mexico_City)
**Status:** Implemented/audited for the owner-approved feature batches; protected by
`test/cross_module_consistency_test.dart`. Owner-gated/deferred features are listed at the end.

## Approved interaction matrix

| Surface | Feedback (F-020) | Logged / points (F-021) | Timers / pause-stop (F-030) | Autofill / quick plan (F-025/F-026) | Notifications / caution (F-022/F-028) |
|---|---|---|---|---|---|
| Home quick actions | Provider scope; water confirm via shared save path | Water save uses explicit activity + `onSaved`; Home Log meal opens the shared meal editor | — | Home Start workout remains one-tap plan-less focus mode | — |
| Training/Gym Mode | Shared `FeedbackService`; rest complete cue | Set and finish saves use explicit activity + `onSaved`; economy append triggers points only from ledger | Session pause/banner, pause/stop rest, set stopwatch, running save fallback | Plans quick card opens Quick Workout planner; Quick list Add set fixes exercise/index; no plan rows | — |
| Set editor | Shared feedback | Explicit activity + `onSaved` ordering; overlay replaces logged with points | Manually paused/stopped stopwatch fills existing duration; running empty-field save fallback | Last-time autofill and recent-exercise suggestions | — |
| Nutrition | Shared feedback | Meal save explicit activity + `onSaved`; points only on ledger append | No nutrition timer (approved scope) | — | Local plate-color scan confirmation (F-029) |
| Sleep & Water | Shared feedback | Night/water explicit activity + `onSaved`; same overlay | No sleep/water timer | — | — |
| Progress: Body/Cardio | Shared feedback | Body/cardio saves call `confirmLogged` directly (no reward source) | Cardio stopwatch fills Minutes, including running-empty save fallback | — | — |
| Progress: Workouts | — | — | — | — | F-028 neutral load check card above trend; reads only M-WRK-04; no side effects |
| Progress: Muscles | — | — | — | — | F-023 decomposition; imported labels |
| Profile/Settings | Feedback toggles apply immediately | Preferences are local only | — | — | F-022 opt-in reminders, P1.8 disclosure, permission-denied/error states |
| First-use tutorial | — | — | — | — | Replay from Settings; no permission prompts |

## Guards

- Haptics/system sounds are centralized in `lib/features/feedback/feedback_service.dart`; widgets
  do not call `HapticFeedback`/`SystemSound` directly.
- Reward source saves use `withExplicitActivity` with `onSaved: activity!.feedback.confirmLogged`
  before the reward flush: meal, set, workout finish, sleep night, module water, Home water.
- Non-reward saves (body composition, cardio) still confirm once directly.
- Notification opt-in, permission/error states, 60-day inexact scheduling, and no-boot-catch-up
  behavior are covered by F-022 tests/device checks.
- No schema change is required by the approved interactions; no network/permission beyond F-022's
  declared local notification + existing B-011 Bluetooth permissions.

## Post-1.2.0 bundle implemented on develop (Tester review pending)

- **F-027 automatic set/rep timing persistence** — schema v5; explicit Start set + optional Mark
  rep; foreground-active monotonic timing; manual F-030 stopwatch remains independent. Storage-only
  for now; no timing analytics metric/aggregate until approved.
- **F-031 shared exercise/machine dual mode** — protocol v2 with both-phone explicit consent
  before any field flows; host queue + per-person active-item/latest-set summary; leave revokes
  and clears in-memory partner data. B-011 physical check reported passed; final two-device UAT
  still needs evidence. Equipment-aware per-item counts are unavailable in local set rows.
- **F-032 startup quote/loading screen** — real local quote view while the profile gate loads;
  honest empty/error fallback and reduced motion; no artificial delay. B-012 still needs final
  device cold-start measurement; pre-`runApp` seeding is unchanged.
- **F-034 preferences-only read-only formula/explain mode** — read-only formula reference in
  Profile & settings, sourced from live domain helpers; no edit/debug/raw-dump actions. English
  copy only for now; legal/native-Spanish gates remain.

## Deferred/gated (not claimed consistent until implemented)

- F-024 final Gym Mode gap review (Phase 8A core is in place).
- F-028 legal/Exercise Scientist/ES copy review; F-022 P1.8 legal/credits/ES review; actual
  08:00 delivery/tap/reboot QA items.
- P1.8 quote legal/credits/ES review and final owner-phone/startup checks (B-012).

# Phase 8B — Owner Feature Wave, Batch 3 (F-022 Local Notifications)

**Date:** 2027-01-01 (America/Mexico_City)
**Base:** `a7d1ca4` (Phase 8B batch 2 Tester-signed-off).
**Status:** Implemented; Tester final verdict **done** after B-013/B-014/B-015 fixes; **local
candidate only**, no tag/main/release authorized. **Version:** `1.2.0+15` (versionCode 15) local
candidate.
**Plan:** [PHASE8_PLAN.md](PHASE8_PLAN.md), [PHASE8B_BATCH2_EVIDENCE.md](PHASE8B_BATCH2_EVIDENCE.md).

## 1. Scope

Owner-approved F-022: local scheduled notifications only (no server push/network), opt-in and
off by default, default 08:00 device local, inexact delivery, one per day, no catch-up or
streak-shaming; POST_NOTIFICATIONS approved; minimal boot receiver only if needed; no exact-alarm
permission; P1.8 quote content/attribution/license review remains open.

## 2. Delivered

- New local notification stack under `lib/features/notifications/`:
  - pure 60-day schedule planner (08:00 device local, skip today after 08:00, stable
    IDs `50000 + local-date day index`, quote index via the Home daily-reflection day formula);
  - pure content builder (accepted quote text + attribution/source/license + required credit line
    + P1.8 gate notice; generic local reflection fallback if the quote library is empty/unreadable);
  - SharedPreferences opt-in store (default off);
  - scheduler interface + `flutter_local_notifications` adapter using
    `AndroidScheduleMode.inexactAllowWhileIdle` and Android BigText, channel `daily_wisdom`,
    custom small-icon drawable; `flutter_timezone` + `timezone` for IANA/fixed-offset local zones;
  - `DailyWisdomNotificationService` ChangeNotifier with serialized start/refresh/setEnabled,
    permission requested only on opt-in, denial/revocation handling, honest errors, cancel-before-
    refresh, 60-day refresh on launch/resume, and preference-failure rollback/consistency.
- Settings section in Profile → Edit profile & settings (after Feedback) with toggle and
  explicit 08:00/inexact/60-day/no-catch-up/P1.8 copy; hidden when no service is supplied.
- Wired optional service in `main.dart` → `ZenMonkeyApp` (post-first-frame start, resume refresh) and
  `ZenActivityScope`; production dependencies are local-only.
- Android: desugaring + multidex for plugin 22.x; manifest declares only `POST_NOTIFICATIONS`
  (plus plugin's own `VIBRATE`/`POST_NOTIFICATIONS`) and `ScheduledNotificationReceiver`.
  **`RECEIVE_BOOT_COMPLETED` and the plugin boot receiver were removed** after Tester found they
  replay past one-shot alarms after downtime (catch-up). After a device restart the user opens the
  app to restore the schedule; no network, exact-alarm, action/foreground receiver, or push service.
- Dependencies added by Router: `flutter_local_notifications: 22.3.3`, `timezone: ^0.11.0`,
  `flutter_timezone: ^5.1.1` (compatible with Flutter 3.41.9/AGP 8.11.1/SDK 36).

## 3. Verification

- Tester initial review: analyzer clean; targeted F-022 tests 36/36; full suite 891 passed; found
  the material boot catch-up issue (B-013) and preference-failure inconsistency (B-014), plus
  timezone/cancelAll/partial-schedule residuals.
- Fixes: boot receiver/permission removed and copy/test updated; store persists with failure
  detection; service handles enable/disable/load/save failures with rollback/consistent states and
  partial cleanup; fixed-offset timezone IDs supported; settings copy qualifies device-local date.
- Targeted F-022 tests after fixes: **39/39 passed**; full suite after final keep-rule test:
  `/tmp/f022_final_test3.log` — **895 tests passed**.
- Tester initial verdict: blocked on B-013 (boot catch-up). Follow-up verdict after fixes: **F-022
  DONE**; code/feature sign-off, no material defect. Non-blocking corrections (Settings quote-date
  copy qualification and BUGS table placement) were applied. Remaining non-blocking residuals:
  timezone change while app closed, profile-UTC vs device-local quotation date, cancelAll breadth,
  and best-effort cleanup on double failures.
- B-013/B-014/B-015 recorded in [BUGS.md](agents/BUGS.md), all **done** after code, merged-APK,
  and device verification.
- Device/APK evidence: final production-signed 1.2.0+15 candidate, **83,948,554 bytes**, SHA-256
  `0818b32a08d0fe12f89af79d9c483ea0f8d0c7bc410b6fe75d7db9cff9f8c56f`, production cert
  `3446dedd…eef0`. `aapt2` merged manifest/resources confirm `POST_NOTIFICATIONS`, `VIBRATE`, the
  `ScheduledNotificationReceiver`, and `drawable/ic_stat_daily_wisdom`, with **no**
  `RECEIVE_BOOT_COMPLETED`, boot receiver, `INTERNET`, or exact-alarm permission. Installed/cold-
  launched on API 34; owner data intact (103 logs / 2,545 sets / 957 owner entries / 2,060 coins /
  62 quotes / schema 4). With permission granted, the settings toggle reported “Reminders
  scheduled for the next 60 days. Next reminder: 2027-01-01 at 08:00 device local time,” Android
  held 60 inexact alarms and the plugin cache contained 60 daily entries with quote, license, P1.8
  gate, and credit text; toggling off cleared pending alarms and the cache and showed Off. Permission
  prompt was verified and denial left the switch/toggle off; test permission was revoked and the
  reminder was left off. No owner DB data was changed.

## 3a. Tester verdict and fixes

- Initial review: **blocked** on B-013 (plugin boot receiver would replay missed one-shot alarms
  after downtime, violating no-catch-up) and flagged B-014 preference failure consistency.
- Fixes: boot receiver and `RECEIVE_BOOT_COMPLETED` removed; only scheduled receiver remains; copy
  says reminders restore on next app open after restart. Store rejects false `setBool` results;
  service checks persistence on enable/disable (consistent errors/rollback), clears stale schedules
  on load failure, and cleans up partial schedules; fixed-offset `GMT±HH:MM` IDs get a constant-
  offset timezone Location. Tests cover enable/disable save failure, load cleanup, and fixed-offset
  scheduling. Settings gate copy now explicitly says reminders use the device-local date while the
  Home reflection uses the profile timezone (can differ for profile UTC).
- Tester follow-up: **F-022 DONE — no material defect remains**; 39 targeted F-022 tests and 895
  full tests pass, analyzer clean. Two documentation/copy corrections were applied.
- Release-device verification found B-015: the release resource optimizer stripped the custom small
  icon (debug/unit tests passed). Added `res/raw/keep.xml` with `tools:keep`; final APK inspection
  confirms the drawable is present, and the device toggle schedules 60 alarms. Tester re-check
  confirmed the fix and final APK.

## 4. Residuals/gates

- P1.8 legal review, release credits, and Spanish localization review remain open; content is
  EN-only and includes the gate notice. Product/legal review of notification copy and the generic
  fallback is still needed.
- Device QA still needed: actual 08:00 inexact delivery/one-per-day, notification tap/cold start,
  channel/icon rendering, 200% text on device, permission revocation (prompt/denial verified), and
  reboot behavior. B-013/B-014/B-015 are closed in [BUGS.md](agents/BUGS.md).
- Timezone-change-while-app-closed (old-zone 08:00 until next open) and profile-UTC vs device-local
  quote date are documented residuals; fixed-offset IDs are supported.
- `cancelAll` currently clears all app notifications; future notification sources must not share it
  without review (only F-022 exists now).
- No release; the prior production release remains v1.1.0. No release/tag/main push is authorized
  by this batch.

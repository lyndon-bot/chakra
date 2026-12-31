# Phase 6 — Owner-Directed Expansion Evidence (v1.1.0 Candidate)

**Date:** 2026-12-31 (America/Mexico_City)
**Plan:** [PHASE6_PLAN.md](PHASE6_PLAN.md)
**Status:** Candidate implementation and local device verification complete. **No v1.1.0 tag,
`main` merge, or public release has been made.** The current build is **1.1.0+7**, which adds the
P5.2 wiki seeding, Bluetooth scan-grant fix, proposed P5.3 mapping data, and P5.4 credits screen
to the 1.1.0+4 Phase 6 candidate (see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §4–§6). The
Bluetooth room was verified end-to-end across a paired API 34 + API 36 emulator pair on 1.1.0+6;
+7 changes credits/assets only. The next step is the Approver's release decision (and, if
desired, a physical two-phone check).
**Owner choices in force:** imported sessions count toward workout analytics (D-53); weight,
body-fat %, and self-rated muscle density with derived lean mass (D-54); cardio points (D-55);
vetted direct videos plus search fallback (D-56); positional guidance (D-57); full two-phone
Bluetooth synchronized workout (D-58); local encouragement, animated/interactive UI, and app icon
(D-59). The owner journal remains local under D-51.

## 1. What shipped in the candidate

| Area | Implementation |
|---|---|
| Imported analytics | `M-WRK-01`–`M-WRK-04` include owner-imported sessions/sets; imported meals/sleep/water remain excluded. Provenance/avatar tests updated. |
| Body composition | Schema **v4** adds nullable `weight_logs.body_fat_pct` (0–80) and `muscle_density_rating` (1–5); migration/rebuild of only `weight_logs`; derived lean mass. Progress > Body logs/edits/deletes entries and charts weight/body fat/density. |
| Cardio | Progress > Cardio logs cardio and shows points, minutes, 7-day improvement, daily/weekly charts, and recent sessions. Points = minutes × effort weight; not Zen Coins, calories, or medical advice. Imported cardio sessions with duration count. |
| Exercise videos | 14 direct tutorial links verified through YouTube oEmbed on 2026-12-31, with a YouTube search fallback for every other approved exercise; external browser/YouTube app hand-off only. |
| Positional guidance | 12 curated exercise families compare variant setup (angle/grip/stance/body position) with approved catalog target regions; explicit general-guidance/non-guarantee copy. |
| Shared workout | Paired-phone Bluetooth Classic RFCOMM room with a custom service UUID; live monkey stage, minimal workout summary, and cheers; each phone keeps its own local log. Hosting/paired-list use connect; guest RFCOMM also needs scan because the plugin cancels discovery (never-for-location on API 31+; capped legacy location on API 30 and below). Hardware optional; advertising removed. |
| Encouragement | Home card uses existing local analytics (`M-WRK-01`, `M-WRK-02`, `M-ECO-02`, `M-WRK-03`) to select supportive messages; user can cycle messages. No network/rewards. |
| UI + icon | Shared fade/slide page transitions, interactive chart touch, animated progress/metric/encouragement surfaces, onboarding brand mark, adaptive/legacy launcher icon, and splash artwork derived from the local Fivefold Garden monkey. |
| Credits, notices & mapping | Profile → Sources & licenses shows the required visible credits in English/Spanish, opens a package-license page plus seven bundled source notices, and includes the proposed 63-region body-atlas mapping dataset (28 mapped / 35 unresolved, Design review pending, not wired to highlighting). |

## 2. Automated verification

- `fvm flutter analyze` — **No issues found**.
- `fvm flutter test` — **655 tests passed** (full suite; includes new body/cardio, migration,
  analytics-import, video-link, positional, encouragement, shared-protocol/shared-UI, proposed
  visual-map, and credits/notices tests).
- Schema v4 snapshot: `test/drift_schemas/zen_monkey_v4.json`; migration tests cover v1/v2/v3 → v4.
- Static privacy/offline guard: `test/phase3_privacy_offline_test.dart` passes with a narrow D-56
  `url_launcher` exception (only the exercise-video card, external application launch, YouTube
  link resolver); production manifest still has no `INTERNET` permission.
- New dependency audit: `url_launcher 6.3.3` (external link hand-off only) and
  `flutter_classic_bluetooth 1.3.0` (pinned for Flutter 3.41 compatibility; paired-device
  connect/list plus the guest scan grant needed by its pre-connect cancelDiscovery call).
- Video-link verification: all 14 direct links returned HTTP 200 from YouTube oEmbed with matching
  title/channel on 2026-12-31; these are external links and can change later.

## 3. Candidate APK audit (local, not published)

- Current candidate: `versionName=1.1.0`, `versionCode=7`, package
  `com.lyndonbot.zen_monkey` (P5.2 wiki seeding + Bluetooth scan-grant fix + proposed P5.3 mapping
  + P5.4 credits/notices on top of the Phase 6 1.1.0+4 build)
- Local build: `build/app/outputs/flutter-apk/app-release.apk`, **79,355,217 bytes**
- SHA-256: `49fe27597d6c3bdd53e84c426f3b727c7e0bc9dd71d1f7f49e4a567f24faee7f`
- Superseded candidates: 1.1.0+6 (P5.2 + Bluetooth scan fix, 78,929,749 bytes, SHA-256
  `566f613f83e66133f2c94cf04c5b0ac4c2cb0652d112842d9e6bb9fc6984abbd`); 1.1.0+5 (P5.2 only,
  78,929,629 bytes, SHA-256
  `5a69ac717417eb7e6248be165ce4fc1255c9668a893cafeecabc0409bf6ffe20`); 1.1.0+4 (Phase 6 only,
  78,634,717 bytes, SHA-256
  `8f0a20731bff26eea5ba47b1fc00c63c17cdbd7b297d1cfd58d51a4a70efa4d9`; UI checks below were run
  on that build).
- Signing certificate: production key
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: legacy `BLUETOOTH`/`BLUETOOTH_ADMIN` (maxSdk 30), legacy
  `ACCESS_FINE_LOCATION`/`ACCESS_COARSE_LOCATION` (maxSdk 30, retained for the plugin's scan ->
  location mapping on older Android), `BLUETOOTH_SCAN` (`neverForLocation`),
  `BLUETOOTH_CONNECT`, and the app's dynamic-receiver permission. `BLUETOOTH_ADVERTISE` is
  removed.
- **Zero `android.permission.INTERNET`**. `android.hardware.bluetooth` is `required="false"`.
- The candidate remains data-free: no owner journal/profile/database was bundled. Private backup:
  gitignored `private/backups/zen_monkey_production_v102_2026-12-31.sqlite`.

## 4. Emulator verification (API 34 Pixel 8, `emulator-5554`)

Phase 6 UI checks were run on production-signed **1.1.0+4**, installed with `adb install -r` over
the official production v1.0.2 (preserving the owner's local data). The app migrated the local
database from schema **v3 to v4**; before and after counts were:

- `user_version` 3 → 4
- `workout_logs` 103, `workout_set_logs` 2,545, `owner_import_entries` 957,
  `zen_transactions` 103, total coins 2,060
- `weight_logs` initially 0; the final restored owner database remains at 0 after the UI test row
  was removed by restoring the pre-upgrade backup and re-running the migration.

Observed live UI:

- Splash shows the new monkey brand artwork; the app launches with the new icon resources.
- Home shows the **Body & cardio progress** quick card and the new encouragement card; after
  import, encouragement said "You showed up" — **2 strength sessions in the last 7 days**, which
  demonstrates imported workout sessions now count for `M-WRK-01`.
- Home avatar dimensions showed imported muscle definition data present while other dimensions
  remain missing (stage still "not enough data yet", as D-06 requires).
- Progress > Body: logging test values 82.4 kg, 18.5% body fat, density 4/5 displayed derived lean
  mass **67.2 kg** and a recent-entry row; the test row was removed by the backup restore.
- Progress > Cardio: daily/weekly chart structure, improvement card, and source copy rendered.
- Training > Library > Barbell Bench Press: "Watch a form tutorial" showed the verified direct
  Bodybuilding.com video, and "Bench press: angle and grip" showed the approved target regions for
  flat/incline/decline/close-grip variants.
- Training > Log shows Exercise mappings and Shared workout. On 1.1.0+4 the lobby, nearby-device
  request, host waiting room, and paired-phone list rendered.

### 4.1 Two-emulator paired Bluetooth verification (1.1.0+6)

A second AVD (`Pixel_8_API_36`) was paired with the primary `Pixel_8_API_34` through Android
Bluetooth settings. Both emulators had signed production 1.1.0+6 installed. The first attempt
without the Bluetooth-scan grant failed at the guest RFCOMM step; the plugin's pre-connect
`cancelDiscovery()` needs that grant. After adding/requesting scan (`neverForLocation`), the
paired room worked end-to-end:

- Host API 36 room open → guest API 34 joined the paired host from the app's list.
- Both screens showed **Connected over Bluetooth** with both monkey cards and "Still Seed".
- Guest sent **Keep going**; host displayed **Partner: Keep going**.
- Host started a local workout, logged `3/4 Sit-Up`, set #0, 10 reps, completed; guest's live
  Partner card updated to **Strength · 1/1 sets**.
- The row was discarded afterward; both rooms returned to "No workout open" and resynced.
- No app crash or fatal log entry. Owner data on the primary API 34 emulator was not modified by
  this test; API 36 was the test fixture and its extra session was discarded.

This is real paired virtual Bluetooth across two Android instances (Android 14/API 34 guest,
Android 16/API 36 host), not a mock. A physical two-phone check remains recommended but the
end-to-end host/guest, presence, cheer, and live session sync path is now verified.

## 5. Open limitations / gates

- **Physical two-phone check**: the room is verified across two paired emulators (API 34 + API
  36) but not yet on two physical phones; that remains a recommended owner check, not an
  unverified code path.
- The P5.3 63-region visual-ID map is a proposal (28 mapped / 35 explicitly unresolved) awaiting
  Design review and runtime wiring; it is data-only in +7.
- P5.4 credits/attributions are visible in the app and bundled notices open in the license page,
  but legal review and native-Spanish review remain open owner gates; the rest of the app chrome
  is not yet fully localized.
- Direct YouTube links are external and may change; D-56 records the verification date.
- Positional comparison coverage is the 12 curated families; other exercises do not show a
  variant-comparison card yet.
- D-54 intentionally displays local body weight and derived lean mass inside Progress > Body,
  changing the earlier no-decimal weight rule for that self-tracking view only; other surfaces
  remain trend/no-decimal. This exception is recorded in PLAN/DESIGN/SCORING/SPEC/REPOSITORIES.
- API 36 (Android 16) P5.1 full smoke was completed for the 1.1.0+4 candidate on a clean AVD; see
  [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §3. The 1.1.0+5 build was later installed over its
  existing data and seeded the wiki tables; 1.1.0+6 was installed on both API 34 and API 36 for
  the paired Bluetooth room test. 1.1.0+7 was installed on API 34; it preserved the owner
  dataset (103 logs / 2,545 sets / 957 owner entries / 2,060 coins) and passed Profile → Sources
  & licenses checks. 1.1.0+7 was also installed on API 36; its app reached Home/Profile, but the
  AVD was overloaded and produced repeated System UI / `system_server` ANRs, so the +7 credits
  screen was not re-verified there and the Bluetooth room was not re-run on +7. No full
  owner-import re-run was repeated on +6/+7. The current candidate audit and P5.2 evidence are in
  [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §4.
- No v1.1.0 tag/release or `main` merge is authorized by this evidence alone.

# Phase 6 — Owner-Directed Expansion Evidence (v1.1.0 Candidate)

**Date:** 2026-12-31 (America/Mexico_City)
**Plan:** [PHASE6_PLAN.md](PHASE6_PLAN.md)
**Status:** Candidate implementation and local device verification complete. **No v1.1.0 tag,
`main` merge, or public release has been made.** The current build is **1.1.0+5**, which adds P5.2
production wiki-table seeding to the 1.1.0+4 Phase 6 candidate (see
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §4). The next step is the Approver's release decision and,
for the Bluetooth room, a two-phone test.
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
| Shared workout | Paired-phone Bluetooth Classic RFCOMM room with a custom service UUID; live monkey stage, minimal workout summary, and cheers; each phone keeps its own local log. Permissions scoped to paired connect; hardware optional; no scan/advertise/location. |
| Encouragement | Home card uses existing local analytics (`M-WRK-01`, `M-WRK-02`, `M-ECO-02`, `M-WRK-03`) to select supportive messages; user can cycle messages. No network/rewards. |
| UI + icon | Shared fade/slide page transitions, interactive chart touch, animated progress/metric/encouragement surfaces, onboarding brand mark, adaptive/legacy launcher icon, and splash artwork derived from the local Fivefold Garden monkey. |

## 2. Automated verification

- `fvm flutter analyze` — **No issues found**.
- `fvm flutter test` — **648 tests passed** (full suite; includes new body/cardio, migration,
  analytics-import, video-link, positional, encouragement, and shared-protocol/shared-UI tests).
- Schema v4 snapshot: `test/drift_schemas/zen_monkey_v4.json`; migration tests cover v1/v2/v3 → v4.
- Static privacy/offline guard: `test/phase3_privacy_offline_test.dart` passes with a narrow D-56
  `url_launcher` exception (only the exercise-video card, external application launch, YouTube
  link resolver); production manifest still has no `INTERNET` permission.
- New dependency audit: `url_launcher 6.3.3` (external link hand-off only) and
  `flutter_classic_bluetooth 1.3.0` (pinned for Flutter 3.41 compatibility; paired connect only).
- Video-link verification: all 14 direct links returned HTTP 200 from YouTube oEmbed with matching
  title/channel on 2026-12-31; these are external links and can change later.

## 3. Candidate APK audit (local, not published)

- Current candidate: `versionName=1.1.0`, `versionCode=5`, package
  `com.lyndonbot.zen_monkey` (P5.2 wiki seeding added on top of the Phase 6 1.1.0+4 build)
- Local build: `build/app/outputs/flutter-apk/app-release.apk`, **78,929,629 bytes**
- SHA-256: `5a69ac717417eb7e6248be165ce4fc1255c9668a893cafeecabc0409bf6ffe20`
- Superseded Phase 6-only build: 1.1.0+4, 78,634,717 bytes, SHA-256
  `8f0a20731bff26eea5ba47b1fc00c63c17cdbd7b297d1cfd58d51a4a70efa4d9` (648 tests; UI checks
  below were run on this build).
- Signing certificate: production key
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: `BLUETOOTH` (maxSdk 30), `BLUETOOTH_ADMIN` (maxSdk 30),
  `BLUETOOTH_CONNECT`, and the app's dynamic-receiver permission.
- **Zero `android.permission.INTERNET`**; no scan, advertise, fine/coarse location, or other new
  permissions in the merged APK. `android.hardware.bluetooth` is `required="false"`.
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
- Training > Log shows Exercise mappings and Shared workout. Shared workout opened the local
  lobby, requested the Android 13+ nearby-device permission, hosted a room and displayed the
  emulator adapter name; Join showed the paired-phone list with no devices. No two-phone transfer
  was possible in this environment.

## 5. Open limitations / gates

- **Two-phone Bluetooth hardware test**: no second physical phone is available here; host/join
  UI and protocol serialization are verified, but actual pairing, RFCOMM transfer, and live
  cross-device updates need an owner two-phone test. This is the main open validation for D-58.
- Direct YouTube links are external and may change; D-56 records the verification date.
- Positional comparison coverage is the 12 curated families; other exercises do not show a
  variant-comparison card yet.
- D-54 intentionally displays local body weight and derived lean mass inside Progress > Body,
  changing the earlier no-decimal weight rule for that self-tracking view only; other surfaces
  remain trend/no-decimal. This exception is recorded in PLAN/DESIGN/SCORING/SPEC/REPOSITORIES.
- API 36 (Android 16) P5.1 smoke was completed for the 1.1.0+4 candidate on a clean AVD; see
  [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §3. It confirmed profile creation, full owner import,
  and core-tab loading, with no app crash. The 1.1.0+5 build has not yet been re-run on API 36;
  it was revalidated on API 34 startup/seeding, full tests, and APK audit. The current candidate
  audit and local-device seeding details are in [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §4.
- No v1.1.0 tag/release or `main` merge is authorized by this evidence alone.

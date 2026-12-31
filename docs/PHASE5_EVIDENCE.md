# Phase 5 — Post-Release Hardening Evidence

**Date:** 2026-12-31 (America/Mexico_City)  
**Plan:** [PHASE5_PLAN.md](PHASE5_PLAN.md)  
**Owner choices in force:** keep the owner journal local (D-51); public artifacts remain data-free
and zero-`INTERNET`; no v1.1.0 tag without a separate Approver decision.

## 1. P5.0 — Owner-import crash hotfix (v1.0.1)

### Defect

The Approver reported that on a **Pixel 8 phone**, production v1.0.0 crashed after selecting the
correct `zen_monkey_owner_journal.json` in **Owner journal import** (the app disappeared to the
Home screen). The same file imported successfully on the API 34 emulator.

The locked `file_selector_android 0.5.2+6` native implementation has known upstream crash fixes
(null content-provider stream / failed local copy) in later `file_selector_android` releases, but
the fixed releases require Flutter 3.44/Dart 3.12 while this project remains pinned to Flutter
3.41.9/Dart 3.11.5. No phone-side logcat was available, so this is a targeted fix for the known
native-failure path, not a log-confirmed diagnosis of the individual Pixel 8 crash. The
production owner-import picker was moved to
[`file_picker` 13.6.3](https://pub.dev/packages/file_picker) (compatible with Flutter 3.41), which
returns a native file handle and reads file bytes only on request. Added guards:

- reject any selected name not ending in `.json` before reading;
- reject reported sizes above `OwnerJournalParser.maxBytes` (15 MiB) **before** reading bytes;
- stream unknown-size selections with a hard 15 MiB cap;
- catch stream/copy errors in the existing UI error path instead of throwing uncaught.

Fixed in commit `3122e00` (`fix: replace owner-import file selector with guarded file_picker`),
merged to `develop` at `5eb1beb` and released as `v1.0.1`. Version `1.0.1+2`.

### Automated verification

- `fvm flutter analyze` — no issues found.
- `fvm flutter test` — **623 tests passed** (no skips/deletions), including the new owner-import
  metadata-guard test and existing owner import preview/confirm/idempotency tests.
- `test/phase3_privacy_offline_test.dart` — passed; production dependency scan, no network APIs,
  production manifest still has no `INTERNET`, private owner data guard passes.

### Device verification (2026-12-31)

- **API 34 Pixel 8 AVD (`emulator-5554`):** official production v1.0.1 installed in place over
  v1.0.0 (same production key); owner profile/data survived the update (`Zen Coin balance 2060`,
  `Completed practice 103`). The new picker opened Downloads; selecting the owner JSON produced
  the expected preview (85 recorded + 18 inferred sessions), no crash.
- **API 36 Pixel 8 AVD (Android 16, clean):** official production v1.0.1 installed, local profile
  created, owner JSON pushed to Downloads, and the owner import preview rendered the expected
  recorded/inferred counts (85 / 18) without crashing. A clean headless AVD showed transient
  System UI startup ANRs, but the app import preview completed. This is partial API 36
  validation; the full P5.1 smoke/confirm pass remains to be completed.
- Wrong-file guard: the system picker can still show non-JSON files in the Downloads root despite
  extension filtering; the app rejects wrong extension/size metadata before parsing. This guard is
  covered by the new unit test; device testing of the rejection behavior remains part of the
  phone retest.
- **Phone retest pending:** the fix is released as v1.0.1 and the Approver's Pixel 8 retest is the
  remaining verification for closing B-009.

### v1.0.1 release audit

- Release: <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1> (stable, not draft/pre-release)
- Source: `main` merge commit `7447c5c`; tag `v1.0.1`
- Production workflow run:
  [53012496776](https://github.com/lyndon-bot/chakra/actions/runs/53012496776) — **success**
- Asset: `zen-monkey-production-v1.0.1.apk`, **75,572,636 bytes**
- SHA-256: `15207458cf4cd4be5b2ed2386149bcb08c267703aab2edf52b41db36c15dac4e`; downloaded
  checksum verified (`sha256sum -c` OK)
- Package/version: `com.lyndonbot.zen_monkey`, `versionName=1.0.1`, `versionCode=2`
- Permissions: only `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **zero `android.permission.INTERNET`**
- Signing certificate:
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` (production key)
- Private-data scan: no `review_profile.json` / `Workout.pdf`; approved `starter_profile.json`
  present; public artifact remains data-free.
- Dependency note: adds `file_picker` 13.6.3, `android_file_picker` 2.4.1, `file_picker_platform_interface`
  4.5.0, and desktop packages that are not exercised by the Android production build. No manifest
  permission was added.
- CI: `develop` commit `5eb1beb` passed analyze/test and release-manifest-audit. The `main` commit
  `7447c5c` CI run failed at its release-manifest-audit "Build release APK" step while the
  production release workflow built and audited the same source successfully; the identical tree
  on `develop` and a local unsigned `flutter build apk --release` both build. A fresh CI run on the
  following `main` docs commit `1a5b168` completed **success**, confirming the failure was a
  runner-level flake.

## 2. Remaining Phase 5 work

- P5.1 API 36 full smoke/confirm pass and evidence.
- P5.2 production wiki-table seeding/search.
- P5.3 63-region visual-ID mapping.
- P5.4 visible credits + EN/ES chrome audit and human legal/native-Spanish review handoff.
- P5.5 owner-import follow-ups only after explicit owner direction.
- P5.6 v1.1.0 release candidate and explicit Approver tag decision.

Known gates from [PLAN.md](PLAN.md) remain open: P1.6 remote branch protection, P1.8 legal/credit
and native-Spanish review, production wiki seeding, and the 63-region visual-ID mapping.

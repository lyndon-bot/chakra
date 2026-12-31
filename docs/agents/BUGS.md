# Bug List

**Rules:** Any agent discovering a defect appends a new row immediately. Statuses are `open` →
`in_progress` → `done`. A bug may be marked `done` only after Tester or Approver verification.
Closed bugs stay for traceability. The `Fix` column should reference a Feature ID if relevant.

| ID | Description | Found By | Fix | Status | Verified By |
|---|---|---|---|---|---|
| B-001 | Current WSL user cannot read/write `/dev/kvm`: user `lyn-bot` is not in the `kvm` group, blocking the Phase 0 fail-fast gate | Planner (pre-flight) | Add user to `kvm` (P0.2), perform HOST-1 full WSL restart, verify `/dev/kvm` r/w | done | Planner evidence; Approver Phase 0 sign-off 2026-12-29 |
| B-002 | Repository `.gitignore` ignores `*.lock`, so `pubspec.lock` would not be tracked, undermining reproducible app builds | Planner (pre-flight) | Replace framework-style `.gitignore` with the Flutter app template on `feature/app-scaffold`; `pubspec.lock` is now tracked; `/private/` remains ignored | done | Tester Phase 3 evidence 2026-12-30: `pubspec.lock` tracked, `git check-ignore` no match, `/private/` still ignored (see [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) §8) |
| B-003 | Draft data model cannot support promised analytics: `workout_logs` has no actual sets/reps/load for strength volume, and `meal_logs` lacks fiber/protein-source/water-content fields | Data Analyst (planning iteration 2) | D-21 confirmed 2026-12-29: P1.10 specifies fields; P1.4 adds them; schema v2 and tests verified before Phase 3 | done | Tester Phase 3 evidence 2026-12-30: schema v2 D-21 fields and workout set/load fields; `app_database_test` round-trip, `database_migration_test` v1→v2, analytics metric tests |
| B-004 | Environment compatibility: Flutter 3.41.9's Android license check expects legacy `sdkmanager --licenses` summary, but cmdline-tools 24.0.0's new Android CLI wrapper exits silently; `flutter doctor` reports license unknown despite 8/8 licenses accepted | Planner (P0.4) | Local compatibility shim at `~/Android/cmdline-tools/latest/bin/sdkmanager`: preserves `sdkmanager.android-cli`, delegates only `--licenses` to bundled legacy `SdkManagerCli`; Flutter doctor now passes; no product-code change | done | Planner evidence; Approver Phase 0 sign-off 2026-12-29 |
| B-005 | GitHub Actions workflow failed at `android-actions/setup-android@v3` under the forced Node.js 24 runtime; release and CI workflows could not reach Android setup | Infra (first release run) | Upgrade both release and CI workflows to `android-actions/setup-android@v4` | done | Tester Phase 3 evidence 2026-12-30: `ci.yml`, `review-release.yml`, and `production-release.yml` use setup-android@v4; upgraded review run completed (see [PROGRESS.md](PROGRESS.md)) and Phase 3 evidence records successful CI/review runs |
| B-006 | First published release checksum file listed `dist/...` paths, so a downloaded `sha256sum -c` could not find the APKs; release verification blocked until fixed | Planner (release verification) | Generate `SHA256SUMS-<sha>.txt` from inside `dist/` so entries are basenames; then verify from the download directory | done | Tester Phase 3 evidence 2026-12-30: release workflows generate checksum basenames from inside `dist/`; review pre-release download/checksum verification recorded in [PROGRESS.md](PROGRESS.md) |
| B-007 | GitHub-hosted builds used a per-run debug signing key, so each review APK could not update the previous review build in place | Planner (release verification) | D-37: generate separate stable review and production keys; store them in GitHub Actions secrets and sign review pre-releases/production releases; workflows verify certificate fingerprints; transition from old per-run builds requires one uninstall | done | Tester Phase 3 evidence 2026-12-30: stable review/production key and cert-fingerprint checks in workflows; signed `review-8b6e842` installed in place over existing owner-import data on `emulator-5554` (see [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) §7) |
| B-008 | Training → Library was no longer scrollable on the phone viewport: the growing search/wiki/filter header and fixed results pane hid exercise cards | Approver (emulator test, 2026-12-30) | `c532f5a`: refactor `ExerciseBrowser` into one `CustomScrollView` (header/filter slivers + results sliver); add short-viewport regression test | done | Fix verified on 2026-12-30 by `fvm flutter analyze` (clean), full suite 622 tests passed, and an in-place review-signed profile build on `emulator-5554` where Library scrolled to 3/4 Sit-Up and 90/90 Hamstring; owner database retained 103 logs/238 sets/2,065 coins |
| B-009 | Production owner-history import crashes on a Pixel 8 phone immediately after selecting the correct `zen_monkey_owner_journal.json`; app disappears to Home | Approver (phone test, 2026-12-31) | `3122e00`: replace file_selector with `file_picker` 13.6.3 for owner import, reject non-JSON/oversized picks before reading, and cap unknown-size streams; release `v1.0.1` | done | Approver confirmed on 2026-12-31: "my import works now" after installing v1.0.1. Local verification: analyzer clean, 623 tests, owner JSON preview on API 34 and API 36, v1.0.1 audit clean. The fix is released and phone-confirmed; exact Pixel 8 logcat was unavailable, so root cause remains the known locked file_selector native path. |
| B-010 | Owner import left most exercise entries unmapped (860 of 957 for the owner's journal) and showed no source muscle groups or in-app remap path | Approver (phone/import feedback, 2026-12-31) | Schema v3 owner-import entries; source `groups` captured; deterministic name + muscle-group similarity fallback maps all 957 real owner entries; source muscle groups shown per exercise; in-app remap in session detail and Training → Log → Exercise mappings; v1.0.2 | in_progress | Local pre-release verification: schema v3 migration tests pass; 629 tests pass; production v1.0.2 built and installed over v1.0.1; owner re-import created 957 entries (37 canonical, 665 normalized, 255 similarity, 0 unresolved — see Phase 5 evidence) and 2,545 sets; UI shows source muscle groups/mapped exercise and remap; official v1.0.2 published (run 53025938682); awaiting owner phone confirmation |

## Notes

- B-001 is an environment prerequisite defect, not a code defect; it is linked to P0.2 and R-001.
- B-002 was fixed by P1.0: `pubspec.lock` is tracked and no longer ignored, while `/private/`
  remains ignored. Closed with Phase 3 Tester evidence on 2026-12-30.
- B-003 was closed after schema v2 added the D-21 nutrition fields and workout set/load fields,
  with `app_database_test`, `database_migration_test`, and analytics tests verifying the real
  metrics. Closed with Phase 3 Tester evidence on 2026-12-30. No raw personal data is involved.
- Local UI events, the exercise wiki, citations, and workout blocks are new features/tasks
  (D-19/D-24, PF-007–PF-009), not bugs; their absence is tracked in FEATURES/PROGRESS rather than
  BUGS.
- Environment-planning corrections that are not baseline defects are recorded in
  [ENV.md §6](../ENV.md) and [RISK.md](../RISK.md), not as implementation bugs.
- B-005, B-006, and B-007 were closed with Phase 3 Tester evidence on 2026-12-30 (workflow
  setup-android@v4, checksum basenames and download verification, stable review key/cert checks and
  in-place `review-8b6e842` install). B-008 was found by the Approver during emulator testing after
  P3.6 acceptance and closed the same day after the analyzer/test/device verification recorded in
  [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) §11. B-009 is closed with the Approver's
  2026-12-31 phone confirmation after v1.0.1 ("my import works now"); local API 34 and API 36
  checks pass. B-010 is the current owner-feedback follow-up for exercise mapping, muscle-group
  display, and remapping; it remains open until the official v1.0.2 release and phone check.
  These are Tester/device verifications, not an additional Approver gate signature.
- B-004 is a toolchain compatibility defect, not app code. The wrapper modifies only the local
  Android SDK tool's license-check behavior; the installed cmdline-tools version remains 24.0.0.
  Recorded in ENV §6; keep out of the product repository.

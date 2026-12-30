# Bug List

**Rules:** Any agent discovering a defect appends a new row immediately. Statuses are `open` →
`in_progress` → `done`. A bug may be marked `done` only after Tester or Approver verification.
Closed bugs stay for traceability. The `Fix` column should reference a Feature ID if relevant.

| ID | Description | Found By | Fix | Status | Verified By |
|---|---|---|---|---|---|
| B-001 | Current WSL user cannot read/write `/dev/kvm`: user `lyn-bot` is not in the `kvm` group, blocking the Phase 0 fail-fast gate | Planner (pre-flight) | Add user to `kvm` (P0.2), perform HOST-1 full WSL restart, verify `/dev/kvm` r/w | done | Planner evidence; Approver Phase 0 sign-off 2026-12-29 |
| B-002 | Repository `.gitignore` ignores `*.lock`, so `pubspec.lock` would not be tracked, undermining reproducible app builds | Planner (pre-flight) | Replace framework-style `.gitignore` with the Flutter app template on `feature/app-scaffold`; `pubspec.lock` is now tracked; `/private/` remains ignored | in_progress | Planner evidence; pending P1.0 review |
| B-003 | Draft data model cannot support promised analytics: `workout_logs` has no actual sets/reps/load for strength volume, and `meal_logs` lacks fiber/protein-source/water-content fields | Data Analyst (planning iteration 2) | D-21 confirmed 2026-12-29: P1.10 specifies fields; P1.4 adds them. Remains open until schema + tests verify all metrics are real | open | — |
| B-004 | Environment compatibility: Flutter 3.41.9's Android license check expects legacy `sdkmanager --licenses` summary, but cmdline-tools 24.0.0's new Android CLI wrapper exits silently; `flutter doctor` reports license unknown despite 8/8 licenses accepted | Planner (P0.4) | Local compatibility shim at `~/Android/cmdline-tools/latest/bin/sdkmanager`: preserves `sdkmanager.android-cli`, delegates only `--licenses` to bundled legacy `SdkManagerCli`; Flutter doctor now passes; no product-code change | done | Planner evidence; Approver Phase 0 sign-off 2026-12-29 |
| B-005 | GitHub Actions workflow failed at `android-actions/setup-android@v3` under the forced Node.js 24 runtime; release and CI workflows could not reach Android setup | Infra (first release run) | Upgrade both release and CI workflows to `android-actions/setup-android@v4` | in_progress | — (rerun pending) |
| B-006 | First published release checksum file listed `dist/...` paths, so a downloaded `sha256sum -c` could not find the APKs; release verification blocked until fixed | Planner (release verification) | Generate `SHA256SUMS-<sha>.txt` from inside `dist/` so entries are basenames; then verify from the download directory | in_progress | — (rerun pending) |
| B-007 | GitHub-hosted builds used a per-run debug signing key, so each review APK could not update the previous review build in place | Planner (release verification) | D-37: generate separate stable review and production keys; store them in GitHub Actions secrets and sign review pre-releases/production releases; workflows verify certificate fingerprints; transition from old per-run builds requires one uninstall | in_progress | Planner evidence: `review-cb7527a` signed with stable review key and review-key update installed in place; pending Tester/Approver |

## Notes

- B-001 is an environment prerequisite defect, not a code defect; it is linked to P0.2 and R-001.
- B-002 is confirmed with `git check-ignore -v pubspec.lock` (`.gitignore:3:*.lock`). It must be
  fixed before Phase 2; P1.0 is the planned fix task.
- B-003 is a schema gap relative to SPEC/ANALYTICS promised metrics; D-21 approved adding the
  fields, but the fix is not complete until P1.4 migrates and Tester verifies. No raw personal data
  is involved.
- Local UI events, the exercise wiki, citations, and workout blocks are new features/tasks
  (D-19/D-24, PF-007–PF-009), not bugs; their absence is tracked in FEATURES/PROGRESS rather than
  BUGS.
- Environment-planning corrections that are not baseline defects are recorded in
  [ENV.md §6](../ENV.md) and [RISK.md](../RISK.md), not as implementation bugs.
- No implementation bugs have been reported yet; implementation has not started.
- B-004 is a toolchain compatibility defect, not app code. The wrapper modifies only the local
  Android SDK tool's license-check behavior; the installed cmdline-tools version remains 24.0.0.
  Recorded in ENV §6; keep out of the product repository.

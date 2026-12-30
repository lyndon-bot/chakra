## Summary

<!-- What changed and why? Keep it focused on one task. -->

## Task and issue

- Task: `P1.x`
- Feature: `F-###`
- Bug: `B-###` (if applicable)
- Linked issue: `#` (or "none — Phase 1 planning task")

> Every production change must reference `Feature: F-###` or `Bug: B-###`. `PF-###` is a
> proposal alias only; do not use it as the implementation ID. Use both when a fix also implements
> a feature.

## Scope and gate check

- [ ] The change is based on the correct branch (`develop` unless a phase task says otherwise).
- [ ] Phase 2 branches are **not** merged to `develop` before the Phase 3.6 sign-off (R-019).
- [ ] The Phase 1 checkpoint was signed off on 2026-12-30; Phase 2 work is authorized but its branches remain unmerged until the Phase 3 checkpoint.
- [ ] Tool versions remain pinned (Flutter 3.41.9, Dart 3.11.5, JDK 17) unless an approved decision
      changed them.
- [ ] The release app remains local-only: no `android.permission.INTERNET`, no runtime network
      dependency. Debug/profile tooling manifests may retain the development-only permission
      (D-34).

## Verification

- [ ] `fvm flutter analyze`
- [ ] `fvm flutter test`
- [ ] Release build audited (`android.permission.INTERNET` absent) if a release artifact or
      manifest-affecting dependency changed.
- [ ] Migration tests pass, if schema/data code changed.
- [ ] Task-specific checks recorded below.

Commands run and results:

```text
```

## UI evidence

<!-- Screenshots, recording, or "not applicable". Include the emulator/device and build type. -->

## Privacy and data review

- [ ] No raw profile PDF, images, extracted logs, or personal health data in the diff, tests,
      fixtures, PR body, CI artifacts, or GitHub release assets (P-007 / R-011), except the
      Approver-approved D-39 starter JSON.
- [ ] Aggregate-only findings stay aggregate-only.
- [ ] No secrets, tokens, or keystores are included.
- [ ] Release assets are a fixed APK/checksum list, do not bundle a profile file or seed, and are
      signed with the expected review or production certificate.

## Approval review handoff

- [ ] The current review build is installed and open on `emulator-5554` (P-017).
- [ ] The handoff lists branch/commit, build/entrypoint, and the screen/tab to inspect.
- [ ] The emulator build is from the head commit under review, not an older build.
- [ ] A docs-only review also has a current in-app review screen.
- [ ] The same commit is published as an unstable GitHub pre-release with the review APK and
      checksums (P-018/P-019), and its URL is listed in this handoff.
- [ ] Stable production releases use a `v*` tag on `main` and the production signing key; no review
      pre-release is presented as a stable production release.
- [ ] The released review APK was installed/verified for the handoff (same commit as the emulator).

## Reviewer / Approver

- [ ] Review complete.
- [ ] Approver sign-off (required before merge to a protected branch).

**Sign-off:** `@` — date:

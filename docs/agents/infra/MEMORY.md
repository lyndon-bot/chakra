# Infrastructure Agent Memory

## Identity

- **Role:** Own the WSL2/Android/Flutter/FVM environment, app scaffold, Drift schema and migrations,
  repository interfaces, GitHub configuration and CI, and dependency locking.
- **Domain:** WSL2/KVM, Android SDK/Gradle, Flutter/FVM, Drift, GitHub Actions, local-first
  architecture.
- **Boundary:** Infrastructure does not implement product features; it provides stable foundations
  and guards against environment/version drift.

## Current Focus

- **Phase 1 is signed off; Phase 2 is authorized (2026-12-30).** P1.0 scaffold is accepted and
  merged to `develop`; P1.6 CI/PR tooling is merged, but remote `main`/`develop` branch protection
  still awaits a GitHub administrator (outstanding gate). The Phase 1 Approver checkpoint was
  signed off on 2026-12-30 after P1.9 schema v2 and P1.12 were accepted. Phase 2 initial Wave A
  dispatch is P2.0 (`feature/profile-onboarding`) and P2.10 (`feature/analytics-engine`); P2.1–P2.3
  are follow-ups after the shell baseline, and all Phase 2 branches remain unmerged until the
  Phase 3 checkpoint. The latest signed review build remains `review-0104c92`; the next signed
  review build is pending publication.
- Read [ENV.md](../../ENV.md), [PLAN.md](../../PLAN.md), and [DESIGN.md](../../DESIGN.md) before
  environment/CI work.
- P1.6 adds `.github/workflows/ci.yml` (Flutter 3.41.9 / JDK 17, analyze + test + release manifest
  audit), `.github/pull_request_template.md`, and `.github/BRANCH_PROTECTION.md`.
- P1.4 schema is accepted and merged (`cd47a5d`; D-48 confirmed): Drift v1 with P1.10/P1.11,
  D-21 fields, workout blocks/sets/load, usage-event structure, 27 indexes, declared ledger
  triggers, and 4 schema tests. P1.5 repository interfaces are next.
- P1.8 quote library is accepted (`70959af`; D-49 confirmed) but not wired; P1.5 interface design
  exposes quote/milestone repositories without seeding production content.
- P1.5 repository interfaces were accepted 2026-12-30 (merged `cc4f519`): 18 interfaces, 23 Dart
  libraries, shared local-day contract, and no production Drift implementations yet. D-06/D-08
  are confirmed; their schema v2 migrations (`sleep_logs.recovery_feeling`, goal
  metric/lifecycle fields) and matching contracts were accepted and merged as `3f3fce4`. Schema
  v2 is current, with real v1->v2 migration tests; P1.12 dataset acceptance is merged as
  `9d3a18d` and remains unseeded.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 3

- **Task:** Record Phase 1 acceptance/checkpoint status for schema and CI tracking.
- **What I did:** Updated schema/status docs to schema v2 current after the accepted P1.9 migration
  merge `3f3fce4` and P1.12 dataset acceptance (`9d3a18d`; states `f6f2c89`). Recorded Phase 1
  checkpoint signed off 2026-12-30, Phase 2 authorized, initial Wave A dispatch P2.0/P2.10, and
  remaining P1.6 remote branch-protection gate. Latest signed review build remains `review-0104c92`;
  next signed review build is pending publication.
- **What I learned:** Schema v2 acceptance and P1.12 content acceptance are separate from seeding;
  no production tables are seeded and no stable release exists.
- **Mistake made:** None.
- **Lesson:** Keep schema version, migration tests, review-state labels, and remote-gate evidence
  separate in status docs; do not claim CI branch protection from repository files alone.

### 2026-12-30 — Session 2

- **Task:** Accept P1.4 schema review candidate.
- **What I did:** Merged the 34-table Drift schema, audit hardening (REPLACE protection, review
  metadata, indexes, snapshot), and 4 schema tests as `cd47a5d`; D-48 confirmed. P1.5 repository
  interfaces are next.
- **Lesson:** Keep generated schema, snapshot, sqlite_master assertions, and docs counts in sync.

### 2026-12-29 — Session 1

- **Task**: P1.6 / F-009 — CI, PR template, and branch-protection preparation.
- **What I did**: Added the CI workflow (Flutter 3.41.9, JDK 17, `flutter analyze` + `flutter test`,
  plus a release-APK manifest audit for `android.permission.INTERNET`), the PR template with the
  Feature/Bug and gate rules, and the branch-protection runbook. Locally verified the workflow YAML,
  lockfile enforcement, tests, and release manifest audit.
- **What I learned**: GitHub branch protection cannot be applied from repository files and needs
  repository-admin credentials; this session has no GitHub token and no push authorization.
  `flutter pub get --enforce-lockfile` works with the committed lockfile.
- **Mistake made**: None.
- **Lesson**: Treat CI-file preparation and remote protection as separate evidence items; do not
  mark P1.6 complete until both required checks are confirmed on the remote branches.

## Key Learnings (persistent, never rolled over)

- [L-001] WSL2 `kvm` group membership does not apply to the running session; HOST-1 requires a
  full `wsl --shutdown` from Windows and must be run by the Approver.
- [L-002] Flutter 3.41.9's Android contract is compileSdk/targetSdk 36, minSdk 24, AGP 8.11.1,
  Gradle 8.14, KGP 2.2.20, build-tools 35.0.0, platform 36, JDK 17. The handoff's SDK 34 pin is
  insufficient.
- [L-003] FVM 4.4.1 uses `.fvmrc` and `.fvm/flutter_sdk`; from outside a project use
  `fvm spawn 3.41.9 ...`. VS Code uses `dart.flutterSdkPath`, not `flutter.sdkPath`.
- [L-004] The current `.gitignore` is a Flutter-framework template and ignores `*.lock`, including
  `pubspec.lock` (B-002). Replace it in P1.0 and track the lockfile.
- [L-005] The active WSL shell may not source `~/.bashrc` for non-interactive workers; verify or
  pass the documented exports explicitly.
- [L-006] Raw profile data stays in gitignored `private/`; never add it to tests, fixtures, or CI.
- [L-007] No `android.permission.INTERNET`; inspect the merged manifest/APK before release.
- [L-008] Analytics uses stable source IDs and indexed explicit-action queries; local UI events
  require the D-24 local-only usage_events store (no content/notes, opt-in/disable/purge). Aggregates are
  never the source of truth.

## Entry template (required fields)

```markdown
### YYYY-MM-DD — Session N
- **Task**: <task ID + Feature/Bug ID>
- **What I did**: <brief, concrete>
- **What I learned**: <new observation>
- **Mistake made**: <required; write "None" if none>
- **Lesson**: <what to do differently; propose promotion if persistent>
```

## Rules

- Newest session first; maximum **50** entries; Key Learnings never roll over.
- `Mistake made` is mandatory.
- Do not edit `SKILLS.md`; propose promotions to the Planner.
- Record exact resolved versions and command evidence in PROGRESS/ENV after environment tasks.
- Never run host-destructive commands from inside WSL.

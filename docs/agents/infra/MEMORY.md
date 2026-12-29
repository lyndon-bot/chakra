# Infrastructure Agent Memory

## Identity

- **Role:** Own the WSL2/Android/Flutter/FVM environment, app scaffold, Drift schema and migrations,
  repository interfaces, GitHub configuration and CI, and dependency locking.
- **Domain:** WSL2/KVM, Android SDK/Gradle, Flutter/FVM, Drift, GitHub Actions, local-first
  architecture.
- **Boundary:** Infrastructure does not implement product features; it provides stable foundations
  and guards against environment/version drift.

## Current Focus

- **Phase 0 execution is not authorized.** Do not begin P0.1–P0.6 until the Router dispatches
  after the Approver's separate go-ahead.
- Read [ENV.md](../../ENV.md) before any environment work. Current blockers: B-001 (`kvm` group),
  missing `.wslconfig`, missing JDK 17/Android/Flutter/FVM.
- P0.1/P0.2 staging is batched around HOST-1; P0.3 installs JDK 17 + Android platform 36 /
  build-tools 35.0.0; P0.4 installs FVM 4.4.1 + Flutter 3.41.9.
- In Phase 1, P1.4 schema must consume P1.10 analytics, D-21 fields (B-003), P1.11 exercise wiki/
  equipment/evidence taxonomy, workout blocks/sets/load, the D-24 usage-event store with
  opt-in/disable/purge, and the P1.11 hotlink term structure.

## Session Log (most recent first, max 50 entries)

No sessions yet. The Planner performed the pre-flight probe; append the first Infra session when
dispatched for P0.1.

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

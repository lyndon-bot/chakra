# Infrastructure Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here.

## WSL2, KVM, and Android emulator

- Verify `/dev/kvm`, CPU virtualization flags, user `kvm` membership, and WSL version before
  installing large SDKs.
- `.wslconfig` belongs on the Windows host; use `nestedVirtualization=true`. A host restart is
  required to apply it.
- Never run `wsl --shutdown` from the active WSL session; HOST-1 is an Approver action.
- Fail fast: if `/dev/kvm` is inaccessible after HOST-1 or `emulator -accel-check` fails after the
  emulator package exists, stop and escalate to the Windows-host + ADB fallback.
- The WSL2 emulator runs through WSLg; keep the emulator log, and only install missing runtime
  libraries that the error names.
- Prefer a stable emulator/platform-tools channel; record exact revisions. Keep ADB versions equal
  if a cross-boundary fallback is ever activated.

## Android toolchain and Gradle

- Pin JDK 17 (`JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64`) even if JDK 21 exists on the host.
- Flutter 3.41.9 expects platform 36, build-tools 35.0.0, compileSdk/targetSdk 36, minSdk 24,
  AGP 8.11.1, Gradle 8.14, KGP 2.2.20. Do not mix an older SDK with a newer Flutter template.
- Use the current stable cmdline-tools (24.0) with an install layout that puts tools under
  `$ANDROID_HOME/cmdline-tools/latest`.
- Make exports available to worker shells; `.bashrc` alone may not affect non-interactive shells.
- Accept `[!]` for Android Studio and `[✗]` for Chrome/Linux tooling on this Android-only CLI build.
- Verify the AVD boot with `adb devices` and `sys.boot_completed=1`; keep a headless/software-GPU
  fallback in mind for graphics issues.

## Flutter/FVM

- FVM 4.4.1 with Flutter 3.41.9 is the version lock. Use `.fvmrc` in the app and ignore `.fvm/`.
- Before a project exists, `fvm spawn 3.41.9 <flutter-command>` runs the pinned SDK.
- Inside the project, `fvm use 3.41.9`, `fvm flutter`, and `fvm dart` are canonical.
- VS Code setting is `dart.flutterSdkPath` pointing at FVM's SDK symlink; FVM can update it
  automatically.
- Never auto-upgrade Flutter/AGP/Gradle/KGP/Dart within v1.0; coordinate upgrades through a Bug and
  Approver approval.

## Project scaffold and repository hygiene

- Create the production app scaffold at the repo root only after Phase 0 sign-off and D-03.
- Replace the framework `.gitignore` with the Flutter app template; keep `/private/` ignored;
  commit `pubspec.lock` for the app.
- Keep `.fvmrc` and `.vscode/settings.json` (FVM-managed) tracked; keep `.fvm/` untracked.
- `main` is release-only, `develop` is integration, and only the Approver merges protected branches.
- Branch protection, PR template, and CI must enforce the Feature/Bug reference rule.
- CI pins Flutter 3.41.9 and JDK 17 and runs `flutter analyze` and `flutter test`.

## Drift and data layer

- Schema is versioned with explicit migrations from day one; never lose user data on upgrade.
- Use proper columns, constraints, indexes, and a clear aggregate-root/DAO boundary.
- Repository interfaces express domain needs, not raw SQL leakage.
- `zen_transactions` is append-only; enforce a no-negative-balance invariant at the domain/DB
  boundary.
- Timestamps must support an explicit local-day rule; do not rely on naive local-time arithmetic.
- Data-layer test skeleton uses in-memory Drift (`NativeDatabase.memory()`); migration tests must
  exercise real schema versions.
- Tests generate synthetic data; no raw personal logs.

## Analytics data foundation

- Analytics reads explicit-action tables. Local navigation/screen events are approved under
  D-19/D-24 and require a local-only `usage_events` store (screen ID/time; no notes/inputs/content,
  no network/third party, opt-in/disable/purge). No other tracking/telemetry system.
- Ensure stable source row IDs/timestamps and indexes for local-day/week/window queries; expose
  provenance joins.
- Review P1.10's schema delta before finalizing P1.4. Add D-21 fields for strength volume
  (sets/reps/load) and nutrition quality (fiber/protein-source/water); P1.4 must not ship
  placeholders. Track any blocked field in BUGS/RISK.
- Support imported-history origin flags (if PF-004 approved) so analytics can exclude/mark it.
- Add the exercise wiki/equipment/evidence/citation/hotlink-term structures from P1.11; P1.12
  supplies content. Add workout-block, block-item, and per-set log tables per PF-009/D-27.
- Ensure classification is normalized: exercise class is an exercise property; block type is a
  workout structure. Do not store compound/isolation in the block-type column.
- Training-load fields carry explicit units (kg/lb); body weight is a separate trending concept.
- Support locale-keyed wiki content and aliases with explicit fallback; keep citations independent
  of locale. Hotlink lookup uses stable canonical IDs.
- Define cache invalidation on insert/update/delete; aggregates are derived, never authoritative.
  Purging usage events must remove their analytics context and references.
- Avoid O(full-history) query paths on UI screens; bound windows and test synthetic large histories.
- Record schema decisions in `docs/SCHEMA.md`; no raw personal seed data in migrations/tests.

## Security and privacy

- No `INTERNET` permission and no runtime network calls. Audit dependencies for merged permissions.
- No cloud, no remote telemetry, no third-party analytics, no accounts. Local UI events are
  allowed only under D-24 with opt-in/disable/purge. `shared_preferences` is for small preferences,
  never the ledger.
- Never commit keystores, tokens, raw health data, or CI secrets. The D-39 approved public starter JSON is the sole raw-profile exception.
- If an optional Health Connect or other plugin would add permissions/network libraries, stop and
  get separate approval; v1.0 defers it.

## Profile normalization spike (P1.7)

- Treat source PDF as untrusted data; reconcile counts, preserve provenance, flag ambiguity.
- Map to canonical exercises/24 muscle groups from the Exercise Scientist with confidence flags; do
  not infer missing units or dates.
- Keep normalized seed/files local; only aggregates in tracked docs.
- No automatic economy/milestone effects from imported history.

## Open-source skill references (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills

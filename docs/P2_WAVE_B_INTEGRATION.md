# Phase 2 Wave B — Integration Test Branch Report

**Branch:** `test/integration-phase-2-wave-b` (throwaway integration branch based on `develop` at
`15169a7`)  
**Date:** 2026-12-30 (America/Mexico_City)  
**Status:** **Integration verification complete for the combined Wave B product.** This is **not**
Phase 3 sign-off; the feature branches remain **unmerged to `develop`** and nothing was pushed. No
release build, production profile seeding, schema/migration, permission, network, or new dependency
change was made.  
**Scope:** Merge P2.4, P2.5, P2.6, and P2.7 into one test branch; implement a production Drift
`AnalyticsSourceRepository` and approved domain-output composition; wire the production Home/Profile
UI to avatar, Zen Coin/scoreboard, milestone/quote, and chart modules; connect source-event hooks
through the services' public seams; add integration coverage; and verify analysis/tests.

---

## 1. Merged branches and commits

Merged in dependency order with `--no-ff` merge commits:

| Order | Feature branch | Feature commit | Merge commit | Notes |
|---|---|---|---|---|
| 1 | `feature/monkey-avatar` (P2.4 / F-001) | `8e17f02` | `db5430c` | Avatar domain/calculator, P2.10 adapters, `monkey_state` repository, layered UI; clean merge |
| 2 | `feature/economy-scoreboard` (P2.5 / F-005) | `8eefd49` | `d166c44` | Economy rules/service/observer, Drift ledger repository, scoreboard UI; `MEMORY.md` conflict resolved |
| 3 | `feature/milestones-quotes` (P2.6 / F-006) | `7ea7d1b` | `8d1a0a0` | Approved-quote seeder/repository, milestone domain/service/source reader, Zen Awakening UI; `MEMORY.md` conflict resolved |
| 4 | `feature/charts` (P2.7 / F-007) | `8b6ede2` | `63ea76c` | Heatmap/radar/trend/comparison charts, dashboard loader, `fl_chart: ^1.3.2`; `MEMORY.md` conflict resolved |

- All four branches were single feature commits on top of the Wave A checkpoint (`15169a7`). Every
  feature's production files, tests, and docs were preserved.
- Only `docs/agents/coder/MEMORY.md` conflicted. All session history and learnings were kept:
  P2.4/P2.5/P2.6/P2.7 entries are labeled Sessions `4a`–`4d`; the P2.5 learning stays `L-015`, P2.6
  `L-016`, and P2.7 `L-017`.
- The P2.7 `pubspec.yaml`/`pubspec.lock` addition merged cleanly (no dependency conflict). Its only
  additions are `fl_chart 1.3.2` and transitive `equatable 3.0.0`; no Android permission or network
  path was added.
- No unexpected unrelated feature work was found in the branch diffs.

## 2. Production analytics adapter and domain outputs

### `DriftAnalyticsSourceRepository` (`lib/data/repositories/drift_analytics_source_repository.dart`)

Production read-only implementation of the accepted P1.5 `AnalyticsSourceRepository` over existing
schema v2 tables. No schema, migration, generated Drift, or analytics cache/table change:

- Maps `workout_logs`, `workout_set_logs` (completed-only by default; optional
  `includeIncomplete`), `meal_logs`, `sleep_logs`, `water_logs`, `goals`, `zen_transactions`,
  `user_profiles`, and consent-gated `usage_events` to the typed analytics source rows with stable
  IDs, captured local dates, origin labels, and UTC timestamps.
- Notes, profile names/heights, body weight, and other non-analytics content are not exposed.
  Imported rows remain labelled for the engine's manual-origin exclusion/counting.
- `readUsageContext` and usage-event provenance are gated by the current profile's
  `usage_events_opt_in`; disabling/purging yields empty context and missing usage refs.
- `resolveProvenance` resolves all eight ref types, reports deleted/unauthorised rows as missing,
  and leaves the engine to drop them.
- `invalidations` maps Drift table updates onto the P2.10 invalidation enum (with
  `inserted`/`updated`/`deleted` kinds and the injected clock's `observedAtUtc`). It is an
  observer signal only; no metric/window/coverage formula is computed here.
- The adapter never writes, seeds, or computes metrics.

### `ZenAnalyticsDomainOutputs` (`lib/data/repositories/zen_analytics_domain_outputs.dart`)

Composition of approved domain outputs for `AnalyticsEngine`:

- D-07 balance/scoreboard delegated to `EconomyRepository.readBalance` /
  `readScoreboard` (sum-based ledger and scoreboard rules remain in the P2.5 domain).
- D-06 avatar state and canonical exercise taxonomy mappings delegated to the P2.4
  `AvatarAnalyticsDomainOutputs` over persisted `monkey_state` and
  `ExerciseTaxonomyRepository`.
- D-08 recovery uses the engine's default stored `sleep_logs.recovery_score` consumption.
- **P2.8 goals-domain progress remains unimplemented**, so `readActiveGoal` keeps the default
  `null`; `M-GOAL-01` therefore returns an honest `no_goal`/`source_unreadable` state rather than
  invented progress. Goal rows are readable from the source adapter for future P2.8 wiring.

## 3. Production wiring

### Bootstrap (`lib/main.dart`)

`main` is now async and constructs one shared `ZenMonkeyIntegrations` bundle over the existing
database, local-day service, repositories, and `AssetExerciseDataSource`. Before `runApp` it
performs the documented **explicit local quote-library seeding** (`DriftQuoteLibrarySeeder` with
the accepted `assets/data/quotes.json`); seeding validates the whole approved P1.8 library and
preserves unlock/spending state. A seed failure does not block boot; the Zen Awakening view keeps
its honest local empty/error state and the P1.8 legal/credit/Spanish gate notices. No profile,
starter, or import history is seeded; no network or new permission is introduced.

### `ZenMonkeyIntegrations` (`lib/app/zen_monkey_integrations.dart`)

Single construction point for the Wave B graph: analytics source adapter, `AnalyticsEngine`,
`ZenAnalyticsDomainOutputs`, `AvatarDomainService` + metric-reader adapter, `DriftAvatarStateRepository`,
`DriftEconomyRepository`, `ZenEconomyService`, `ZenEconomyObserver`, `DriftQuoteRepository`,
`DriftMilestoneRepository`/source reader, `MilestoneTriggerService`, `SleepRecoveryService`, and
`ProductionSourceCoordinator`. It exposes `seedApprovedQuotes()`, `start()`, `refresh()`, and
`dispose()`.

### App lifecycle and shell

- `ZenMonkeyApp` is now a `StatefulWidget` host that starts the integration bundle, refreshes it on
  app resume, and disposes it on teardown. It passes the bundle through the profile gate to
  `AppShell`; all existing onboarding/profile/settings/consent/reset flows are retained.
- **Home tab** (`lib/app/home_page.dart`) replaces the P2.0 placeholder with:
  1. the P2.4 `MonkeyAvatarModuleView` (streaming the persisted avatar state, with refresh);
  2. the P2.5 `EconomyModuleView` (balance, lifetime earned/spent, day streak, completed practice,
     rules, recent ledger, retroactive spending control) embedded in the Home scroll;
  3. the P2.7 `ChartsModuleView` (M-WRK-03 muscle-group heatmap with canonical body areas/24 groups,
     M-AV-01 four-dimension radar, weekly trend, monthly comparison). The host reloads chart data
     after analytics-source invalidations.
- **Profile tab** keeps the profile summary and settings entry and appends the P2.6
  `MilestonesQuotesView` (milestone unlock cards, localized quote/commentary, attribution/license/
  provenance, open legal/credit/Spanish gate notice).
- `EconomyModuleView` and `MilestonesQuotesView` gained an optional `embedded` flag (default
  `false`) so they can render inside a host scroll without a nested scroll view or page padding;
  standalone pages/tests are unchanged.
- Owner-required visibility is therefore direct in the production UI: **Zen Coin points/scoreboard
  and muscle-group visualizations are on the default Home tab**, the avatar is on Home, and
  milestones/quotes are on Profile. Bottom-tab navigation remains the accessible primary
  navigation; section headings and controls keep semantics/labels and 48 dp targets.
- No review-code import, no schema change, no new permissions, no network, no new dependencies
  beyond P2.7's merged `fl_chart`.

## 4. Source-event hooks

`ProductionSourceCoordinator` (`lib/app/production_source_coordinator.dart`) observes Drift table
updates for source tables (`user_profiles`, `workout_plans`, `workout_logs`, `workout_set_logs`,
`meal_logs`, `sleep_logs`, `water_logs`) and invokes approved public seams:

- **Economy / points / streak:** calls `ZenEconomyService.reconcileCurrentWeek()` (and starts the
  P2.5 `ZenEconomyObserver`) on source/profile changes, so explicit manual workout sessions with
  completed sets + effort, 3+-color meals, sleep-target nights, hydration-target days, and the
  weekly attendance/blind-spot bonuses earn through the existing idempotent `source_event_id` keys.
  Set-only workout edits are covered by the table listener even when the parent session row is not
  updated. No reward can be duplicated; no imported row is rewarded.
- **Milestones:** calls `MilestoneTriggerService.handleSourceEvent(...)` on each source change
  batch (one new milestone at most per call; durable unique milestone keys remain the guard).
  Milestone/quote sources stay read-only for imported/starter history (default D-09 exclusion
  unchanged).
- **Avatar:** recomputes `AvatarDomainService` after qualifying source/target changes; explicit
  delete batches pass `evidenceRemoved: true` so D-06 clears a confirmed stage when supporting
  evidence is deleted. A rolling-7 `SleepRecoveryService.reconcileScoresFromStoredProfile` runs
  before avatar recompute on open/resume and profile target changes. (The P2.3 sleep editor already
  computes the recovery cache on write; the coordinator intentionally does not react to the
  recovery-cache write itself, avoiding a self-trigger loop.)
- App open/resume performs one initial economy reconcile, rolling-7 recovery reconcile, avatar
  recompute, and milestone trigger. A failed hook is best-effort and never blocks source logging or
  navigation.

**Remaining hook limits (honest):** reconciliation covers the current Monday–Sunday local week for
economy rewards, consistent with P2.5's observer; historical/past-week rows are not retroactively
reconciled automatically. Avatar evidence clearing is triggered by table deletes (an edit that
removes evidence without deleting a row recomputes normally and may retain a stage under D-06's
ordinary-gap rule). Milestone source-event tokens are session-level dedupe only; milestone keys are
the durable guard. Retroactive-backdating UI gating remains unimplemented (the P2.5 control records
the 10-coin/2-per-week fee only).

## 5. Tests and analysis

Commands run from the worktree with `/home/lyn-bot/fvm/bin/fvm`:

```text
fvm flutter analyze
fvm flutter test
```

Results:

- **`fvm flutter analyze` — No issues found.**
- **Full `fvm flutter test` — 473 tests passed** (468 merged-feature baseline + 5 new integration/
  adapter tests; no skips, deletions, or suppressions).

New test files:

- `test/p2_wave_b_integration_test.dart` (3 tests):
  1. **Home visibility/navigation:** production Home shows avatar, Zen Coin scoreboard (balance 40,
     streak 1 in the seeded scenario, with rendering of the full scoreboard), and the P2.7 muscle
     heatmap with target group legend after two seeded manual strength sessions.
  2. **Profile visibility/navigation:** Profile shows the P2.6 Zen Awakening section, milestone
     card, quote text, gate notice, and gate summary after a seeded milestone; tabs navigate
     Home ↔ Profile ↔ Training.
  3. **Source-event hooks:** starting the coordinator and logging a manual 3-color meal awards the
     one-time +5 ledger entry through `ZenEconomyService`; inserting 100 manual workouts unlocks
     the `hundred_cumulative_workouts` milestone linked to `Q-033` after quote seeding.
- `test/drift_analytics_source_repository_test.dart` (2 tests): schema-v2 source mapping/origin/
  goals/ledger/profile/consent-gated usage/provenance, and `ZenAnalyticsDomainOutputs` delegation
  for economy balance/scoreboard plus persisted avatar state (and null goal progress).

Existing test updates (coverage retained, assertions moved from the removed Home placeholder):

- `test/widget_test.dart` and `test/p2_integration_test.dart` inject `ZenMonkeyIntegrations` and
  assert the integrated Home dashboard keys. `test/p2_integration_test.dart` no longer closes the
  in-memory Drift database in fake-async `tearDown` because the live shell's Drift stream-query
  caches can block close; the test process releases it. All original navigation, write, shared-
  profile, onboarding, settings, consent, and reset cases remain.

## 6. Known gaps and follow-ups

- **P2.8 goals** are not implemented: no production goals repository/domain/UI; M-GOAL-01 stays
  honest (`no_goal`/`source_unreadable`). **P2.11** insight cards/weekly recap UI is still
  unimplemented; the engine and weekly-recap selection are available.
- **P2.12** wiki UI/seeding, **P2.13** blocks UI, and **P2.9/F-014** import remain out of scope
  (D-09 import inactive).
- **Imported/starter exclusion remains the default** for economy rewards, streaks, milestones,
  avatar, and metrics. The later owner-authorized private-journal import (rewards/streaks allowed)
  is **not implemented**; the documented `ZenEconomyService.recordWorkoutCompletion` seam and a
  future dedicated provenance-aware import batch path are the extension points, and the P2.6
  source reader must gain an explicit owner-approved import seam if that exception is later
  required.
- **Tap-a-body / muscle-image exercise filtering** is **not implemented**; P2.7 currently uses the
  canonical 24-group/body-area heat grid because the 63-region body-atlas mapping awaits Design
  approval. The taxonomy/group IDs and `ExerciseTaxonomyRepository` mapping are the extension
  points for the owner's filtering follow-up.
- P1.8 legal/Perseus CC BY-SA/commercial authorization, release credits, and Spanish localization
  review gates remain open; quote cards display the gate notice and never claim final approval.
  UI chrome is English-only; quote text/commentary supports EN/ES with fallback.
- No APK/emulator/release verification, no push, and no merge into `develop` were performed.

## 7. Branch state

- `develop` is unchanged at `15169a7` (contains merged Phase 2 Wave A).
- Wave B integration commits are on `test/integration-phase-2-wave-b` only:
  merge commits `db5430c`, `d166c44`, `8d1a0a0`, `63ea76c`, plus the integration commit. All four
  feature branches remain **unmerged** into `develop`.
- Nothing was pushed. This branch must not be merged into `develop` without the normal Phase 3
  review/checkpoint process.

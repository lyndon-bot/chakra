# Phase 2 Wave A — Integration Test Branch Report

**Branch:** `test/integration-phase-2` (throwaway integration branch based on `develop` at the
Phase 1 acceptance checkpoint `91b0661`)  
**Date:** 2026-12-30 (America/Mexico_City)  
**Status:** **Integration verification complete for the combined product.** This is **not** Phase 3
sign-off; the feature branches remain **unmerged to `develop`** and nothing was pushed. No release
or production seeding was performed.  
**Scope:** Merge P2.0, P2.1, P2.2, P2.3, and P2.10 into one test branch, wire the production shell
to the P2.1–P2.3 modules, and verify the combined product with analysis, tests, and integration
coverage.

---

## 1. Merged branches and commits

Merged in dependency order with `--no-ff` merge commits:

| Order | Feature branch | Feature commit | Merge commit | Notes |
|---|---|---|---|---|
| 1 | `feature/profile-onboarding` (P2.0 / F-012) | `bec511d` | `909bfd7` | Production app shell, profile/onboarding/settings, Drift profile + usage-event repositories |
| 2 | `feature/workout-module` (P2.1 / F-002) | `3fec94f` | `1d656da` | Workout module, exercise reference data, plan/session repositories; `MEMORY.md` conflict resolved |
| 3 | `feature/nutrition-module` (P2.2 / F-003) | `d44951a` | `c75ca4a` | Nutrition module, meal repository/domain; `MEMORY.md` conflict resolved |
| 4 | `feature/sleep-water` (P2.3 / F-004 + F-011) | `2768da8` | `6473252` | Sleep/recovery + hydration module, repositories/domain; `MEMORY.md` conflict resolved |
| 5 | `feature/analytics-engine` (P2.10 / F-015) | `0df6cab` | `1e85166` | Pure local analytics engine; clean merge |

All five feature branches are single commits directly on top of `91b0661`. They remain unmerged to
`develop` (`develop` is unchanged at `91b0661`). No unexpected unrelated feature work was found in
any branch diff; all merged files were within the documented feature scopes. P2.10's only
non-analytics file change was its documented `docs/agents/analyst/MEMORY.md` update, which merged
cleanly.

## 2. Conflicts resolved

Only `docs/agents/coder/MEMORY.md` conflicted (at the P2.1, P2.2, and P2.3 merges); no production
or test code conflicted and no files were dropped.

- **P2.1 conflict:** both branches added a `2026-12-30 — Session 2` entry. Both entries were kept
  and labeled `Session 2a (P2.0)` and `Session 2b (P2.1)`.
- **P2.2 conflict:** kept both prior entries and added the nutrition entry as
  `Session 2c (P2.2)`.
- **P2.3 conflict:** kept all prior entries and added the sleep/water entry as
  `Session 2d (P2.3)`. The overlapping `L-012` Key Learning was resolved by keeping the nutrition
  L-012/L-013 entries and renumbering the sleep/water Drift-widget-test guidance as `L-014`.
- **P2.10:** clean merge; no conflicts.

All session history, lessons, and learnings from every branch were preserved.

## 3. Shell wiring

**Production entry point (`lib/main.dart`)** now constructs and injects, over the shared
`AppDatabase.open()` and one shared `DeviceLocalDayService`:

- `DriftProfileRepository` and `DriftUsageEventRepository` (with the existing five-tab
  `AppScreens.allowed` allowlist);
- one shared `AssetExerciseDataSource` as the approved exercise library, taxonomy repository, and
  structural reference catalog;
- `DriftWorkoutPlanRepository` and `DriftWorkoutSessionRepository` using the shared local-day
  service and exercise reference catalog;
- `DriftMealRepository`;
- `DriftSleepRepository` and `DriftHydrationRepository`;
- the profile reset capability and the saved-timezone callback.

**`ZenMonkeyApp` / `AppShell`** accept the module repositories and render:

| Tab | Widget |
|---|---|
| Home | Existing P2.0 placeholder (unchanged) |
| Training | `WorkoutModulePage` with the injected exercise library/taxonomy, plan/session repositories, and shared local-day service |
| Nutrition | `NutritionModulePage` with the injected meal repository and shared local-day service |
| Wellbeing | `SleepWaterModuleView` with the injected sleep/hydration repositories, profile repository, and shared local-day service |
| Profile | Existing P2.0 `ProfilePage`; settings, consent, reset, and timezone sync are unchanged |

- The shared profile is read by the sleep/water module through the injected `ProfileRepository`, so
  saved sleep/water targets and cup volume update the Wellbeing tab without restarting the app.
- `SleepWaterModuleView` is embedded directly (no nested `Scaffold`/app bar); module-owned detail
  routes (exercise detail, plan editor, session/set editor, meal editor, sleep editor) push
  normally inside the shell navigator.
- Optional `workoutVocabulary` / `workoutCatalog` parameters were added to `ZenMonkeyApp` and
  `AppShell` solely to forward P2.1's documented preloaded-content injection seam. Production
  passes `null` and the module loads the approved local assets lazily as designed; tests pass
  preloaded content to avoid `rootBundle` I/O in fake async.
- **Consent behavior is unchanged:** screen views are still recorded only for the five shell tabs
  and only when the user opts in; disable-and-purge and the profile-required rule are untouched.
  Internal module screens are not recorded (they are not in the allowlist).
- **No schema, migration, generated Drift, `pubspec`, asset, permission, or review-code changes**
  were made. No network/INTERNET path was added. No economy, coin, reward, or analytics-widget
  formula was added.
- **P2.10 analytics engine is available but not instantiated in the shell.** Its pure engine and
  registry remain importable; there is still no production `AnalyticsSourceRepository`/domain
  adapter implementation, and insight cards/weekly recap UI belong to P2.11/P2.7. No insight
  cards, charts, or widgets were created.

## 4. Tests and analysis

Commands run from the integration worktree with `/home/lyn-bot/fvm/bin/fvm`:

```text
fvm flutter analyze
fvm flutter test
```

Results:

- **Merged baseline (before shell wiring):** `flutter analyze` — no issues; full `flutter test` —
  **290 tests passed**.
- **Final integrated branch:** `flutter analyze` — **No issues found**; full `flutter test` —
  **293 tests passed** across all 36 test files.
- No tests were skipped, deleted, or hidden; no unrelated failures were suppressed.

Integration coverage added/adjusted:

- `test/widget_test.dart` now constructs the full combined app (all repositories + preloaded
  workout content) and asserts the Training tab shows the real workout module rather than the old
  placeholder. All existing onboarding/profile/settings/consent/reset coverage is retained.
- `test/p2_integration_test.dart` adds **3** integration tests:
  1. **Navigation smoke:** combined shell navigates Home → Training → Nutrition → Wellbeing and
     shows each module's empty states (`New plan`/`Plans`/`Library`/`Log`, `Meal colors` +
     `Add meal`, `Sleep & water` + `Log a night` + hydration target/progress), with no exceptions.
  2. **Repository initialization and writes:** seeded plan, meal, sleep, and water rows created
     through the injected Drift repositories appear in the corresponding tabs; saving a meal and
     one-tap hydration write through the injected repositories (verified against the shared
     in-memory database).
  3. **Shared profile flow:** editing sleep/water targets and cup volume in Profile & settings
     updates the values displayed by the Wellbeing module.

## 5. Known limitations and remaining gaps

The combined product is verified as an integration, not as a complete Phase 2/Phase 3 release:

- **P2.5 rewards/economy:** no Zen Coin ledger entries, workout/meal/sleep/hydration reward
  triggers, streaks, milestones, or spending are wired. Modules only store source rows.
- **P2.11 insights/weekly recap:** no insight cards, weekly recap UI, contributor views, charts,
  or localized copy-key text. P2.10's engine and data selection remain available for later UI.
- **P2.12 wiki UI/seeding:** no full exercise wiki search/filter UI, evidence-grade badges, claim
  sheets, citations, term hotlinks, or production wiki/glossary seeding. P2.1 seeds only structural
  reference rows on demand and reads approved prose/terms from accepted assets.
- **P2.13 workout structures:** straight-set plan creation/logging is wired; superset/circuit
  block editing UX, round-index controls, rest timers, and the related planned-set logging UI are
  not built. Repositories/validation support those structures for future work.
- **P2.10 production adapters:** the analytics engine is not wired to a production
  `AnalyticsSourceRepository` or domain-output adapters (economy, avatar, goals, exercise mapping);
  callers must recompute on invalidation; no analytics cache or analytics tables exist.
- **Other planned work remains out of scope:** P2.4 avatar/Zen Stability, P2.6 milestones/quotes,
  P2.8 goals, P2.9/F-014 import (deferred by D-09), and profile-history import. The Home tab remains
  the P2.0 placeholder, and the shell usage-event allowlist still records only the five top-level
  tabs.
- **Module-specific limits carried forward:** English inline copy in P2.2/P2.3 (P2.1 defaults to
  English with approved EN/ES term labels), local/UTC timezone tokens only, sleep recovery cache
  reconciliation limited to the module's visible rolling-7 window, hydration one-tap append only,
  and profile reset intentionally retains logged health rows.
- **No release verification:** no APK/profile build, emulator run, seeding, or push was performed
  for this integration branch.

## 6. Branch state

- `develop` is unchanged at `91b0661`.
- All five feature branches remain **unmerged** into `develop`; their commits are reachable only
  from `test/integration-phase-2` and the feature branches themselves.
- Nothing was pushed. This branch must not be merged into `develop` without the normal Phase 3
  review/checkpoint process.

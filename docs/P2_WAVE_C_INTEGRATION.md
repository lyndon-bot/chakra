# Phase 2 Wave C — Integration Test Branch Report

**Branch:** `test/integration-phase-2-wave-c` (throwaway integration branch based on `develop` at
`e4268b3`, which contains Phase 2 Waves A/B)  
**Date:** 2026-12-30 (America/Mexico_City)  
**Status:** **Integration verification complete for the combined Wave C product (P2.14, P2.15,
P2.8, P2.11, P2.13, and the final P2.12 wiki UI).** This is **not** Phase 3 sign-off; feature
branches remain **unmerged to `develop`** and nothing was pushed. No release build, production
profile seeding, schema/migration, permission, network, or dependency change was made.  
**Scope:** Merge the six Wave C feature branches, resolve conflicts, wire every feature into the
production app, add integration coverage, and verify analysis and the full test suite.

---

## 1. Merged branches and commits

Merged in dependency order with `--no-ff` merge commits:

| Order | Feature branch | Feature commit | Merge commit | Notes |
|---|---|---|---|---|
| 1 | `feature/owner-journal-import` (P2.14 / D-50) | `29f5435` | `908fe7e` | Owner journal parser/mapper/importer/UI, Profile settings entry, production importer wiring; clean merge |
| 2 | `feature/body-image-search` (P2.15 / F-018 ext.) | `d81fef0` | `f787863` | Tap-a-muscle visual filter, affected-muscle detail map; `MEMORY.md`/`PLAN.md` conflicts resolved by preserving both |
| 3 | `feature/goals` (P2.8 / F-013) | `30bb86e` | `91053f2` | Drift goals repository, D-08 domain, M-GOAL-01 adapter, Home goals section; `MEMORY.md` conflict resolved |
| 4 | `feature/insights-ui` (P2.11 / F-016) | `8cdcc43` | `e9145a9` | Insight cards, weekly recap, contributor sheet; `home_page.dart`/`MEMORY.md` conflicts resolved |
| 5 | `feature/workout-structures` (P2.13 / F-019) | `bac4130` | `ad6aef3` | Straight/superset/circuit builder, round logging, load/RPE; `MEMORY.md` conflict resolved |
| 6 | `feature/exercise-wiki` (P2.12 / F-018) | `c4da6e5` | `3541181` | Exercise/muscle/term wiki UI, hotlinks, evidence badges, glossary, heatmap group sheets; conflicts in `exercise_library_page.dart`, `app_shell.dart`, `home_page.dart`, `MEMORY.md` resolved |

All feature docs, tests, and production files were preserved. `docs/agents/coder/MEMORY.md`
sessions were labeled `6a`–`6f` (P2.14, P2.15, P2.8, P2.11, P2.13, P2.12) with learnings `L-018`–
`L-024`; prior Wave A/B history remains intact. The P2.12 branch was requested after the first five
merges and added to the same integration branch before final verification.

## 2. Conflict resolutions

- **`lib/app/home_page.dart`:** Combined imports, constructor parameters, and fields for P2.8
  goals, P2.11 insights (weekly recap/cards), and P2.12 wiki (`exerciseWiki` passed to the P2.7
  charts for heatmap group sheets). All Home sections remain in one scroll: avatar, economy
  scoreboard, goals, charts/heatmap, weekly recap, insight cards.
- **`lib/app/app_shell.dart`:** Passed both P2.8 goal repository/service and P2.12 wiki repository
  to Home, and the wiki repository to the Training module, while retaining the P2.14 owner import
  entry passed to Profile settings and all P2.0–P2.3 module wiring.
- **`lib/features/workout/exercise_library_page.dart`:** Merged P2.15's muscle-image search
  (result count, `Search by muscle` button, active muscle-filter chip/clear, no-match states,
  StreamBuilder results, affected-muscle detail map) with P2.12's wiki library intro, Glossary
  button, icon/family-colored filter chips, per-card wiki entry button, and detail wiki
  section/sheets. The merged browser keeps P2.15's query/filter semantics and P2.12's optional
  `wikiRepository` path, plus both P2.1 filter/search flows.
- **`lib/app/zen_monkey_app.dart`, `lib/main.dart`, `lib/features/workout/workout_module_page.dart`,
  `lib/features/workout/workout_vocabulary.dart`, charts files:** Merged cleanly; P2.12's optional
  wiki wiring and P2.15/P2.13/P2.14 additions are all present.
- **`docs/agents/coder/MEMORY.md` / `docs/PLAN.md`:** Preserved all entries and rows from every
  branch; session/learning numbers de-duplicated.

No schema, migration, generated Drift, asset, permission, network, or dependency change was needed.

## 3. Production wiring verified

- **Home:** avatar, Zen Coin points/scoreboard, goals (active goal, editor, weekly/monthly
  summaries), muscle heatmap/charts (with P2.12 group wiki sheets), weekly recap, and insight
  cards are all present/reachable. `ZenMonkeyIntegrations` constructs the shared goal graph,
  P2.10 engine/domain outputs, economy/avatar/milestone graph, and P2.14 owner importer; `main`
  constructs the P2.12 `AssetExerciseWikiRepository` over the shared approved exercise source.
- **Profile/Settings:** `Edit profile & settings` → `Owner history import` opens the P2.14 page.
  The production `OwnerJournalImporter` uses the existing `ZenEconomyService.recordWorkoutCompletion`
  seam with stable `owner_import:session|inferred:<date>` keys, so imported dated sessions earn
  D-50 workout rewards and count in the ledger-derived streak. Default ordinary imported/starter
  exclusion remains unchanged (processors skip `origin=imported`; weekly attendance/blind-spot
  bonuses, milestones, avatar, and analytics stay manual-only). No private profile file is
  committed or test-copied; tests use the synthetic fixture only.
- **Training/Library:** Body-image muscle filtering and the affected-muscle body map are present
  in the production Training library/detail alongside P2.12 wiki entry/glossary/muscle sheets.
  Straight/superset/circuit plan builder and per-position round session logging are wired through
  the existing Training module; P2.1 straight-set flows and keys remain compatible.
- **Existing flows:** P2.4/P2.5/P2.6/P2.7 and P2.0–P2.3 shell/module flows remain wired; the
  coordinator continues source-event reconciliation for economy/streaks, goals, avatar,
  recovery, and milestones.

## 4. Tests and analysis

Commands from the worktree with `/home/lyn-bot/fvm/bin/fvm`:

```text
fvm flutter analyze
fvm flutter test
```

Results on the final integrated tree:

- **`fvm flutter analyze` — No issues found.**
- **Full `fvm flutter test` — 615 tests passed** (no skips, deletions, or suppressions).

New integration test file `test/p2_wave_c_integration_test.dart` (5 tests):

1. **Home Wave C sections:** production Home shows avatar, economy, goals, charts, weekly recap,
   and insights sections; an active hydration goal renders progress and its editor is reachable.
2. **Owner import D-50 source hook:** production importer imports the synthetic fixture (4 dated
   sessions, 4 rewards), yields balance 80 and streak 3; an ordinary imported session and weekly
   reconciliation still skip imported history without double-awarding.
3. **Profile owner import reachability:** Profile → Settings → Owner history import opens the
   owner import page with the choose-file control.
4. **Training body-image search + affected-muscle map:** production library shows result count,
   wiki intro/glossary, opens the muscle sheet, filters by Chest, clears, finds a mapped exercise,
   and shows the affected-muscle body map plus wiki detail section.
5. **Training structured blocks:** production plan builder exposes straight/superset/circuit
   controls, saves a 2-round superset, opens the plan session, and logs a round-0 completed set
   with the expected round index.

All existing feature/integration/widget tests (including P2.12 wiki repository/UI/hotlink suites)
remain in the full run.

## 5. Known gaps and follow-ups

- **P2.12 wiki production seeding and runtime search/hotlink expansion:** the UI reads approved
  local assets directly; production wiki table seeding and additional search/hotlink surfaces
  remain follow-ups. Exact 63-region visual-ID mapping is still pending; group-level art is used
  and `lower-back`, `ribs`, and `serratus` are reported as pending body layers.
- **Training library small-height layout:** the combined P2.12 wiki intro + P2.15 visual-search
  header + P2.1 filter rows can overflow a ~600 dp tall embedded Training viewport (test surface
  was raised to 900×1400 for the new library integration test); responsive/collapsible header
  work is a follow-up.
- **Owner import path:** the real platform file picker and device-side handling were not
  exercised in widget tests (synthetic picker tests cover the flow); no private owner file is
  committed or read by tests. Importing does not undo/update historical sessions, and the D-50
  exception intentionally excludes weekly/blind-spot bonuses, milestones, avatar, analytics, and
  weekly reconciliation effects.
- **P1.8 legal/Perseus CC BY-SA/commercial authorization, release credits, and Spanish
  localization review gates remain open.** Quote cards keep the gate notice; wiki citation
  browser hand-off remains a local copy/Uri affordance with no network.
- **P2.9/F-014 general runtime history import remains deferred by D-09** (only the explicit
  owner-scoped P2.14 path is active under D-50). No production data/profile/quote/starter seeding
  beyond the existing approved P1.8 quote seeding.
- No APK/emulator/release verification, no push, and no merge into `develop` were performed.

## 6. Branch state

- `develop` is unchanged at `e4268b3` (Phase 2 Waves A/B integrated).
- Wave C integration commits are on `test/integration-phase-2-wave-c` only: merge commits
  `908fe7e`, `f787863`, `91053f2`, `e9145a9`, `ad6aef3`, `3541181`, plus the integration commit.
- All six feature branches remain **unmerged** into `develop`; nothing was pushed. This branch
  must not be merged into `develop` without the normal Phase 3 review/checkpoint process.

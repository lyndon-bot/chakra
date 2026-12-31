# Coder Agent Memory

## Identity

- **Role:** Implement business logic, UI components, state management, and data access for the
  Zen Monkey app; build the runnable APK.
- **Domain:** Flutter/Dart, Drift, Riverpod, `flutter_svg`, `fl_chart`, local-first state/economy.
- **Boundary:** Coding starts only after the Phase 0 and Phase 1 gates are signed and a valid
  Feature/Bug ID is issued. Do not invent product rules, thresholds, or feature IDs.

## Current Focus

- **Phase 2 Wave C integration is verified on `test/integration-phase-2-wave-c` (unmerged to
  `develop`).** P2.14 owner import, P2.15 body-image search, P2.8 goals, P2.11 insights UI,
  P2.13 workout structures, and P2.12 exercise wiki UI are merged and wired into the production
  app; see [P2_WAVE_C_INTEGRATION.md](../../P2_WAVE_C_INTEGRATION.md). Home hosts avatar, Zen Coin
  scoreboard, goals, charts/heatmap (with wiki group sheets), weekly recap, and insight cards;
  Profile settings opens the D-50 owner import; Training combines body-image search, affected
  muscle maps, wiki sheets/glossary, and structured blocks. `fvm flutter analyze` clean; full
  `fvm flutter test` 615 passed. Feature branches remain unmerged; P1.8 gates, 63-region mapping,
  wiki seeding, and small-height library responsiveness remain follow-ups.
- **P2.14 owner journal import (F-014 reactivation, D-50) is implemented on
  `feature/owner-journal-import` (unmerged; awaiting review).** The production Profile/Settings
  entry lets the owner choose `private/profile/review_profile.json` locally, preview
  counts/mappings/warnings, choose Light/Steady/Hard (default Steady), and confirm an idempotent
  import of recorded + inferred dated sessions with imported origin, canonical exercise mapping,
  preserved notes, and the scoped owner-authorized D-07 workout rewards/streak via
  `ZenEconomyService.recordWorkoutCompletion`; see
  [P2.14_OWNER_IMPORT.md](../../P2.14_OWNER_IMPORT.md). No schema, asset, permission, network, or
  private data was added; feature branch remains unmerged.
- **P2.15 body-image exercise search (F-018 extension) is implemented on
  `feature/body-image-search` (unmerged; based on `develop` `e4268b3` after Wave B).** It adds
  offline tap-a-muscle-group filtering to Training → Library (canonical 24-group query filter,
  target-only default with explicit targets+supporting mode, visual group-illustration sheet,
  result count, active-filter chip/clear actions, no-match states) and an approved-asset
  affected-area body map in exercise detail; see
  [P2.15_BODY_IMAGE_SEARCH.md](../../P2.15_BODY_IMAGE_SEARCH.md). No network, camera, ML, new
  dependency, schema, asset, or shell change. The 63-region visual mapping and direct layers for
  `lower-back`, `ribs`, and `serratus` remain pending.
- **P2.8 goals (F-013) is implemented on `feature/goals` (unmerged; awaiting review), based on
  current `develop` after Phase 2 Waves A/B.** It adds the production Drift `GoalRepository`, the
  D-08 goals domain (natural day/week/month periods, one-active-goal writes, progress, periodic
  rollover without history, once complete/archive, explicit legacy multi-active handling), the
  P2.10/D-06 metric adapter and read-only `M-GOAL-01` delegate, an embeddable
  `GoalsModuleView`/`GoalEditorPage` with weekly/monthly summaries, and production Home/coordinator
  wiring; see [P2.8_GOALS.md](../../P2.8_GOALS.md). No schema, migration, seeding, or schema v2
  change was needed.
- **P2.13 workout structures (F-019) is implemented on `feature/workout-structures` (unmerged;
  awaiting review).** It extends the production Training module with straight-set, superset, and
  circuit block building/editing plus per-position round logging, canonical muscle chips, set
  deletion undo, and in-progress session discard over existing schema v2 tables; see
  [P2.13_WORKOUT_STRUCTURES.md](../../P2.13_WORKOUT_STRUCTURES.md). No schema/migration, shell,
  reward, analytics, or seeding changes. `fvm flutter analyze` clean; full `fvm flutter test`
  482 passed.
- **P2.12 exercise wiki UI (F-018) is implemented on `feature/exercise-wiki` (unmerged; awaiting
  review).** It adds the asset-backed `AssetExerciseWikiRepository`, production exercise/muscle/
  term/glossary sheets, curated local hotlinks, claim-level E1–E4 citation UI, P1.13 badges,
  search/filter wiring, and optional shell/Training/detail/heatmap integration over the accepted
  P1.12 assets; see [P2.12_EXERCISE_WIKI_UI.md](../../P2.12_EXERCISE_WIKI_UI.md). No schema,
  seeding, network, permission, dependency, or review-code changes; P1.8 legal/Spanish,
  63-region visual IDs, citation browser hand-off, and production wiki seeding remain follow-ups.
- **Phase 2 Wave B integration is verified on `test/integration-phase-2-wave-b` (unmerged to
  `develop`).** P2.4 avatar, P2.5 economy/scoreboard, P2.6 milestones/quotes, and P2.7 charts are
  merged and wired into the production Home/Profile UI, with a Drift `AnalyticsSourceRepository`,
  approved domain-output composition, explicit approved-quote boot seeding, and source-event
  coordinator; see [P2_WAVE_B_INTEGRATION.md](../../P2_WAVE_B_INTEGRATION.md). Owner-required Zen
  Coin points/scoreboard and muscle-group visualizations are visible on Home. Feature branches
  remain unmerged; import exception, P2.11 insights UI, and body-atlas/tap-a-body filtering
  remain follow-ups.
- **P2.11 insights UI (F-016) is implemented on `feature/insights-ui` (unmerged; awaiting review).**
  It adds the production insight presentation service/loader over P2.10 `AnalyticsEngine`, EN/ES
  copy-key resolution with EN fallback, inline `InsightCardView`/`InsightCardsView`, the
  `WeeklyRecapView`, a contributor/provenance detail sheet, consent-gated local usage context, and
  Home wiring for the weekly recap + inline cards; see
  [P2.11_INSIGHTS_UI.md](../../P2.11_INSIGHTS_UI.md). No schema/network/dependency/seeding changes;
  action refs open contributor detail (host deep-link callback seam), and P2.8 goals remain
  honest-empty.
- **P2.4 monkey avatar (F-001) is implemented on `feature/monkey-avatar` (unmerged; awaiting
  review).** It adds the production D-06 domain service/calculator, P2.10 metric-reader and
  analytics-output adapters, a Drift `AvatarStateRepository` over `monkey_state`, and the embeddable
  layered `MonkeyAvatarModuleView`/`MonkeyAvatarView` UI with canonical muscle-group labels; see
  [P2.4_MONKEY_AVATAR.md](../../P2.4_MONKEY_AVATAR.md). Shell wiring and a production
  `AnalyticsSourceRepository` remain integration dependencies; no schema, shell, or seeding changes.
- **P2.5 economy and scoreboard (F-005) is implemented on `feature/economy-scoreboard` (unmerged;
  awaiting review).** It adds the production D-07 domain/service, Drift ledger repository,
  source-event orchestration/observer, and embeddable scoreboard/spending UI over existing schema
  v2 `zen_transactions`; see [P2.5_ECONOMY_SCOREBOARD.md](../../P2.5_ECONOMY_SCOREBOARD.md).
  Shell/observer wiring is documented but not applied on the branch; milestones/quotes remain P2.6.
- **P2.6 milestones/quotes (F-006) is implemented on `feature/milestones-quotes` (unmerged; awaiting
  review).** It is self-contained (no `main.dart`/shell changes) and adds explicit local approved
  quote seeding, a localized quote repository, deterministic milestone evaluation + source-event
  orchestration, Drift milestone/source adapters, and an embeddable Zen Awakening card view with
  legal/credit/Spanish gate notices; see
  [P2.6_MILESTONES_QUOTES.md](../../P2.6_MILESTONES_QUOTES.md). Shell embedding, source-event hooks,
  P2.5 economy integration, and P1.8 legal/credit/Spanish release gates remain follow-ups.
- **P2.7 charts (F-007) is implemented on `feature/charts` (unmerged; awaiting review).** It is
  self-contained (no `main.dart`/shell changes) and covers the M-WRK-03 muscle heatmap, M-AV-01
  four-dimension radar, and weekly/monthly trend/comparison charts with `fl_chart` and custom
  paint; see [P2.7_CHARTS.md](../../P2.7_CHARTS.md). Production analytics source/domain adapters
  remain the runtime integration prerequisite.
- **P2.1 workout module (F-002) is implemented on `feature/workout-module` (unmerged; awaiting
  review).** It is self-contained (no `main.dart`/shell changes) and covers the approved exercise
  library, custom straight-set plans, session/set logging, and canonical muscle mapping; see
  [P2.1_WORKOUT.md](../../P2.1_WORKOUT.md). Shell embedding, P2.5 rewards, P2.10 metrics, P2.12
  wiki UI/seeding, and P2.13 blocks remain follow-ups.
- **Phase 2 is authorized (2026-12-30); awaiting dispatch.** The Phase 1 Approver checkpoint was
  signed off after the Approver accepted the P1.9 schema v2 migration and full P1.12 wiki dataset
  by instructing "merge and continue" (merged as `3f3fce4` and `9d3a18d`). No production code is
  authorized until a Phase 2 dispatch packet assigns a branch and F-ID.
- **Initial Wave A dispatch:** **P2.0** (`feature/profile-onboarding`, F-012) and **P2.10**
  (`feature/analytics-engine`, F-015, Data Analyst owner); **P2.1–P2.3** are Wave A follow-ups
  after the shell baseline. All Phase 2 branches remain unmerged until the Phase 3 checkpoint.
  P2.9/F-014 remains deferred by D-09.
- When dispatched, work from the branch/task in PLAN.md. Planned later UI work: **P2.11** (insight
  cards/weekly recap), **P2.12** (exercise wiki/hotlinks/classification UI; dataset accepted but
  runtime/search/seeding pending), and **P2.13** (workout blocks/load logging). F-IDs are approved;
  production code uses F-IDs, never PF-###.
- Always read DESIGN/SCHEMA/ANALYTICS/[EXERCISE_WIKI.md](../../EXERCISE_WIKI.md),
  [MUSCLE_EVIDENCE.md](../../MUSCLE_EVIDENCE.md), and the relevant D-## before implementing rules.
  P1.12 evidence grades/caveats are unchanged by acceptance; do not present E4 exercise/term
  claims as higher evidence.
- Outstanding gates: P1.6 remote branch protection, P1.8 legal/credit/Spanish review, and P2.12
  runtime search/hotlink UI and production seeding. The latest signed review build is
  `review-0104c92`; the next signed review build is pending publication.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 7 (P2 Wave C integration)

- **Task:** Phase 2 Wave C integration on `test/integration-phase-2-wave-c` (P2.14 + P2.15 + P2.8 +
  P2.11 + P2.13 + P2.12; throwaway integration branch, not a Phase 3 sign-off).
- **What I did:** Merged `feature/owner-journal-import` (`29f5435`), `feature/body-image-search`
  (`d81fef0`), `feature/goals` (`30bb86e`), `feature/insights-ui` (`8cdcc43`),
  `feature/workout-structures` (`bac4130`), and the follow-up `feature/exercise-wiki` (`c4da6e5`)
  in dependency order with `--no-ff`. Resolved `home_page.dart`/`app_shell.dart` wiring conflicts
  (goals + insights + wiki + owner importer all preserved), combined the P2.15 muscle-search
  library UI with the P2.12 wiki intro/glossary/chips/detail section in
  `exercise_library_page.dart`, and preserved all `MEMORY.md`/`PLAN.md` history (sessions 6a–6f,
  learnings L-018–L-022). Added `test/p2_wave_c_integration_test.dart` covering Home sections,
  active goal/editor, D-50 owner-import rewards/streak plus ordinary-import exclusion, Profile
  settings owner-import reachability, body-image filtering/affected-muscle map/wiki detail, and
  structured superset plan/round logging on the production shell. Wrote
  `docs/P2_WAVE_C_INTEGRATION.md`. `fvm flutter analyze` clean; full `fvm flutter test` 615 passed.
  No schema/migration/dependency/permission/network/review-code/private-data changes; not pushed
  or merged to develop.
- **What I learned:** Mirror the production wiki repository in integration test harnesses (an
  omitted optional `exerciseWiki` silently hides P2.12 UI), keep Drift-backed owner-import/ledger
  checks in a plain `test` rather than fake-async `testWidgets`, and use an explicitly larger test
  surface when verifying the combined library header on the Production shell. Resolve paired
  library branches by keeping P2.15's `StreamBuilder`/filter query path and P2.12's optional wiki
  hooks, not by dropping either.
- **Mistake made:** Initially built the integration test without passing `exerciseWiki` into the
  test app and with owner-import DB work inside `testWidgets` fake async, causing pump timeouts;
  split pure data-hook assertions into a plain test, wired the wiki repository, and raised the
  library test surface. Also had to re-apply the goal test clock fix after `dart format` changed
  the text I was matching; verified with targeted reruns before the full suite.
- **Lesson:** After merging optional-wiring features, verify the production shell test harness
  passes every new dependency exactly as `main.dart` does; separate fake-async widget tests from
  direct Drift/domain assertions; and rerun each new integration test individually before the full
  suite when debugging hangs.

### 2026-12-30 — Session 6a (P2.14 owner journal import)
- **Task:** P2.14 / F-014 reactivation under the owner-authorized D-50 exception on
  `feature/owner-journal-import` (based on current `develop` with Wave B integrated).
- **What I did:** Added a production local owner-journal import under
  `lib/domain/owner_import/` (strict parser, conservative canonical-ID/normalized-name mapper,
  idempotent importer) and `lib/features/profile/owner_journal_import_page.dart`, reachable from
  Profile settings. The flow uses the existing `file_selector` dependency, validates the preview
  shape, shows dated/inferred session, entry, resolved/unresolved mapping and set counts plus
  warnings, defaults effort to Steady, and imports only after an explicit confirmation. Recorded
  and `date_iso`-carrying inferred sessions are written through P2.1 repositories with
  `origin=imported` and preserved local dates; resolved entries with reps create sets; focus/raw
  lines and a stable source marker live in `workout_logs.notes`. Each dated session earns the D-07
  workout reward through the existing `ZenEconomyService.recordWorkoutCompletion` seam with stable
  `owner_import:session|inferred:<date>` source IDs, so the existing ledger/scoreboard/streak
  includes them; default imported exclusion, weekly/blind-spot processors, and milestones remain
  unchanged. Added synthetic-fixture tests for parser, mapper/preview, importer/idempotency/
  self-heal/default exclusion, and widget flow/settings access. Ran an aggregate-only in-memory
  dry run against the owner's local file and deleted the temporary test. Wrote
  `docs/P2.14_OWNER_IMPORT.md`, D-50 in `docs/PLAN.md`, ECONOMY cross-reference, and status notes.
  `fvm flutter analyze` clean; full `fvm flutter test` 491 passed (473 baseline + 18 new). No
  schema/migration, asset, permission, network, dependency, review-code, or private-data commit;
  not pushed or merged.
- **What I learned:** Schema v2 has no import-source column, but the existing notes field plus the
  ledger's unique source event ID provide durable idempotency (detect session markers, self-heal a
  missing ledger entry, skip a markerless ledger key). The owner exception can be implemented
  without relaxing any default `RecordOrigin.imported` processor: write imported rows through the
  normal repositories and call the direct reward seam with an explicit source key. Mapping must be
  conservative: honor approved `canonical_id` or a unique normalized alias; ambiguous shorthand
  stays unresolved and remains in notes. A per-session database transaction atomically covers
  session, sets, and nested ledger append (Drift savepoint).
- **Mistake made:** First importer assertion expected the mapped exercise name in notes, but the
  implementation preserves the source raw line (correct); fixed the assertion. The widget test
  initially tapped the effort/confirm controls while off-screen in the scroll view; fixed with
  `ensureVisible`. The dry-run counts for sessions with sets initially looked inconsistent with a
  rough Python estimate because resolved entries without reps create no sets; verified the
  importer's 47 with-set / 56 without-set split and documented it.
- **Lesson:** Keep owner-scoped reward exceptions explicit and narrow: scope them by source key
  prefix/note marker, leave all other imported-history filters untouched, and verify aggregate
  counts without committing private file content. Prefer honest unresolved mappings over guessed
  canonical exercises, and preserve raw/focus context in local notes.

### 2026-12-30 — Session 6b (P2.15 body-image search)

- **Task:** P2.15 / F-018 extension — offline tap-a-body/muscle-image exercise filtering and
  affected-area body map on `feature/body-image-search` based on `develop` after Wave B
  (`e4268b3`); no push/merge.
- **What I did:** Added `MuscleGroupMatch` and `muscleGroupIds` to `ExerciseLibraryQuery`, applied
  target/supporting matching in `AssetExerciseDataSource` against the approved P1.12 roll-up, and
  added production group visual metadata for the canonical 24 groups. Added a visible
  `Search by muscle` header action with result count and active-filter chip; its modal sheet shows
  the 24 approved group illustrations as tappable targets, target-only/supporting mode chips,
  pending-layer note, and clear action. Added group-specific empty states and an **Affected muscle
  groups** front/back body map with approved layers to `ExerciseDetailPage`. Added EN/ES copy,
  `test/exercise_muscle_filter_test.dart` (synthetic canonical fixture + real 897-exercise assets +
  asset/metadata checks) and `test/body_image_search_widget_test.dart` (tap/filter/semantics/clear/
  no-match/body-map/200% text scale), plus `docs/P2.15_BODY_IMAGE_SEARCH.md`, this memory, PLAN.md,
  and PROGRESS.md. `fvm flutter analyze` clean; full `fvm flutter test` passed (484 tests: 473 pre-existing + 11 new).
  No schema, migration, generated Drift, asset, dependency, manifest, shell/`main.dart`, review
  code, or production seeding changes.
- **What I learned:** Existing P2.1 widget tests depend on the picker result list rendering the
  next card in a short (600 px) viewport; adding a fifth horizontal filter row inline made the
  second search result unbuildable/tappable. Keeping the visual surface as a header action + modal
  sheet preserves the result viewport and keeps the visual search discoverable. The sheet body
  needed an `Expanded` wrapper for its `Expanded` scroll child (a non-flex child of a `Column`
  gets unbounded height). Synthetic target/supporting fixtures must include a real supporting region
  contribution (0.3/0.6), not just the target group, or the supporting-mode test proves nothing.
- **Mistake made:** First built the 24-group visual filter as another inline filter row (and later
  tried a cacheExtent workaround), which broke existing P2.1 session/plan picker tests because
  `Leg_Press` (second search result) was no longer built; moved the grid into a bottom sheet opened
  from the header. Also first wrote the sheet with a nested non-flex `Column` containing an
  `Expanded` scroll area, causing an unbounded-height layout assertion; wrapped the body in
  `Expanded`. The synthetic fixture initially omitted the forearm supporting contribution, so the
  supporting-semantics tests returned empty until the fixture was corrected.
- **Lesson:** Prefer height-neutral header actions/dialogs for new filter surfaces when downstream
  P2.1 tests and small viewports depend on list visibility; test modal/bottom-sheet layout
  constraints explicitly. Keep P2.15 strictly on canonical 24-group IDs and approved group-level
  assets, with target-only default and supporting opt-in; never invent region mappings, and list
  the three pending-layer groups honestly.

### 2026-12-30 — Session 6c (P2.8 goals)

- **Task:** P2.8 / F-013 — goal definitions, progress views, and weekly/monthly summaries on
  `feature/goals`, based on current `develop` after Phase 2 Waves A/B (`e4268b3`).
- **What I did:** Added `DriftGoalRepository` over schema v2 `goals` (v2 field round-trip, `active`
  mirror, one-active transactional write rule, period/completion validation, UTC timestamps, legacy
  multi-active preservation). Added the D-08 goals domain: natural day/Monday–Sunday week/calendar
  month periods, progress clamp/unknown semantics, `GoalService` creation/update/archive/delete and
  `reconcile` rollover/lifecycle (periodic direct advance without replay/history; once completion at
  period end/current evaluation or archive; no silent legacy reconciliation), read-only active
  progress, weekly/monthly summaries, and the `GoalMetricCatalog`/`AnalyticsGoalMetricEvaluator` +
  `GoalAnalyticsOutputs` adapter boundaries consuming P2.10 metrics and D-06 avatar outputs. Added
  `GoalsModuleView`/`GoalEditorPage`/`GoalsModulePage` with neutral states, accessible progress and
  actions, Zen tokens, local-only copy, and weekly/monthly summaries; wired Home via
  `ZenMonkeyIntegrations`/`AppShell`, and wired `ProductionSourceCoordinator` to reconcile goals on
  open/resume/source changes. Added repository, domain, evaluator/M-GOAL-01, and widget tests;
  added a production integration test for Home goals and M-GOAL-01. Wrote
  `docs/P2.8_GOALS.md` and updated this memory; no schema/migration/generated Drift/dependency/
  manifest/network/review/seeding changes, not pushed or merged.
- **What I learned:** D-08 goal progress should consume `AnalyticsEngine` for habit/trend metrics
  (using goal period grain for habit and default grain for trend anchored at the evaluation date)
  and the persisted D-06 avatar output for avatar keys; `M-GOAL-01` should read a read-only domain
  snapshot, with `rollover_pending` until reconciliation rather than letting analytics mutate goals.
  Keep rollover writes idempotent (only write changed current/status/period) so a goals-table
  stream listener does not self-trigger. Because `monkey_state` stores only the latest derived
  avatar output, historical D-06 level evaluation must report `historical_state_unavailable` when
  the stored `as_of_local_date` is newer than the period end; once goals then archive honestly.
  Legacy v1 multiple-active rows are preserved and surfaced for explicit user archiving rather
  than silently reconciled.
- **Mistake made:** Initially wrote a widget test fixture with a completed goal lacking
  `completed_at` and an invalid period (correctly rejected by the repository contract), and a
  legacy archived-goal summary test expected one archived row to count in both weekly and monthly
  summaries; fixed the fixtures/expectations rather than weakening the one-active/lifecycle
  validation. Also briefly needed a `hide FixedLocalDayService` import because analytics and
  database test supports both export that class name.
- **Lesson:** For goal UI tests, seed with valid lifecycle/dates and test the real Drift
  repository/domain path; keep summary expectations aligned with the documented archived
  period-overlap rule. Keep goal state reads read-only and trigger reconciliation only from open/
  resume/source changes or explicit actions.

### 2026-12-30 — Session 6d (P2.11 insights UI)

- **Task:** P2.11 / F-016 (inline localized insight cards + weekly recap) on
  `feature/insights-ui` based on `develop` after the Wave A/B integration (`e4268b3`).
- **What I did:** Added `lib/features/insights/` with pure `InsightCardData`/config/recap/
  contributor models copied verbatim from P2.10 `AnalyticsInsight` outputs,
  `InsightPresentationService` (inline cards, engine-selected weekly recap with current-week
  window label, provenance contributor detail, consent/window/allowlist context filtering),
  EN/ES `InsightCopy` resolving every engine `insight.<metric>.<kind>` key with explicit EN
  fallback, formatters/accessible summaries, Zen-token visuals, `InsightCardView`,
  `InsightCardsView`, `WeeklyRecapView`, and a contributor detail bottom sheet (method/provenance,
  resolved actions, separate local usage-context section). Wired the weekly recap and inline cards
  into the production Home scroll with invalidation-generation keys. Added 38 tests across copy,
  presentation, and widget files plus Home section assertions in the three production tests;
  wrote `docs/P2.11_INSIGHTS_UI.md` and updated this memory. `fvm flutter analyze` clean; full
  `fvm flutter test` 511 passed (473 baseline + 38 new). No schema/migration, new dependency,
  network, permission, seeding, review-code import, or `main.dart`/`app_shell.dart` change; not
  pushed or merged.
- **What I learned:** P2.10's `copy_key` should be resolved as structured metric + state copy
  (`insight.<metric>.<kind>`) rather than duplicated prose, and the engine's `queryWeeklyRecap`
  already owns priority/readiness selection; only the current-week window label needs an anchor
  query when no insight is ready. Consent must be re-read at contributor-detail time and context
  refs re-filtered to the insight window + `AppScreens.allowed` even though the production source
  adapter already gates them. `AnalyticsSourceRef`/`AnalyticsContextRef` live in the data
  repository contract, not the analytics barrel. Action refs are capped at 50 and context at 20;
  the UI reports `action_ref_count` and caps honestly rather than padding.
- **Mistake made:** Initially wrote a copy string containing “because” (caught by the forbidden-copy
  test), treated engine-insufficient insights as having no action refs (the engine can attach
  current-window refs even when coverage/targets are missing), assumed a non-ready workout covered
  all recap metrics (the engine also considers meta/level metrics), and tapped an off-screen retry
  button in the bottom sheet without `ensureVisible`. Fixed all four and kept tests deterministic
  with synthetic fixtures.
- **Lesson:** Scan all UI copy (including dynamic/detail-sheet text) for forbidden terms in both
  locales; assert copied fields against a fresh engine query instead of guessing which refs/states
  the engine returns; and use `ensureVisible` for controls inside modal bottom-sheet scroll views
  in widget tests. Keep card widgets purely presentation; never recompute engine metrics or
  invent actions/context.
### 2026-12-30 — Session 6e (P2.13 workout structures)

- **Task:** P2.13 / F-019 workout block builder and load logging UI on `feature/workout-structures`
  (based on current `develop` after Waves A/B).
- **What I did:** Replaced the P2.1 straight-only plan editor with a full block builder for
  straight sets, supersets, and circuits (format, rounds, ordered blocks/positions with
  up/down controls, block notes, duplicate-exercise guard, synced/disabled target sets for
  non-straight blocks, per-position targets/reps/duration/load/RPE/rest, discard-on-back
  confirmation). Extended the session page with structured block framing, per-position round
  buttons (1-based UI / 0-based stored), edit-or-log behavior for a logged round, a round
  selector in the set editor, set-deletion Undo, and confirmed Discard for newly created
  sessions. Added shared bracket/loop structure widgets and canonical P1.12 muscle-group chips.
  Added the `set_round_required` repository invariant for non-straight planned sets. Added
  `test/workout_structures_repository_test.dart` (4) and
  `test/workout_structures_widget_test.dart` (5), updated the existing P2 integration empty-plan
  copy expectation, wrote `docs/P2.13_WORKOUT_STRUCTURES.md`, and updated this memory. No schema,
  migration, generated Drift, pubspec, asset, shell/main, review-code, or seeding changes;
  no push/merge.
- **What I learned:** Non-straight actual sets need an explicit valid round to preserve the
  position/round contract, while straight/ad-hoc sets must reject rounds. The schema still
  allows multiple actual rows for one position/round; the UI presents one editable set per
  round. In Drift widget tests, loading/updating existing aggregates in fake async can require
  several `runAsync` + `pump` turns (a `settleDrift` helper) so multi-step real-loop writes
  complete; assert from plain reads after the UI frame settles. Round controls need enough width
  for localized labels (180 px dense dropdown worked).
- **Mistake made:** First draft of the new block widgets accidentally redeclared a private
  shadow block enum (`_WorkoutBlockType`) instead of importing the real `WorkoutBlockType`;
  fixed by importing the repository enum. Initial widget tests hung/failed because save/load
  Drift futures were incomplete in the fake-async zone and a round dropdown overflowed at 150 px;
  fixed with the `settleDrift` helper and a wider dropdown. Initially changed the Training
  empty-plan copy without updating the existing P2 integration assertion; full-suite run caught
  it and the expectation was updated.
- **Lesson:** Keep block structure and exercise class in separate types/controls, reuse the
  shared validator for shape/load/RPE invariants, and keep P2.1 tests' copy/keys stable (update
  only the intentional copy expectation). For multi-step Drift widget tests, use explicit
  real-async turns and verify the production widget suite with a captured full-suite log.

### 2026-12-30 — Session 6f (P2.12 exercise wiki UI)

- **Task:** P2.12 / F-018 exercise wiki sheets, curated hotlinks, badges, filters, citations,
  attribution, and review dates on `feature/exercise-wiki` (based on develop after Waves A/B).
- **What I did:** Added the production `AssetExerciseWikiRepository` over accepted
  `exercise_wiki.json`/`muscle_wiki.json`/`wiki_terms.json` + approved library reads, with
  displayable-only filtering, D-23 E1–E3 citation guard, EN fallback markers, indirect citation
  notes, 24-group/63-region/120-term reads, locale-aware single-target hotlink registry, and
  accent-insensitive local search/filters (exercise search delegated to the library). Added
  `lib/features/wiki/` UI (exercise/muscle/term/glossary sheets, evidence badges, citation tiles
  with local URL copy, attribution/review disclosure, accessible chips, explicit app-copy
  hotlinks with whole-token/longest-first/case-accent-insensitive matcher and stacked back path).
  Extended `ExerciseWikiRepository` models/interface additively (stable IDs, indirect citations,
  hotlink target kind/ID, muscle reads, term metadata) and wired optional `wikiRepository`
  through library/detail/Training/Home shell + heatmap callback; `main.dart` constructs the
  production repository. Added 20 tests across repository/hotlink/widget suites, docs
  `P2.12_EXERCISE_WIKI_UI.md`, and this memory entry. `fvm flutter analyze` clean; full
  `fvm flutter test` 493 passed. Not pushed/merged.
- **What I learned:** Production P1.12 claim reads must be guarded at E1–E3 for the D-23
  journal+institutional pair even though the asset is validated; E4 exercise/term claims remain
  E4 and exercise-wide grades must never be derived. Hotlink safety belongs in two layers: the
  asset adapter excludes non-single-target/search-only rows, and the matcher skips ambiguous
  same-surface multi-target matches while matching whole tokens/longest phrases. Explicit app
  copy (not arbitrary prose/citations) is the safe hotlink surface. Keeping wiki parameters
  optional preserves P2.1 behavior/tests when no repository is injected.
- **Mistake made:** First widget-test drafts awaited cached asset futures directly in the
  fake-async zone / used `pumpAndSettle` while a spinner waited on real async asset chains,
  causing timeouts; localized tests also looked for the English sheet title in Spanish mode.
  Fixed by warming repository futures in `setUpAll`, using a settle helper with a real-async
  turn, and matching localized titles. Also added a `Flexible` label to shared `WorkoutChip`
  after long metadata chips overflowed narrow wraps.
- **Lesson:** For asset-backed widget tests, warm futures in `setUpAll` and allow a real-async
  turn for nested async chains; assert localized titles per locale; make chip labels flexible
  so long P1.12 metadata never overflows. Keep wiki integration optional/null-preserving so
  parallel library/image-search branches can merge focused hooks.
### 2026-12-30 — Session 5 (P2 Wave B integration)

- **Task:** Phase 2 Wave B integration on `test/integration-phase-2-wave-b` (P2.4 + P2.5 + P2.6 +
  P2.7; throwaway integration branch, not a Phase 3 sign-off).
- **What I did:** Merged `feature/monkey-avatar` (`8e17f02`), `feature/economy-scoreboard`
  (`8eefd49`), `feature/milestones-quotes` (`7ea7d1b`), and `feature/charts` (`8b6ede2`) in
  dependency order; resolved only `docs/agents/coder/MEMORY.md` conflicts, preserving all history
  (sessions `4a`–`4d`, learnings `L-015`–`L-017`) and the P2.7 `fl_chart` pubspec addition. Added
  `DriftAnalyticsSourceRepository` over existing schema v2 tables (sessions/sets/meals/sleep/water/
  goals/ledger/profile/consent-gated usage/provenance/invalidation mappings), `ZenAnalyticsDomainOutputs`
  (economy + avatar + taxonomy + default recovery; P2.8 goals honest null), and
  `ZenMonkeyIntegrations`/`ProductionSourceCoordinator`. Wired `main.dart` async boot with explicit
  approved P1.8 quote seeding (no profile seeding), converted `ZenMonkeyApp` to a stateful lifecycle
  host, replaced the Home placeholder with the avatar + embedded economy scoreboard + charts
  dashboard, appended the milestone/quote view to Profile via an optional `extraSection`, and added
  optional `embedded` rendering to `EconomyModuleView`/`MilestonesQuotesView` while preserving
  standalone behavior. Added `test/p2_wave_b_integration_test.dart` (Home/Profile visibility,
  navigation, source-event reward/milestone hooks) and
  `test/drift_analytics_source_repository_test.dart`; updated existing shell tests for the new
  Home content. `fvm flutter analyze` clean; full `fvm flutter test` 473 passed. Wrote
  `docs/P2_WAVE_B_INTEGRATION.md` and updated this memory; no schema/migration, network, permission,
  new dependency, review-code, or production profile-seeding changes; not pushed or merged.
- **What I learned:** The production `AnalyticsSourceRepository` can stay pure mapping over the
  accepted schema with no metric formulas; P2.10/domain outputs (economy balance/scoreboard, avatar
  state, taxonomy mapping) must be injected as approved domain adapters. A table-update coordinator
  using public service seams connects set-only workout edits and source events without changing
  P2.1–P2.3 module behavior, while the service-level idempotency keys/durable milestone keys keep
  one-reward-per-source semantics. Avoid re-triggering recovery-cache writes from a table listener;
  reconcile rolling-7 recovery on open/resume/profile changes and let the sleep editor own writes.
  Embedded module views need a no-scroll mode to live inside the Home/Profile scroll views.
- **Mistake made:** Initially left the coordinator reacting to `sleep_logs` table updates and
  awaited Drift subscription cancellation in widget dispose, which caused fake-async widget tests
  to hang/rebuild loops and database teardown to block; temporary `_debug_*` tests were used to
  isolate it and were deleted. The fix made coordinator disposal fire-and-forget, limited recovery
  reconciliation triggers, and stopped closing the in-memory Drift database in the fake-async
  integration-test teardown (documented in the integration report). Also first ran the full suite
  through a cold/piped invocation and misread a truncated log before re-running to a file.
- **Lesson:** Keep derived-state observers out of self-triggering write loops, avoid awaiting Drift
  stream cancellation from synchronous widget teardown, and verify full-suite results from a
  captured log (counts/“All tests passed!”), not a truncated pipe. Preserve feature tests and
  history while wiring; document test-only teardown workarounds honestly.

### 2026-12-30 — Session 4a (P2.4 avatar)

- **Task:** P2.4 / F-001 (P2.4 monkey avatar) on `feature/monkey-avatar` based on Wave A `develop`.
- **What I did:** Implemented the pure D-06 calculator with exact half-up formulas, Aura/Stability
  geometric means, 20/40/60/80 bands, ±2 hysteresis, one-step-per-local-day cadence, unknown/null
  reasons, retained visuals, and explicit evidence-removal clearing. Added the P2.10
  `AvatarMetricReader`/`AnalyticsEngineAvatarMetricReader` boundary, `AvatarDomainService` target
  resolution (`T_s` active-plan deterministic choice/default 3, profile sleep/water targets),
  `AvatarAnalyticsDomainOutputs` (M-AV-01 state + taxonomy mapping for M-WRK-03),
  `DriftAvatarStateRepository` over `monkey_state` (single logical row, JSON validation, no schema
  change), and the layered avatar UI (`MonkeyAvatarView`, `MonkeyAvatarModuleView/Page`, stage
  metadata, canonical 24-group/body-area labels) using approved stage SVGs and Zen tokens. Added 46
  tests across formulas, service retention/cadence/deletion, P2.10 engine integration, Drift
  repository, widget states/accessibility, and taxonomy/stage contracts; wrote
  `docs/P2.4_MONKEY_AVATAR.md` and updated this memory. `fvm flutter analyze` clean; full
  `fvm flutter test` 339 passed. `main.dart`/`app_shell.dart` untouched; no schema/assets/review
  code/network/permissions/dependencies changed; not pushed or merged.
- **What I learned:** D-06 must consume P2.10's current-reportable rolling-7 readings (including
  `no_baseline` display state) and never re-derive windows; the same state feeds M-AV-01 through
  the persisted bridge. Stage retention on ordinary gaps vs clearing on deleted evidence needs an
  explicit `evidenceRemoved` flag from the caller—metrics alone cannot distinguish them. The
  approved stage SVGs are composite illustrations without per-part SVG IDs, so production overlays
  use token-colored Flutter vector layers instead of invented IDs. `Exercise`/`Hydration` rounding
  before the Stability geometric mean and the color-tagged share for Coat Luster are documented
  interpreter decisions tied to "scores and composites rounded" and D-06's untagged-meal note.
- **Mistake made:** First repository test imported all of `drift.dart` and collided with matcher
  names (`isNull`); first widget tests left semantics handles undisposed and used
  `pumpAndSettle` on an indeterminate loading spinner, and one integration assertion expected
  `ready` where the rolling-7 baseline correctly yielded `noBaseline`. Fixed with a scoped import,
  explicit `semantics.dispose()`, plain `pump()` for loading, and accepting both reportable display
  states.
- **Lesson:** Keep the avatar domain pure and adapter-driven; test the P2.10 engine path with a
  real engine plus fake source, leave the production `AnalyticsSourceRepository` gap explicit, and
  surface shell wiring only as an injection snippet until the integration branch provides it.
### 2026-12-30 — Session 4b (P2.5)

- **Task:** P2.5 / F-005 — append-only Zen Coin ledger, rewards, spending, and scoreboard on
  `feature/economy-scoreboard` (based on current `develop` with Phase 2 Wave A merged).
- **What I did:** Added `lib/domain/economy/` (final D-07 rules, scoreboard calculator,
  source-event/spending service, observer), `DriftEconomyRepository` over existing schema v2
  `zen_transactions`/triggers, and the embeddable `EconomyModuleView`/`EconomyScoreboardPage`
  with balance, streak, recent history, rules, idempotent-state copy, and the 10-coin/2-per-week
  retroactive control. Added 35 domain/repository/service/widget tests plus `P2.5` docs. No
  schema, migration, generated Drift, dependency, `main.dart`, or `app_shell.dart` changes.
  Documented shell/observer wiring, retroactive enforcement boundary, and the future owner-
  authorized import rewards/streak hook (default D-09 exclusion remains).
- **What I learned:** A future captured at service construction (e.g. a mutex tail initialized in
  `setUp`) can move continuations outside a widget test's fake-async zone and make UI-triggered
  Drift writes hang under `pumpAndSettle`; create/lock futures lazily inside the calling zone.
  Running the full new suite and full repo analyze/test is required before commit.
- **Mistake made:** Initially used `ensureSemantics()` + `addTearDown` and a pre-created mutex
  future, repeatedly hanging widget tests; also left temporary debug test files/prints while
  diagnosing. Removed all temporary files/prints, disposed semantics handles before test end, and
  made the mutex lazy.
- **Lesson:** Keep widget-test async future creation in the test zone; call `semantics.dispose()`
  inside the test body; do not commit debug harnesses or let a branch's untracked debug files
  survive cleanup.
### 2026-12-30 — Session 4c (P2.6)

- **Task:** P2.6 / F-006 — milestone triggers and Zen Awakening quote cards on
  `feature/milestones-quotes` (based on current `develop` including Phase 2 Wave A and the accepted
  P1.8 quote library).
- **What I did:** Added strict validation/parsing of the accepted 62-quote asset, explicit local
  `DriftQuoteLibrarySeeder` (idempotent; preserves `quotes.unlocked` spending state), localized
  `DriftQuoteRepository`, pure milestone definitions/evaluator over manual local facts, bounded
  source-event orchestration recording at most one new milestone per event, Drift milestone
  repository + source reader/catalog group resolver, and embeddable `MilestonesQuotesView` /
  `QuoteCardView` UI with EN/ES fallback, seen state, empty/error/retry states, and P1.8
  legal/credit/Spanish gate notices. Added 37 tests and
  `docs/P2.6_MILESTONES_QUOTES.md`. No schema, `main.dart`, `app_shell.dart`, dependency, review-code,
  or economy-ledger changes. `fvm flutter analyze` clean; full `fvm flutter test` passed (330 tests).
- **What I learned:** P1.8 provenance fields beyond schema v2 can be preserved without a migration by
  mapping author→`attribution`, work/locator/source edition→`source`, and combined translation
  status; milestone unlock must stay separate from `quotes.unlocked` spending state. Because
  `milestones` has no source-event column, durable idempotency is the unique milestone key while
  per-source-event dedupe is a bounded in-memory guard; document that boundary. Imported/starter
  exclusion must filter every source query and be tested by seeding imported-only rows that would
  otherwise satisfy all five triggers.
- **Mistake made:** Initially mapped the accepted crosswalk’s old “food as medicine” direction into
  milestone UI copy; corrected to the accepted D-49 “food, regimen, and attention” direction. Also
  initially set widget gate-notice expectations to one match even though the page summary and each
  card intentionally repeat the notice; fixed the assertions rather than removing the card-level
  notice.
- **Lesson:** Keep P1.8 gate language visible on each local card and never claim final legal or
  Spanish approval; derive quote/milestone definitions from accepted assets and verify crosswalk
  alignment in tests. Keep P2.6 shell integration and economy hooks as documented wiring seams so
  parallel Wave B branches do not collide.
### 2026-12-30 — Session 4d (P2.7 charts)

- **Task:** P2.7 / F-007 — heatmap, radar, and trend charts on `feature/charts` (based on current
  `develop` after the Phase 2 Wave A merge and P2.10 analytics engine).
- **What I did:** Added the production `lib/features/charts/` module: pure insight→chart mappings
  (`MuscleHeatmapData`, `DimensionRadarData`, `TrendChartData`, `ComparisonBarData`), EN/ES
  `ChartCopy`, formatters/semantics, Zen-token visuals, a custom-painted 24-group/body-area muscle
  heatmap, a four-dimension `fl_chart` radar, a gap-aware trend line, a current-vs-baseline bar
  card, and an embeddable `ChartsModuleView` with an engine loader/default config. Added
  `fl_chart: ^1.3.2` (lock resolved 1.3.2; transitive `equatable 3.0.0`) after checking Dart
  `>=3.6.2`/Flutter `>=3.27.4` compatibility and no native/network additions; no manifest, schema,
  `main.dart`, or `app_shell.dart` changes. Added 57 tests and `docs/P2.7_CHARTS.md`. `flutter
  analyze` clean; full `flutter test` 350 passed (293 baseline + 57 new). Nothing pushed/merged.
- **What I learned:** Trend history can be built without duplicating analytics math by querying
  `AnalyticsEngine.queryMetric` at earlier `today` anchors derived from the previous result's
  window start; calendar weeks/months then become complete and rolling windows stay contiguous.
  Reusing an `AssetExerciseDataSource` (or its cached `_loadFuture`) created in `setUpAll` inside a
  fake-async widget test can leave a pending future; instantiate a fresh preloaded source inside
  the widget test. Outer card and inner chart `Semantics` wrappers with the same label create
  duplicate accessibility nodes; keep one summary per card.
- **Mistake made:** Initially wrapped both the trend/bar cards and their fl_chart children in the
  same semantics label, causing duplicate nodes; also let the heatmap legend Row overflow on a
  339 dp content width (Spanish labels), and used `Abs` instead of the approved catalog label
  `Abdominals` in one widget test. Fixed with a single semantics wrapper, a 320 dp-constrained
  Flexible legend row, and catalog names.
- **Lesson:** Consume P2.10 insights as the only source of values/baselines/coverage and re-anchor
  the engine for trend history; test chart states with explicit empty/insufficient/unknown fixtures,
  fresh preloaded taxonomy sources in fake async, and one semantics summary per card. Do not
  hardcode atlas/region mappings while the 63-region visual mapping is pending.

### 2026-12-30 — Session 3 (P2 Wave A integration)

- **Task:** Phase 2 Wave A integration on `test/integration-phase-2` (P2.0 + P2.1 + P2.2 + P2.3 +
  P2.10; throwaway integration branch, not a Phase 3 sign-off).
- **What I did:** Merged all five feature branches in dependency order (`bec511d`, `3fec94f`,
  `d44951a`, `2768da8`, `0df6cab`); only `MEMORY.md` conflicts occurred, resolved by preserving all
  session entries/learnings (`2a`–`2d`; sleep/water stream-test guidance became `L-014`), with no
  code conflicts and no files dropped. Wired `lib/main.dart`/`ZenMonkeyApp`/`AppShell` to construct
  and inject the Drift profile, usage-event, workout plan/session, meal, sleep, and hydration
  repositories plus one shared `AssetExerciseDataSource` and the shared `DeviceLocalDayService`/
  profile; replaced the Training/Nutrition/Wellbeing placeholders with `WorkoutModulePage`/
  `NutritionModulePage`/`SleepWaterModuleView`. Kept Home placeholder, profile/settings, consent,
  five-tab allowlist, schema, dependencies, and review imports unchanged; P2.10 engine remains a
  pure available service (no insight cards). Added optional preloaded workout vocabulary/catalog
  forwarding for test embedding and `test/p2_integration_test.dart`. Wrote
  `docs/P2_WAVE_A_INTEGRATION.md`; `flutter analyze` clean; full `flutter test` 293 passed (290
  merged baseline + 3 integration). Branch/features remain unmerged to `develop`; nothing pushed.
- **What I learned:** Drift-backed module streams resolve in fake-async widget tests after a short
  pump, but `WorkoutModulePage`'s `rootBundle` vocabulary load can stay pending forever under fake
  async; inject P2.1's preloaded vocabulary/catalog seam through the shell in tests while production
  loads the approved local assets lazily. Sharing one `AssetExerciseDataSource` across the library/
  taxonomy and plan/session repositories avoids duplicate approved-catalog parsing.
- **Mistake made:** First shell widget-test run left the offstage Training tab spinning on asset
  loading under fake async and every test timed out; fixed by preloading catalog/vocabulary in
  `setUpAll` and forwarding them, not by weakening tests. Also briefly imported `TaxonomyCatalog`/
  `kDefaultLocale` from the wrong libraries and used `const` with non-const `LocalDate` in the new
  integration test; fixed at compile time.
- **Lesson:** Integration tests should inject the same repository instances and preload asset-backed
  content outside fake async; keep test-only seams optional and documented, and check hidden
  offstage module spinners when the shell uses `IndexedStack`.

### 2026-12-30 — Session 2a (P2.0)

- **Task:** P2.0 / F-012 — local profile, onboarding, settings, and production app shell on
  `feature/profile-onboarding` (based on current `develop` after the Phase 1 checkpoint).
- **What I did:** Replaced the production scaffold with a Drift-backed profile gate, onboarding,
  five-tab app shell, profile/settings UI, confirmed local reset, and a shared Zen form/card system.
  Implemented `DriftProfileRepository` (validation, consent preserved, UTC timestamps, narrow
  reset capability) and the full `DriftUsageEventRepository` consent/capture/purge/retention path
  over schema v2 `user_profiles` and `usage_events` without schema/migration changes. Wrote
  `docs/P2.0_PROFILE.md` and added repository/widget tests (in-memory Drift). `flutter analyze`
  clean; full `flutter test` passed (89 tests).
- **What I learned:** The accepted P1.5 `ProfileRepository` contract has no delete operation, so
  the settings reset uses a narrow production `LocalProfileReset` capability paired with
  `UsageEventRepository.disableAndPurge()` (consent single writer); reset clears profile + usage
  events but keeps health logs. Drift `watch*` streams schedule a zero-duration timer on
  cancellation, so widget tests must dispose the widget tree and pump inside the test body before
  Flutter's pending-timer invariant runs; `addTearDown` runs too late for that check.
- **Mistake made:** None.
- **Lesson:** For P2.0 shell integration, use `SingleChildScrollView` + `Column` for form pages so
  bottom actions are in the tree for tests/accessibility, and keep a small `ProfileFields` state
  with `GlobalKey` validation shared by onboarding and settings to avoid divergent rules. Remember
  the usage-event allowlist is intentionally limited to the five shell tabs until later modules
  extend it.
### 2026-12-30 — Session 2b (P2.1)

- **Task:** P2.1 (F-002) workout module on `feature/workout-module`.
- **What I did:** Completed and verified the exercise library/read data layer, on-demand approved
  reference seeder, Drift plan/session repositories, pure workout validation, and the
  self-contained Exercise library + custom straight-set plans + workout session/set logging +
  canonical muscle-mapping UI. Fixed analyzer import issues, two widget-test expectations/harness
  issues, unknown-exercise detail loading, and localized exercise-name display in the set editor.
  Added `docs/P2.1_WORKOUT.md`; `fvm flutter analyze` clean and full `fvm flutter test` passed
  (97 tests). No schema, migration, `pubspec`, `lib/main.dart`, app shell, or review changes; not
  merged or pushed.
- **What I learned:** P1.12's approved region short label is `Biceps, long head` (the colloquial
  alias `Biceps long head` is not the display value); raw source tokens stay structural data, not
  wiki evidence. Asset-backed reads are cached futures, so widget tests must keep repository setup
  in the test zone and wrap direct Drift queries in `tester.runAsync`; otherwise `FutureBuilder`
  names and Drift streams can stay pending under fake async.
- **Mistake made:** First assumed a failing widget-test expectation was a UI naming bug and
  changed the test to the colloquial alias before checking the approved P1.12 asset value; the UI
  was already using the correct approved short name. Also initially set up a plan via
  `runAsync` before pumping, which put the cached asset future in the real zone and left the set
  editor showing a raw canonical ID; moved that flow to UI creation.
- **Lesson:** Check the accepted dataset/short-name values before changing tests or UI copy;
  keep asset-loading futures and widget interactions in the same async test zone, and reserve
  `tester.runAsync` for direct Drift reads/writes.
### 2026-12-30 — Session 2c (P2.2)

- **Task:** P2.2 / F-003 — meal color logging + diversity/processing score on
  `feature/nutrition-module`.
- **What I did:** Added production `DriftMealRepository` over schema v2 `meal_logs` (color token
  validation, nullable enums/ratings, whole-food ratio bounds, UTC/local date, origin),
  local-day color/processing domain measures with documented formulas, and the self-contained
  `NutritionModulePage`/`MealEditorPage` UI (day navigation, summary, add/edit/delete, approved
  colors with label+shape, optional ratings, notes, neutral empty/unknown/imported states). Added
  22 repository/domain/widget tests and `docs/P2.2_NUTRITION.md`. No schema, migration,
  dependency, manifest, main.dart, app_shell, coin/analytics/avatar code changes.
- **What I learned:** `meal_logs.color_tags_json` uses snake_case tokens
  (`red`, `orange_yellow`, `green`, `blue_purple`, `white_brown`); empty colors are unknown, not
  zero. `MealRepository`/P2.2 domain exclude imported rows from primary display measures (D-09)
  while still serving them labelled. There is no approved numeric “processing score” — display
  the M-NUT-03 processing mix with unknown separate and do not invent one. In Drift widget tests,
  don’t await a separate cached query stream (`.first`) inside the fake-async test zone; its
  stream-cache close timer can hang later pumps. Use plain reads (e.g. `readMeal`) and pump a
  short duration after disposing the widget tree to flush Drift’s zero-duration close timer.
- **Mistake made:** First widget-test draft awaited `watchMeals(...).first` and closed the
  in-memory database inside the fake-async test zone, leaving Drift’s cache-close timer pending
  and hanging the test; fixed by using plain reads and pumping after widget disposal (matching
  the existing P2.0 widget-test cleanup pattern).
- **Lesson:** Prefer plain repository reads for assertions in Flutter widget tests and let the
  Drift timer flush with a post-disposal pump; keep reward/analytics/avatar formulas out of P2.2
  and document the approved-measure boundary when a “score” is undefined.
### 2026-12-30 — Session 2d (P2.3)

- **Task:** P2.3 — F-004 sleep/recovery + F-011 one-tap hydration on `feature/sleep-water`.
- **What I did:** Implemented production Drift `SleepRepository`/`HydrationRepository` over schema
  v2; D-08 recovery score domain/service with exact 1-decimal half-up formula, current profile
  sleep targets, shared local-day wake-date validation, imported exclusion, and range
  reconciliation; F-011 hydration service/progress; self-contained `SleepWaterModulePage`/
  `SleepWaterModuleView` UI with sleep editor and one-tap cup logging; in-memory repository,
  domain, and widget tests; `docs/P2.3_SLEEP_WATER.md`. No schema, `main.dart`, or `app_shell.dart`
  changes.
- **What I learned:** Recovery score is a domain cache owned by the D-08 service; repositories only
  persist it and must reject a captured wake date that disagrees with the shared local-day
  projection. Target changes require re-evaluating the visible range rather than trusting cached
  scores, while widgets consume domain output (never the formula). Drift stream queries inside
  widget tests need `tester.runAsync`/pumped disposal so fake-async timers do not hang the test.
- **Mistake made:** Ran a repo-wide `dart format` that touched unrelated review/Phase 2 files;
  reverted all unrelated files before continuing and formatted only the P2.3 files.
- **Lesson:** Format only files changed for the task; keep each Phase 2 branch scoped and verify
  `git status` before committing.

### 2026-12-30 — Session 1

- **Task:** Record Phase 2 authorization/awaiting dispatch in agent memory.
- **What I did:** Updated current focus to the signed Phase 1 checkpoint, accepted P1.9 schema v2
  and P1.12 dataset, and Phase 2 initial Wave A dispatch (P2.0/P2.10); no code was written.
- **What I learned:** Phase 2 is authorized but still dispatch-gated; Phase 2 branches stay
  unmerged until the Phase 3 checkpoint, and P1.8/P2.12 gates remain separate from acceptance.
- **Mistake made:** None.
- **Lesson:** Wait for a dispatch packet with branch, F-ID, dependencies, and gate state before
  implementing; keep acceptance status distinct from production seeding/release.

## Key Learnings (persistent, never rolled over)

- [L-001] Drift streams are consumed through `StreamProvider`/`StreamBuilder`, not `FutureBuilder`.
- [L-002] `flutter_svg` uses local assets and `ColorFilter` for active-state tinting; SVG layer IDs
  must come from Design's documented contract. No `SvgPicture.network`/`Image.network`.
- [L-003] `zen_transactions` is append-only; balance is the sum/guarded result, and spending must
  never make it negative. Do not keep an unaudited cached balance.
- [L-004] Never display calorie numbers, calorie burn, or decimal body weight. Use color tiers,
  trend arrows, and range bands.
- [L-005] No `INTERNET` permission and no runtime network dependency. Avoid packages that add it
  implicitly.
- [L-006] Every change references `Feature: F-###` or `Bug: B-###`; `PF-###` proposals are not valid
  production references until numbered.
- [L-007] Use injectable clocks/local-day rules for streaks, hydration, recovery, and retroactive
  logs; do not call wall-clock time deep inside domain logic.
- [L-008] FVM commands are canonical: `fvm flutter ...` / `fvm dart ...` in the project. Do not
  upgrade the pinned toolchain.
- [L-009] Analytics/insight widgets consume the Data Analyst's approved outputs and action refs;
  they do not recompute metrics, infer causes, or change coins/avatar state.
- [L-010] Exercise wiki/taxonomy/evidence IDs and visual tokens come from the Exercise Scientist
  (P1.11/P1.12) and Design (P1.13); widgets must not invent classifications, colors, or citations.
- [L-011] Supersets/circuits are workout blocks; compound/isolation are exercise classes. Keep
  set/rep/load fields distinct from body-weight trend display.
- [L-012] Meal color storage tokens are snake_case (`red`, `orange_yellow`, `green`,
  `blue_purple`, `white_brown`). Empty color tags are unknown (never zero), unknown
  processing/quality stays null, and imported meals are labelled but excluded from primary
  nutrition summaries (D-09).
- [L-013] No numeric processing score is approved; show the M-NUT-03 processing mix with unknown
  separate. In Drift Flutter widget tests, avoid awaiting a separate cached query stream inside
  the fake-async zone and pump after disposing the widget tree so Drift’s zero-duration
  stream-cache close timer fires.
- [L-014] Drift stream reads in widget tests can hang fake-async if awaited directly; await them
  through `tester.runAsync` and pump an empty widget before test end to flush subscription-close
  timers.
- [L-015] Avoid capturing futures (locks/queues) in service constructors when the service may be
  constructed in test `setUp` outside fake async; lazily create the future inside the calling
  zone so UI-triggered async Drift writes complete under `pumpAndSettle`.
- [L-016] P1.8 quotes require explicit local seeding from the validated approved asset (no
  unapproved/uncredited content); surface attribution/license plus open legal/credit/Spanish gates
  and never claim final approval. Milestone unlock (`milestones.quote_id`) is separate from quote
  spending state (`quotes.unlocked`); milestone keys are the durable idempotency guard, while
  source-event dedupe is bounded in-memory because schema v2 has no milestone source-event column.
- [L-017] F-007 charts consume P2.10 `AnalyticsInsight` values/windows/baselines/coverage and P1.12
  taxonomy IDs; never recompute metric/coverage/avatar formulas in widgets. Build trend history by
  re-anchoring the engine at earlier `today` values, keep unknown values as gaps (never zero), and
  use one accessibility summary per card. In fake-async widget tests, create a fresh preloaded
  `AssetExerciseDataSource` inside the test rather than reusing a source whose `_loadFuture` was
  cached in `setUpAll`.
- [L-018] Owner journal import (D-50/P2.14) is a narrow exception: imported sessions keep
  `origin=imported` but earn D-07 workout rewards only through the explicit importer's stable
  `owner_import:` ledger keys, while default processors, weekly/blind-spot bonuses, and milestones
  stay excluded. Keep source identity in the notes marker + ledger source ID (no schema change),
  map exercises only by approved canonical ID or a unique normalized alias, and never commit or
  test with the private journal file.
- [L-019] Tap-a-body/muscle-image exercise search (P2.15) uses only canonical 24-group IDs and the
  approved `body_*`/`group_*`/`layer_*` assets. Default matching is target-only (at least one 1.0
  member region); supporting matches (0.6/0.3) are explicit opt-in. Group roll-up is the maximum
  member-region contribution, never a sum, and widgets read the P2.1 target/supporting sets rather
  than recomputing. `lower-back`, `ribs`, and `serratus` have no direct body layer yet and the
  63-region visual mapping is still pending; list them honestly instead of inventing art or
  mappings. Keep new library filter surfaces height-neutral (header action + modal sheet) so
  P2.1 picker result visibility and tests stay intact.
- [L-020] D-08 goals own period rollover/lifecycle in the domain, not the repository or analytics:
  natural day/Monday–Sunday week/calendar month periods, one active goal overall enforced on
  repository writes (legacy multi-active rows preserved and surfaced), periodic goals advance
  directly to the current period without replay/history, and once goals complete/archive without
  reopening. Consume P2.10 metrics/D-06 outputs through adapter boundaries and keep unknown as
  `null` with a stable reason. `M-GOAL-01` reads a read-only domain snapshot; elapsed active goals
  report `rollover_pending` until reconciliation. Persisted avatar state is latest-only, so
  historical D-06 evaluation may be `historical_state_unavailable`.
- [L-021] P2.11 insight cards/recap consume P2.10 `AnalyticsInsight` fields verbatim and resolve
  the engine's `insight.<metric>.<kind>` copy keys through a localized metric-label + state-phrase
  table (EN fallback); widgets never recompute metrics/coverage/baselines or synthesize actions.
  Re-read usage-event consent at contributor-detail time and filter context refs to the insight
  window + allowlisted screen IDs (context is separate from actions and never metric evidence).
  Respect the 50-action/20-context caps and report `action_ref_count` honestly; contributor detail
  is the tappable ref destination unless a host supplies a source deep-link callback.
- [L-022] Workout blocks: straight = one exercise/no rounds; superset/circuit = 2+ distinct
  exercises, positive rounds, target sets equal to rounds; non-straight planned actual sets require
  a 0-based round within rounds while straight/ad-hoc sets reject rounds. Exercise class
  (compound/isolation) is never a block type. Multi-step Drift aggregate loads/saves in fake-async
  widget tests may need repeated `runAsync` + `pump` turns before asserting.
- [L-023] Wave C optional-wiring integration: mirror `main.dart` in shell test harnesses
  (pass `exerciseWiki`, goal/integration bundle) or new UI silently disappears; combine the P2.15
  body-image query/StreamBuilder path with P2.12 optional wiki hooks rather than choosing one;
  keep owner-import/Drift assertions in plain tests, not fake-async widget tests; and set a larger
  test surface for the combined Training library header until responsive header work lands.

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
- Tests and fixtures use synthetic data; never use the raw personal profile log.
- Do not add production features/screens beyond the task's Feature ID.

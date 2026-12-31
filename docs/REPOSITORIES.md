# Repository Interfaces — P1.5

**Status:** P1.5 accepted 2026-12-30 (merged `cc4f519`); interface contract aligned with the
accepted P1.4 schema and the accepted P1.9 schema v2 migration (`docs/SCHEMA.md`,
`lib/data/app_database.dart`), P1.10 analytics v1.0, P1.11 exercise wiki/taxonomy contract,
Design data needs, and D-07 economy rules. The interface contract remains interface-only: no
production SQL/Drift repositories are implemented and no seed data changes are made; the schema
v2 migration and matching sleep/goal contract updates were accepted and merged as `3f3fce4`
(schema v2 is current), and P2 owns the implementations. The Phase 1 Approver checkpoint was
signed off on 2026-12-30; Phase 2 is authorized.

**Source of truth:** `lib/data/repositories/`; import the barrel
`lib/data/repositories/repositories.dart`. A no-op compile fake in
`test/repository_interfaces_test.dart` verifies that every interface can be implemented together.

## 1. Contract rules

- **One repository per aggregate root.** Interfaces are plain Dart; they never expose
  `QueryExecutor`, Drift tables, raw SQL, or widget/UI concerns. Features depend on these
  contracts, not on `AppDatabase`.
- **Reactive UI reads, explicit writes.** Streams are used for UI-bound collections/current state
  (profile, logs, plans/sessions, ledger, plans, usage events); `Future` is used for point reads,
  static reference content, and commands.
- **Local dates and UTC.** [LocalDate] is a strict civil `YYYY-MM-DD` value type. Every event
  draft carries both a UTC `DateTime` and a captured `LocalDate` (or a local wake date where the
  schema requires one). All `DateTime` fields in these contracts are UTC instants.
- **Shared D-07 local-day service.** `LocalDayService` is the only source of “now” and the only
  conversion from a UTC instant to a local date. Repositories and domain services must not call
  `DateTime.now()` or re-project UTC with naive local-time arithmetic. P2 implementations inject
  `LocalDayService`; callers supply captured local dates/dates from it. Retention purges and
  scoreboard reads take an explicit `today`/`through` date.
- **Origin is explicit.** `RecordOrigin.manual`/`imported` is carried on action rows. Imported
  history is labelled and is excluded from economy rewards, streaks, and milestones (D-09);
  ledger/milestone contracts have no import path.
- **Displayable content only.** Wiki, taxonomy, localization, and quote reads serve only
  `reviewed`/`approved` content. Missing requested/fallback text returns `null`/is omitted, never
  fabricated; EN fallback is marked with `usedFallback`.
- **Validation and typed outcomes.** Repositories enforce structural/domain invariants required at
  the data boundary (enum/load combinations, positive values, block shape, idempotency, balance
  guard). Expected outcomes use typed results (`ZenLedgerAppendResult`, `UsageEventRecordResult`,
  `MilestoneRecordResult`); invalid requests may throw `RepositoryInvariantException`.
- **No domain formulas in repositories.** D-06/D-08 avatar, recovery, goal, and weight-display
  outputs are produced by the approved domain (P1.9) and only persisted/served/delegated here.
  D-07 scoreboard/streak outputs likewise come from the approved economy domain. Analytics metric
  formulas, coverage, windows, and insight selection belong to P2.10 and P1.10, not here.
- **No calories or decimal body weight.** Meal/workout contracts have no calorie or calorie-burn
  fields/APIs. Training load may be displayed exactly with kg/lb; body weight is trend/range-band
  only with no decimal read/display API.

## 2. Shared value types

| Type | File | Purpose |
|---|---|---|
| `LocalDate`, `LocalDateRange`, `LocalDayService` | `local_day.dart` | D-07 civil dates, inclusive ranges, injectable time/local-day rule |
| `RecordOrigin`, `ReviewState`, `WeightUnit`, `RepositoryInvariantException` | `repository_types.dart` | Origin labels, displayability, units, invariant failures |
| `LocalizedString`, `LocalizedValue`, `LocalizationRepository` | `localization_repository.dart` | Keyed/localization-free text with requested→EN fallback |
| `GoalType`, `GoalRecurrence`, `GoalStatus` | `goal_repository.dart` | D-08 goal type (`habit`/`trend`/`balance`) and lifecycle vocabulary (`once`/`periodic`, `active`/`completed`/`archived`) |
| `WorkoutLoad`, `WorkoutBlockType`, `LoadMode`, `WorkoutKind`, `EffortTier` | `workout_types.dart` | Load/block/session value types; non-numeric modes carry no value |
| `ExerciseClass`, `TrainingCategory`, `MovementPattern`, `JointAction`, `MuscleTissueType` | `exercise_types.dart` | Canonical P1.11 classification vocabulary |

## 3. Repository map

| Interface (file) | Aggregate root(s) | Key operations | Key invariants / boundaries |
|---|---|---|---|
| `ProfileRepository` (`profile_repository.dart`) | `user_profiles` | `watchProfile`, `readProfile`, `saveProfile` | One local profile; current targets only (no target history); sleep target ordering, positive cup volume; consent flag read-only here and preserved on save |
| `WeightTrendRepository` (`weight_trend_repository.dart`) | `weight_logs` | `watchTrend`, `recordReading`, `updateReading`, `deleteReading` | Trend/range only; `WeightTrendSnapshot` has direction + opaque D-08 band token, **no decimal weight read API**; reading input is write-only; origins labelled; D-08 policy delegated. **Phase 6 D-54** adds a separate self-tracking `WeightRepository` (`weight_repository.dart`) that intentionally exposes numeric body-composition reads for the Progress > Body view; all other surfaces should use the trend/band contract. |
| `MealRepository` (`meal_repository.dart`) | `meal_logs` | `watchMeals`, `readMeal`, `logMeal`, `updateMeal`, `deleteMeal` | Exactly five color tokens, distinct; quality/processing nullable enum or `null` unknown; no calories/grams; diversity/processing score is domain output |
| `SleepRepository` (`sleep_repository.dart`) | `sleep_logs` | `watchSleepLogs`, `readSleepLog`, `logSleep`, `updateSleep`, `deleteSleep` | Night buckets by local wake date; end > start; duration non-negative; quality and recovery feeling 1–5 (nullable); recovery feeling is a user input, recovery score is a D-08 domain output never computed here |
| `HydrationRepository` (`hydration_repository.dart`) | `water_logs` | `watchLogs`, `watchDay`, `logWater`, `updateWater`, `deleteWater` | Positive cups; daily cup total is a source aggregate; target-hit comparison/target read from profile + domain |
| `GoalRepository` (`goal_repository.dart`) | `goals` | `watchGoals`, `readGoals`, `createGoal`, `updateGoal`, `updateGoalProgress`, `setGoalStatus`, `deleteGoal` | Goal types/period dates; metric key, recurrence, status, completed date carried with `active` mirrored from status; at most one active goal enforced at the repository boundary; period rollover/completion rules are D-08 domain, repository never auto-rolls or invents transitions |
| `WorkoutPlanRepository` (`workout_plan_repository.dart`) | `workout_plans` + blocks/items | `watchPlans`, `watchPlan`, `readPlan`, `savePlan`, `deletePlan` | Atomic plan save; P1.11 §3.4 validation (straight 1 item/no rounds; superset/circuit 2+ distinct items, positive rounds, target sets = rounds); canonical exercise/equipment refs; exercise class distinct from block type; deleting plan retains sessions with null plan ID |
| `WorkoutSessionRepository` (`workout_session_repository.dart`) | `workout_logs` + `workout_set_logs` | `watchSessions`, `watchSession`, `readSession`, `recordSession`, `updateSession`, `deleteSession`, `logSet`, `updateSet`, `markSetCompleted`, `deleteSet` | Completed/actual sets require canonical `exerciseId` (including ad-hoc), reps-or-duration, valid load combos/RPE, captured local date/origin; actuals never reconstructed from targets; no rewards/calories |
| `ExerciseLibraryRepository` (`exercise_library_repository.dart`) | `exercise_entries` read paths | `watchExercises`, `readExercise` | Reviewed/approved only; localized names/summaries with fallback; local search/filter by class/category/body area/equipment; no evidence-grade filter; canonical taxonomy IDs |
| `ExerciseTaxonomyRepository` (`exercise_taxonomy_repository.dart`) | taxonomy + equipment reference tables | `readCatalog`, `readExerciseMapping` | 24 groups/63 regions/7 equipment families; region contributions 0.3/0.6/1.0; group rollup is max (never sum); target = 1.0, supporting = 0.6/0.3; `full_body` remains derived |
| `ExerciseWikiRepository` (`exercise_wiki_repository.dart`) | wiki claims/citations/terms/localized content | `readExerciseWiki`, `readClaims`, `readTerms`, `readTerm`, `readHotlinkAliases`, `search` | Claim-level E1–E4 only (no exercise-wide grade); citations source-language with localized takeaway; reviewed/approved only; only `hotlink_enabled` aliases; local search/filters; no network/tracking |
| `LocalizationRepository` (`localization_repository.dart`) | `localized_text` | `resolve`, `resolveAll`, `findMissingKeys` | Requested locale → EN fallback with `usedFallback`; displayable states only; missing never fabricated |
| `EconomyRepository` (`economy_repository.dart`) | `zen_transactions` | `watchBalance`, `readBalance`, `appendEntry`, `watchEntries`, `readEntries`, `findEntryBySourceEventId`, `readScoreboard` | Append-only, no update/delete; unique `sourceEventId` idempotency; no-negative-balance guard; balance is sum (never `balanceAfter`); scoreboard/streak is D-07 domain output; imported history excluded |
| `MilestoneRepository` (`milestone_repository.dart`) | `milestones` | `watchMilestones`, `findMilestone`, `recordMilestone`, `markSeen`, `markAllSeen` | Stable unique key idempotency; only approved in-app triggers call record; no auto-trigger/award from imported history |
| `QuoteRepository` (`quote_repository.dart`) | `quotes` | `watchQuotes`, `readQuote`, `setQuoteUnlocked` | EN/ES text/commentary with fallback marker; unlock state only; unlock spending coordinated with `EconomyRepository`; P1.8 extra provenance fields need P2 mapping/migration |
| `AvatarStateRepository` (`avatar_state_repository.dart`) | `monkey_state` | `watchAvatarState`, `readAvatarState`, `saveAvatarState` | Stores/serves D-06/D-08 domain outputs only; stage 1–5 / scores / dimensions nullable unknown, never zero; no formula or threshold here |
| `UsageEventRepository` (`usage_event_repository.dart`) | `usage_events` + profile opt-in flag | `watchOptIn`, `isOptInEnabled`, `enableOptIn`, `disableAndPurge`, `recordScreenView`, `watchEvents`, `purgeExpired` | Off by default; explicit opt-in; minimal screen ID/time/local-date only; allowlist; disable purges atomically; 30-local-day retention; single writer of consent; context only |
| `AnalyticsSourceRepository` (`analytics_source_repository.dart`) | read-only source/provenance | `readWorkoutSessions`, `readWorkoutSets`, `readMeals`, `readSleepNights`, `readWaterLogs`, `readGoalRows`, `readLedgerEntries`, `readProfileSnapshot`, `readUsageContext`, `resolveProvenance`, `invalidations` | Source rows with stable IDs/local dates/origin; notes/body weight omitted; sleep/goal rows expose schema v2 fields (recovery feeling/score; goal metric key/recurrence/status/completedAt) for domain consumption without recomputation; no metric/coverage formulas; usage context gated by opt-in; deleted refs reported missing; invalidation stream for caches |

`repositories.dart` re-exports every file above.

## 4. Cross-boundary decisions

### 4.1 Consent ownership

`UsageEventRepository` is the single writer for `user_profiles.usage_events_opt_in`, so enabling and
disabling/purging are atomic and consistent. `ProfileRepository` exposes the flag read-only via
`UserProfile.usageEventsOptIn`; `saveProfile` preserves it. Settings/onboarding use
`UsageEventRepository.enableOptIn`/`disableAndPurge` for consent. `purgeExpired` must be called by
P2 at open/foreground/periodic hooks because `AppDatabase` does not auto-purge in schema v2.
Purging removes analytics context immediately and emits an invalidation.

### 4.2 Imported history

Source rows with an origin carry `RecordOrigin`. Only explicit in-app actions may call
`EconomyRepository.appendEntry` or `MilestoneRepository.recordMilestone`; there is no import path
in those contracts. Domain services exclude imported rows from rewards/streaks/milestones;
`AnalyticsSourceRepository` exposes origin so P2.10 can label any origin segment. Weight readings
also carry origin so imported data can be labelled; weight is never a reward source.

### 4.3 Domain outputs vs data access

- **D-06/D-08:** `AvatarStateRepository` persists/serves the approved avatar outputs;
  `SleepRepository` persists the approved recovery score and carries the nullable recovery feeling
  (1–5) as the user input to the recovery domain; `GoalRepository` stores metric key, recurrence,
  status, and completion date, mirrors `active` from status, and does not roll periods or invent
  completion/archive transitions (the one-active-goal data-boundary rule is enforced there);
  `WeightTrendRepository` exposes the approved trend direction/opaque band token and delegates to
  the future weight-trend policy. Nullable fields mean unknown, not zero.
- **D-07:** `EconomyRepository` enforces ledger invariants but reward amounts, weekly keys,
  streaks, and scoreboard logic come from the approved D-07 domain; `readScoreboard` is a domain
  read model, not a repository formula.
- **P1.10/P2.10:** `AnalyticsSourceRepository` only reads source rows/provenance and emits
  invalidations. P2.10 owns windows, baselines, coverage gates, metric formulas, and insight
  selection. It consumes balance/streak/scoreboard from `EconomyRepository`, avatar state from
  `AvatarStateRepository`, exercise→group mapping from `ExerciseTaxonomyRepository`, and current
  targets from `readProfileSnapshot`; it never recomputes their formulas.
- **Provenance:** `resolveProvenance` returns only rows that still exist and reports
  `missingRefs` (including usage-event refs while consent is off); contributor views must drop
  missing/deleted/unauthorized refs. The invalidation stream covers profile/target changes, source
  inserts/updates/deletes, usage purges, taxonomy refresh, and avatar state changes so derived
  caches cannot stay stale.

### 4.4 Weight and nutrition display rules

`WeightTrendSnapshot` has no numeric weight field. `WeightReadingInput.value` is a required
write-only measurement input used to derive D-08 trend/band outputs; no repository read or UI
contract returns or formats it as a decimal. Meal contracts carry five color tokens, processing,
and optional fiber/protein-source/water ordinal ratings with no calorie, gram, or macro fields.
Training load is exact kg/lb and is separate from body weight.

### 4.5 Exercise taxonomy and localization

Taxonomy IDs, group/region rollups, target/supporting display, body-area crosswalks, and exercise
classification come from P1.11/P1.12. Library/wiki reads compose those canonical mappings and never
infer groups from exercise names or free text. The schema has no full-text index in v1/v2; library/
wiki search is local/in-memory (or a later explicit migration), locale-aware, accent-insensitive
for Spanish, and filters OR within a category/AND across categories. Citations remain in the
source language; takeaways/wiki text/terms/labels use requested-locale → EN fallback with an
explicit marker. Evidence grades stay claim-level.

## 5. Open implementation notes (P2 / P1.9)

1. **No production repositories yet.** P2 adapters should wrap Drift DAOs with `AppDatabase` plus
   injected `LocalDayService`, the usage-event screen allowlist, and the approved domain policies
   for weight/economy/recovery/avatar/goals. Keep SQL out of widgets; use transactions for atomic
   plan saves, ledger append/balance checks, goal updates, and usage-event disable+purge.
2. **P1.9 decisions confirmed; schema v2 migration applied.** D-06/D-08 avatar
   stage/stability/dimension formulas, recovery normalization/scale, goal periods/rollover, and
   weight display bands/trend thresholds are confirmed in [SCORING.md](SCORING.md). The schema v2
   migration now adds `sleep_logs.recovery_feeling` and goal metric/lifecycle fields (`metric_key`,
   `recurrence`, `status`, `completed_at`) with v1 -> v2 data migration; the matching
   `SleepRepository`/`GoalRepository` (and analytics source row) contracts carry the fields.
   Remaining for P2.3/P2.8: implement the production Drift repositories and the recovery/goals
   domain services (recovery formula, goal rollover/completion, one-active transitions, metric
   validation) and wire M-SLP-02/M-GOAL-01 consumption. The schema still has no `goal_periods`/
   target-history table and no partial unique active-goal index; those remain deferred/later
   migrations if needed. The v1 -> v2 migration preserves legacy `active=1` rows as active, so a
   v1 database with multiple active goals must be reconciled by the goals domain; repository
   writes reject creating another active goal.
3. **Usage-event retention/consent.** P2 must implement the allowlisted screen registry, atomic
   `disableAndPurge`, and a 30-local-day purge hook using the shared date service. The schema
   trigger/columns do not auto-purge.
4. **Analytics invalidation wiring.** Map Drift table update streams to
   `AnalyticsSourceInvalidation` (including broad invalidations for profile/target changes,
   usage-event purge, taxonomy refresh, and avatar state). P2.10 caches/insights rebuild from
   source queries; no insight may reference a deleted row.
5. **Content seeding and review gates.** The P1.12 dataset is accepted (merged as `9d3a18d`) but
   ingestion is outside these interfaces and production seeding remains pending. The seeding path
   must enforce reviewed/approved states, required EN/ES text with fallback coverage, claim-level
   E1–E4 citation completeness (E1–E3 need journal + institutional education), and unique
   normalized hotlink aliases. Schema v2 does not enforce “at least one exercise contribution” or
   “at least one equipment variant”; P1.12 validation covers them and intake/domain boundaries
   must retain those checks (only at-most-one primary variant is enforced by index).
6. **Quotes.** P1.8 JSON includes provenance fields beyond schema v2 (`author/work/locator/source
   edition/tone note`). P2.6 must map them or add a migration before seeding; the quote contract
   exposes only current schema-backed fields.
7. **Index/migration policy.** The P1.9 schema v2 migration and matching contract updates are
   included alongside this contract (see [SCHEMA.md](SCHEMA.md)); P1.5 itself was interface-only.
   If P2 query tests show a missing access path (search/filter/window), add an explicit future
   Drift migration plus schema snapshot; do not silently change v2. Keep the fail-fast unregistered
   transition guard.
8. **Test harness.** `test/repository_interfaces_test.dart` compiles no-op fakes and checks shared
   value types plus P1.9 sleep/goal model fields; it creates no production/raw profile data. Schema
   v2 and v1 -> v2 migration tests live in `test/app_database_test.dart` and
   `test/database_migration_test.dart`. P2 unit/query tests should cover ledger
   triggers/balance/idempotency, imported exclusion, usage-event purge/retention, wiki
   fallback/review filters, block validation, and analytics source reconciliation.

## 6. Verification

- `fvm flutter analyze` — no issues.
- `fvm flutter test` — full suite passes (including the P1.5 compile harness, schema v2 tests,
  and the v1 -> v2 migration test).
- The schema v2 migration, generated Drift code, v2 snapshot, and P1.5 sleep/goal/analytics-source
  contract updates are included. No UI/review pages or production seed data are changed.

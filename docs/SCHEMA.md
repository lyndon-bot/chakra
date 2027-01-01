# Local Data Schema — P1.4 Accepted; P1.9 Schema v2; Owner-Import Schema v3; Body-Composition Schema v4; Set-Timing Schema v5

**Status:** P1.4 accepted 2026-12-30 and merged as `cd47a5d` (release `review-5a69780`); D-48 is
confirmed. The accepted P1.9 schema migrations (`sleep_logs.recovery_feeling` and goal
metric/lifecycle fields) are applied at **schema version 2** and were accepted and merged as
`3f3fce4`. **Schema v5 is current** (F-027, 2027-01-01): it adds optional automatic set timing
to `workout_set_logs` and a local `workout_rep_timings` child table. The v4 body-composition
columns on `weight_logs` remain. It changes no v3/v4 table, index, or ledger trigger except the
F-027 additions. Schema v4 (2026-12-31, Phase 6) extended only local `weight_logs` with optional
body-fat percentage and self-rated muscle density for the owner-requested trackable body
metrics. Schema v3 (Phase 5 P5.5) added only `owner_import_entries` for the owner-approved
imported-exercise mapping/remap feature. The
matching P1.5 repository contracts are aligned (see
[REPOSITORIES.md](REPOSITORIES.md)). D-06/D-08 are confirmed in [SCORING.md](SCORING.md). The
Phase 1 Approver checkpoint was signed off on 2026-12-30; Phase 2 is authorized.
**Owner:** Infra (schema/migrations). Contracts consumed: [ANALYTICS.md](ANALYTICS.md) (P1.10,
v1.0), [EXERCISE_WIKI.md](EXERCISE_WIKI.md) (P1.11), [ECONOMY.md](ECONOMY.md) (D-07) and
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md).  
**Source of truth in code:** `lib/data/app_database.dart`, the included
`lib/data/ledger_triggers.drift`, and generated `lib/data/app_database.g.dart`.
**Snapshots:** `test/drift_schemas/zen_monkey_v1.json` (frozen v1),
`test/drift_schemas/zen_monkey_v2.json` (P1.9 v2), `test/drift_schemas/zen_monkey_v3.json` (P5.5
v3), `test/drift_schemas/zen_monkey_v4.json` (v4), and `test/drift_schemas/zen_monkey_v5.json`
(current v5). v1/v2 contain 34 tables, 27 indexes, and 2 triggers; v3/v4 contain 35 tables, 28
indexes, and 2 triggers; v5 contains **36 tables, 28 indexes, and 2 triggers**. v4 adds two
columns, not tables or indexes; v5 adds one nullable column and one table with an inline
composite unique constraint (SQLite autoindex, not a named schema index).
**Next dependent work:** P2 production repository/domain implementations (recovery and goals
services). P1.12 wiki content is accepted (merged as `9d3a18d`); P2.12 runtime UI and production
seeding remain pending and do not alter schema v2.

## 1. Database setup

- **Engine:** Drift 2.31.0 with `sqlite3` 2.9.4 and `sqlite3_flutter_libs` 0.5.42. The Drift
  toolchain is pinned to versions compatible with the Flutter 3.41.9 SDK pins (`meta 1.17.0`).
- **Class:** `AppDatabase` in `lib/data/app_database.dart`. `AppDatabase.open()` opens
  `zen_monkey.sqlite` in the app-support directory through
  `NativeDatabase.createInBackground`; tests use `NativeDatabase.memory()`.
- **Schema version:** **5**. Version 1 is the frozen initial schema
  (`test/drift_schemas/zen_monkey_v1.json`); version 2 applies the accepted P1.9 migrations (see
  §4); version 3 adds the owner-import mapping table without rebuilding v2 tables; version 4 adds
  optional body-composition columns to `weight_logs`; version 5 adds F-027 automatic set timing
  and rep-timing storage. Future changes must add ordered `onUpgrade` steps and new schema
  snapshots. `onUpgrade` deliberately throws for an unregistered transition
  rather than silently opening a mismatched database.
- **Foreign keys:** enabled for every connection in `beforeOpen` with
  `PRAGMA foreign_keys = ON`. `beforeOpen` also enables `PRAGMA recursive_triggers = ON` so an
  `INSERT OR REPLACE` cannot bypass the append-only ledger paths.
- **Local dates and UTC:** user-action rows store a captured `local_date` (`YYYY-MM-DD`) plus UTC
  event timestamps; P1.10's window rules call for local-date bucketing. Drift `dateTime` columns
  store UTC instants; follow the shared D-07 date service when writing repositories.
  `user_profiles.time_zone` records `'local'` (device timezone) or an IANA identifier; v1.0
  insights carry `timezone: local`, and captured local dates remain authoritative.
- **Append-only ledger:** two SQLite triggers are declared in `lib/data/ledger_triggers.drift`
  and included by `@DriftDatabase`, so `createAll()` and the schema snapshot both contain them:
  - `zen_transactions_no_update`
  - `zen_transactions_no_delete`

  `UPDATE`/`DELETE` on the ledger is rejected; corrections are new entries. With
  `recursive_triggers = ON`, SQLite's delete trigger also blocks the hidden delete performed by
  `INSERT OR REPLACE`; a regression test covers that path. The balance is still derived from the
  sum and guarded by the domain service.
- **Reviews/evidence:** draft content is allowed in the tables, but the UI/repositories must only
  serve `reviewed`/`approved` localized content and claims. `localized_text` keys are the
  localization contract. `exercise_entries`, `wiki_claims`, `wiki_terms`, and `localized_text`
  carry CHECKs requiring `last_reviewed` for `reviewed`/`approved` rows. `wiki_citations.year`
  and `last_verified` are required.
- **Review stores:** the review-gate Account/library features continue to use local JSON files.
  They are not the production data layer and are not written to this schema by this review build.

## 2. Table inventory (36 tables)

### 2.1 Profile, safety, and daily logs

| Table | Purpose and key constraints |
|---|---|
| `user_profiles` | Single local profile: name, weight unit (`kg`/`lb`), optional height and sleep target min/max, water target cups, cup ml, timezone (`local` or IANA), usage-events opt-in (default false), timestamps. Checks target ordering and positive cup volume. |
| `weight_logs` | Local body-weight trend records: local date, value, unit, origin, timestamp. v4 adds optional `body_fat_pct` (0–80, self-entered) and `muscle_density_rating` (1–5, self-rated definition/density); both may be NULL and lean mass is derived in the repository/UI, not stored. Never part of training volume or calorie logic; UI must not show a decimal body weight in the trend quick readout. |
| `meal_logs` | Meal type, five-color JSON array, processing level, whole-food ratio, optional P1.10 nutrition dimensions (`fiber_richness` low/medium/high, `protein_source_quality` low/mixed/high, `water_content` low/medium/high), notes, captured local date, timestamp, origin. Unknown quality values stay null. |
| `sleep_logs` | Sleep start/end, local wake date (night bucket), optional duration/quality/recovery feeling/recovery score, notes, origin, timestamps. Duration, when present, is non-negative; quality and recovery feeling are 1–5 when present; recovery score is 0–100 when present. Recovery feeling is a logging input; recovery score is a D-08 domain output/cache. Null means unknown, never zero. |
| `water_logs` | Cups for a local day, captured date, timestamp, origin. Cups are positive. Target-hit days use the current personal target. |
| `goals` | Goal type (`habit`/`trend`/`balance`), title, optional metric key, target/current value, unit, optional period and period dates, recurrence (`once`/`periodic`, default `once`), status (`active`/`completed`/`archived`, default `active`), optional completion date, active mirror flag, timestamps. `active` must mirror `status = 'active'`; completed dates are `YYYY-MM-DD` local dates. Goal metric validation, rollover/completion, and the one-active-goal rule belong to the goals domain/repository; the table stores state only. |
| `usage_events` | Local-only `screen_view` context: screen ID, event timestamp, local date, creation timestamp. No notes/input/content columns. Off by default via `user_profiles.usage_events_opt_in`; disable purges rows; 30-day retention is the P1.10 policy. |

### 2.2 Workout planning and logging

| Table | Purpose and key constraints |
|---|---|
| `workout_plans` | Plan name, optional day of week (1–7), target frequency, target muscle coverage JSON, notes, active flag, timestamps. Blocks are normalized below, not stored as an exercise ID array. |
| `workout_blocks` | Plan FK, block type `straight`/`superset`/`circuit`, order, rounds, notes. Straight blocks have null rounds; supersets/circuits require positive rounds. Order is unique per plan. |
| `workout_block_items` | Block FK, canonical exercise FK, optional equipment subtype FK, order, target sets (1–20), reps min/max, duration seconds, load mode/value/unit, target RPE, rest seconds. At least reps or duration is required; load mode/value/unit combinations follow P1.11. Order is unique per block. |
| `workout_logs` | Session-level log: optional plan FK, kind `strength`/`cardio`/`mobility`/`other`, local date, optional start/duration, effort tier `light`/`steady`/`hard` (D-07), RPE 1–10, notes, origin, timestamps. |
| `workout_set_logs` | Completed/actual set records: workout-log FK, optional block-item FK, optional round, **required canonical exercise FK**, set index, captured local date, reps/duration, completed-set load mode/value/unit, optional RPE, completion timestamp, origin, created/updated timestamps. A valid set has reps or duration; load combinations follow P1.11. The required exercise FK resolves ad-hoc logs directly (P1.10 requirement). v5 adds optional `timing_active_ms` (Foreground-active automatic set time in milliseconds; NULL = untimed, 0 = recorded zero; >= 0 and only when completed). It never reuses or overwrites `duration_seconds`. |
| `workout_rep_timings` (v5) | Optional per-rep active intervals for a completed v5 set: set-log FK cascade, `rep_index >= 0`, `active_ms >= 0`, unique `(set_log_id, rep_index)`. Marks are explicit between-mark intervals; no sensor, tempo, force, or self-reported fatigue inference. Rows persist only when mark count matches the saved rep count; analytics metrics remain owner/Data-Analyst gated. |
| `owner_import_entries` (v3) | Owner-authorized source exercise entries for imported sessions: workout-log FK (cascade), order index, source name and normalized name key, source muscle-group JSON, current canonical exercise ID, mapping method (`canonical_id`/`normalized_name`/`similarity`/`manual`/`unresolved`), reported sets/reps/load, timestamps. Unique by `(workout_log_id, order_index)`. Populated only by an explicit local owner import; used for body-part display and in-app remapping. |

### 2.3 Economy, milestones, quotes, and avatar state

| Table | Purpose and key constraints |
|---|---|
| `zen_transactions` | Append-only D-07 ledger: kind, signed amount, unique source event ID, optional exercise/effort context, note, local date, UTC creation time, balance after. Update/delete rejected by triggers; balance-after is never negative. |
| `milestones` | Stable unique milestone key, trigger timestamp, optional quote FK, seen flag. |
| `quotes` | P1.8 localization-ready quote fields: source/attribution, tradition, original text/language, EN/ES text, EN/ES commentary, license, provenance URL, translation status, themes JSON, unlock state/cost, timestamps. Content is not seeded by P1.4. |
| `monkey_state` | Domain-derived avatar cache: optional stage 1–5, muscle profile JSON, coat/posture/aura scores, Zen Stability, dimension-state JSON, last computed time. Formula/threshold ownership remains D-06/D-08. |

### 2.4 Exercise taxonomy and equipment

| Table | Purpose and key constraints |
|---|---|
| `muscle_groups` | 24 canonical groups: ID, localized display-name key, sort order. |
| `muscle_regions` | 63 canonical regions: ID, tissue type `muscle`/`tendon`, canonical/short name keys, primary group FK, sort order. |
| `muscle_group_memberships` | Group↔region membership, primary flag, membership order; composite primary key. |
| `body_areas` | Canonical body-area IDs, localized display-name keys, sort order. |
| `muscle_group_body_areas` | Derived group↔body-area mapping; composite primary key. |
| `equipment_families` | Canonical equipment family IDs, display-name keys, sort order. |
| `equipment_subtypes` | Equipment subtype IDs, family FK, display-name key, icon key, sort order. |

### 2.5 Exercise reference and wiki content

| Table | Purpose and key constraints |
|---|---|
| `exercise_entries` | Canonical exercise row: stable ID, source ID/name/ref, localized name key, class, training category, movement pattern, conditional joint action, primary equipment subtype FK, summary/technique keys, review state, last reviewed. Class/isolation/movement-pattern checks follow P1.11. |
| `exercise_muscle_contributions` | Exercise↔region contribution (0.3/0.6/1.0) with composite primary key. |
| `exercise_equipment_variants` | Exercise↔equipment subtype variants, primary flag, source label; composite primary key. A partial unique index allows at most one primary variant per exercise; at least one variant is validated by P1.5/P1.12. |
| `exercise_body_areas` | Derived exercise↔body-area rows; composite primary key. |
| `exercise_source_tokens` | Original source muscle tokens and weights with ordinal, unique per exercise/ordinal. |
| `wiki_claims` | Subject kind/ID, claim type, localized claim key, E1–E4 grade, optional caveat key, review state, last reviewed. Subject/claim/grade values follow P1.11. |
| `wiki_citations` | Citation title/authors/year/venue, DOI/PMID/URL, source kind, language, takeaway key, required last-verified date, review state. Source-kind values follow P1.11. |
| `wiki_claim_citations` | Claim↔citation join; composite primary key. |
| `wiki_terms` | Glossary/term entries: stable ID, term type, label/summary keys, review state, last reviewed. |
| `wiki_term_aliases` | Per-locale aliases, normalized alias, hotlink-enabled flag, order; unique normalized alias per locale. |
| `localized_text` | Key+locale text, review state, last reviewed; composite primary key. Keys are the localization contract. |

## 3. Indexes

Schema v2 keeps the same **27 indexes** as v1; **v3 adds one** (`idx_owner_import_entries_name_key`
on `name_key`) for 28 total. **v4 adds no specific named index**; **v5 also adds no named
index** (the rep-timing uniqueness is an inline composite constraint/SQLite autoindex), and the
28 named indexes and two ledger triggers are unchanged. `idx_goals_active` remains on
`(active, goal_type)` and continues to serve active-goal reads through the mirror flag. The list
includes:

- date indexes for weight, meal, sleep night, water, workout session (date+kind), set logs, and
  usage events;
- completed-set lookup by workout and exercise; block/item order and plan/block lookups;
- exercise search fields (`canonical_name_key`, class, training category, primary equipment);
- region lookups for group memberships and exercise contributions, body-area reverse lookups,
  claim/citation reverse joins, claim subject, citation year, and term-alias lookup;
- a partial unique primary-variant index;
- goal active/type and workout-plan name.

`localized_text` is indexable by its `(key, locale)` primary key; v1/v2 do **not** ship a
normalized full-text search index. P1.5/P2.12 must use an in-memory/local search strategy or add
an explicit schema migration if a normalized search path is required. P1.4 index coverage is a
starting set; P1.5 repository queries may add indexes if tests show a missing access path. Any
later index change is a schema migration. The v1.0 one-active-goal rule remains a goals
domain/repository invariant, not a partial unique index in v2.

## 4. Migration strategy

- **v1:** frozen initial schema. `MigrationStrategy.onCreate` runs `createAll()`, creating the 34
  tables, 27 indexes, and the two append-only ledger triggers declared in `ledger_triggers.drift`.
  `beforeOpen` enables foreign keys and recursive triggers.
- **v2:** `schemaVersion` 2. The P1.9 migration adds the following: `onUpgrade` registers an explicit ordered `from < 2`
  step using Drift's `Migrator`/`TableMigration` SQLite table-rebuild path:
  - `sleep_logs` adds `recovery_feeling INTEGER NULL` (CHECK 1–5 when present) and adds the
    `recovery_score` 0–100 CHECK. Any pre-existing out-of-range `recovery_score` value (v1 had no
    range check) is cleared to NULL before the rebuild because the score is a D-08 domain cache;
    an invalid cache is unknown and is recomputed by the recovery domain. Existing columns and
    rows are preserved, and `recovery_feeling` is NULL for migrated nights.
  - `goals` adds `metric_key TEXT NULL`, `recurrence TEXT NOT NULL DEFAULT 'once'` (CHECK
    `once`/`periodic`), `status TEXT NOT NULL DEFAULT 'active'` (CHECK
    `active`/`completed`/`archived`), and `completed_at TEXT NULL` (`length = 10` local-date
    check). It also adds the CHECK that `active` mirrors `status = 'active'`. Existing v1 rows keep
    their values; active v1 rows get `status='active'`/`recurrence='once'`, while v1
    `active=0` rows migrate to `status='archived'` with `completed_at NULL` (v1 has no
    completion date). `metric_key` remains NULL until the goals domain validates it. v1 did not
    enforce the one-active-goal rule, so if a v1 database contains multiple active goals the
    migration preserves all of them rather than choosing one to archive; the goals
    domain/repository must resolve that legacy state. v2 still has no partial unique index for
    the rule.
  - Only these two tables are rebuilt. The ledger triggers, other tables, and all 27 indexes
    (including `idx_goals_active`) remain and are checked after migration.
  - Unregistered transitions, including downgrades, still throw `StateError` instead of opening a
    mismatched database.
- **v3:** `schemaVersion` was **3**. `onUpgrade` adds only `owner_import_entries` and its
  `name_key` index. Existing v2 tables, indexes, rows, and both ledger triggers are untouched. A
  v1 database upgrades through v2 to v3 in one ordered sequence. Imported sessions created by
  v1.0.1 have no owner-import rows until the owner re-runs the import; that first re-import stores
  their source entries/muscle groups and rebuilds only their imported sets, leaving rewards,
  manual sets, and other sessions alone.
- **v4:** `schemaVersion` was **4**. `onUpgrade` rebuilds only `weight_logs` through
  Drift's `TableMigration` path to add nullable `body_fat_pct` (CHECK 0–80 when present) and
  nullable `muscle_density_rating` (CHECK 1–5 when present). All existing weight rows, timestamps,
  units, origin values, the other tables, both ledger triggers, and all 28 indexes survive. No
  existing row gets a fabricated composition value: both new fields remain NULL until the user
  logs them. A v1/v2/v3 database upgrades through the ordered steps to v4.
- **v5 (current):** `schemaVersion` is **5**. `onUpgrade` rebuilds `workout_set_logs` through
  Drift's `TableMigration` path to add nullable `timing_active_ms` (CHECK >= 0; timing only when
  `completed_at IS NOT NULL`) and creates `workout_rep_timings` with its cascade FK and
  composite unique constraint. All existing set/session data, timestamps, units, origin values,
  other tables, both ledger triggers, and all 28 named indexes survive. Legacy and imported rows
  keep NULL timing; the rep table starts empty (no backfill). A v1/v2/v3/v4 database upgrades
  through the ordered steps to v5.
- **Future versions:** each version transition must be an explicit ordered `from < N` step in
  `onUpgrade`, with a matching `test/drift_schemas/zen_monkey_v<N>.json` snapshot and migration
  tests. Keep the fail-fast transition guard.
- **Generated code:** run `fvm dart run build_runner build` after table, index, or trigger
  changes. Do not hand-edit `app_database.g.dart`.
- **Schema snapshots:** keep `zen_monkey_v1.json`, `zen_monkey_v2.json`, `zen_monkey_v3.json`,
  `zen_monkey_v4.json`, and `zen_monkey_v5.json` (current). Regenerate the current snapshot with
  `fvm dart run drift_dev schema dump lib/data/app_database.dart test/drift_schemas/zen_monkey_v5.json`.
- **Migration tests (v1/v2/v3/v4 -> v5):** `test/database_migration_test.dart` instantiates real
  v1/v2/v3/v4 databases from the tracked snapshots, including synthetic v1 sleep/goal/ledger rows
  and v4 set/session rows, then migrates through the ordered steps to `AppDatabase` at v5 through
  Drift's `SchemaVerifier.migrateAndValidate`. It asserts the resulting schema matches the committed
  v5 snapshot, all existing data/timestamps survive, `owner_import_entries` starts empty, `recovery_feeling` is NULL, the invalid
  recovery cache is cleared, migrated goal defaults/active-to-archived mapping are correct, the
  new CHECK constraints apply, both ledger triggers still exist, and the append-only update
  trigger still rejects updates. The test uses a small snapshot-backed `SchemaInstantiationHelper`
  instead of drift_dev's
  generated schema classes because the generated classes currently fail to compile for
  `localized_text.text` (conflicts with Drift's `Table.text`); the verifier still compares
  against the real tracked v5 snapshot JSON. Separate v2 -> v5, v3 -> v5, and v4 -> v5 tests
  preserve synthetic profiles, weight rows, owner-import state, sessions/sets, and ledger
  triggers; they verify pre-v5 timing stays NULL, the rep table starts empty, and the v5
  timing/rep CHECKs and cascade behavior apply.
- **Schema tests:** `test/app_database_test.dart` verifies:
  - all 36 tables, 28 named indexes, and 2 triggers exist; foreign keys and recursive triggers
    are enabled; schema is v5; and the live sqlite_master table/index/trigger names match the v5
    snapshot (v1-v4 snapshots remain frozen migration inputs);
  - unregistered transitions (downgrade, v0 start, future target) fail fast with `StateError`;
  - workout/session/set/load and nutrition-quality fields round-trip, including F-027
    `timing_active_ms` and rep-timing rows/check constraints;
  - P1.9 recovery-feeling and goal lifecycle fields round-trip, defaults apply, and CHECKs reject
    invalid feeling/score ranges, recurrence/status tokens, malformed completion dates, and an
    `active`/`status` mirror mismatch;
  - existing foreign keys, nutritional enum/contribution checks, review-metadata and
    primary-variant invariants, and UPDATE/DELETE plus INSERT OR REPLACE ledger paths still reject
    invalid writes;
  - the test runner uses the host SQLite soname on Linux (`libsqlite3.so.0`) via the `sqlite3`
    open override; Android ships the library through `sqlite3_flutter_libs`.
- **Acceptance gate:** P1.4 acceptance enabled P1.5 repository interfaces. The P1.5 sleep/goal
  contracts now carry the v2 fields (see [REPOSITORIES.md](REPOSITORIES.md)); P2 still owns the
  production implementations.

## 5. Contract reconciliation and open items

- **P1.10 (accepted):** all analytics-owned fields are present, including captured local dates,
  origin, workout session/set/load, nutrition quality enums, usage events, and the economy/streak
  source tables. `M-WRK-04` volume excludes assisted/bodyweight/band/none loads at query time.
- **P1.11 (accepted):** the exercise/taxonomy/equipment/evidence/term/localization tables implement
  the published schema plus required primary keys/checks and the required lookup indexes. The
  extra required `workout_set_logs.exercise_id` supports ad-hoc logs without a block item and
  keeps completed sets linked to canonical exercises for analytics. At-least-one variant and
  exercise-muscle contribution validation remain P1.5/P1.12 responsibilities; the partial unique
  index enforces only the at-most-one primary variant rule.
- **D-07/D-47:** the D-07 ledger has append-only triggers; D-47's usage-event retention policy is
  expressed in docs and must be enforced by P2 usage-event repository purge logic. `AppDatabase`
  does not auto-purge rows by itself in v2.
- **D-06/D-08 (confirmed):** formulas, thresholds, recovery normalization, and goal period/lifecycle
  semantics are specified in [SCORING.md](SCORING.md). Schema v2 adds only the required storage
  (`sleep_logs.recovery_feeling` and goal `metric_key`/`recurrence`/`status`/`completed_at`).
  `monkey_state` stores domain outputs; it is not a formula. `recovery_score` is a 0–100 domain
  cache, not user evidence. `workout_logs.rpe` remains stored for later rules and is not used in
  the P1.10 training-volume formula. Production recovery, goals, and avatar domain services
  remain P2 work; no production repository implementations exist.
- **P1.8:** the quote library is accepted (merged as `70959af`) and has 62 quotes with
  source/license/commentary and EN/ES; the review build exposes it as an asset-backed page. The
  `quotes` table is not seeded by this review build. The JSON carries additional provenance fields
  (author/work/locator/source edition/tone note) beyond the current table; F-006/P2.6 must map
  them or add a migration before seeding. Legal/credit and Spanish localization review remain
  release gates.
- **P1.12:** the 897-exercise wiki/evidence dataset and term registry are accepted (merged as
  `9d3a18d`; acceptance states `f6f2c89`) but are not seeded by this review build. Review states
  are approved for 174 muscle claims, 2,691 exercise claims, and 120 term claims; citations remain
  `reviewed`; evidence grades/caveats are unchanged. Schema constraints and review-state checks are
  ready; P2.12 runtime UI/search/hotlinks are implemented and Phase 5 P5.2 seeds the accepted wiki
  tables locally at startup. Search remains the local asset-backed scan.
- **P1.9 migrations (applied at v2):** [SCORING.md](SCORING.md) is accepted (D-06/D-08 confirmed).
  The schema changes (`sleep_logs.recovery_feeling` 1–5; goal `metric_key`, `recurrence`,
  `status`, `completed_at`) are now implemented in schema v2 with the v1 -> v2 migration. The P1.5
  repository contracts are updated: `SleepRepository` accepts/exposes `recoveryFeeling` and keeps
  `recoveryScore` as a domain output; `GoalRepository` carries
  `metricKey`/`recurrence`/`status`/`completedAt` (with `active` derived/mirrored) and documents
  the one-active-goal rule; `AnalyticsSourceRepository` row contracts expose the same schema
  fields. No production repository implementations exist yet. Remaining P2 work: implement the
  recovery and goals domain services (formula, rollover, completion, one-active transitions),
  Drift repository implementations, and M-SLP-02/M-GOAL-01 consumption. v2 does not add a
  `goal_periods`/period-history table, target history, or a partial unique active-goal index.
- **Migrations:** no v0 data migration exists; v1 is the first install. The v1 -> v2 migration is
  implemented and tested as described in §4. Future repair and migration rules remain under P3
  tests/approval. Trigger changes must stay in `ledger_triggers.drift` and appear in the schema
  snapshot after regeneration.
- **Body weight:** `weight_logs` stores values for local trend/range bands only; no decimal
  display or weight-bearing training-load use is permitted. D-08 owns the display bands.

## 6. Acceptance and follow-on

P1.4 and D-48 were accepted on 2026-12-30. P1.5 repository interfaces followed, and the accepted
P1.9 migrations are applied at schema v2 and merged as `3f3fce4` with matching sleep/goal contract
updates (no production repositories yet). P1.8 is accepted separately; its JSON is not seeded into
the `quotes` table. P1.12 content is accepted and merged as `9d3a18d`; P2.12 runtime UI/search/hotlinks are implemented
and Phase 5 P5.2 seeds the accepted wiki tables locally at startup (asset-backed search retained). The Phase 1 Approver checkpoint
was signed off on 2026-12-30; P2 domain/repository implementations and the outstanding P1.6/P1.8/
P2.12 gates remain.

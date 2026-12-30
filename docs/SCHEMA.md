# Local Data Schema — P1.4 Accepted

**Status:** P1.4 accepted 2026-12-30 and merged as `cd47a5d` (release `review-5a69780`); D-48 is
confirmed.
**Owner:** Infra (schema/migrations). Contracts consumed: [ANALYTICS.md](ANALYTICS.md) (P1.10,
v1.0), [EXERCISE_WIKI.md](EXERCISE_WIKI.md) (P1.11), [ECONOMY.md](ECONOMY.md) (D-07) and
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md).  
**Source of truth in code:** `lib/data/app_database.dart`, the included
`lib/data/ledger_triggers.drift`, and generated `lib/data/app_database.g.dart`.
**Snapshot:** `test/drift_schemas/zen_monkey_v1.json` (Drift schema export: 34 tables, 27
indexes, and 2 triggers).
**Next dependent work:** P1.5 repository interfaces.

## 1. Database setup

- **Engine:** Drift 2.31.0 with `sqlite3` 2.9.4 and `sqlite3_flutter_libs` 0.5.42. The Drift
  toolchain is pinned to versions compatible with the Flutter 3.41.9 SDK pins (`meta 1.17.0`).
- **Class:** `AppDatabase` in `lib/data/app_database.dart`. `AppDatabase.open()` opens
  `zen_monkey.sqlite` in the app-support directory through
  `NativeDatabase.createInBackground`; tests use `NativeDatabase.memory()`.
- **Schema version:** **1** (initial schema). There is no released prior schema; future changes
  must add ordered `onUpgrade` steps and new schema snapshots. `onUpgrade` deliberately throws
  for an unregistered transition rather than silently opening a mismatched database.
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

## 2. Table inventory (34 tables)

### 2.1 Profile, safety, and daily logs

| Table | Purpose and key constraints |
|---|---|
| `user_profiles` | Single local profile: name, weight unit (`kg`/`lb`), optional height and sleep target min/max, water target cups, cup ml, timezone (`local` or IANA), usage-events opt-in (default false), timestamps. Checks target ordering and positive cup volume. |
| `weight_logs` | Local body-weight trend records only: local date, value, unit, origin, timestamp. Never part of training volume or calorie logic; UI must not show a decimal body weight. |
| `meal_logs` | Meal type, five-color JSON array, processing level, whole-food ratio, optional P1.10 nutrition dimensions (`fiber_richness` low/medium/high, `protein_source_quality` low/mixed/high, `water_content` low/medium/high), notes, captured local date, timestamp, origin. Unknown quality values stay null. |
| `sleep_logs` | Sleep start/end, local wake date (night bucket), optional duration/quality/recovery score, notes, origin, timestamps. Duration, when present, is non-negative and quality is 1–5. Recovery score is a domain output. |
| `water_logs` | Cups for a local day, captured date, timestamp, origin. Cups are positive. Target-hit days use the current personal target. |
| `goals` | Goal type (`habit`/`trend`/`balance`), title, target/current value, unit, optional period and period dates, active flag, timestamps. Goal rollover/completion belongs to the goals domain. |
| `usage_events` | Local-only `screen_view` context: screen ID, event timestamp, local date, creation timestamp. No notes/input/content columns. Off by default via `user_profiles.usage_events_opt_in`; disable purges rows; 30-day retention is the P1.10 policy. |

### 2.2 Workout planning and logging

| Table | Purpose and key constraints |
|---|---|
| `workout_plans` | Plan name, optional day of week (1–7), target frequency, target muscle coverage JSON, notes, active flag, timestamps. Blocks are normalized below, not stored as an exercise ID array. |
| `workout_blocks` | Plan FK, block type `straight`/`superset`/`circuit`, order, rounds, notes. Straight blocks have null rounds; supersets/circuits require positive rounds. Order is unique per plan. |
| `workout_block_items` | Block FK, canonical exercise FK, optional equipment subtype FK, order, target sets (1–20), reps min/max, duration seconds, load mode/value/unit, target RPE, rest seconds. At least reps or duration is required; load mode/value/unit combinations follow P1.11. Order is unique per block. |
| `workout_logs` | Session-level log: optional plan FK, kind `strength`/`cardio`/`mobility`/`other`, local date, optional start/duration, effort tier `light`/`steady`/`hard` (D-07), RPE 1–10, notes, origin, timestamps. |
| `workout_set_logs` | Completed/actual set records: workout-log FK, optional block-item FK, optional round, **required canonical exercise FK**, set index, captured local date, reps/duration, completed-set load mode/value/unit, optional RPE, completion timestamp, origin, created/updated timestamps. A valid set has reps or duration; load combinations follow P1.11. The required exercise FK resolves ad-hoc logs directly (P1.10 requirement). |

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

The initial schema declares **27 indexes** (see `lib/data/app_database.dart` for exact
definitions), including:

- date indexes for weight, meal, sleep night, water, workout session (date+kind), set logs, and
  usage events;
- completed-set lookup by workout and exercise; block/item order and plan/block lookups;
- exercise search fields (`canonical_name_key`, class, training category, primary equipment);
- region lookups for group memberships and exercise contributions, body-area reverse lookups,
  claim/citation reverse joins, claim subject, citation year, and term-alias lookup;
- a partial unique primary-variant index;
- goal active/type and workout-plan name.

`localized_text` is indexable by its `(key, locale)` primary key; v1 does **not** ship a normalized
full-text search index. P1.5/P2.12 must use an in-memory/local search strategy or add an explicit
schema migration if a normalized search path is required. P1.4 index coverage is a starting set;
P1.5 repository queries may add indexes if tests show a missing access path. Any later index
change is a schema migration.

## 4. Migration strategy

- **v1:** `MigrationStrategy.onCreate` runs `createAll()`, which now creates the tables, indexes,
  and the two append-only ledger triggers declared in `ledger_triggers.drift`. `beforeOpen`
  enables foreign keys and recursive triggers.
- **Future versions:** each version transition must be an explicit ordered step in `onUpgrade`,
  with a matching `test/drift_schemas/zen_monkey_v<N>.json` snapshot and migration tests. The
  current `onUpgrade` throws for unregistered transitions instead of silently accepting a
  mismatched schema.
- **Generated code:** run `fvm dart run build_runner build` after table, index, or trigger
  changes. Do not hand-edit `app_database.g.dart`.
- **Schema snapshots:** `fvm dart run drift_dev schema dump lib/data/app_database.dart
  test/drift_schemas/zen_monkey_v1.json`. Keep snapshots in Git for migration verification.
- **P1.4 tests:** `test/app_database_test.dart` (4 tests) verifies:
  - all 34 tables, 27 indexes, and 2 triggers exist; foreign keys and recursive triggers are
    enabled; schema is v1; and the live sqlite_master table/index/trigger names match the
    tracked snapshot;
  - workout/session/set/load and nutrition-quality fields round-trip;
  - foreign keys, nutritional enum/contribution checks, review-metadata and primary-variant
    invariants, and UPDATE/DELETE plus INSERT OR REPLACE ledger paths reject invalid writes;
  - the test runner uses the host SQLite soname on Linux (`libsqlite3.so.0`) via the `sqlite3`
    open override; Android ships the library through `sqlite3_flutter_libs`.
- **Acceptance gate:** P1.4 acceptance enables P1.5 repository interfaces. P1.7 cannot finalize
  its aggregate-only report against source tables until this schema is accepted.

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
  does not auto-purge rows by itself in v1.
- **D-06/D-08:** avatar-stage/stability/RPE/recovery-scoring formulas and goal period semantics
  remain decisions. `monkey_state` stores domain outputs; it is not a formula. `workout_logs.rpe`
  is stored for later P1.9 rules but is not used in the P1.10 training-volume formula.
- **P1.8:** the quote-library candidate is at `review/p1.8-quote-preview` (62 quotes with
  source/license/commentary and EN/ES), and the review build exposes it as an asset-backed page.
  The `quotes` table is not seeded by this review build. The JSON carries additional provenance
  fields (author/work/locator/source edition/tone note) beyond the current table; F-006/P2.6 must
  map them or add a migration before seeding.
- **P1.12:** the 897-exercise wiki/evidence dataset is not seeded by this review build. Schema
  constraints and review-state checks are ready for it; final content, citations, EN/ES text, and
  equipment-null resolution remain with the Exercise Scientist.
- **P1.9 accepted follow-up:** [SCORING.md](SCORING.md) is accepted (D-06/D-08 confirmed) and
  requires migrations adding `sleep_logs.recovery_feeling` (1–5) and goal lifecycle/metric fields
  (`metric_key`, `recurrence`, `status`, `completed_at`). They are accepted follow-up work but are
  not in schema v1 yet; implement the migration before P2.3/P2.8 and update the matching P1.5
  repository contracts.
- **Migrations:** no v0 data migration exists; v1 is the first install. Future repair
  and migration rules remain under P3 tests/approval. Trigger changes must stay in
  `ledger_triggers.drift` and appear in the schema snapshot after regeneration.
- **Body weight:** `weight_logs` stores values for local trend/range bands only; no decimal
  display or weight-bearing training-load use is permitted. D-08 owns the display bands.

## 6. Acceptance and follow-on

P1.4 and D-48 were accepted on 2026-12-30. P1.5 repository interfaces are the next Phase 1
deliverable; P1.7 cannot finalize against source tables until those interfaces exist. The schema
remains v1; the P1.8 quote library is accepted separately and its JSON is not seeded into the
`quotes` table yet.

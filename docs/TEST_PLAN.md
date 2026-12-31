# Phase 3 Test Plan — Zen Monkey v1.0 (P3.0)

**Status:** P3.0 deliverable prepared on branch `test/phase3-testing` (based on `develop` at
`5d296a3`, after the full Phase 2 Waves A/B/C merge). This plan is a Tester artifact; it does not
merge, push, seed production data, or sign off the Phase 3 gate. The Approver owns P3.6 sign-off.

**Authority:** [PLAN.md](PLAN.md) Phase 3 (P3.0–P3.6), [ANALYTICS.md](ANALYTICS.md),
[EXERCISE_WIKI.md](EXERCISE_WIKI.md), [SCHEMA.md](SCHEMA.md), [ECONOMY.md](ECONOMY.md),
[SCORING.md](SCORING.md), [DESIGN.md](DESIGN.md), and [RISK.md](RISK.md).
**Related evidence:** [PHASE3_TEST_EVIDENCE.md](PHASE3_TEST_EVIDENCE.md) records executed commands,
results, coverage, item status, and the remaining Approver requirements.

## 1. Scope

### 1.1 In scope

Phase 3 verifies the complete integrated Phase 2 app:

- P2.0 app shell, onboarding, local profile/settings/targets, profile reset, and D-24 consent.
- P2.1 workout library, plans, sessions, sets, and canonical exercise/muscle mapping.
- P2.2 nutrition color logging, processing/diversity summaries, and unknown handling.
- P2.3 sleep/recovery (D-08) and one-tap hydration (F-011).
- P2.4 layered monkey avatar, D-06 scores, stages, hysteresis, and unknown retention.
- P2.5 append-only Zen Coin ledger, rewards, spending guard, streak, scoreboard (D-07).
- P2.6 milestone triggers, deterministic quote binding, Zen Awakening cards (F-006).
- P2.7 heatmap, radar, trend, and comparison charts on the P1.10 contract.
- P2.8 goals, D-08 periods, rollover/lifecycle, weekly/monthly summaries.
- P2.10 local deterministic analytics engine: 18 metric IDs, windows, baselines, coverage,
  provenance, and context refs.
- P2.11 inline insight cards, weekly recap, contributor detail, coverage/unknown/no-baseline states.
- P2.12 exercise/muscle/term wiki sheets, curated hotlinks, evidence badges, filters, citations.
- P2.13 straight/superset/circuit blocks, target/actual sets/reps/load/RPE, round logging.
- P2.14 owner-authorized journal import (D-50) with synthetic-fixture coverage and privacy checks.
- P2.15 offline body/muscle-image exercise filtering (F-018 extension).
- P2.9/F-014 general runtime import remains deferred by D-09; only the explicit P2.14 owner path is
  in scope. Health Connect, cloud backup, iOS/web, calorie counting, decimal body weight,
  remote/LLM narrative insights, causal/medical claims, labeled association statistics, external
  analytics, and third-party tracking are out of scope.

### 1.2 Test types

| Layer | Purpose | Location |
|---|---|---|
| Pure unit/domain | formulas, validation, windows, coverage, provenance, goals, milestones, avatar | `test/*_test.dart` |
| Drift in-memory | CRUD, constraints, migrations, streams, triggers, joins | `test/*_repository_test.dart`, `test/app_database_test.dart`, `test/database_migration_test.dart` |
| Widget | production widgets, states, accessibility semantics, error/degrade flows | `test/*_widget_test.dart`, `test/nutrition_module_test.dart`, `test/sleep_water_module_test.dart` |
| Integration (in-memory) | combined shell/modules with production wiring | `test/p2_integration_test.dart`, `test/p2_wave_b_integration_test.dart`, `test/p2_wave_c_integration_test.dart` |
| Static/guard | privacy, offline, schema column, asset/private-file checks | `test/phase3_privacy_offline_test.dart` |
| Device E2E | required airplane-mode journey on Pixel_8_API_34 | P3.4; see §11 |

### 1.3 Reference boundaries

- All test data is synthetic except the approved local content assets in `assets/data/`,
  `assets/taxonomy/`, `assets/avatars/`, and `assets/exercises/repdb/`. Accepted wiki/quote data is
  read as content fixtures; content completeness is checked separately from line coverage.
- No raw owner journal, profile, or body-weight data may be read by tests, printed to logs, or
  committed. The private file stays under gitignored `private/`.
- The test branch must not push or merge into `main`/`develop`. Phase 2 features are already
  integrated into `develop` at the base commit under the Approver's merge instruction; this gate
  does not reopen that integration. Phase 4 release work remains gated by the Phase 3 checkpoint.

## 2. Fixtures and synthetic data

### 2.1 Shared fixtures

- `test/support/test_database.dart`: `configureTestSqlite()`, `memoryDatabase()` using
  `NativeDatabase.memory()`, `FixedLocalDayService`, and `testSettings()`.
- `test/support/owner_journal_fixture.dart`: synthetic owner-journal preview bytes and expected
  aggregate mapping; no private file content.
- `test/support/quote_test_support.dart`: accepted/synthetic quote library fixtures.
- `test/analytics_test_support.dart`, `insight_test_support.dart`, `chart_test_support.dart`,
  `avatar_test_support.dart`, `economy_test_support.dart`, `goal_test_support.dart`,
  `meal_test_support.dart`, `sleep_water_test_support.dart`, `workout_test_support.dart`:
  deterministic rows and fake/read-only ports.
- Approved asset fixtures are loaded through `AssetExerciseDataSource` and
  `AssetExerciseWikiRepository`; tests that render widgets preload accepted assets in `setUpAll`
  and use `runAsync`/settle loops only where Drift streams require real turns.

### 2.2 Data rules

- Fixed clock/date everywhere (`FixedLocalDayService`); never wall-clock date for streaks, weeks,
  recovery, hydration, goals, or analytics windows.
- Opaque synthetic names/notes only; no calorie numbers, medical claims, or decimal body weight.
- Explicit `origin=manual` vs `origin=imported`; imported-history separation assertions include
  both the normal exclusion path and the scoped D-50 owner-import exception.
- Database fixtures use one fresh in-memory database per test; migration tests replay the tracked
  v1 snapshot into v2 with `SchemaVerifier.migrateAndValidate`.
- Dates use real civil dates at boundaries: local midnight, Monday–Sunday edges, year/month
  rollover, leap years, 30-day usage-event retention cutoff, and partial current periods.
- Every expected value comes from an approved rule (D-05–D-09, D-50, ANALYTICS, EXERCISE_WIKI,
  SCHEMA, DESIGN). Where no rule exists, the Tester opens a B-ID/blocker instead of inventing
  behavior.

## 3. Coverage method (P3.1 / P3.6)

### 3.1 Commands

Run from the repository root with the pinned toolchain:

```text
/home/lyn-bot/fvm/bin/fvm flutter analyze
/home/lyn-bot/fvm/bin/fvm flutter test
/home/lyn-bot/fvm/bin/fvm flutter test --coverage
```

`coverage/lcov.info` is generated locally and ignored by `.gitignore`; it is not committed.
Evidence records the exact final branch commit, commands, pass count, and coverage totals.

### 3.2 Core-logic definition and file scope

Consistent with PLAN.md §Phase 3, **core logic** is pure domain/use-case code for economy,
recovery, diversity, avatar state, milestone triggering, streak/date-boundary rules, goal
evaluation, analytics aggregation/window/coverage/insight selection, and workout block/set/load
validation. For measurement, the core scope is:

- `lib/analytics/**/*.dart` (pure analytics types, windows, registry, domain ports, engine);
- `lib/domain/**/*.dart` (economy, recovery, milestones, avatar, goals, hydration, sleep/water
  time helpers, workout validation, owner-import domain);
- `lib/features/nutrition/nutrition_domain.dart` (pure color/diversity/processing measures);
- `lib/features/insights/insight_presentation_service.dart` (read-only card/recap selection).

Files without executable lines (barrel exports such as `analytics.dart`, `avatar.dart`,
`goals.dart`, and the abstract `milestone_source.dart` interface) do not contribute line totals.

Excluded from the 70% core-logic line target, **not** from verification:

- generated Drift code (`lib/data/app_database.g.dart`), the Drift schema definitions
  (`lib/data/app_database.dart`), repositories/adapters, and database migration harness;
- UI widgets/pages/copy/formatting and platform glue (`lib/main.dart`, `lib/app/**`,
  `lib/features/**` except the two pure files above);
- review-only code (`lib/review/**`);
- content assets. Exercise/wiki/citation completeness is a content-completeness check, not line
  coverage.

Widgets, generated code, repositories, and integration glue must still have unit/widget/DB tests
where behavior matters. The overall app line percentage is reported separately and is not used to
claim the core-logic target.

### 3.3 Measurement and reporting

- Parse `coverage/lcov.info` per file: sum `LH`/`LF` lines; compute `LH/LF` for each scope. Any
  core file with executable lines that is absent from lcov is a measurement gap to resolve, not a
  100% data point.
- Report per-component percentages (analytics, economy, recovery, milestones, avatar, goals,
  hydration, sleep/water time, workout validation, diversity, owner import, insight selection),
  the aggregate core number, and the overall app number with exclusions stated.
- Target: **≥70% core-logic line coverage**. If below target, add deterministic tests for clear
  behavior gaps; never lower the target, delete/skip tests, or inflate coverage with generated or
  review code.
- Analytics totals are independently reconciled against source rows in the existing engine tests;
  coverage percentage alone is not reconciliation evidence.

## 4. Citation, evidence, and wiki validation (P3.1/P3.2/P3.3/P3.5)

### 4.1 Dataset completeness

- 897 exercises, 24 canonical groups, 63 canonical regions (61 muscle + 2 tendon), 120 terms, 7
  equipment families / 7 subtypes, and 106 citation records (104 reused muscle records + 2 pinned
  reference works) remain consistent across assets and catalog references.
- 174 muscle claims, 2,691 exercise claims, and 120 term claims remain `approved`; citations remain
  `reviewed`. Evidence grades/caveats are not silently upgraded: muscle claims 96 E2 / 54 E3 / 24
  E4, no E1; all exercise and term claims E4. E3 content must include the required institutional
  source; draft/deprecated claims and citations are withheld from display; E4 reference works are
  labeled and never sold as E1–E3 evidence.
- Every claim's direct/indirect citation IDs resolve; citations have title/authors/year/venue,
  DOI/PMID or URL, source kind, language, localized takeaway, `last_verified`, and a `reviewed`
  state. URLs use `https://`; no placeholder/TODO text; summaries/aliases are EN/ES with no
  placeholder markers and non-identical Spanish prose.
- All displayed exercise/muscle/group/equipment/term entities resolve to canonical IDs, names,
  summaries, equipment variants, body areas, class, evidence grade, citations, review state, and
  review date. Classification badges pair color with visible text and glyph.
- Citation/evidence checks explicitly record the accepted caveats: citations are verified at
  metadata/URL/abstract-or-outline level, not line-by-line full text; Spanish prose/aliases are
  machine-assisted and not native-reviewed; 28 `other` movement patterns and 37
  medium-confidence equipment/classification calls remain content-review flags; no production
  wiki table seeding is claimed.

### 4.2 Wiki UI and hotlinks

- Wiki sheets for exercise, muscle group, muscle region, term, and glossary render approved
  summaries, claims, evidence badges, caveats, citations, review metadata, and EN/ES fallback
  chips; unsupported/missing entries show honest not-available states rather than placeholders.
- Hotlinks are local and curated: whole-token, longest approved alias first, case/accent
  insensitive, locale-aware with EN fallback, search-only aliases not linked, ambiguous
  multi-target aliases not linked, and no false positives on generic words (`set`, `reps`, `rest`,
  `load`, `cardio`, common anatomy names such as `pecs`/`biceps brachii`).
- Citation URLs are displayed locally and copied via the local clipboard only. No system-browser
  hand-off, network launch, or `INTERNET` permission is added in Phase 2/P3; the missing browser
  hand-off remains a documented limitation, not a pass claim.
- The exact 63-region body-atlas visual-ID mapping remains pending; group-level body art and the
  documented pending layers (`lower-back`, `serratus`, `ribs`) are used. No 100/60/30 region
  shading or fabricated mapping is claimed.

### 4.3 Evidence suites

`test/exercise_wiki_test.dart`, `test/muscle_wiki_test.dart`, `test/wiki_terms_test.dart`,
`test/exercise_catalog_test.dart`, `test/exercise_reference_assets_test.dart`,
`test/asset_exercise_wiki_repository_test.dart`, `test/wiki_hotlink_test.dart`,
`test/exercise_wiki_ui_widget_test.dart`, and the review-gate review surface tests. Content
checks are programmatic over accepted assets plus widget tests for every displayed surface.

## 5. Color + label accessibility (P3.3/P3.4)

- Every color-coded category has a redundant channel: equipment family (base color + icon + text
  label), exercise class (shape/glyph + label), body area (icon + label), block format (bracket/
  loop cue + label), evidence grade (glyph + `E1`–`E4` code + label), meal colors (swatch + label
  + distinct shape), and selected/unknown states (semantics + label, never hue alone).
- P1.13 tokens must remain unique and disjoint from reserved food/avatar/core/status lanes;
  contrast is measured with the WCAG 2.x relative-luminance calculation and meets at least 4.5:1
  for normal text and 3:1 for graphics. Equipment/evidence soft/base pairs are checked again in
  `test/visual_system_test.dart`.
- Text alternatives and semantics are asserted for badges, chips, heatmap cells, chart states,
  body maps, selected filters, and destructive actions. No color-only meaning is allowed.
- UI must survive 200% text scaling without clipping critical controls (widget tests already
  exercise wiki/body-map/chart/meal/grid surfaces); 48 dp tap targets and focus/tap semantics are
  checked on production widgets.
- Display rules: no calorie counts, no decimal body weight, no shame/causal/medical wording;
  missing data is "not enough data"/"unknown", never zero or failure. Copy tests scan EN/ES for
  forbidden terms.

## 6. Workout-block checks (P3.1/P3.2/P3.3/P3.5)

- Rules under test (EXERCISE_WIKI §3.4, P2.13): straight = exactly one position, null rounds;
  superset/circuit = 2+ distinct exercises, positive rounds, per-position target sets equal rounds;
  duplicate exercises rejected inside one block (allowed across blocks); unique order indexes;
  rest optional; target sets 1–20.
- Per-position target: reps or duration required; reps min/max both present, integer ≥0, min≤max;
  duration >0 seconds; target RPE 1–10 in 0.5 steps; load modes `external`/`added_bodyweight`/
  `assisted` require finite value ≥0 plus `kg`/`lb`; `bodyweight`/`band`/`none` carry no numeric
  value/unit; no unit conversion and no body-weight-as-training-load.
- Actual sets: required canonical exercise ID, reps/duration, valid load, optional RPE, set/round
  index, captured local date, completion timestamp, and origin. Planned sets for superset/circuit
  require `roundIndex` 0..rounds-1; straight/ad-hoc sets reject a round; exercise/block mismatch,
  unknown exercise, and invalid combinations raise stable invariant errors.
- Exercise class (compound/isolation/movement pattern) remains distinct from block format
  (straight/superset/circuit); no widget or data path conflates them.
- UI journeys: plan builder creates all three block types without dropping positions/rounds on
  format changes; session page shows format labels, per-position round buttons, set editor round
  selector, target/actual summary, delete/undo, discard confirmation; validation errors are
  localized and actionable.
- Suites: `test/workout_validation_test.dart`, `test/workout_structures_repository_test.dart`,
  `test/workout_structures_widget_test.dart`, `test/workout_module_widget_test.dart`,
  `test/workout_repository_test.dart`, and Wave C integration coverage.

## 7. Local UI-event privacy (D-19/D-24) (P3.1/P3.2/P3.3/P3.5)

- Off by default; enabling requires an existing profile and an explicit in-app action; the
  `UsageEventRepository` is the single writer of `user_profiles.usage_events_opt_in`; profile saves
  preserve the flag; reset clears local events and profile but retains health rows.
- Minimal schema: `usage_events` has only `id`, `event_type`, `screen_id`, `occurred_at`,
  `local_date`, `created_at`; no notes, text inputs, health content, device/network identifiers, or
  free-text screen IDs. Only `screen_view` is allowed. The screen allowlist is the five top-level
  shell tabs (`home`, `training`, `nutrition`, `wellbeing`, `profile`); internal module screens
  are not recorded. Free-text/unlisted screen IDs are rejected.
- Retention: events older than 30 local days are purged automatically (cutoff is kept exactly);
  purge runs on shell open/resume. Disabling consent purges all stored events atomically.
- Analytics use: only `context_refs`, filtered to the insight window, capped at 20, all-or-nothing
  with consent. Context refs never appear as health metrics, causes, outcomes, or targets.
  Disabling/purging removes context refs immediately without changing metric values or action refs.
- No network/third-party SDK, no content-bearing columns, no other analytics event table. Static
  privacy/offline checks assert the minimal columns and absence of network APIs in production code.

## 8. Owner import privacy and no-private-file checks (P2.14/D-50) (P3.2/P3.5)

- The real owner preview file remains under `private/` (gitignored), is never listed in
  `pubspec.yaml` assets, is never copied into the repo by the importer, and is not read by CI or
  committed tests. Production code contains no reference to `private/profile` or
  `review_profile.json`.
- Tests use only `test/support/owner_journal_fixture.dart` synthetic bytes. The parser accepts
  bytes; the UI layer uses the platform picker; `lib/domain/owner_import` has no `dart:io` or
  `file_selector` import; imported raw/focus text is stored only in local `workout_logs.notes`;
  no network call or third-party service exists. Evidence reports aggregate counts only.
- Import behavior: strict preview shape; every date/id/name mapping is conservative; unresolved
  exercises are never guessed; inferred dates are flagged; no fabricated sets; D-50 rewards and
  ledger-derived streak only for confirmed dated sessions using stable `owner_import:` keys;
  re-import is idempotent; ordinary imported/starter rows remain excluded from economy, streaks,
  milestones, avatar, weekly attendance, blind-spot bonuses, and analytics metrics.
- Documented current aggregate dry-run (from the accepted P2.14 report, not rerun in this gate):
  103 dated sessions (85 recorded + 18 inferred), 238 sets, 103 rewards, 37 canonical-ID + 60
  name mappings, 860 unresolved exercise entries, 239 undated provenance entries skipped. The
  860 unresolved entries are preserved as notes without sets.
- Suites: `test/owner_journal_parser_test.dart`, `test/owner_journal_mapper_test.dart`,
  `test/owner_journal_importer_test.dart`, `test/owner_journal_import_widget_test.dart`,
  `test/phase3_privacy_offline_test.dart`, and Wave C integration coverage.

## 9. Image-search offline/no-network checks (P2.15) (P3.2/P3.3/P3.5)

- P2.15 is a purely local tap-a-body/muscle image filter over approved group-level assets and the
  canonical 24-group IDs. It does not add network, camera, photo recognition, ML, or new taxonomy
  IDs; it does not alter wiki content, citations, or evidence grades.
- Filter semantics: target-only default; explicit supporting opt-in; OR within the selected muscle
  set and AND with search text/class/equipment/limit; clear actions; selected/active semantics;
  no-match and empty states; affected-muscle detail body map with target/supporting semantics and
  pending-layer notes.
- Offline evidence: no `INTERNET` permission in the production manifest; no network packages or
  APIs in production Dart; assets are bundled locally; widget tests use preloaded local assets and
  never a network client. The installed review/debug build may show the development-only INTERNET
  overlay; that is not production evidence. P4.3 will audit the merged release manifest/APK.
- Known gaps: 63-region visual mapping pending; group-level art only; pending layers for
  `lower-back`, `serratus`, and `ribs`; group map target/supporting roles, not 100/60/30 shading.
- Suites: `test/exercise_muscle_filter_test.dart`, `test/body_image_search_widget_test.dart`,
  `test/exercise_reference_assets_test.dart`, and Wave C integration coverage.

## 10. Boundary suite checklist (P3.5)

| Area | Required boundary evidence |
|---|---|
| Empty data | Empty shell/module states; no goal/insight/chart/ledger fabrication; zero/unknown distinctions |
| Streaks | Missing day breaks streak; today/yesterday anchoring; ledger-derived streak; imported exclusion; D-50 exception |
| Economy | 10/20/30 effort; one reward per source event; negative balance rejected; retroactive 10-coin/2-per-week cap and Monday reset; append-only triggers |
| Date/time | Local midnight, Monday–Sunday and year boundaries, month length/leap year, partial-prefix baselines, 30-day retention cutoff, injected clocks |
| Migrations | v1 snapshot → v2 with data survival/defaults/legacy mapping/triggers; invalid transitions fail fast |
| Analytics | All 18 metrics, coverage gates, insufficient/no-baseline/empty/unknown states, imported exclusion/counts, provenance caps (50 action/20 context), read-only determinism |
| Goals | Natural day/week/month periods, partial periods, rollover, once/periodic lifecycle, one active goal, historical-state-unavailable, read-only M-GOAL-01 |
| Avatar/recovery | Unknown is null; D-08 formula/rounding; D-06 dims/composites/stages/hysteresis/cadence; evidence deletion clears; imported excluded |
| Imported history | Ordinary imported/starter rows excluded everywhere; only explicit D-50 owner import rewards; weekly/blind-spot/milestone/avatar exclusions remain |
| Wiki/content | Citation/evidence completeness; EN/ES fallback; missing translation; alias fallback; ambiguous/multi-target hotlinks; false-positive exclusions; no placeholders/medical claims |
| Workout blocks | Invalid shapes/rounds/sets/duplicates/unknown exercises/mixed load units/class-vs-format; valid straight/superset/circuit round logging |
| Local UI events | Off by default; profile-required opt-in; allowlist; disable+purge; retention; reset; context refs all-or-nothing; no content columns |
| Owner import privacy | Synthetic fixture only; no private path in assets/code/tests; domain no file/network I/O; idempotency; aggregate-only evidence |
| Network/offline | Production manifest no `INTERNET`; no network packages/APIs; airplane-mode device run for P3.4; review-build overlay not treated as release evidence |

## 11. Device matrix and P3.4 end-to-end

| Target | Requirement | Status / intent |
|---|---|---|
| Pixel_8_API_34 AVD (Android 14, API 34, x86_64, 1080×2400) | Required P3.4 target per PLAN/D-02; latest review build installed; airplane mode on for the journey | Executed 2026-12-30 on `emulator-5554` with airplane mode ON and signed review build `review-8b6e842`, preserving owner-import data. The executed journey covers the required P3.4 items; see [PHASE3_TEST_EVIDENCE.md](PHASE3_TEST_EVIDENCE.md) §7 for evidence and remaining caveats |
| API 36 runtime | `targetSdk 36` is compiled; no API 36 AVD exists in the environment (R-025) | Not claimed; optional follow-up if release requirements demand it |
| Host Linux unit/widget/DB | FVM Flutter 3.41.9 / Dart 3.11.5; SQLite native | Required gate; run analyze/test/coverage |
| Locale | EN/ES copy, fallback, and review-state disclosure | Covered by widget/copy tests; no locale selector in shell |
| Accessibility | 200% text scaling, contrast, color+label, semantics | Covered by widget/token tests; device color+label check executed in P3.4; no separate device 200% text-scale capture recorded |

**P3.4 device journey script (to execute on the signed review build, airplane mode ON, without
clearing/erasing user data or uninstalling the app):**

1. Record branch/commit/build identity and confirm airplane mode and the review build on
   `emulator-5554`.
2. Complete/profile an existing onboarding or local profile without wiping user data; log a
   manual workout session (straight set) with effort, show the Home avatar/economy/scoreboard
   update and a legitimate ledger entry/streak.
3. Log a 3-color manual meal, a sleep/recovery night, and hydration; verify the action-linked
   insight card, weekly recap, contributor detail (action refs), and that context refs appear only
   when usage opt-in is on.
4. Open an exercise/muscle wiki citation journey: exercise library → detail → wiki sheet → claim →
   citation; verify evidence badge (color + glyph + text), review date, EN/ES fallback, local
   copy-URL action, and term/muscle hotlink sheet transitions. Record that system-browser handoff
   is absent (documented limitation).
5. Run a color+label check on nutrition/color, equipment family, class, body area, block, and
   evidence badges (including 200% text scale where supported).
6. Build and log a straight, superset, and circuit plan/session; verify round selectors,
   per-position sets, target/actual reps/load/RPE, invalid-input error, and no class/block
   conflation.
7. Enable local usage events, navigate allowlisted tabs, verify 30-day retention/context behavior
   as observable, disable and purge, verify events and context refs disappear while metric values
   remain unchanged; confirm no network traffic/INTERNET permission on the *production* build.
8. Capture device/build/commit evidence, screenshots only if they contain no private/personal
   content, and log any defect as a B-ID.

If the installed build is a development/debug overlay or cannot be tied to the candidate review
commit, P3.4 is **blocked**, not failed or passed by analogy; the evidence report states what is
needed.

## 12. Defect and severity process

- Any discovered defect gets a new `B-###` row immediately in
  [docs/agents/BUGS.md](agents/BUGS.md) (description, found by, fix/Feature ID, status
  `open` → `in_progress` → `done`, verified by). Do not rewrite history; append new entries.
  Tester may verify a fix but cannot mark `done` from self-reported success alone; the Approver or
  Tester verifies with evidence. Sign-offs are only by Tester/Approver after evidence.
- Blocking policy: no blocking bug may remain open at P3.6. A blocking defect returns the affected
  feature to Coder/Data Analyst/Exercise Scientist and the affected tests are rerun. Tester does
  not edit production code merely to make a test pass and does not alter private owner data.
- Severity guidance:

| Severity | Examples | Gate effect |
|---|---|---|
| **Blocker** | privacy/network/permission violation, private data in Git/logs, data loss/corruption, failed migration, wrong coin/streak/avatar/milestone/analytics value, crash on a required core journey, gate rule violated | Stop; no P3.6 sign-off until fixed and re-verified |
| **Major** | wrong window/coverage/provenance, missing/incorrect citation or evidence grade, color-only meaning or contrast failure, invalid block/set accepted, broken required page/state | Block affected gate item; fix and rerun |
| **Minor** | non-obstructive copy/layout/localization issue, missing accepted non-blocking polish, documented follow-up limitation | Record; may be waived only by Approver with rationale |
| **Limitation** | accepted known gap (e.g., 860 unresolved owner entries, no system-browser handoff, P1.8 legal/Spanish, 63-region mapping, P1.6 remote protection, no wiki table seeding) | Not a hidden defect; must be explicit in the evidence report and Approver decision |

- New ambiguity that changes a rule is escalated to the Planner/Approver; the Tester does not
  invent expected behavior. A surprise first becomes a B-ID (or a documented limitation if it is
  already an accepted decision/gap), then dependent work stops.
- Test evidence must exclude raw personal health data, private file paths/contents, and secrets;
  only synthetic fixtures and aggregate counts may appear in reports/logs.

## 13. Exit criteria (P3.6 readiness)

The Tester may recommend P3.6 only when all of the following are true and evidenced; the Approver
makes the actual gate decision:

1. P3.0–P3.5 deliverables are complete: this plan, executed suites, coverage report, analytics
   reconciliation evidence, citation/veracity/wiki/hotlink evidence, accessibility/color checks,
   workout-block evidence, and defect status.
2. `fvm flutter analyze` is clean; full `fvm flutter test` passes with no skipped/deleted/
   suppressed tests; test counts are recorded.
3. Core-logic line coverage is measured on the final tree and is **≥70%** using the scope in §3;
   overall app coverage is reported honestly with exclusions; coverage artifacts are not committed.
4. Analytics totals are independently reconciled against source rows; windows/baselines/coverage,
   action/context provenance joins, imported separation, and read-only behavior pass.
5. Citation/evidence/wiki completeness, EN/ES fallback, hotlink false-positive checks, and
   missing-translation/alias boundaries pass; known content caveats are recorded.
6. Color+label and contrast/accessibility checks pass; 200% text scale checks pass where feasible;
   no color-only meaning remains.
7. Workout block/set/rep/load validation and UI journeys pass; exercise class and block format stay
   distinct.
8. Local UI-event privacy and owner-import privacy/no-private-file checks pass; local usage
   context is consent-gated, removable, and never health evidence.
9. Offline/no-network checks pass for the production inputs; P3.4 airplane-mode device journey is
   executed on the required Pixel_8_API_34 review build. If it cannot be attributed to the
   candidate build, P3.4 is explicitly blocked with the exact next step.
10. No open blocker/major defect; known limitations and unresolved gates (including 860 unresolved
    owner entries, no system-browser handoff, P1.8 legal/Spanish, 63-region mapping, P1.6 remote
    protection, wiki table seeding, and any review-build INTERNET overlay) are listed with
    impact/owner.
11. The P3.6 report (including this plan's evidence companion) is ready for Approver review; the
    Tester does not claim final sign-off.

**Non-goals / non-claims:** This plan and its evidence do not authorize pushing to `main`/`develop`,
Phase 4 integration/release steps, production seeding, schema/migration changes, or claiming a
stable release. Phase 2 features are already recorded as merged at the base commit, but no Phase 3
result is final until the Approver signs the checkpoint.

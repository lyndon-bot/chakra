# Phase 3 Test Evidence — P3.0–P3.6 (Approver accepted 2026-12-30)

**Status:** P3.0–P3.5 evidence is complete, including the executed P3.4 airplane-mode device
journey. **The Approver accepted the Phase 3 checkpoint (P3.6) on 2026-12-30** after reviewing
this package and the emulator review build ("looks good proceed") and directed Phase 4 to proceed.
This acceptance is recorded from the Approver's direction; it is not a Tester self-approval.
Known limitations and gates recorded below remain visible for release decisions.

**Post-checkpoint regression (2026-12-30):** While testing the review build, the Approver reported
that the Training → Library header/filter area filled the viewport and exercise cards were hidden
with no scrolling. **B-008** was fixed in `c532f5a`: the whole library browser (header, filters,
and results) is now one `CustomScrollView`, with a short-viewport regression test. The fix is
verified by `fvm flutter test` (**622 tests passed**), `fvm flutter analyze` (clean), and an
in-place review-signed profile build installed on `emulator-5554` while preserving the owner's
imported data. This post-sign-off fix is part of the pending Phase 4 release candidate; the final
stable release tag remains an Approver decision.

**Evidence branches:** `test/phase3-device` (merged into `develop` at `92c1693`; docs plus Tester
bug reconciliation) and `test/phase3-testing` (merged at `3455f96`; Phase 3 tests and test plan,
based on `5d296a3` after the full Phase 2 merge).
**Date:** 2026-12-30 (America/Mexico_City).
**Plan:** [TEST_PLAN.md](TEST_PLAN.md) (P3.0).
**Toolchain:** FVM 4.4.1, Flutter 3.41.9 (stable), Dart 3.11.5, Linux, SQLite in-memory tests.
**Non-claims:** The Tester did not self-approve; the acceptance above reflects the Approver's
direction. The P3.4 device journey added a synthetic meal, a test plan, and local usage events
while preserving existing owner-import data; it did not clear or uninstall the app. No private
journal text or device screenshots were committed.

## 1. Commands and results

The automated commands were run from the Phase 3 test worktree root with the pinned FVM binary:

```text
/home/lyn-bot/fvm/bin/fvm flutter analyze
/home/lyn-bot/fvm/bin/fvm flutter test
/home/lyn-bot/fvm/bin/fvm flutter test --coverage
```

Results on the tested tree (still the code tree at `3455f96`; this device branch changes docs only):

| Command | Result |
|---|---|
| `fvm flutter analyze` | **No issues found** (ran in 2.4 s) |
| `fvm flutter test` | **621 tests passed** across **79** `test/*_test.dart` files; no skips, deletions, or suppressions |
| `fvm flutter test --coverage` | **621 tests passed**; generated `coverage/lcov.info` (not committed; `/coverage/` is gitignored) |

The pre-existing suite at the base commit passed **615** tests. The Phase 3 test branch added **6**
deterministic tests in 3 new files (see §2); the total is **621**. Existing tests were not weakened,
deleted, or skipped. No code or test files changed on this device-evidence branch, so the analyzer,
test, and coverage results remain applicable; the P3.4 device journey is additional manual/device
evidence recorded in §7.

The measurement commands were last run on the tree containing all Phase 3 test files; the later
documentation-only changes do not change executable behavior.

## 2. Phase 3 verification added on the test branch (merged at `3455f96`)

| File | Tests | What it adds |
|---|---:|---|
| `test/phase3_privacy_offline_test.dart` | 3 | D-24 `usage_events` minimal-column schema check; production manifest/dependency/network-API static offline checks; no-network production source scan; no `INTERNET` in main manifest (debug/profile overlays documented); no private owner path in assets/production code; owner-import domain has no file or network I/O |
| `test/phase3_analytics_consent_test.dart` | 1 | Real in-memory Drift analytics join: 4 manual strength sessions across current/baseline windows → `M-WRK-01` ready value 2 with action refs; local usage context appears only with opt-in; `disableAndPurge` removes context refs while value and action refs stay unchanged |
| `test/phase3_wiki_tables_test.dart` | 2 | Direct Drift round-trip/join for equipment family/subtype, exercise entry, wiki claim, citation, claim-citation join, term, alias, localized text; constraints reject missing review date, bad evidence grade, and duplicate locale alias; claim deletion cascades the join but keeps the citation |

These tests are non-destructive and use only synthetic fixtures or the approved local assets. They
do not read private data or touch the emulator. This device branch adds no further tests.

## 3. Coverage summary

Core-logic scope and exclusions are defined in [TEST_PLAN.md](TEST_PLAN.md) §3: pure
`lib/analytics/**` and `lib/domain/**`, `lib/features/nutrition/nutrition_domain.dart`, and
`lib/features/insights/insight_presentation_service.dart`. Generated Drift code, UI widgets,
repositories/adapters, platform glue, review-only code, and content assets are excluded from the
70% core target (but are still tested where behavior matters; content completeness is separate).

**Core-logic line coverage: 3,560 / 3,735 = 95.31%** across 36 measured files with executable
lines. Four additional core-scope files (`analytics.dart`, `avatar.dart`, `goals.dart`,
`milestone_source.dart`) are barrel exports or an abstract interface with no executable lines, so
they do not contribute to the line totals. This meets the ≥70% target honestly.

| Component | Lines covered / total | Coverage |
|---|---:|---:|
| Analytics engine/types/windows/domain/registry | 1,232 / 1,271 | 96.93% |
| Domain total (all `lib/domain/**`) | 2,187 / 2,317 | 94.39% |
| — Economy | 455 / 485 | 93.81% |
| — Recovery | 115 / 123 | 93.50% |
| — Milestones | 97 / 101 | 96.04% |
| — Avatar | 486 / 519 | 93.64% |
| — Goals | 460 / 481 | 95.63% |
| — Hydration | 33 / 34 | 97.06% |
| — Sleep/water local time | 53 / 59 | 89.83% |
| — Workout validation | 112 / 114 | 98.25% |
| — Owner-import domain | 376 / 401 | 93.77% |
| Nutrition color/diversity measures | 67 / 68 | 98.53% |
| Insight presentation selection | 74 / 79 | 93.67% |
| **Core-logic aggregate** | **3,560 / 3,735** | **95.31%** |

Contextual numbers (not the target): all loaded app code excluding generated Drift and review-only
code is **16,519 / 18,517 = 89.21%** over 152 files; the raw lcov total including generated
`app_database.g.dart` and `lib/review/**` is **22,412 / 36,398 = 61.57%** over 170 files. The
overall/generated/review numbers are reported for honesty, not used to claim the core target.

Coverage artifact handling: `coverage/lcov.info` was generated locally and is ignored; it is not
committed. The test plan, observed counts, and scope definition are the durable evidence.

## 4. P3.0–P3.5 status

| Item | Status | Evidence and remaining condition |
|---|---|---|
| **P3.0 Test plan** | **Satisfied** | [TEST_PLAN.md](TEST_PLAN.md) covers scope, fixtures/synthetic data, coverage method, citation/evidence/wiki validation, color+label accessibility, workout-block checks, local UI-event privacy, owner-import privacy/no-private-file checks, image-search offline/no-network checks, device matrix, defect/severity process, and exit criteria |
| **P3.1 Unit suite / ≥70% core coverage** | **Satisfied (automated)** | Economy, milestones, recovery, nutrition diversity, goals, avatar derivation, analytics aggregation/window/coverage/provenance, and workout block/set/rep/load validation suites pass; core coverage is 95.31% (≥70%). See §5 and §6 |
| **P3.2 Drift/query/migration/table checks** | **Satisfied (automated)** | v1→v2 migration with real snapshots, schema 34 tables/27 indexes/2 append-only triggers, constraints, CRUD/repository tests, direct synthetic wiki/equipment/evidence table joins, usage events, real-Drift analytics action/context-reference join, and imported/consent separation. Production wiki tables are intentionally **not seeded** (see §8) |
| **P3.3 Widget tests** | **Satisfied (automated)** | Logging flows, scoreboard, insight cards/recap/contributor drill-through, coverage/unknown/no-baseline states, wiki sheets/hotlinks/evidence badges/citations, and straight/superset/circuit set-rep-load UI are covered by the suites in §5–§6, including color+label and semantics assertions |
| **P3.4 Airplane-mode device E2E** | **Satisfied (device evidence)** | Executed on `emulator-5554` / Pixel_8_API_34 with airplane mode ON, signed review build `review-8b6e842`, and existing owner-import profile/data preserved. Covered action-linked insight/recap, meal color+label, wiki citation/hotlink, straight/superset/circuit plan creation, and local UI-event opt-in/disable/purge with ledger preservation. See §7 |
| **P3.5 Boundary suite** | **Satisfied (automated)** | Empty data, streak breaks, negative balance, date/week/leap boundaries, migrations, insufficient coverage, baseline windows, imported-history separation, citation/evidence completeness, missing translation/alias fallback, hotlink false positives, invalid block/exercise combinations, local UI-event retention/disable, and owner-import privacy checks pass. See §6; P3.4 provides the device/offline check |
| **P3.6 Report / gate recommendation** | **Prepared; pending Approver sign-off** | This document, the test plan, coverage, and device evidence are ready for Approver review. The Tester does **not** sign the gate. See §9 for remaining Approver decisions |

All P3.0–P3.5 items are now satisfied by evidence. P3.6 remains the Approver's decision; no P3 item
is claimed as failed or waived.

## 5. Dependency / feature evidence (P2.0–P2.15)

| Feature / task | Primary evidence (all pass) |
|---|---|
| **P2.0** profile/onboarding/shell/consent | `widget_test`, `profile_repository_test`, `profile_store_test`, `usage_event_repository_test`, `device_local_day_service_test`, `p2_integration_test`; shell has five-tab navigation and onboarding/profiles/settings/reset; **P3.4 device consent journey** |
| **P2.1** workout library/plans/sessions | `exercise_catalog_test`, `exercise_library_test`, `workout_repository_test`, `workout_module_widget_test`, `exercise_reference_assets_test`; shell Training integration in `p2_integration_test`; **P3.4 device plan journey** |
| **P2.2** nutrition colors/diversity/processing | `nutrition_domain_test` (empty/unknown, 3-color measure, processing, rounding, imported exclusion), `nutrition_module_test` (flow, day navigation, visuals, error state), `drift_meal_repository_test`; **P3.4 device 3-color meal** |
| **P2.3** sleep/recovery/hydration | `recovery_score_test` (D-08 formula/rounding/unknown), `sleep_recovery_service_test`, `hydration_service_test`, `drift_sleep_repository_test`, `drift_hydration_repository_test`, `sleep_water_module_test`, `local_time_test` |
| **P2.4** avatar/Zen Stability | `avatar_score_calculator_test`, `avatar_domain_service_test`, `avatar_engine_integration_test`, `avatar_taxonomy_contract_test`, `drift_avatar_state_repository_test`, `monkey_avatar_widget_test`, `p2_wave_b_integration_test` |
| **P2.5** Zen Coin/scoreboard | `economy_domain_test`, `economy_service_test`, `zen_economy_test`, `drift_economy_repository_test`, `economy_scoreboard_widget_test`, `p2_wave_b_integration_test`, owner-import D-50 path in `p2_wave_c_integration_test`; **P3.4 device ledger balance 2,065 / 104 rows** |
| **P2.6** milestones/quotes | `milestone_domain_test`, `milestone_service_test`, `milestone_repository_test`, `quote_library_test`, `quote_repository_test`, `milestones_quotes_widget_test`, `p2_wave_b_integration_test` |
| **P2.7** charts | `chart_data_test`, `chart_copy_test`, `charts_widget_test`, `p2_wave_b_integration_test`; heatmap uses canonical 24 groups/body areas, state panels rather than invented data |
| **P2.8** goals | `goal_metric_evaluator_test`, `goal_service_test`, `drift_goal_repository_test`, `goals_widget_test`, `p2_wave_c_integration_test`; partial-period/rollover/lifecycle and honest unknown states |
| **P2.10** analytics engine | `analytics_engine_test` (67 cases across all 18 metrics), `analytics_windows_test`, `analytics_engine_provenance_test`, `analytics_registry_test`, `drift_analytics_source_repository_test`, `phase3_analytics_consent_test` (real Drift consent/purge join); **P3.4 device M-ECO-01 observation/recap evidence** |
| **P2.11** insight cards/recap | `insight_copy_test` (EN/ES and forbidden-language scan), `insight_presentation_test`, `insights_widget_test` (loading/ready/empty/insufficient/no-baseline/contributor/context/imported states), `p2_wave_c_integration_test`; **P3.4 device recap/contributor tap** |
| **P2.12** exercise wiki/hotlinks/citations | `exercise_wiki_test`, `muscle_wiki_test`, `wiki_terms_test`, `asset_exercise_wiki_repository_test`, `exercise_wiki_ui_widget_test`, `wiki_hotlink_test`, `phase3_wiki_tables_test`; shell/library integration in `p2_wave_c_integration_test`; **P3.4 device 3/4 Sit-Up wiki + `superset` hotlink** |
| **P2.13** straight/superset/circuit/load | `workout_validation_test`, `workout_structures_repository_test`, `workout_structures_widget_test`, plan/session round journey in `p2_wave_c_integration_test`; **P3.4 device three-block plan** |
| **P2.14** owner journal import (D-50) | `owner_journal_parser_test`, `owner_journal_mapper_test`, `owner_journal_importer_test`, `owner_journal_import_widget_test`, `p2_wave_c_integration_test`; privacy guards in `phase3_privacy_offline_test`; preserved owner-import baseline in **P3.4 device state** |
| **P2.15** body-image search | `exercise_muscle_filter_test`, `body_image_search_widget_test` (target/supporting, clear, no-match, pending layers, body-map semantics, 200% text scale), `exercise_reference_assets_test`, shell integration in `p2_wave_c_integration_test`; prior device observation: 24 group illustrations and Chest target filter |
| **Cross-cutting shell/integration** | `p2_integration_test` (navigation/writes/shared profile), `p2_wave_b_integration_test` (avatar/economy/charts/milestones/source hooks), `p2_wave_c_integration_test` (Home sections/owner import/body search/structured blocks), `widget_test` (onboarding/settings/consent/reset), `phase3_*` tests, and the §7 device evidence |

### 5.1 Analytics reconciliation and provenance evidence

- The engine consumes only explicit source rows and approved domain outputs; tests cover all 18
  P1.10 metric IDs, local-day/rolling-7/calendar-week/month windows, previous equal-length
  baselines, partial prefixes, coverage gates, `insufficient_data`/`no_baseline`/`empty`/`unknown`
  states, duplicate-night handling, imported-origin exclusion/labels, action-ref cap (50) and
  context-ref cap (20), deleted/unauthorized ref removal, deterministic IDs/timestamps, and
  read-only behavior.
- `test/phase3_analytics_consent_test.dart` adds a real Drift source join: 4 manual strength
  sessions (2 current, 2 previous baseline) produce `M-WRK-01 = 2` ready with the two current
  session action refs; opt-in context ref is attached; after `disableAndPurge`, the metric value
  and action refs are identical and context refs are empty.
- **Device journey (2026-12-30):** a manual 3-color meal produced the extra +5 reward; Zen Coin
  balance was **2,065** (previous 2,000), with the DB showing **104** `zen_transactions` rows
  summing to **2,065**. Home weekly recap/insight showed coverage complete and contributing
  actions #103 and #104; tapping #104 opened observation details for **M-ECO-01**, window
  **Dec 28–30, 2026**, action-ref source dates, and local usage context initially off. The DB was
  pulled read-only via `run-as`; no private journal content was copied into Git.
- Imported rows are excluded from primary metrics and labelled/counted separately; only the
  explicit D-50 owner path awards rewards/streak, and weekly/blind-spot/milestone/avatar/analytics
  rules remain unchanged.

### 5.2 Citation/evidence/wiki and hotlink evidence

- `exercise_wiki_test`/`muscle_wiki_test`/`wiki_terms_test` programmatically verify 897 exercises,
  24 groups, 63 regions, 120 terms, 106 citations, 174 muscle/2,691 exercise/120 term approved
  claims, review states, evidence grade counts (muscle 96 E2 / 54 E3 / 24 E4; all exercise/term
  E4; no E1), citation resolution, required fields, HTTPS URLs, EN/ES localized prose, no
  placeholder markers, and no fabricated E1–E3 exercise/term evidence.
- Repository/UI tests verify D-23 source-kind guards (E3 needs institutional evidence), draft
  withholding, E4 caveats, indirect citations, missing translations falling back to EN with an
  explicit chip, missing entries degrading to an honest not-available state, claim-level badges,
  review dates, and the local clipboard-only citation URL action.
- Hotlink tests verify longest curated alias first, whole-token matching, case/accent-insensitive
  matching, EN fallback for unsupported locales, search-only aliases excluded, ambiguous
  multi-target aliases excluded, and no false positives on excluded generic/anatomy terms.
- **Device journey:** Training → Library → **3/4 Sit-Up** → exercise wiki sheet showed approved
  review state/date, summary, **E4-insufficient** evidence badge, reference-work citations
  (muscle-map / free-exercise-db), and last-verified metadata; returning to the library, tapping the
  curated **`superset`** hotlink opened Glossary term **`term.superset`**.
- Content caveats remain recorded (see §8): metadata-level citation verification, machine-assisted
  Spanish, 28 `other` movement patterns, 37 medium-confidence equipment/classification calls,
  no production wiki-table seeding, and no 63-region visual mapping.

### 5.3 Accessibility/color+label evidence

- `visual_system_test` checks P1.13 equipment/evidence tokens are unique and disjoint from reserved
  food/avatar/core/status lanes, and computes WCAG 2.x contrast ≥4.5:1 for labels/glyphs on soft
  bases and white/base pairs.
- Widget tests assert color+label redundancy: meal swatches pair label/token/distinct shape;
  wiki evidence badges pair color with visible text/glyphs/semantics; body-image filters expose
  selected/active semantics and pending-layer notes; chart states/heatmap cells include textual
  summaries; body map semantics list target/supporting groups; 200% text scale is exercised for
  visual search.
- **Device journey:** the manual meal used **red, green, blue_purple** with labels and shapes; the
  Nutrition UI showed **`3.0 colors / meal`** and **`Meals with 3+ colors`**; the wiki evidence
  badge rendered `E4 · Insufficient` with its label. This covers the requested color+label device
  check.
- Copy scans forbid calorie counts, decimal body weight, causal/medical wording, and shaming
  language across EN/ES insight/chart copy. No color-only meaning was found in the covered
  surfaces.
- Automated token, contrast, semantics, and 200% text-scale widget checks are complete. A separate
  device 200% text-scale capture was not recorded in this journey (non-blocking; see §8).

### 5.4 Workout-block evidence

- `workout_validation_test` and repository tests cover straight (1 position, null rounds),
  superset/circuit (2+ distinct exercises, positive rounds, target sets = rounds), duplicate
  exercise rejection per block, order indexes, reps/duration rules, RPE 1–10 in 0.5 steps, load
  modes/units, class-vs-block separation, and invalid round placement invariants.
- Widget/integration tests cover live builder guards, all three block types, per-position round
  buttons/round-index persistence, set editor, target/actual summary, delete/undo, discard
  confirmation, and localized validation errors.
- **Device journey:** Training → Plans → New plan created and saved one straight block
  (3/4 Sit-Up), one superset block (90/90 Hamstring + Alternate Hammer Curl, rounds 3), and one
  circuit block (Adductor/Groin + 3/4 Sit-Up, rounds 3). The DB showed **1** `workout_plans` row,
  **3** `workout_blocks` rows (types straight/superset/circuit), and **5** `workout_block_items`
  rows with target sets 3 / reps 8–12. The plan name received an extra “by” from test-automation
  typing; this is cosmetic and not a functional defect. Actual round set logging remains covered
  by the widget/integration suites.

## 6. Boundary evidence (P3.5 detail)

| Boundary | Evidence |
|---|---|
| Empty data | Empty goal/insight/chart/scoreboard/economy states are asserted in `goals_widget_test`, `insights_widget_test`, `charts_widget_test`, `economy_scoreboard_widget_test`; no fabricated zero trend |
| Streak breaks / dates | `economy_domain_test`, `economy_service_test`, `zen_economy_test` (streak break, Monday–Sunday/year boundaries, no negative balance, one reward per source event); `analytics_windows_test` (day/week/month/leap/year/partial-prefix); `local_time_test`; `device_local_day_service_test` |
| Negative balance / spending | `economy_domain_test`, `economy_service_test` (spend rejection, retroactive 10/2-per-week cap, Monday reset, idempotency), append-only trigger tests in `app_database_test` |
| Migrations | `database_migration_test` (real v1 snapshot → v2 with data survival/defaults/legacy mapping/triggers), `app_database_test` (34 tables, 27 indexes, 2 triggers, fail-fast transitions) |
| Insufficient coverage / baselines | `analytics_engine_test` (coverage gates, no-target/no-baseline/empty/insufficient), `analytics_windows_test`, `insight_presentation_test`, `insights_widget_test` |
| Imported-history separation | `economy_service_test`, `avatar_engine_integration_test`, `goal_service_test`, `milestone_service_test`, analytics provenance tests, `p2_wave_c_integration_test`, `phase3_analytics_consent_test`; D-50 exception is limited to explicit owner import |
| Citation/evidence completeness | `exercise_wiki_test`, `muscle_wiki_test`, `wiki_terms_test`, `asset_exercise_wiki_repository_test`, `phase3_wiki_tables_test`; device wiki citation/hotlink journey in §7 |
| Missing translation/alias fallback | `asset_exercise_wiki_repository_test`, `wiki_hotlink_test`, `exercise_wiki_ui_widget_test` |
| Hotlink false positives | `wiki_hotlink_test` (whole tokens, longest match, ambiguous excluded, excluded generic/anatomy terms), real-asset alias tests; device `superset` → `term.superset` |
| Invalid block/exercise combinations | `workout_validation_test`, `workout_structures_repository_test`, `workout_structures_widget_test`, `p2_wave_c_integration_test`; valid device three-block plan save |
| Local UI-event retention/disable | `usage_event_repository_test` (off-by-default, profile required, allowlist, 30-day cutoff, atomic disable+purge, profile save preserves opt-in), `widget_test` (settings toggle/purge), `phase3_analytics_consent_test`, `phase3_privacy_offline_test`; **device opt-in → 5 events → disable/purge → 0 events with ledger preserved** |
| Owner import privacy | `phase3_privacy_offline_test` (no private assets/paths, domain no file/network I/O), synthetic-only owner suites, `p2_wave_c_integration_test` idempotency/reward scope; device preserved owner-import data without clearing/uninstalling |
| Offline production inputs | `phase3_privacy_offline_test` (main manifest 0 INTERNET, debug/profile overlays documented, 0 network dependencies/APIs, `dart:io` only in local DB path); **device airplane mode ON, `ping 8.8.8.8` unreachable, app launched and all testing local**; release manifest/APK audit remains P4.3 |

## 7. Device matrix and executed P3.4 evidence

**Device/build and environment (Approver-side device execution, 2026-12-30):**

- **Target:** `emulator-5554` / `Pixel_8_API_34` (Android 14, API 34).
- **Build:** signed review build **`review-8b6e842`** from review branch `review/phase2-full`;
  code equivalent to develop `5d296a3` plus workflow-only commit `8b6e842`; signed review profile
  APK. It was installed in place over the existing installation with the owner-import local
  profile/data preserved.
- **Network:** airplane mode **ON** (`airplane_mode_on=1`); `ping 8.8.8.8` returned
  `Network is unreachable`. The app launched, Home rendered, and all testing remained local.
  Network is turned off for the run; restoring connectivity is operational.
- **Data handling:** no app data was cleared or erased, and the app was not uninstalled. The device
  DB was pulled read-only from app-private files via `run-as`. No private journal text or device
  screenshots were copied into Git.
- **Existing owner-import data preserved:** 103 dated/inferred sessions, 238 sets, 103 Steady
  rewards, 2,060 coins, 860 unresolved exercise entries, 239 undated skipped; re-import remained
  idempotent. This is prior accepted P2.14 evidence on the same local data, referenced here as
  preserved state, not re-run as part of the new journey.

**Executed P3.4 journey:**

1. **Manual meal / color+label:** logged a meal through the Nutrition UI with three colors
   `red`, `green`, `blue_purple` using labels+shapes and saved it. Nutrition showed
   `3.0 colors / meal` and counted `Meals with 3+ colors`. DB `meal_logs` showed
   `color_tags_json = ["red","green","blue_purple"]`, `origin=manual`.
2. **Home recap / action-linked insight:** Home weekly recap/insight showed Zen Coin balance
   **2,065** (previous 2,000; the meal reward is the extra +5) with coverage complete. Contributing
   actions were entries #103 and #104; tapping #104 opened observation details for **M-ECO-01**
   (window **Dec 28–30, 2026**) with action-ref source dates and local usage context initially off.
   DB `zen_transactions` had **104** rows summing to **2,065**.
3. **Wiki citation/hotlink journey:** Training → Library → **3/4 Sit-Up** → exercise wiki sheet
   showed approved review state/date, summary, **E4 · Insufficient** evidence badge, reference-work
   citations (muscle-map / free-exercise-db), and last-verified metadata. Back in the library,
   tapping the curated **`superset`** hotlink opened Glossary term **`term.superset`**.
4. **Straight/superset/circuit planning:** Training → Plans → New plan created and saved one
   straight block (3/4 Sit-Up), one superset block (90/90 Hamstring + Alternate Hammer Curl,
   rounds 3), and one circuit block (Adductor/Groin + 3/4 Sit-Up, rounds 3). DB showed
   `workout_plans=1`, `workout_blocks=3` (types straight/superset/circuit), and
   `workout_block_items=5` with target sets 3 / reps 8–12. The plan name gained an extra “by” from
   automation typing; cosmetic only.
5. **Local UI-event opt-in/disable/purge:** enabled the consent switch and saved changes (Profile
   showed Local screen-view context **On**), navigated Home/Training/Nutrition/Wellbeing/Profile,
   and observed DB `usage_events=5` (`screen_view` ids 1–5) with
   `user_profiles.usage_events_opt_in=1`. Toggled off and saved changes; DB then showed
   `usage_events=0`, `usage_events_opt_in=0`, and `zen_transactions` unchanged at 104 rows /
   sum 2,065. This covers opt-in, disable, purge, and value preservation.
6. **Prior device observations (reference):** a P2.15 image-search sheet showed 24 group
   illustrations and tapping **Chest** applied the target filter; these were prior observations,
   not part of the new P3.4 journey.

**Interpretation and remaining device caveat:** P3.4 is satisfied by this executed journey. The
review APK is profile-mode and retains the development-only `INTERNET` overlay documented in §8;
the airplane-mode run demonstrates offline behavior, while the zero-`INTERNET` **release**
manifest/APK audit remains P4.2/P4.3. The device journey did not include a separate 200%
text-scale capture; automated 200% widget tests remain the evidence for that check.

## 8. Known defects, limitations, and outstanding gates

**New defects opened by this gate:** none. No blocker or major code defect was found in the
automated suites or the device journey. The plan-name “by” artifact is cosmetic automation typing.

**Bug reconciliation (Tester / Phase 3 evidence, not Approver sign-off):** the following earlier
bugs are now marked `done` in [docs/agents/BUGS.md](agents/BUGS.md) using real evidence. No B-ID
remains open; this is Tester verification evidence, and final gate/release sign-off remains with the
Approver.

- **B-002** — fixed on P1.0; `pubspec.lock` is tracked and not ignored (`git ls-files pubspec.lock`
  lists it; `git check-ignore` returns no match), while `/private/` remains ignored.
- **B-003** — schema v2 carries the D-21 nutrition fields (`fiber_richness`,
  `protein_source_quality`, `water_content`) and workout set/load fields (`reps`,
  `duration_seconds`, load mode/value/unit); `app_database_test` round-trips them,
  `database_migration_test` upholds v1→v2 migration, and analytics tests exercise the real metrics.
- **B-005** — `ci.yml`, `review-release.yml`, and `production-release.yml` use
  `android-actions/setup-android@v4`; the upgraded review workflow is recorded as completing its
  checks and publishing a review build, and Phase 3 evidence records successful CI/review runs
  after the upgrade.
- **B-006** — review and production workflows now generate `SHA256SUMS-<tag>.txt` from inside
  `dist/` so entries are basenames; the checksum/download verification path is recorded as fixed
  and verified.
- **B-007** — separate stable review/production keystores with certificate-fingerprint checks are
  in the release workflows; the signed review build `review-8b6e842` was installed in place over
  the previous build with owner-import data preserved, confirming the stable review cert/update-in-
  place path. (Review build is profile mode; release signing/channel remains P4.2/P4.3.)

| Limitation / gate | Impact and owner |
|---|---|
| **Owner import mapping coverage**: 860 unresolved exercise entries; 103 dated sessions (85 recorded + 18 inferred), 238 sets, 103 rewards in the accepted aggregate dry-run; 239 undated provenance entries skipped | Unresolved entries are preserved as notes without sets; no guessing. Device run preserved the existing owner-import data. Owner/Coder; documented in [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md) |
| **No system-browser handoff** for citation URLs | Citations display metadata/takeaway/DOI-PMID/URL; copy URL uses the local clipboard only. D-23 permits explicit handoff only with an approved dependency/platform decision; no `url_launcher`/network/permission was added. Design/Coder/Approver follow-up |
| **P1.8 legal/credit and Spanish localization gates** | Quote legal/credit publication and native-Spanish review remain open before F-006/commercial use; cards show the gate notice. No release credits claimed. Approver/Design/Infra |
| **P1.6 remote branch protection** | CI/PR template exist; GitHub `main`/`develop` protection still requires a repository administrator. Infra/Approver |
| **63-region visual mapping** | Group-level body art only; exact 63-region → visual-ID mapping pending; `lower-back`, `serratus`, `ribs` have no direct body layer. Design/Exercise Scientist follow-up |
| **Production wiki-table seeding / search** | Runtime wiki reads approved local assets; Drift wiki/claim/citation/term tables are schema-/CRUD-tested but not production-seeded; search is local in-memory, no full-text DB index. Coder/Approver follow-up |
| **P1.12 content caveats** | Citations verified at metadata/URL/abstract-or-outline level, not full-text line-by-line; Spanish machine-assisted; 28 `other` movement patterns and 37 medium-confidence equipment/classification calls remain flagged; all exercise/term claims E4 and no E1 claims. Exercise Scientist/Design/Approver |
| **Review build is profile mode** | P3.4 ran on profile-mode `review-8b6e842`; it declares `INTERNET` via the Flutter profile overlay. Main production manifest has 0 `INTERNET`; release manifest/APK audit is **P4.3**, not done here. Approver/Infra |
| **No API 36 device** | `targetSdk 36` compiled but runtime verified only on API 34 AVD (R-025). Tester/Infra |
| **Device 200% text scale** | The P3.4 journey covered the requested color+label check but no separate 200% text-scale device capture was recorded; automated 200% widget tests pass. Tester follow-up, non-blocking |
| **Other accepted Phase 2 limits** | No production profile/starter/journal data seeding; English inline UI chrome in several modules and no shell locale selector (EN/ES content/fallback is tested; default `en`); goal period history not stored, historical avatar state unavailable for some ended goals; retroactive backdating UI gating not enforced; no rest timer/drag-and-drop; schema allows multiple actual set rows per planned position/round while the UI presents one; no backup/export (D-12); no Health Connect (D-10); no camera/photo recognition/ML; no calorie counting or decimal body weight. Each is documented in the relevant P2 report and is non-blocking unless the Approver decides otherwise |

These limitations were not hidden or waived by this evidence package. The Approver must decide which
must be closed before Phase 2/release; several were already accepted as later follow-ups or
explicit gates in [PLAN.md](PLAN.md), [PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md), and the P2
reports.

## 9. Explicit requirements still needed for Approver P3.6 sign-off

1. **Accept the executed P3.4 evidence:** review the device journey on `Pixel_8_API_34` /
   `emulator-5554` with airplane mode ON, signed review build `review-8b6e842`, and preserved
   owner-import data described in §7. No further Tester device execution is required unless the
   Approver wants a separate 200% text-scale capture or a release-build re-run.
2. **Review-build attribution/offline interpretation:** confirm the `review-8b6e842` attribution
   and treat the profile-mode `INTERNET` overlay as non-production evidence. Require the
   P4.2/P4.3 release manifest/APK audit for the zero-`INTERNET` release claim.
3. **Accept coverage and test evidence:** confirm the core-logic scope/95.31% result, the 621-test
   pass, clean analyzer result, and the honesty of the 61.57%/89.21% contextual coverage figures;
   confirm no generated coverage artifacts are committed.
4. **Known-limitations decision:** accept or gate the owner-import 860 unresolved entries,
   no system-browser handoff, P1.8 legal/credit and Spanish localization, P1.6 remote protection,
   63-region mapping, P2.12 wiki-table seeding/search, the missing separate device 200% capture,
   and the other accepted Phase 2 limitations listed in §8. Record any waivers with rationale; do
   not silently waive them.
5. **Defect status:** B-002, B-003, B-005, B-006, and B-007 are now reconciled to `done` with
   Tester/Phase 3 evidence; confirm there is no open blocker/major defect at sign-off. Confirm no
   new schema, migration, production feature, private data, or permissions were added by the
   test/evidence branches (this device branch diff is docs-only).
6. **Approver decision:** sign the Phase 3 checkpoint (or return affected items to
   Coder/Data Analyst/Exercise Scientist). Phase 4 tasks (merge/release/APK audit) remain gated by
   that signature. The Tester does not self-approve, push, or merge.

## 10. Branch and file summary

The automated-evidence branch `test/phase3-testing` (merged into `develop` at `3455f96`) added:

- `docs/TEST_PLAN.md` — P3.0 test plan.
- `docs/PHASE3_TEST_EVIDENCE.md` — evidence package (updated by this device branch).
- `test/phase3_privacy_offline_test.dart` — privacy/offline/owner-import guards.
- `test/phase3_analytics_consent_test.dart` — real-Drift analytics/consent context join.
- `test/phase3_wiki_tables_test.dart` — equipment/wiki/evidence table CRUD/joins/constraints.
- `docs/agents/tester/MEMORY.md` and `docs/agents/PROGRESS.md` — test-gate records (history
  preserved).

This device-evidence branch `test/phase3-device` (base `3455f96`) changes docs only:

- `docs/PHASE3_TEST_EVIDENCE.md` — P3.4 executed device evidence, status updates, and bug
  reconciliation.
- `docs/TEST_PLAN.md` — device-matrix status refreshed for the executed P3.4 run.
- `docs/agents/BUGS.md` — B-002, B-003, B-005, B-006, and B-007 status reconciliation to `done`
  with Tester/Phase 3 evidence.
- `docs/agents/tester/MEMORY.md` and `docs/agents/PROGRESS.md` — appended device-evidence session
  (history preserved).

No production code, schema, migration, generated file, asset, dependency, permission, or private
data was changed by this device branch. No code/test commands were rerun on this docs-only branch;
the 621-test/coverage results above are from the merged test tree at `3455f96`. The branch remains
unpushed; the Approver owns the P3.6 decision.

## 11. Post-checkpoint addendum — P3.6 acceptance and B-008 (2026-12-30)

The Approver reviewed the signed review build and emulator data and replied **“looks good proceed”**
on 2026-12-30 (America/Mexico_City), accepting the Phase 3 checkpoint and directing Phase 4
preparation to continue. P4.1 Phase 2 integration had already landed on `develop` with green CI;
no Phase 3 gate sign-off was self-issued by the Tester.

During the same device session the Approver found **B-008** (Training → Library content fixed
header consumed the viewport; exercise cards hidden/no scroll). Fix `c532f5a`:

- `ExerciseBrowser` now uses a single `CustomScrollView`; the search field, wiki intro, filter
  rows, and sliver exercise list share one scroll extent.
- New regression coverage in `test/exercise_wiki_ui_widget_test.dart` verifies the header scrolls
  on a short phone viewport and exercise cards enter the tree.
- `fvm flutter analyze` — clean.
- `fvm flutter test` — **622 tests passed** (up from 621; no tests weakened or skipped).
- A review-signed profile APK was built with the stable review key (certificate
  `1bdd8891…20cf48`) and installed in place on `emulator-5554`; the installed build retains
  **103 workout logs, 238 set logs, 104 ledger rows / 2,065 coins, one plan**, and usage context
  remains purged (`usage_events=0`, `usage_events_opt_in=0`). The library was scrolled on device
  and exercise cards (3/4 Sit-Up, 90/90 Hamstring) became visible.
- The profile review build retains the tooling `INTERNET` overlay; the production release APK
  audit (P4.3) remains required before any stable tag.

**Owner-data continuity request (same day):** the owner asked that future versions make their
personal data available for use. D-50 remains in force: the private journal is not committed to
Git and is not bundled into public release artifacts (the production workflow audits for
`review_profile.json`/`Workout.pdf`). The local continuity path is to keep the private file,
preserve the emulator app database across same-key review updates (as done here), and re-push/
re-import it after any signing-key change. A separate non-public owner build with embedded data
would require an explicit new decision; no private data was added to the repository or any
public release by this work.

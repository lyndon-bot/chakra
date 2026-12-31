# Phase 3 Test Evidence — P3.0–P3.6 Evidence Package (Not Signed)

**Status:** Test evidence prepared for Approver review. **This is not a Phase 3 sign-off, not a
pass/fail approval, and not a release claim.** The Approver owns P3.6 and the Phase 3 checkpoint.
The Tester recommendation is: **hold sign-off pending the P3.4 airplane-mode device journey**;
all automated suites below pass and no blocker/major code defect was found in the executed tests.

**Branch:** `test/phase3-testing` (base commit `5d296a3`, `merge: integrate Phase 2 Wave C`,
which is the `develop` base named by the dispatch after the full Phase 2 merge). The local
`develop` ref later advanced to docs-only commit `d6189d8` (`docs: record full Phase 2 merge and
review build`); that commit was not merged into this test branch, per the dispatch instruction.
**Date:** 2026-12-30 (America/Mexico_City).
**Plan:** [TEST_PLAN.md](TEST_PLAN.md) (P3.0).
**Toolchain:** FVM 4.4.1, Flutter 3.41.9 (stable), Dart 3.11.5, Linux, SQLite in-memory tests.
**Non-claims:** Nothing was pushed. No Phase 2 feature, schema, migration, asset, permission,
dependency, production seeding, private owner data, or app data on the emulator was changed by this
testing task. No final gate sign-off is claimed.

## 1. Commands and results

All commands were run from this worktree root with the pinned FVM binary.

```text
/home/lyn-bot/fvm/bin/fvm flutter analyze
/home/lyn-bot/fvm/bin/fvm flutter test
/home/lyn-bot/fvm/bin/fvm flutter test --coverage
```

Final-tree results:

| Command | Result |
|---|---|
| `fvm flutter analyze` | **No issues found** (ran in 2.4 s) |
| `fvm flutter test` | **621 tests passed** across **79** `test/*_test.dart` files; no skips, deletions, or suppressions |
| `fvm flutter test --coverage` | **621 tests passed**; generated `coverage/lcov.info` (not committed; `/coverage/` is gitignored) |

The pre-existing suite at the base commit passed **615** tests. This branch adds **6** deterministic
tests in 3 new files (see §2); the final total is **621**. Existing tests were not weakened, deleted,
or skipped. `fvm flutter analyze` was rerun after the final test/format edit and remained clean.

The measurement commands were last run on the tree containing all Phase 3 test files and the
documentation; the final documentation-only commit does not change executable behavior.

## 2. New Phase 3 verification added on this branch

| File | Tests | What it adds |
|---|---:|---|
| `test/phase3_privacy_offline_test.dart` | 3 | D-24 `usage_events` minimal-column schema check; production manifest/dependency/network-API static offline checks; no-network production source scan; no `INTERNET` in main manifest (debug/profile overlays documented); no private owner path in assets/production code; owner-import domain has no file or network I/O |
| `test/phase3_analytics_consent_test.dart` | 1 | Real in-memory Drift analytics join: 4 manual strength sessions across current/baseline windows → `M-WRK-01` ready value 2 with action refs; local usage context appears only with opt-in; `disableAndPurge` removes context refs while value and action refs stay unchanged |
| `test/phase3_wiki_tables_test.dart` | 2 | Direct Drift round-trip/join for equipment family/subtype, exercise entry, wiki claim, citation, claim-citation join, term, alias, localized text; constraints reject missing review date, bad evidence grade, and duplicate locale alias; claim deletion cascades the join but keeps the citation |

These tests are non-destructive and use only synthetic fixtures or the approved local assets. They
do not read private data or touch the emulator.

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
| **P3.2 Drift/query/migration/table checks** | **Satisfied (automated)** | v1→v2 migration with real snapshots, schema 34 tables/27 indexes/2 append-only triggers, constraints, CRUD/repository tests, direct synthetic wiki/equipment/evidence table joins (new test), usage events, real-Drift analytics action/context-reference join, and imported/consent separation. Production wiki tables are intentionally **not seeded** (see §8) |
| **P3.3 Widget tests** | **Satisfied (automated)** | Logging flows, scoreboard, insight cards/recap/contributor drill-through, coverage/unknown/no-baseline states, wiki sheets/hotlinks/evidence badges/citations, and straight/superset/circuit set-rep-load UI are covered by the suites in §5–§6, including color+label and semantics assertions |
| **P3.4 Airplane-mode device E2E** | **Blocked / partial** | The required Pixel_8_API_34 airplane-mode journey was **not executed** on an attributable candidate build. In-memory production-shell/widget journeys cover many of the same behaviors, and the emulator is available, but they are not device E2E evidence. See §7 for exactly what is missing |
| **P3.5 Boundary suite** | **Satisfied (automated)** | Empty data, streak breaks, negative balance, date/week/leap boundaries, migrations, insufficient coverage, baseline windows, imported-history separation, citation/evidence completeness, missing translation/alias fallback, hotlink false positives, invalid block/exercise combinations, local UI-event retention/disable, and owner-import privacy checks pass. Device-only airplane-mode/accessibility checks remain under P3.4. See §6 |
| **P3.6 Report / gate recommendation** | **Prepared; not signed** | This document, the test plan, coverage, and evidence are ready for Approver review. The Tester does **not** sign the gate. See §9 for explicit sign-off requirements |

No P3 item is claimed as "failed": the execution that did not happen is P3.4 device E2E, which is
explicitly **blocked**, not passed by analogy.

## 5. Dependency / feature evidence (P2.0–P2.15)

| Feature / task | Primary evidence (all pass) |
|---|---|
| **P2.0** profile/onboarding/shell/consent | `widget_test`, `profile_repository_test`, `profile_store_test`, `usage_event_repository_test`, `device_local_day_service_test`, `p2_integration_test`; shell has five-tab navigation and onboarding/profiles/settings/reset |
| **P2.1** workout library/plans/sessions | `exercise_catalog_test`, `exercise_library_test`, `workout_repository_test`, `workout_module_widget_test`, `exercise_reference_assets_test`; shell Training integration in `p2_integration_test` |
| **P2.2** nutrition colors/diversity/processing | `nutrition_domain_test` (empty/unknown, 3-color measure, processing, rounding, imported exclusion), `nutrition_module_test` (flow, day navigation, visuals, error state), `drift_meal_repository_test` |
| **P2.3** sleep/recovery/hydration | `recovery_score_test` (D-08 formula/rounding/unknown), `sleep_recovery_service_test`, `hydration_service_test`, `drift_sleep_repository_test`, `drift_hydration_repository_test`, `sleep_water_module_test`, `local_time_test` |
| **P2.4** avatar/Zen Stability | `avatar_score_calculator_test`, `avatar_domain_service_test`, `avatar_engine_integration_test`, `avatar_taxonomy_contract_test`, `drift_avatar_state_repository_test`, `monkey_avatar_widget_test`, `p2_wave_b_integration_test` |
| **P2.5** Zen Coin/scoreboard | `economy_domain_test`, `economy_service_test`, `zen_economy_test`, `drift_economy_repository_test`, `economy_scoreboard_widget_test`, `p2_wave_b_integration_test`, owner-import D-50 path in `p2_wave_c_integration_test` |
| **P2.6** milestones/quotes | `milestone_domain_test`, `milestone_service_test`, `milestone_repository_test`, `quote_library_test`, `quote_repository_test`, `milestones_quotes_widget_test`, `p2_wave_b_integration_test` |
| **P2.7** charts | `chart_data_test`, `chart_copy_test`, `charts_widget_test`, `p2_wave_b_integration_test`; heatmap uses canonical 24 groups/body areas, state panels rather than invented data |
| **P2.8** goals | `goal_metric_evaluator_test`, `goal_service_test`, `drift_goal_repository_test`, `goals_widget_test`, `p2_wave_c_integration_test`; partial-period/rollover/lifecycle and honest unknown states |
| **P2.10** analytics engine | `analytics_engine_test` (67 cases across all 18 metrics), `analytics_windows_test`, `analytics_engine_provenance_test`, `analytics_registry_test`, `drift_analytics_source_repository_test`, `phase3_analytics_consent_test` (real Drift consent/purge join) |
| **P2.11** insight cards/recap | `insight_copy_test` (EN/ES and forbidden-language scan), `insight_presentation_test`, `insights_widget_test` (loading/ready/empty/insufficient/no-baseline/contributor/context/imported states), `p2_wave_c_integration_test` |
| **P2.12** exercise wiki/hotlinks/citations | `exercise_wiki_test`, `muscle_wiki_test`, `wiki_terms_test`, `asset_exercise_wiki_repository_test`, `exercise_wiki_ui_widget_test`, `wiki_hotlink_test`, `phase3_wiki_tables_test`; shell/library integration in `p2_wave_c_integration_test` |
| **P2.13** straight/superset/circuit/load | `workout_validation_test`, `workout_structures_repository_test`, `workout_structures_widget_test`, plan/session round journey in `p2_wave_c_integration_test` |
| **P2.14** owner journal import (D-50) | `owner_journal_parser_test`, `owner_journal_mapper_test`, `owner_journal_importer_test`, `owner_journal_import_widget_test`, `p2_wave_c_integration_test`; privacy guards in `phase3_privacy_offline_test` |
| **P2.15** body-image search | `exercise_muscle_filter_test`, `body_image_search_widget_test` (target/supporting, clear, no-match, pending layers, body-map semantics, 200% text scale), `exercise_reference_assets_test`, shell integration in `p2_wave_c_integration_test` |
| **Cross-cutting shell/integration** | `p2_integration_test` (navigation/writes/shared profile), `p2_wave_b_integration_test` (avatar/economy/charts/milestones/source hooks), `p2_wave_c_integration_test` (Home sections/owner import/body search/structured blocks), `widget_test` (onboarding/settings/consent/reset), `phase3_*` tests |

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
- Copy scans forbid calorie counts, decimal body weight, causal/medical wording, and shaming
  language across EN/ES insight/chart copy. No color-only meaning was found in the covered
  surfaces.
- Device-level 200% text-scale/color check remains part of P3.4 where feasible; automated token,
  contrast, semantics, and widget checks are complete.

### 5.4 Workout-block evidence

- `workout_validation_test` and repository tests cover straight (1 position, null rounds),
  superset/circuit (2+ distinct exercises, positive rounds, target sets = rounds), duplicate
  exercise rejection per block, order indexes, reps/duration rules, RPE 1–10 in 0.5 steps, load
  modes/units, class-vs-block separation, and invalid round placement invariants.
- Widget/integration tests cover live builder guards, all three block types, per-position round
  buttons/round-index persistence, set editor, target/actual summary, delete/undo, discard
  confirmation, and localized validation errors.

## 6. Boundary evidence (P3.5 detail)

| Boundary | Evidence |
|---|---|
| Empty data | Empty goal/insight/chart/scoreboard/economy states are asserted in `goals_widget_test`, `insights_widget_test`, `charts_widget_test`, `economy_scoreboard_widget_test`; no fabricated zero trend |
| Streak breaks / dates | `economy_domain_test`, `economy_service_test`, `zen_economy_test` (streak break, Monday–Sunday/year boundaries, no negative balance, one reward per source event); `analytics_windows_test` (day/week/month/leap/year/partial-prefix); `local_time_test`; `device_local_day_service_test` |
| Negative balance / spending | `economy_domain_test`, `economy_service_test` (spend rejection, retroactive 10/2-per-week cap, Monday reset, idempotency), append-only trigger tests in `app_database_test` |
| Migrations | `database_migration_test` (real v1 snapshot → v2 with data survival/defaults/legacy mapping/triggers), `app_database_test` (34 tables, 27 indexes, 2 triggers, fail-fast transitions) |
| Insufficient coverage / baselines | `analytics_engine_test` (coverage gates, no-target/no-baseline/empty/insufficient), `analytics_windows_test`, `insight_presentation_test`, `insights_widget_test` |
| Imported-history separation | `economy_service_test`, `avatar_engine_integration_test`, `goal_service_test`, `milestone_service_test`, analytics provenance tests, `p2_wave_c_integration_test`, `phase3_analytics_consent_test`; D-50 exception is limited to explicit owner import |
| Citation/evidence completeness | `exercise_wiki_test`, `muscle_wiki_test`, `wiki_terms_test`, `asset_exercise_wiki_repository_test`, `phase3_wiki_tables_test` |
| Missing translation/alias fallback | `asset_exercise_wiki_repository_test`, `wiki_hotlink_test`, `exercise_wiki_ui_widget_test` |
| Hotlink false positives | `wiki_hotlink_test` (whole tokens, longest match, ambiguous excluded, excluded generic/anatomy terms), real-asset alias tests |
| Invalid block/exercise combinations | `workout_validation_test`, `workout_structures_repository_test`, `workout_structures_widget_test`, `p2_wave_c_integration_test` |
| Local UI-event retention/disable | `usage_event_repository_test` (off-by-default, profile required, allowlist, 30-day cutoff, atomic disable+purge, profile save preserves opt-in), `widget_test` (settings toggle/purge), `phase3_analytics_consent_test`, `phase3_privacy_offline_test` |
| Owner import privacy | `phase3_privacy_offline_test` (no private assets/paths, domain no file/network I/O), synthetic-only owner suites, `p2_wave_c_integration_test` idempotency/reward scope |
| Offline production inputs | `phase3_privacy_offline_test` (main manifest 0 INTERNET, debug/profile overlays documented, 0 network dependencies/APIs, `dart:io` only in local DB path); device airplane-mode run outstanding (P3.4) |

## 7. Device matrix and P3.4 blocking evidence

**Environment observed (read-only; no app data was cleared, erased, or uninstalled):**

```text
adb devices: emulator-5554    device
sys.boot_completed: 1
Android release: 14; SDK: 34; ABI/model: sdk_gphone64_x86_64; display: 1080x2400
airplane_mode_on: 0 (not toggled by this task)
package: com.lyndonbot.zen_monkey
  versionName=0.1.0 versionCode=1 minSdk=24 targetSdk=36
  lastUpdateTime=2026-12-30 21:02:31
  requested/granted android.permission.INTERNET (profile-mode review build overlay)
```

**Why P3.4 is blocked, not passed:**

1. The required P3.4 journey is an **end-to-end run on `Pixel_8_API_34` in airplane mode** covering
   an action-linked insight, a muscle/exercise wiki citation and hotlink journey, a color+label
   check, a straight/superset/circuit planning journey, and local UI-event opt-in/disable/purge.
   That journey was **not executed**. The installed app's user data was not touched because it
   may contain owner data, and a device journey that logs/imports data could alter it.
2. The installed package is consistent in time and version with the recorded latest signed review
   build **`review-8b6e842`** (full Phase 2 preview; the review workflow builds
   `flutter build apk --profile -t lib/main.dart`), but no on-device build/commit marker was read.
   **Build attribution is not verified** on the emulator.
3. The installed package requests `android.permission.INTERNET`. That is expected for Flutter
   **profile/debug** overlays (`android/app/src/profile/AndroidManifest.xml` and `debug/…` each add
   it), and the main production manifest has **0** `INTERNET` declarations. It is **not**
   evidence of a production release violation, but it also means the installed profile build
   cannot serve as the release-manifest offline audit. P4.2/P4.3 must build and inspect the release
   APK/manifest.
4. Airplane mode is currently off. The task did not toggle it or mutate app data; a controlled
   review-profile/device run must be performed and recorded.
5. The repository has no committed `integration_test` harness/dependency; P3.4 has so far relied
   on device/manual evidence. In-memory widget/integration tests are useful equivalents for the
   behavioral journey but do not replace the PLAN-required device run.

**What is already covered in-memory (supporting, not a substitute):** production-shell widget
integration for navigation/writes/shared profile (`p2_integration_test`), Home avatar/economy/
charts/milestones and source hooks (`p2_wave_b_integration_test`), Home goals/insights/recap,
owner import, body-image search, structured superset plan/session (`p2_wave_c_integration_test`),
consent toggle/purge and reset (`widget_test`), and the real-Drift analytics consent join
(`phase3_analytics_consent_test`).

**Minimum next step for P3.4:** on `emulator-5554` / `Pixel_8_API_34`, run the §11 script from
[TEST_PLAN.md](TEST_PLAN.md) against a named review build/commit (for example `review-8b6e842` or a
new signed build), with airplane mode **on**, a non-personal/approved reviewer profile or
controlled profile state, and no erasure of existing owner data. Record build identity, steps,
screenshots without private content, and results. Confirm the profile/debug `INTERNET` overlay is
understood and rely on P4.3 for the release manifest/APK audit.

## 8. Known defects, limitations, and outstanding gates

**New defects opened by this gate:** none. No blocker or major defect was found in the executed
automated suites. P3.4's missing device run is an evidence/execution gap, not a code defect.
Existing `docs/agents/BUGS.md` entries still shown as not done are earlier tracking/CI/release
items: B-002 (`.gitignore` fix evidence exists; status stale), B-003 (schema/metrics fix evidence
exists; status stale), B-005 (CI setup-android rerun), B-006 (checksum path rerun), B-007 (signing/
review-key verification). They should be reconciled by the Approver/Planner before final gate
sign-off; they were not re-verified here.

| Limitation / gate | Impact and owner |
|---|---|
| **Owner import mapping coverage**: 860 unresolved exercise entries; 103 dated sessions (85 recorded + 18 inferred), 238 sets, 103 rewards in the accepted aggregate dry-run; 239 undated provenance entries skipped | Unresolved entries are preserved as notes without sets; no guessing. Owner/Coder; documented in [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md). Dry-run was aggregate-only and not rerun on private data here |
| **No system-browser handoff** for citation URLs | Citations display metadata/takeaway/DOI-PMID/URL; copy URL uses the local clipboard only. D-23 permits explicit handoff only with an approved dependency/platform decision; no `url_launcher`/network/permission was added. Design/Coder/Approver follow-up |
| **P1.8 legal/credit and Spanish localization gates** | Quote legal/credit publication and native-Spanish review remain open before F-006/commercial use; cards show the gate notice. No release credits claimed. Approver/Design/Infra |
| **P1.6 remote branch protection** | CI/PR template exist; GitHub `main`/`develop` protection still requires a repository administrator. Infra/Approver |
| **63-region visual mapping** | Group-level body art only; exact 63-region → visual-ID mapping pending; `lower-back`, `serratus`, `ribs` have no direct body layer. Design/Exercise Scientist follow-up |
| **Production wiki-table seeding / search** | Runtime wiki reads approved local assets; Drift wiki/claim/citation/term tables are schema-/CRUD-tested but not production-seeded; search is local in-memory, no full-text DB index. Coder/Approver follow-up |
| **P1.12 content caveats** | Citations verified at metadata/URL/abstract-or-outline level, not full-text line-by-line; Spanish machine-assisted; 28 `other` movement patterns and 37 medium-confidence equipment/classification calls remain flagged; all exercise/term claims E4 and no E1 claims. Exercise Scientist/Design/Approver |
| **Review build is profile mode** | Installed review package declares `INTERNET` via profile overlay; production release manifest/APK audit is **P4.3**, not done here. Approver/Infra |
| **No API 36 device** | `targetSdk 36` compiled but runtime verified only on API 34 AVD (R-025). Tester/Infra |
| **Other accepted Phase 2 limits** | No production profile/starter/journal data seeding; English inline UI chrome in several modules and no shell locale selector (EN/ES content/fallback is tested; default `en`); goal period history not stored, historical avatar state unavailable for some ended goals; retroactive backdating UI gating not enforced; no rest timer/drag-and-drop; schema allows multiple actual set rows per planned position/round while the UI presents one; no backup/export (D-12); no Health Connect (D-10); no camera/photo recognition/ML; no calorie counting or decimal body weight. Each is documented in the relevant P2 report and is non-blocking unless the Approver decides otherwise |

These limitations were not hidden or waived by this evidence package. The Approver must decide which
must be closed before Phase 2/release; several were already accepted as later follow-ups or
explicit gates in [PLAN.md](PLAN.md), [PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md), and the P2
reports.

## 9. Explicit requirements still needed for Approver P3.6 sign-off

1. **P3.4 execution:** run the airplane-mode device journey on `Pixel_8_API_34` against a named
   review build/commit (or explicitly accept the Tester's documented blocker and decide whether
   in-memory evidence is sufficient; PLAN.md currently requires the device journey). Record build
   identity, device state, journey steps, and results without touching private owner data.
2. **Review-build attribution/offline interpretation:** confirm the installed build corresponds to
   `review-8b6e842` (or publish/install a new signed review build), and explicitly treat the
   profile/debug `INTERNET` overlay as non-production evidence. Require the P4.2/P4.3 release
   manifest/APK audit for the zero-`INTERNET` release claim.
3. **Accept coverage and test evidence:** confirm the core-logic scope/95.31% result, the 621-test
   pass, clean analyzer result, and the honesty of the 61.57%/89.21% contextual coverage figures;
   confirm no generated coverage artifacts are committed.
4. **Known-limitations decision:** accept or gate the owner-import 860 unresolved entries,
   no system-browser handoff, P1.8 legal/credit and Spanish localization, P1.6 remote protection,
   63-region mapping, P2.12 wiki-table seeding/search, and the other accepted Phase 2 limitations
   listed in §8. Record any waivers with rationale; do not silently waive them.
5. **Defect status:** reconcile existing BUGS.md statuses (B-002/B-003/B-005–B-007) and confirm
   there is no open blocker/major defect at sign-off. Confirm no new schema, migration,
   production feature, private data, or permissions were added by this test branch (diff is
   docs + test files only).
6. **Approver decision:** sign the Phase 3 checkpoint (or return affected items to
   Coder/Data Analyst/Exercise Scientist). Phase 4 tasks (merge/release/APK audit) remain gated by
   that signature. The Tester does not self-approve, push, or merge.

## 10. Test-branch file summary

New/changed files on `test/phase3-testing`:

- `docs/TEST_PLAN.md` — P3.0 test plan.
- `docs/PHASE3_TEST_EVIDENCE.md` — this evidence package.
- `test/phase3_privacy_offline_test.dart` — privacy/offline/owner-import guards.
- `test/phase3_analytics_consent_test.dart` — real-Drift analytics/consent context join.
- `test/phase3_wiki_tables_test.dart` — equipment/wiki/evidence table CRUD/joins/constraints.
- `docs/agents/tester/MEMORY.md` and `docs/agents/PROGRESS.md` — appended test-gate record (history
  preserved), if updated in the same commit.

No production code, schema, migration, generated file, asset, dependency, permission, or private
data was changed. The branch remains unpushed; the Approver owns the next decision.

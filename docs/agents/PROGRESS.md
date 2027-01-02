# Progress Log

## 2026-12-30 — P2.15 Body-Image Exercise Search (F-018 extension)

- [P2.15] On `feature/body-image-search` based on `develop` after Wave B (`e4268b3`), added the
  owner-clarified offline “search by image”: Training → Library now has a visible **Search by
  muscle** action with a result count and active-filter chip; its local sheet presents the 24
  canonical group illustrations as tappable targets, a **Targets only** default plus explicit
  **Targets + supporting** mode, clear actions, and a pending-layer note. Muscle filters compose
  with existing search/class/category/body-area/equipment filters and return graceful
  group-specific no-match states. Exercise detail now shows an **Affected muscle groups**
  front/back body map using the approved group layers (`lower-back`, `ribs`, `serratus` remain
  layer-pending). No network, camera, ML, new dependency, schema/migration, asset, shell, review
  code, or seeding changes — Coder — ✅ feature implemented; unmerged/unpushed
- [Verification] `fvm flutter analyze` clean; full `fvm flutter test` **484 passed** (473
  pre-existing + 11 new P2.15 tests: canonical query/filter source tests, 24-group asset metadata
  checks, visual sheet tap/semantics/clear/no-match/widget tests, body-map semantics and 200% text
  scale). See `docs/P2.15_BODY_IMAGE_SEARCH.md` — Coder — ✅
- [Limits] 63-region visual-ID mapping remains pending; the three layer-pending groups are filterable
  by name only; group map shows target/supporting roles while exact region contributions remain in
  the existing list; no photo upload/recognition (by design); P2.12 wiki/seeding, P2.13, goals,
  insights UI, import, economy, and release/APK verification remain out of scope — Planner/Coder — ⏳

---

## 2026-12-30 — Phase 2 Wave A Integration Test Branch (not Phase 3 acceptance)

- [P2 Wave A integration] On throwaway `test/integration-phase-2` based on `develop` at `91b0661`,
  merged P2.0 (`bec511d`), P2.1 (`3fec94f`), P2.2 (`d44951a`), P2.3 (`2768da8`), and P2.10
  (`0df6cab`); feature branches remain unmerged to `develop` and nothing was pushed. Only
  `docs/agents/coder/MEMORY.md` conflicted; all session entries/learnings were preserved. Wired
  `main.dart`/`ZenMonkeyApp`/`AppShell` to construct and inject the Drift profile, usage-event,
  workout plan/session, meal, sleep, and hydration repositories plus shared approved exercise
  reference data and local-day service; Training/Nutrition/Wellbeing now host
  `WorkoutModulePage`/`NutritionModulePage`/`SleepWaterModuleView`. P2.10 remains a pure unwired
  engine; no insight cards/charts. `fvm flutter analyze` clean; full `fvm flutter test` 293 passed
  (290 merged baseline + 3 integration tests). See `docs/P2_WAVE_A_INTEGRATION.md`. Remaining gaps:
  P2.5 rewards, P2.11 insights, P2.12 wiki UI/seeding, P2.13 blocks, analytics production adapters,
  release verification — Coder — ✅ integration only; not merged/pushed

---

## 2026-12-30 — Phase 1 Checkpoint Signed; Phase 2 Authorized

- [Phase 1 checkpoint] Approver accepted the P1.9 schema v2 migration and the full P1.12 wiki
  dataset by instructing "merge and continue": P1.9 merged as `3f3fce4`, P1.12 merged as
  `9d3a18d`, acceptance UI as `ec72f17`, and dataset acceptance states as `f6f2c89`. The
  **Phase 1 Approver checkpoint is signed off on 2026-12-30** and **Phase 2 is authorized**
  — Approver/Planner — ✅
- [P1.9/P1.12] Schema v2 is current with a real v1 -> v2 migration test; P1.12 review states are
  approved (174 muscle claims, 2,691 exercise claims, 120 term claims), citations remain
  `reviewed`, and evidence grades/caveats are unchanged (muscle 96 E2/54 E3/24 E4; all
  exercise/term claims E4; 104 muscle / 106 exercise / 0 term citations)
  — Infra/Exercise Scientist — ✅
- [Phase 2] Initial Wave A dispatch recorded as **P2.0** (`feature/profile-onboarding`) and
  **P2.10** (`feature/analytics-engine`); **P2.1–P2.3** are Wave A follow-ups after the shell
  baseline. All Phase 2 branches remain unmerged until the Phase 3 checkpoint — Planner — 🚀
- [Outstanding gates] P1.6 remote `main`/`develop` branch protection still needs a GitHub admin;
  P1.8 quote legal/credit and Spanish localization remain before F-006/commercial use; P2.12
  runtime search/hotlink UI and production seeding remain pending; no production data is seeded
  and no stable production release exists — Planner — ⏳
- [Review build] Latest signed review build remains `review-0104c92` (prior review candidate);
  the next signed review build is pending publication — Planner/Infra — ⏳

---

## 2026-12-30 — P1.12 Wiki Dataset Review Candidate

- [P1.12 muscle/regions] Added `muscle_wiki.json`: 24 groups, 63 regions, 174 claims, 104
  citations; 150 E1–E3 claims meet journal + institutional requirements (96 E2, 54 E3, 24 E4) — Exercise Scientist/Design — 🔄
- [P1.12 catalog] Added the 897-exercise structural base with EN/ES names, classes,
  movement/joint actions, muscle contributions, body-area rollups, and 137/137 resolved
  null-equipment rows; 28 `other` movement patterns and 37 medium-confidence calls flagged — Exercise Scientist — 🔄
- [P1.12 exercise wiki] Added EN/ES summaries, technique summaries, 2,691 E4 draft claims, and
  106 citations (64 journal, 40 institutional, 2 reference works); generator/tests included — Exercise Scientist — 🔄
- [P1.12 terms] Added 120 terms, 120 E4 project-definition claims, 938 aliases (359
  hotlink-enabled, 579 search-only), 7/7 equipment families, 66/66 subtypes, 89/89 preserved
  muscle aliases — Design/Exercise Scientist — 🔄
- [Review] Combined `review/p1.12-wiki` branch with the P1.9 schema v2 migration candidate and
  review pages; 72 tests pass/list; all content remains review candidate pending human review,
  native Spanish review, Approver/Design sign-off, and seeding gates — Planner — ⏳
- [Next] P1.12 approval, P1.9 migration approval, then Phase 1 checkpoint; P1.6 remote protection
  and P1.8 legal/credit gates remain — Planner — ⏳

---

## 2026-12-30 — P1.9 Schema Migrations Implemented (Review Candidate)

- [P1.9 migrations] Implemented schema v2 and a real v1 -> v2 migration:
  `sleep_logs.recovery_feeling` (1–5) and goal `metric_key`/`recurrence`/`status`/`completed_at`
  with defaults, constraints, and safe migration of v1 rows. Added the v2 snapshot and Drift
  SchemaVerifier migration test; all 34 tables/27 indexes/2 triggers are preserved — Infra — 🔄
- [P1.5 contracts] Sleep/Goal/Analytics source contracts now carry the accepted fields; no
  production repository implementations are added — Infra — 🔄
- [Review] Branch `review/p1.9-migrations` includes accepted tracking/review copy from develop;
  full suite 41 tests and analysis clean; signed pre-release pending — Planner — ⏳
- [Next] P1.12 full EN/ES dataset with evidence/citations; P1.6 remote protection and P1.8
  legal/credit gates remain — Exercise Scientist/Design — ⏳

---

## 2026-12-30 — P1.5/P1.7/P1.9 Accepted; D-06/D-08 Confirmed

- [Acceptance] Approver accepted review-97a4d6d and merged `review/phase1-p15-p17-p19` as
  `cc4f519`: P1.5 repository interfaces, P1.7 aggregate baseline report, and P1.9 D-06/D-08
  decisions. D-06/D-08 are confirmed — Approver — ✅
- [P1.9 follow-up] Accepted schema migrations are not yet applied: add
  `sleep_logs.recovery_feeling` and goal metric/lifecycle fields (`metric_key`, `recurrence`,
  `status`, `completed_at`), update the schema snapshot/migration tests and P1.5 repository
  contracts — Infra — 🔄
- [P1.12] Full 897-exercise EN/ES wiki dataset with 24 groups, 63 regions, claims/citations,
  attribution/review dates remains the largest Phase 1 deliverable — Exercise Scientist/Design — ⏳
- [Remaining] P1.6 remote branch protection (needs GitHub admin), P1.8 legal/credit and Spanish
  review gates, P1.12, then the Phase 1 checkpoint — Planner — ⏳

---

## 2026-12-30 — P1.5/P1.7/P1.9 Review Candidates

- [P1.5] Repository interface contract delivered: 18 interfaces, 23 Dart libraries, shared
  `LocalDate`/`LocalDayService`, one aggregate root per repository, consent ownership, ledger
  append/idempotency/no-negative boundaries, read-only analytics source, and compile harness
  (`33` tests on the branch) — Infra — 🔄
- [P1.7] Aggregate-only baseline report delivered: 85 dated sessions vs 84 reconciliation, 2026
  inferred, 18 early sessions (low confidence, separate), 19/24 groups, cardio composition, parsed
  load caveat, weight direction only; no runtime seed/F-014 — Data Analyst — 🔄
- [P1.9] D-06/D-08 proposal drafted in [SCORING.md](../SCORING.md): 0–100 dimension model, geometric
  Aura/Stability, stage bands/hysteresis, recovery normalization, goal periods/rollover, personal
  weight bands, and schema migration recommendations; D-06/D-08 remain open — Design/Infra — ⏳
- [Review candidate] Combined branch `review/phase1-p15-p17-p19` includes the P1.5/P1.7/P1.9
  deliverables and three review pages; 36 tests pass; signed pre-release pending — Planner — ⏳
- [Next] P1.9/D-06/D-08 decision, then P1.12 full EN/ES wiki dataset + citations; P1.6 remote
  protection remains pending — Planner — ⏳

---

## 2026-12-30 — P1.4 and P1.8 Accepted

- [Acceptance] Approver accepted P1.4 schema (review-5a69780) and P1.8 quote library
  (review-c8a1305). Merged `review/p1.4-schema` as `cd47a5d` and then
  `review/p1.8-quote-preview` as `70959af`; D-48 and D-49 are confirmed. P1.4 and P1.8 review
  labels/page copy now read accepted; the quote asset is approved as part of P1.8 — Approver — ✅
- [P1.8 follow-ups] F-006/P2.6 wiring, quote-table seeding/mapping, Perseus/Wikisource/Latin
  Library legal/credit review, and Spanish license review remain separate release work. The
  SPEC §9 Hippocrates row is aligned to *On Ancient Medicine* 3 — Planner/Design — ⏳
- [Next] P1.5 repository interfaces, then P1.7 aggregate-only report, P1.9 D-06/D-08, and P1.12
  content/citations. P1.6 remote branch protection remains pending — Planner — 🔄

---

## 2026-12-30 — P1.4 Pre-Release + P1.8 Quote Library Review Candidate

- [P1.4 release] Signed review pre-release `review-5a69780` published for
  `review/p1.4-schema`; D-48 remains pending approval — Planner/Infra — 🔄
- [P1.8] Quote-library curation accepted by the subagent at `dcc3d15`: 62 quotes, EN/ES
  renderings/commentary, original-language provenance, licenses, tone notes, omitted
  misattributions; merged onto the P1.4 base as `review/p1.8-quote-preview` — Design — 🔄
- [P1.8 review surface] Added the asset-backed quote library page with EN/ES toggle and all 62
  entries; added Contract-tab entry, status, next steps, and review note. P1.8 remains review-only
  and not wired into F-006/P2.6 — Planner/Coder — 🔄
- [D-49] Proposed quote-library acceptance; legal/credit review, Spanish localization review, and
  the SPEC §9 Hippocrates copy recommendation remain open — Planner/Design — ⏳
- [Verification] P1.8 branch: `flutter analyze` clean; 28 tests pass; signed pre-release pending
  — Planner/Infra — ⏳
- [Next] Review P1.4/D-48 and P1.8/D-49; then P1.5 repository interfaces; P1.7/P1.9/P1.12 remain.

---

## 2026-12-30 — P1.4 Schema Review Candidate; P1.8 Quotes In Progress

- [P1.4] Implemented the initial Drift schema in `lib/data/app_database.dart`: 34 tables, 27
  indexes, schema v1, two append-only Zen ledger triggers declared in `ledger_triggers.drift`,
  foreign-key/recursive-trigger pragmas, and generated `app_database.g.dart`. Added
  [SCHEMA.md](../SCHEMA.md), the v1 snapshot (`test/drift_schemas/zen_monkey_v1.json`), and 4
  database tests covering tables/indexes/snapshot, D-21 fields, constraints, and append-only
  ledger paths (UPDATE/DELETE/INSERT OR REPLACE) — Infra — 🔄
- [P1.4 review surface] Added `SchemaReviewPage` + Contract-tab entry and updated the accepted
  P1.10/gate copy. Review candidate D-48 asks for acceptance of the schema/migration details
  — Planner/Coder — 🔄
- [P1.8] Dispatched quote-library curation (50–80 verified quotes with source/license/commentary
  and EN/ES) to a subagent on isolated branch `review/p1.8-quote-library` — Design — 🔄
- [Verification] `flutter analyze` clean; 26 tests pass; local Android review build and signed
  pre-release pending — Planner/Infra — ⏳
- [Next] P1.4 review acceptance, then P1.5 repository interfaces; P1.7/P1.9/P1.12 remain.

---

**Single source of truth for project status.** Append-only. Each entry uses a task/feature ID,
brief description, agent, and status icon. Icons: ✅ complete · 🔄 in progress · ❌ blocked/failed
· ⏳ not started. Approver checkpoints are marked explicitly.

---

## 2026-12-29 — Phase 0 Planning Baseline

- [P0.8] Initialized planning docs and the full `docs/agents/` memory/protocol tree — Planner — ✅
  - Created `docs/ENV.md`, `docs/PLAN.md`, `docs/RISK.md`, `docs/SPEC.md`,
    `docs/PROFILE_EXTRACT.md`, `docs/EXECUTION_ORDER.md`, and this tree.
- [P0.8] Recorded Approver decisions: WSL2-native KVM; FVM 4.4.1 + Flutter 3.41.9;
  `docs/agents/`; 50-entry session-log cap; existing `lyndon-bot/chakra`; fail-fast at P0.2;
  formal checkpoint after P0.7 + P0.8; plan approved for handoff only; raw profile data stays
  local/gitignored — Planner — ✅
- [P0.8] Pre-flight environment and profile assessment completed — Planner — ✅
  - Host lacks JDK 17, Flutter/FVM, Android SDK/emulator, and `.wslconfig`; user is not in `kvm`
    (B-001). `.gitignore` ignores `*.lock` (B-002).
  - Supplied profile source is a 54-page workout journal (84 dated session headings,
    June 23–December 28, year absent); preliminary aggregate only, raw PDF local.
- [P0.8] Planning corrections recorded in ENV.md §6: Android platform 36/build-tools 35.0.0 for
  Flutter 3.41.9, emulator accel check at P0.3, corrected env/PATH commands, FVM VS Code key,
  50-entry cap, existing repo name, and local profile privacy — Planner — ✅
- [P0.1] Stage `.wslconfig` (`nestedVirtualization=true`) — Infra + Approver — ⏳ pending
- [P0.2] Base packages, KVM group, HOST-1 restart, `/dev/kvm` fail-fast check — Infra + Approver — ⏳ pending
- [P0.3] JDK 17 + Android SDK (platform 36, build-tools 35.0.0, API 34 image, emulator) — Infra — ⏳ pending
- [P0.4] FVM 4.4.1 + Flutter 3.41.9 — Infra — ⏳ pending
- [P0.5] VS Code WSL remote + Dart/Flutter extensions required SDK path — Infra — ⏳ pending
- [P0.6] `Pixel_8_API_34` AVD booted — Infra — ⏳ pending
- [P0.7] Smoke app launch + hot reload — Coder — ⏳ pending

**Approver Checkpoint (P0.7 + P0.8):** ⏳ **not signed.** P0.8 is complete, but P0.7 has not run.
The Phase 0 gate is **not open**. No worker has been dispatched, and Phase 0 execution has not been
authorized.

**Phase 1–4:** ⏳ not started. Awaiting Phase 0 sign-off.

**Profile extract:** preliminary local/aggregate assessment complete; P1.7 normalization and
D-09 approval are pending. No raw profile data is tracked in Git.

---

## 2026-12-29 — Planning Iteration 2: Data Analyst Role Added

- [ROLE] Added the **Data Analyst** role and initialized `docs/agents/analyst/MEMORY.md` and
  `docs/agents/analyst/SKILLS.md`; added the role to the agent protocol and PRINCIPLES P-011–P-013
  — Planner — ✅
- [P1.10] Added [ANALYTICS.md](../ANALYTICS.md) draft v0.1 and the P1.10 analytics-contract task
  (metrics, windows, baselines, coverage, action provenance, schema requirements) — Planner — ⏳
  pending D-13–D-21
- [P1.7] Proposed moving the profile-normalization/baseline-trend spike from Infra to Data Analyst,
  with Design review (D-20) — Planner — ⏳ pending approval
- [B-003] Logged schema gap for strength-volume and nutrition-quality analytics (sets/reps/load and
  fiber/protein/water fields absent) — Data Analyst — ⏳ open (D-21/P1.10)
- [PF-005/PF-006] Proposed local analytics/trend engine and action-linked insight cards; required
  F-IDs and implementation approval before Phase 2 — Planner/Approver — ⏳ pending
- [P2.10/P2.11] Added analytics-engine and insight-card implementation tasks plus Tester
  reconciliation responsibilities to PLAN/EXECUTION_ORDER — Planner — ⏳ pending
- [PLAN] Marked analytics scope, implementation authority, baselines, metric list, surfaces, action
  data boundary, and schema support as open questions D-13–D-21 — Planner — ⏳ pending
- Phase 0 gate remains **not signed**. No worker was dispatched and no Phase 0 execution was
  authorized.

---

## 2026-12-29 — Iteration 2 Clarifications Confirmed

- [D-13–D-21] Approver confirmed in-app user analytics first; Data Analyst owns engine/definitions/
  tests with Coder UI; deterministic provenance-only comparisons; prior equal-length window +
  personal target; **all listed metrics** (including strength volume and nutrition quality);
  inline cards + weekly recap; **local navigation/screen events** in addition to health actions;
  Data Analyst owns P1.7; and schema additions for analytics — Approver — ✅
- [PF-007/PF-008, P1.11, P2.12] Added the muscle reference/citation library and UI tasks:
  anatomical + colloquial names, readable summaries, verified educational/medical-journal citation
  links, attribution/review dates — Planner — ⏳ pending D-22/D-23 and PF approval
- [D-24] Local UI-event capture policy (default on/off, opt-in/disable/purge, fields, retention) recorded
  as the remaining gate for P1.10 — Planner — ⏳ pending
- [D-22/D-23] Muscle reference scope and citation evidence/link standard remain open — Planner —
  ⏳ pending
- [ANALYTICS.md] Updated to scope v0.2; [MUSCLE_EVIDENCE.md](../MUSCLE_EVIDENCE.md) added as an
  unpopulated dataset structure (no citations claimed yet) — Planner/Data Analyst — ✅
- [D-19] Local navigation/screen events may now be captured under D-19/D-24; all statements that
  prohibited them were replaced with local-only guardrails — Planner — ✅
- Phase 0 gate remains **not signed**. No worker was dispatched and no Phase 0 execution was
  authorized.

---

## 2026-12-29 — Planning Iteration 3: Exercise Scientist and Exercise Wiki

- [ROLE] Added the **Exercise Scientist** role and initialized
  `docs/agents/exercise-scientist/MEMORY.md` and `SKILLS.md`; added role to protocol tree/startup
  reads and P-016 — Planner — ✅
- [EXERCISE_WIKI] Added [EXERCISE_WIKI.md](../EXERCISE_WIKI.md) draft v0.1: localized summary
  wiki, hotlink model, exercise/muscle/equipment taxonomy, compound vs superset/circuit distinction,
  sets/reps/load model, claim-level evidence grades/citations, color+label system — Planner /
  Exercise Scientist — ⏳ pending D-22–D-30
- [PF-007–PF-009] Re-scoped PF-007/PF-008 to the Exercise Science Wiki and wiki/hotlink UI; added
  PF-009 workout blocks/load logging; added P1.12/P1.13 and P2.13 — Planner — ⏳ pending PF approval
- [P1.11/P1.12/P1.13] Exercise Scientist contract/dataset and Design visual system now precede
  schema/UI work; P1.10 analytics consumes the canonical taxonomy; P1.4 consumes both — Planner — ✅
  planning update; execution pending D-22–D-30
- [OWNERSHIP] Data Analyst owns analytics only; Exercise Scientist owns exercise/muscle taxonomy,
  wiki, veracity/citations, and hotlink terms; Design owns visual tokens; Coder owns UI/logic;
  Infra owns schema. [MUSCLE_EVIDENCE.md](../MUSCLE_EVIDENCE.md) is now a muscle appendix under
  Exercise Scientist — Planner — ✅
- [D-30] Exercise Scientist implementation authority is pending; Coder UI ownership remains the
  proposed split — Planner — ⏳ pending
- [PLAN] D-22/D-23 broadened to the full exercise/muscle wiki; added D-25–D-30; checkpoint moved to
  include exercise wiki/citation dataset and exercise visual system — Planner — ✅
- Phase 0 gate remains **not signed**. No worker was dispatched and no Phase 0 execution was
  authorized.

---

## 2026-12-29 — Exercise Science Decisions Confirmed (D-22–D-30)

- [D-22] Confirmed: all **897 reference exercises** + 24 groups + 50 muscles; wiki/hotlinks across
  library, workout builder, and inline terms — Approver — ✅
- [D-23/D-25] Confirmed: claim-level E1–E4, 1 journal + 1 institutional source per supported claim,
  readable takeaway, explicit browser hand-off; no numeric truth score — Approver — ✅
- [D-24] Confirmed: local UI events off by default, opt-in, screen ID/time only, purge on disable;
  docs converted from opt-out wording — Approver/Planner — ✅
- [D-26/D-27] Confirmed: equipment-family color + labels/icons; straight sets, supersets, circuits;
  target/actual sets/reps/load/RPE; training load visible, body weight trend-only — Approver — ✅
- [D-28/D-29] Confirmed: English + Spanish now; curated term IDs/aliases, local sheets,
  search/filter — Approver — ✅
- [D-30] Confirmed: Exercise Scientist owns content/rubric/contracts; Coder implements — Approver — ✅
- [D-31/D-32] New open questions: source/license for the 897-exercise catalog; E4 exception for
  insufficient-evidence claims — Planner — ⏳ pending
- [D-11] Updated to English + Spanish (supersedes prior English-only baseline) — Planner — ✅
- [P1.12/PF-007] Scope expanded to all 897 exercises, 24 groups, 50 muscles, EN/ES, full claim
  citations; R-038 workload and R-039 source/license added — Planner — ✅ plan updated; content
  pending D-31/D-32 and Phase 1 gate.

---

## 2026-12-29 — Final Decisions and Phase 0 Start

- [D-31/D-32/D-05/D-09] Resolved: use muscle-map exercise data (no artwork) + free-exercise-db
  metadata; allow E4 without 2 sources; approve F-011–F-019; keep F-014/runtime import inactive
  and P1.7 aggregate-only — Approver — ✅
- [Phase 0] Approver authorized Phase 0 execution — Approver — ✅
- [P0.1] Staged `[wsl2]\nnestedVirtualization=true` in
  `C:\Users\lyndo\.wslconfig`; verified contents. Do not restart yet — Infra/Planner — ✅ staged
- [P0.2a] `sudo -n` fails ("password required") and packages are missing (`clang cmake
  ninja-build libgtk-3-dev libglu1-mesa qemu-system-x86 libvirt-daemon-system libvirt-clients
  libpulse0`). Interactive sudo is required before adding `lyn-bot` to `kvm` — Infra — ⏳
  blocked; user must run the apt block, then HOST-1 `wsl --shutdown`
- Phase 0 remains **open**; no worker beyond the environment setup was dispatched.

---

## 2026-12-29 — Phase 0 Environment Execution Complete (checkpoint pending)

- [HOST-1] Approver ran the P0.2a apt/adduser block and Windows `wsl --shutdown`; user `lyn-bot` is in `kvm` — Approver — ✅
- [P0.2b] `id -nG` includes `kvm`; `/dev/kvm` is `crw-rw----` and read/write — Infra/Planner — ✅
- [P0.3] JDK 17 installed user-local (Temurin 17.0.21.1+2) because sudo was unavailable; Android SDK
  installed at `~/Android`: platform-tools 37.0.3, platform 36, build-tools 35.0.0, emulator
  37.3.10, API 34 google_apis/x86_64 image rev 14; `emulator -accel-check` reports KVM usable
  — Infra/Planner — ✅
- [P0.4] FVM 4.4.1 + Flutter 3.41.9 / Dart 3.11.5 installed; `fvm spawn 3.41.9 doctor` reports
  **No issues found**; JDK/SDK configured; a local sdkmanager license-check shim was required for
  Flutter 3.41.9 + cmdline-tools 24.0.0 (B-004) — Infra/Planner — ✅
- [P0.5] Dart-Code.dart-code 3.150.0 and Dart-Code.flutter 3.150.0 installed in the WSL remote
  extension host; FVM workspace setting `.fvm/flutter_sdk` verified in the scratch project —
  Infra/Planner — ✅
- [P0.6] `Pixel_8_API_34` created with the API 34 google_apis x86_64 image and booted; `adb
  devices` lists `emulator-5554 device`; Android 14/API 34 confirmed — Infra/Planner — ✅
- [P0.7] Scratch project created with `fvm spawn 3.41.9 create`, built and launched on the
  emulator; source edit hot-reloaded (`Reloaded 1 of 748 libraries in 329ms`); before/after
  screenshots captured at `/tmp/zen-smoke-before.png` and `/tmp/zen-smoke-after.png` — Planner — ✅
- [Build deps] Gradle auto-installed NDK 28.2.13676358 and CMake 3.22.1 for the Flutter Android
  build; template confirms AGP 8.11.1, Gradle 8.14, KGP 2.2.20 — Planner — ✅
- Phase 0 gate is **ready for Approver sign-off**; no sign-off yet and no Phase 1 work started.

---

## 2026-12-29 — Phase 0 Checkpoint Signed; Phase 1 Authorized

- [Phase 0] Approver signed off P0.7 + P0.8 and authorized Phase 1 — Approver — ✅
- [B-001/B-004] Environment blockers verified resolved at sign-off — Approver/Planner — ✅
- [Ready] Phase 1 starts with `develop`, P1.0 scaffold, and P1.1–P1.3 design work; no Phase 2 work
  before the Phase 1 checkpoint — Planner — 🚀

---

## 2026-12-29 — P1.0 Production Scaffold (branch `feature/app-scaffold`)

- [P1.0 / F-009] Created Android-only Flutter app at repo root with `--project-name zen_monkey
  --org com.lyndonbot`; `.fvmrc` pins 3.41.9; label set to “Zen Monkey”; FVM workspace setting added.
  `flutter analyze` = no issues; widget test passes; `flutter build apk --release` built a 42.2 MB APK
  (89.5s) — Planner — ✅ implementation; review pending
- [B-002] Replaced framework `.gitignore` with the app template; `pubspec.lock` is tracked; `/private/`
  remains ignored — Planner — in_progress (review pending)
- [No-INTERNET check] Release APK manifest has **zero** `android.permission.INTERNET`; only the
  normal dynamic-receiver permission appears. Flutter's generated debug/profile manifests still carry
  the standard development-only INTERNET permission needed for hot reload; shipping/release is clean
  — Planner — ✅
- No merge to `develop`; P1.0 branch is awaiting review. Next Phase 1 work: P1.1–P1.3 design and
  P1.6 CI, on their own branches from `develop`.

---

## 2026-12-29 — P1.1–P1.3 Design Foundation (branch `feature/design-foundation`)

- [P1.1/F-001/F-010] Five avatar stage mockups, contact sheet, and dimension-to-visual mapping in
  `docs/DESIGN.md` and `docs/design/mockups/` — Design — ✅ draft; review pending
- [P1.2/F-001] Muscle-map layering plan: `flutter_body_atlas` 0.2.3 visual IDs, 24 source group IDs,
  attribution, layer order, and visual-ID contract; canonical 50-muscle normalization remains open
  as **D-33** — Design with Exercise Scientist review — ⏳ draft
- [P1.3/F-003] Light color system, food-color and avatar accents, typography/geometry,
  accessibility rules, display constraints, insight-card anatomy, and `docs/design/tokens.json` —
  Design — ✅ draft; review pending
- [D-33] New open decision: `muscle-map` README says 50 muscles but current grouped source has 63
  group-bearing regions/parts; exact canonical 50-muscle/24-group mapping needs confirmation before
  P1.11/P1.12 — Planner/Exercise Scientist — ⏳ pending
- No merge to `develop`; design branch awaits review. Phase 1 remains open.

---

## 2026-12-29 — D-33 and D-34 Resolved

- [D-33] Confirmed: use all **63 source-derived muscle/region entries** as canonical (61 muscle
  regions + 2 tendon regions); source README's 50 count is superseded; P1.11/P1.12 must map
  63→24 groups and publish names/aliases — Approver — ✅
- [D-34] Confirmed: keep Flutter debug/profile INTERNET permission for hot reload/VM service;
  release APK/main manifest has zero INTERNET. CI/P4.3 audit release only — Approver — ✅
- [Docs] Updated current counts to 63 across PLAN/SPEC/ANALYTICS/EXERCISE_WIKI/DESIGN/FEATURES/
  roles; historical entries preserved; D-33 removed from P1.11/P1.12 blockers — Planner — ✅
- [Branches] `feature/app-scaffold` (P1.0) and `feature/design-foundation` (P1.1–P1.3) remain
  local and unmerged pending review. Phase 1 remains open; next blockers are review/merge and
  P1.6/P1.11/P1.12.

---

## 2026-12-29 — Design Review Build (`feature/review-build`)

- [Review branch] Merged `feature/app-scaffold` + `feature/design-foundation` into local
  `feature/review-build` (no merge/push to `develop`) — Planner — ✅
- [P1.1 / F-001/F-010] Replaced the first avatar mockups with the richer **Fivefold Garden** art:
  five 600x760 SVGs in `assets/avatars/`, gallery sheet in `docs/design/avatar_stage_sheet.png`;
  updated DESIGN.md links and README — Design — ✅ draft; review pending
- [Review build] Added separate entrypoint `lib/main_review.dart` with three walkthrough tabs:
  Stages (interactive PageView, swipe/arrows/dots), Journey (all five stages, tap to open), and
  System (palette, rules, sample insight card); design-review badge and prototype notes — Coder/Design — ✅
- [Verification] `flutter analyze` clean; `flutter test` passes (scaffold + review navigation
  tests); release APK built with `-t lib/main_review.dart` and installed on emulator-5554;
  screenshots captured. `aapt dump permissions` shows no INTERNET permission; only the app's
  dynamic-receiver custom permission — Planner — ✅
- [APK] `build/review/zen-monkey-design-review.apk` (local build artifact, not committed); app
  running on the existing Pixel_8_API_34 emulator — Planner — ✅
- P1.0, design, and review branches remain unmerged. Next: review feedback and Phase 1 checkpoint.

---

## 2026-12-29 — Phase 1 Foundation Accepted

- [P1.0] Approver reviewed the scaffold, release artifacts, and D-34 manifest policy; accepted for
  merge. `feature/app-scaffold` is now in `develop` — Approver — ✅
- [P1.1–P1.3] Approver reviewed the Fivefold Garden review build and design foundation; accepted
  for merge. `feature/design-foundation` and `feature/review-build` are now integrated into
  `develop`; P1.2's 63→24 visual-ID mapping remains due with P1.11 — Approver — ✅
- [Review build] Stages/Journey/System walkthrough, new art, tests, and release APK evidence are
  preserved in the merge history; the APK is installed on emulator-5554 — Planner — ✅
- [Next] P1.6 CI (dependency P1.0) and P1.11 wiki/taxonomy contract (dependency P1.2) are
  dependency-ready. No Phase 2 work has started; Phase 1 checkpoint remains open — Planner — 🚀

---

## 2026-12-29 — P1.6 CI Prepared (branch `feature/ci`)

- [P1.6 / F-009] Added `.github/workflows/ci.yml` with `Analyze and test` and
  `Release manifest audit` jobs, both pinned to Flutter 3.41.9 / JDK 17. The audit builds the
  release APK and fails if `android.permission.INTERNET` is present (D-34) — Infra — 🟡 local ready
- [P1.6 / F-009] Added `.github/pull_request_template.md` with required Feature/Bug reference,
  linked issue, gate checklist, privacy check, and Approver sign-off — Infra — ✅
- [P1.6 / F-009] Added `.github/BRANCH_PROTECTION.md` with the exact `main`/`develop` settings and
  `gh api` payload; branch protection still requires a repository administrator — Infra — ⏳ remote
- [Verification] `flutter analyze` clean; `flutter test` — 2 passed; default release APK built
  (42.2 MB) and its manifest audited: no `android.permission.INTERNET` — Infra — ✅
- P1.6 is **not complete** until remote protection is applied and the required checks are visible
  on GitHub. The CI workflow has not run on GitHub because nothing has been pushed — Planner — ⏳

---

## 2026-12-29 — P1.11 Exercise Wiki Contract (branch `feature/exercise-wiki-contract`)

- [P1.11 / F-017] Finalized [EXERCISE_WIKI.md](../EXERCISE_WIKI.md) v1.0: entity/claim/equipment/
  classification/evidence/hotlink contracts, final movement and body-area vocabularies, block
  validation and load semantics, schema requirements, and P1.12 completeness gates — Exercise
  Scientist — ✅ ready for review
- [Taxonomy] Added [MUSCLE_TAXONOMY.md](../MUSCLE_TAXONOMY.md) with all **63 regions** (61 muscle +
  2 tendon), **24 groups**, names, 77 memberships, source aliases, and the body-area crosswalk;
  typed `group:`/`region:` refs resolve the `obliques` slug collision — Exercise Scientist — ✅
- [Source validation] Pinned `muscle-map@1.2.2` (commit `e88b959`); verified 897 unique exercises,
  897 unique names, 63 group-bearing regions, 24 groups, 67/67 muscle tokens resolving, 60/63
  regions reached after group expansion. Three regions (`intercostals`, `iliotibial-band`,
  `achilles-tendon`) have no source exercise association; 137 source rows have null equipment —
  Exercise Scientist — ✅ evidenced
- [Attribution/risk] Added [ATTRIBUTIONS.md](../ATTRIBUTIONS.md); pinned source/license, excluded
  muscle-map artwork, added R-040 for source-gap/content quality and updated R-039/R-034/R-036 —
  Planner/Exercise Scientist — ✅
- [Schema] Added explicit P1.4 schema requirements and SPEC reconciliation for muscle taxonomy,
  exercise contributions/equipment, wiki claims/citations/terms/localization, and blocks/load;
  owner remains Infra — Exercise Scientist/Infra — ✅ requirements
- **P1.11 contract is ready for review; P1.12 has not started.** No content/citations are claimed
  complete. P1.6 is separately on `feature/ci`; remote branch protection remains pending —
  Planner — 🚀

---

## 2026-12-29 — Approval Handoff Rule and Review Gate Build (branch `review/phase1-ci-wiki`)

- [P-017] Approver added a standing handoff rule: every approval/review request must have a current
  review build installed and open on the running emulator, with branch/commit and screen/tab in
  the handoff. Recorded in PRINCIPLES, agents/README, planner/SKILLS, PLAN §7, EXECUTION_ORDER,
  and the PR template — Planner — ✅
- [Review branch] Created `review/phase1-ci-wiki` from `develop` and merged `feature/ci` and
  `feature/exercise-wiki-contract` for review. Nothing was pushed — Planner — ✅
- [Review gate app] Added `lib/main_review_gate.dart` with three tabs: Contract summary,
  searchable 63-region taxonomy, and P1.6 CI status; generated `lib/review/taxonomy_data.dart`
  from the pinned source (not P1.12 content) — Coder/Design — ✅
- [Verification] `flutter analyze` clean; `flutter test` — 3 passed; default release APK builds
  at 42.2 MB with no INTERNET permission. The review-gate APK is local-only — Planner — ✅
- [Handoff] The current review-gate build is installed and open on emulator-5554. The prior
  P1.6/P1.11 handoff was corrected: docs-only approval requests without a fresh emulator build are
  no longer allowed — Planner — ✅

---

## 2026-12-29 — Review Extension: Group Art, Local Account, Mapped Journal (branch `review/phase1-ci-wiki`)

- [P1.2 / review] Added 24 group SVG thumbnails in `assets/taxonomy/` derived from
  `flutter_body_atlas` 0.2.3; 21/24 groups have direct atlas layers. `lower-back`, `serratus`, and
  `ribs` are marked `Atlas pending`; exact 63-region visual-ID mapping remains open. Each region
  card shows its primary group art and can open a larger view — Design/Coder — ✅ review-only
- [D-35] Approver confirmed a review-only extension: profile/debug review build may carry INTERNET;
  local on-device passcode account; session-level mapping of the supplied journal kept on-device
  and gitignored; production F-014 stays inactive and release stays zero-INTERNET — Approver — ✅
- [Review-only preview] Added local account and profile preview UI. Mapping review found **85
  dated headings** (preliminary note: 84), 772 mapped exercise lines, 19/24 groups used, and 10
  body-weight readings (trend only; exact values hidden). Raw profile JSON is not in Git/CI/docs/
  screenshots — Coder/Data Analyst — ✅ preview
- [Attribution] Added [docs/licenses/FLUTTER_BODY_ATLAS.md](../licenses/FLUTTER_BODY_ATLAS.md) and
  updated ATTRIBUTIONS/DESIGN for the derived group artwork — Planner/Design — ✅
- [Verification] `flutter analyze` clean; all tests pass (5); profile-mode review APK carries
  `android.permission.INTERNET`; default release target still audited offline. No P1.6/P1.11 branch
  was merged or pushed — Planner — ✅
- [Handoff] The review build is installed and open on emulator-5554 with the local profile file in
  app support storage. No test account remains; the user can create their own local review account
  — Planner — ✅

---

## 2026-12-29 — Per-Revision GitHub Review Releases (branch `review/phase1-ci-wiki`)

- [D-36 / P-018] Added [`.github/workflows/review-release.yml`](../../.github/workflows/review-release.yml):
  pushes to `review/**` run analysis/tests, build the profile review APK and production release APK,
  audit permissions, and publish a GitHub Release (`review-<shortsha>`) with checksums — Infra/Planner
  — 🔄 first run pending
- [Handoff rule] P-017 now pairs with P-018: the emulator build and the downloadable GitHub Release
  must both be from the same commit. Release assets never contain the profile file, seed, or
  screenshots — Planner — ✅
- [Docs] Added [docs/RELEASES.md](../RELEASES.md), updated README, PR template, handoff docs, and the
  risk entry for public release assets — Planner — ✅
- [Verification pending] GitHub Actions run and downloadable release link for the pushed review
  revision — Planner — ⏳

---

## 2026-12-29 — Review release workflow fix (branch `review/phase1-ci-wiki`)

- [B-005 / F-009] First Review release run failed at `android-actions/setup-android@v3` under the
  forced Node.js 24 runtime; upgraded both `review-release.yml` and `ci.yml` to
  `android-actions/setup-android@v4` — Infra — 🔄 rerun pending
- [D-36/P-018] No release was published by the failed run; the next revision push will trigger a
  fresh build/release — Planner — ⏳

---

## 2026-12-29 — Release verification and checksum fix (branch `review/phase1-ci-wiki`)

- [F-009 / B-005] After upgrading to setup-android v4, the Review release run completed all checks,
  built both APKs, and published `review-b6cb20e` with the review APK, production-release APK, and
  checksum asset — Infra — ✅
- [B-006] Release verification caught a packaging defect: the checksum asset listed `dist/...`
  paths, so downloaded files could not be verified with `sha256sum -c`. Fixed the workflow to write
  basenames from inside `dist/`; a new revision push will republish — Planner/Infra — 🔄
- [D-36/P-018] Release page available at
  <https://github.com/lyndon-bot/chakra/releases/tag/review-b6cb20e> — Planner — ✅

---

## 2026-12-29 — Stable Review Signing, Production Channel, First Profile Reservation

- [D-37 / P-019] Approver confirmed separate signing keys, review releases as unstable GitHub
  pre-releases, and stable production releases from semver tags. The supplied journal is reserved as
  the first production profile source but stays local-only; public release assets stay data-free —
  Approver + Planner — ✅
- [Signing] Generated separate review and production keystores outside the repo at
  `private/signing/`, stored four repository Actions secrets, and added certificate-fingerprint
  checks. Review cert `1bdd…cf48`; production cert `3446…eef0` — Infra/Planner — ✅
- [Review channel] Review workflow now publishes **pre-releases** signed with the stable review key
  and only the review APK plus checksums. `review-cb7527a` verified; legacy review releases were
  marked pre-release, and a review-key APK update installed in place successfully — Infra/Planner —
  ✅
- [Production channel] Added [`.github/workflows/production-release.yml`](../../.github/workflows/production-release.yml)
  for semver tags on `main` signed with the separate production key; local production APK cert
  verified. No stable production release is cut while `main`/`lib/main.dart` remains the Phase 1
  scaffold and the workflow is not yet merged to `main` — Planner/Infra — 🔄 staged
- [Data] The journal remains the intended first production profile, local-only and gitignored; it
  is not embedded in any release. F-014 production import remains a separate task — Planner — ✅
- [Verification] `flutter analyze` clean; 5 tests pass; review/production local builds signed with
  expected certs; review pre-release downloadable and checksum-verified — Planner — ✅

---

## 2026-12-29 — Review-Gate Local Profile Import

- [D-38 / P-020] Added a local profile-mapping import to the review Account area: the Android system
  file picker selects a JSON file, the store validates it, rejects non-profile/empty/invalid files
  without replacing the existing local profile, and copies it into on-device app-support storage —
  Coder/Planner — ✅
- [UI] **Import local data file** is available before account creation, on the sign-in screen, and
  in the signed-in profile view. Import after unlock refreshes the displayed history; import before
  unlock is stored and loaded on the next unlock — Coder — ✅
- [Data boundary] No upload, network call, profile file, or raw data in release assets; imported data
  stays on the device (D-37/D-38) — Planner — ✅
- [Verification] `flutter analyze` clean; 7 tests pass; real local mapping imported through the
  system file picker and displayed after account creation; production release still audited with
  zero INTERNET and no profile markers — Planner — ✅

---

## 2026-12-29 — Merge to develop and public starter profile mapping

- [P1.6/P1.11 merge] Approver accepted and merged the reviewed `review/phase1-ci-wiki` line into
  `develop` as `726f7ad`; CI/PR-template work, Exercise Science Wiki v1.0 + taxonomy, and review
  tooling are now on `develop`. Remote `main`/`develop` branch protection is still outstanding —
  Planner/Infra — ✅ merge; ⏳ protection
- [D-39 / P-021] Approver approved the mapped journal JSON as public bundled starter data.
  Added `assets/data/starter_profile.json` (metadata updated; raw PDF and imports remain local).
  The review profile loader falls back to the bundled starter only when no on-device profile exists.
  Release workflows require the starter asset and still reject raw `review_profile.json`/
  `Workout.pdf` — Planner/Coder — ✅
- [Privacy] P-007/P-019's otherwise data-free release rule now has the explicit D-39 starter
  exception; raw PDF, imported profiles, private account data, and screenshots remain local-only —
  Planner — ✅
- [Verification] `flutter analyze` clean; 8 tests pass (including bundled-starter fallback) —
  Planner — ✅

---
## 2026-12-29 — P1.13 Exercise Visual-System Proposal

- [P1.13] Proposed final exercise visual system in [DESIGN.md](../DESIGN.md) §5: seven equipment
  family base/soft pairs + unique icons + EN/ES labels; five neutral class shapes; body-area,
  block-format, and claim-level E1–E4 evidence badges; wiki-card anatomy and hotlink treatment —
  Design/Planner — 🔄 review pending
- [Palette] Added equipment/evidence tokens to `lib/theme/zen_tokens.dart`; no exact overlap with
  food, avatar, or core action/status tokens. Measured minimums: ink on soft 10.07:1, family base
  on soft 4.50:1, white on base 5.46:1. Color-blind simulation convergence is covered by mandatory
  icon + label redundancy — Design/Coder — ✅
- [Review preview] Added a **Visual system** entry on the review gate Contract tab and a
  synthetic preview page for family colors, class shapes, body areas, block formats, evidence
  badges, a wiki-card layout, a hotlink sample, and the accessibility summary. This is layout only;
  P1.12 owns exercise content/citations — Coder — ✅
- [Verification] `flutter analyze` clean; 11 tests pass including palette/contrast/conflict tests;
  local signed review build inspected on the emulator. The branch is
  `review/p1.13-visual-system` — Planner/Coder — 🔄 review pending
- [State] P1.13 is **not merged** to `develop`; P1.12 dataset content remains not started. Branch
  protection for `main`/`develop` remains outstanding — Planner — ⏳

---
## 2026-12-29 — P1.13 Accepted and Merged

- [P1.13] Approver accepted the visual-system proposal after reviewing the live review build
  `review-5e51197`; the branch was merged to `develop` as `5fe0063` — Approver/Planner — ✅
- [Status] Equipment/class/body-area/block/evidence tokens, wiki-card/hotlink anatomy,
  accessibility/conflict checks, and the review preview are now baseline design for P1.13.
  P1.12 dataset content remains not started — Planner — ✅
- [Verification] `flutter analyze` clean; 11 tests pass; merge commit is on `develop` —
  Planner — ✅

---
## 2026-12-29 — Exercise-Detail Prototype: Maps, Growth, Saved Tiers, Hot Swap

- [D-40–D-43] Approver requested and confirmed the review extension: 897 affected-area maps with
  relative contribution percentages, target vs supporting groups, growth as training-load progress,
  user-chosen Light/Steady/Hard saved tiers, same-target hot swap, best-guess early dates, and Zen
  visual integration. Production F-ID scope remains pending — Approver/Planner — ✅
- [Dates] Year 2026 inferred from 78/80 weekday-labelled headings (two labels inconsistent). Grouped
  239 undated early lines into 18 inferred sessions, May 12–Jun 20, 2026, on a 3/week cadence;
  low confidence. Original undated lines retained; starter JSON now carries `inferred_sessions` and
  inferred-date metadata — Data Analyst/Planner — ✅
- [Data] Generated `assets/data/exercise_muscles.json` for all 897 reference exercises (24 groups,
  100/60/30 relative contribution, target/supporting roles, region lists) and warm front/back body
  base + 24 layer SVGs from the approved atlas art. No muscle-map artwork copied. Parsed usable
  sets/reps/load for 428 of 957 group-mapped journal lines; parsing is approximate and labelled —
  Planner/Coder — ✅
- [UI] Added the review Contract-tab **Open exercise library** route, search over 897 exercises,
  exercise-detail body maps, targeted/supporting lists with sub-regions, training-load growth chips,
  saved practice with tier filter, and same-target hot swap. Saves are device-local; exact target
  swaps rank first; saved tiers are preserved. Zen palette/leaf/serif treatment is used throughout —
  Coder/Design — ✅
- [Verification] `flutter analyze` clean; 16 tests pass; local signed review build verified on the
  emulator: map render, save to Light, hot swap to Ab Crunch Machine preserving the tier, and saved
  practice list. Release pre-release/emulator final verification pending — Planner/Coder — 🔄
- [State] Branch `review/exercise-detail-prototype`; not merged. P1.12 wiki/evidence content remains
  not started; P1.6 branch protection remains outstanding — Planner — ⏳

---
## 2026-12-29 — Exercise-Detail Extension Accepted; Follow-Up Diagrams, Monkey, and Points

- [D-40–D-43 accepted] Approver reviewed the live `review-74c24c9` build
  (<https://github.com/lyndon-bot/chakra/releases/tag/review-74c24c9>) and accepted the exercise
  library, 897 target/supporting maps, inferred early dates, training-load growth, saved
  Light/Steady/Hard tiers, and hot-swap behavior. Merged to `develop` as `725938e` — Approver — ✅
- [Follow-up request] Approver requested technique diagrams for completing exercises and the return
  of the Zen Monkey avatar and points/coins that were missing from this feature pass — Approver — 🔄
- [State] Extension branch is merged; its production F-ID scope remains pending. The follow-up
  diagrams/monkey/points work becomes the next review extension — Planner — ⏳

---
## 2026-12-29 — Follow-Up Review: How-To Guides, Monkey, and Zen Coin Economy

- [D-44 diagrams/step flow] Added a step-flow guide for every exercise using free-exercise-db JSON
  (Unlicense; 897 of 897 have written steps, with two review-authored gap fill-ins) and licensed RepDB free-tier flat illustrations for
  304 exercises (145 exact, 159 labelled base movements). The free-exercise-db image files are not
  shipped because their copyright is unresolved. English-only review aids; P1.12 content/
  localization/evidence remains pending — Coder/Planner — ✅
- [D-45 monkey] Restored the Fivefold Garden monkey as a Garden HUD in the exercise library and
  detail, with a sheet to preview all five stages. The selected stage is explicitly labelled a
  preview, not a D-06 derived state — Coder/Design — ✅
- [D-07/D-46 economy] Approved final rules are recorded in `docs/ECONOMY.md`: Light 10 / Steady
  20 / Hard 30 workout completion, append-only local ledger, balance/lifetime/practice/streak
  scoreboard, no negative balance, one reward per source event, no retroactive coins from imported/
  starter history; weekly attendance (3+ distinct local days) and blind-spot (all 24 groups covered)
  definitions recorded but not wired. The review uses `lib/review/zen_economy.dart` and
  `zen_ledger.json`; only Complete practice is live — Coder/Planner — ✅
- [UI] Added a HUD and ledger sheets, the How-to card with Start/Peak RepDB frames or step flow,
  base-movement labels, source credits, and the Complete practice reward flow tied to the existing
  Light/Steady/Hard controls. Overview copy/status updated — Coder — ✅
- [Verification] `flutter analyze` clean; 21 tests pass; local emulator verified the HUD, all-five
  stage picker, 3/4 Sit-Up how-to base diagram and 5-step flow, Steady completion (+20), HUD update,
  and ledger sheet. Final signed pre-release/install still pending — Planner/Coder — 🔄
- [Limits] 304/897 licensed illustrations, 897/897 written step flows (2 review-authored gap fill-ins); all stage
  previews not history-derived; D-06 and production F-005/F-017/F-018/F-019 scope remain pending.
  `review/exercise-howto-economy` is not merged — Planner — ⏳

---
## 2026-12-30 — How-To/Monkey/Economy Review Accepted; P1.10 Next

- [Acceptance] Approver accepted review-66aa35d and merged `review/exercise-howto-economy` into
  `develop` as `cc1ae30` on 2026-12-30. The accepted scope is 897 written step flows (2 labelled
  review-authored gap fills), 304 licensed RepDB illustrations, all-five Garden monkey preview, and
  the final D-07 Zen Coin ledger/workout rewards with imported-history exclusion — Approver — ✅
- [Next] P1.10 analytics contract (metrics, windows/baselines/coverage, insight object, local
  UI-event model, D-21 schema delta) — Planner/Data Analyst — 🔄
- [State] Production F-ID scope for the review extensions remains pending; P1.12 full EN/ES
  evidence/wiki content and P1.9 D-06/D-08 remain open. P1.6 remote branch protection still
  outstanding — Planner — ⏳

---
## 2026-12-30 — P1.10 Analytics Contract Review Candidate

- [P1.10] Finalized the candidate analytics contract in [ANALYTICS.md](../ANALYTICS.md): 18 metric
  IDs across 15 confirmed families, local-day/rolling-7/Monday–Sunday-week/month windows with
  partial-prefix baselines, coverage modes/gates, final insight object, D-24 local usage-event model
  (30-day retention proposal), and the P1.4 schema delta — Data Analyst/Planner — 🔄
- [D-47] The contract's technical choices are recorded as D-47 and remain open until the P1.10
  review is accepted; D-06/D-08 domain outputs are consumed, not recomputed — Approver — ⏳
- [Review build] Added a synthetic P1.10 contract preview (`AnalyticsContractPage`) from the
  Contract tab: metric dictionary, windows/coverage rules, sample insight + JSON shape, usage
  context, schema delta, and decision boundary. No analytics engine is claimed — Coder/Design — ✅
- [Verification] `flutter analyze` clean; 22 tests pass; local signed review build verified
  (P1.10 route, copy, and scrollable contract) — Planner/Coder — ✅
- [Next] Accept P1.10/D-47; then P1.4 schema/usage-event store and P1.5 interfaces. P1.12 content/
  citations, P1.7, P1.8, P1.9 D-06/D-08, and P1.6 remote protection remain — Planner — ⏳

---
## 2026-12-30 — P1.10 Analytics Contract Accepted; P1.4 Next

- [Acceptance] Approver accepted review-78a99fc and merged
  `review/p1.10-analytics-contract` into `develop` as `ed980e7` on 2026-12-30. D-47 is confirmed:
  contract v1.0 with 18 metric IDs across 15 families, window/baseline rules, coverage gates,
  insight object, D-24 usage-event policy, and the P1.4 schema delta — Approver — ✅
- [Next] P1.4 Drift schema/migrations (D-21 fields, exercise/wiki tables, workout blocks/sets,
  usage events), then P1.5 repository interfaces — Infra — 🔄
- [Open] P1.6 remote protection; P1.7/P1.8/P1.9/P1.12; Phase 1 checkpoint — Planner — ⏳

---
## 2026-12-30 — P2.14 Owner Journal Import (F-014 reactivation, D-50)

- [P2.14] Implemented the production Profile/Settings owner journal import on
  `feature/owner-journal-import`: strict preview-shape parser, conservative canonical-ID/name
  mapper, idempotent imported sessions/sets with preserved dates and raw/focus notes, explicit
  preview + effort-tier choice (default Steady) + confirm UI via `file_selector`, and a scoped
  owner-authorized D-07 workout reward/ledger-streak path using stable `owner_import:` source keys.
  No schema/migration, asset, permission, network, dependency, or private-file commit — Coder — 🔄
- [D-50] Owner chose `private/profile/review_profile.json` (local-only) and approved rewarding this
  imported history; the exception is scoped strictly to this explicit owner import path and leaves
  ordinary imported/starter exclusion, weekly/blind-spot bonuses, milestones, avatar, and analytics
  rules unchanged. Documented in PLAN/ECONOMY/P2.14 — Approver + Coder — ✅
- [Verification] `fvm flutter analyze` clean; full `fvm flutter test` 491 passed (473 baseline + 18
  new synthetic-fixture tests); aggregate-only dry run on the local owner file reported 103 dated
  sessions, 37 canonical-ID + 60 name mappings, 860 unresolved, 238 sets, 103 rewards, and
  idempotent re-import — Coder — ✅
- [Open] Branch remains unmerged and unpushed pending review/Phase 3 — Coder — ⏳

---

## 2026-12-30 — Phase 3 Testing Evidence (Not Signed)

- [P3.0] Wrote [TEST_PLAN.md](../TEST_PLAN.md) covering scope, synthetic fixtures, core-logic
  coverage method, citation/evidence/wiki and hotlink validation, color+label accessibility,
  workout-block rules, local UI-event privacy, owner-import privacy/no-private-file checks,
  image-search offline checks, device matrix, defect/severity process, and exit criteria — Tester — ✅
- [P3.1–P3.3/P3.5] Executed `fvm flutter analyze` (clean), full `fvm flutter test` (**621 tests
  passed**, 79 test files, no skips), and `fvm flutter test --coverage`. Core-logic line coverage
  measured **95.31%** (3,560/3,735) over the defined 36 files, meeting the ≥70% target; overall lcov
  61.57% includes generated/review code (89.21% excluding those). Added 6 deterministic tests:
  D-24/offline/owner-import privacy guards, a real-Drift analytics action/context consent+purge
  join, and equipment/wiki/evidence table CRUD/join/constraint checks — Tester — ✅
- [P3.4] **Blocked/partial:** the required airplane-mode `Pixel_8_API_34` E2E journey was not
  executed or attributed to a candidate build. Emulator `emulator-5554` is available and package
  `com.lyndonbot.zen_monkey` 0.1.0/1 is installed (last update 2026-12-30 21:02, likely profile
  review build `review-8b6e842`), but its `INTERNET` permission comes from the debug/profile
  manifest overlay; the main production manifest has none. No app/user data was cleared,
  uninstalled, or mutated. P4.2/P4.3 still must audit the release APK/manifest — Tester — ⏳
- [P3.6] Prepared [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) with commands, results,
  coverage, P3 status, feature evidence, known limitations, and sign-off requirements. **The gate
  is not signed**; Tester recommends holding for the P3.4 device run and Approver decision on the
  outstanding gates: P1.6 remote protection, P1.8 legal/credit/Spanish, 63-region mapping,
  production wiki-table seeding, owner-import 860 unresolved entries, and no system-browser handoff.
  No new B-IDs opened; existing B-002/B-003/B-005–B-007 need status reconciliation — Tester — 🔄
- [State] Branch `test/phase3-testing` is based on develop `5d296a3`; later docs-only develop
  commit `d6189d8` was not merged. Nothing was pushed or merged; no production code, schema,
  migration, asset, permission, or private data changed — Tester — ✅

---

## 2026-12-30 — P3.4 Device Evidence and Bug Reconciliation (Not Signed)

- [P3.4] Device journey executed on `emulator-5554` / Pixel_8_API_34 with airplane mode ON
  (`ping 8.8.8.8` → `Network is unreachable`) using signed review build `review-8b6e842`
  (installed in place; owner-import data preserved). Evidence: manual 3-color meal (`red`,
  `green`, `blue_purple`) +5 reward → balance **2,065** / **104** `zen_transactions` rows;
  M-ECO-01 contributor detail (#104, Dec 28–30 2026); 3/4 Sit-Up wiki citation (E4, reference
  works) + `superset` → `term.superset` hotlink; one straight/superset/circuit block each saved
  (3 blocks, 5 items); consent opt-in created **5** `usage_events`, disable/purge reduced to **0**
  with ledger unchanged. DB read-only via `run-as`; no clear/uninstall; no private text or
  screenshots committed — Tester/Approver-side device run — ✅
- [P3.0–P3.5] All Phase 3 testing deliverables are now satisfied by automated + device evidence
  (621 tests pass, analyzer clean, core coverage 95.31%). P3.6 remains pending Approver sign-off.
  Known limitations (P1.6, P1.8, 63-region mapping, wiki-table seeding, 860 unresolved owner-import
  entries, no system-browser handoff, missing separate device 200% capture, API 36 untested) are
  recorded in [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) for Approver decision — Tester — ✅
- [Bugs] Reconciled [BUGS.md](BUGS.md): B-002 (`pubspec.lock` tracked, not ignored), B-003
  (schema v2 fields/tests), B-005 (workflows use setup-android@v4, successful runs), B-006
  (basename checksums/download verification), B-007 (stable review key/cert checks, `review-8b6e842`
  installed in place) marked `done` with Tester/Phase 3 evidence. No B-ID remains open. These are
  Tester verifications, not Approver gate sign-off — Tester — ✅
- [State] Docs-only branch `test/phase3-device` based on develop `3455f96`; no production/test
  code, schema, migration, asset, permission, or private data changes. Nothing pushed or merged;
  Approver owns the P3.6 decision — Tester — 🔄

---

## 2026-12-30 — P3.6 Acceptance, B-008 Library Scroll Fix, and Owner Data Continuity

- [P3.6] The Approver reviewed the Phase 3 evidence package and signed review build, replied
  **“looks good proceed”**, and directed Phase 4 to proceed. P3.6 is recorded as accepted by the
  Approver (not self-approved by the Tester) in
  [PHASE3_TEST_EVIDENCE.md](../PHASE3_TEST_EVIDENCE.md) §11 — Approver direction — ✅
- [B-008] During emulator testing the Approver reported the Training → Library header/filter area
  hid exercise cards and the library would not scroll. Fixed in `c532f5a` by moving search, wiki
  intro, filter rows, and results into one `CustomScrollView` with sliver results; added a
  short-phone-viewport regression test. Verified with `fvm flutter analyze` (clean) and full
  `fvm flutter test` (**622 tests passed**, up from 621); review-signed profile build installed in
  place on `emulator-5554`; library scrolled to 3/4 Sit-Up and 90/90 Hamstring — Coder/device
  verification — ✅
- [Data continuity] Owner asked that future versions make their personal data available. D-51
  records the local-first implementation: private journal stays out of Git/public APKs; emulator
  database preserved across review-signed updates (`103` workout logs, `238` set logs, `104`
  ledger rows / `2,065` coins, `usage_events=0`, opt-in off after reinstall); private file is
  pushed/re-imported after any signing/device change. A private build with embedded/auto-imported
  data is not implemented and remains an explicit follow-up decision — Approver request/Coder — ✅
- [State] Bug fix `c532f5a` and docs updates are on `develop`; Phase 4 release candidate/tag has
  not been produced yet. No private journal text, raw PDF, or screenshots committed — Coder — 🔄

---

## 2026-12-30 — Phase 4 Complete: Zen Monkey v1.0.0 Stable Production Release

- [P4.2/P4.3] Built and audited the production release candidate locally (75.5 MB,
  `versionName=1.0.0`, production cert `3446…eef0`, zero `INTERNET`, no private journal/PDF files,
  starter profile present, `phase3_privacy_offline_test` passed). Evidence:
  [PHASE4_RELEASE_EVIDENCE.md](../PHASE4_RELEASE_EVIDENCE.md) — Coder/Tester-side verification — ✅
- [P4.4] Merged `develop` to `main` at `adef190`; pushed annotated tag `v1.0.0`. Production
  workflow run [52903572499](https://github.com/lyndon-bot/chakra/actions/runs/52903572499)
  completed success and published stable
  [Zen Monkey v1.0.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.0.0) — published APK
  75,505,316 bytes, SHA-256 `9894c8ee…26219`, checksum OK, zero `INTERNET`, production
  certificate, private-data scan clean. CI on `main` (`adef190`) and final `develop` (`1188d52`)
  green — Approver-authorized release — ✅
- [Owner data] Approver chose **Keep it local**: no private journal data in the public release;
  the emulator retains the review-signed build and imported data (`103` logs/`238` sets/`2,065`
  coins); the private file is used for any signing/device re-import (D-51) — Approver choice — ✅
- [Follow-up] Known gates remain: P1.6 remote branch protection, P1.8 legal/credit/Spanish,
  production wiki-table seeding, 63-region visual-ID mapping, plus owner-import and release
  limitations recorded in the evidence docs. The B-008 fix is in v1.0.0 and the emulator review
  build; the latest published review build remains `review-8b6e842` (pre-fix) — Planner — 🔄
- [Install support] The Approver reported the production APK failed to install on their phone and
  requested the emulator be switched to production. Reproduced the expected
  `INSTALL_FAILED_UPDATE_INCOMPATIBLE` signature mismatch on the emulator, backed up the gitignored
  review DB and private file, uninstalled the review app, installed official production v1.0.0,
  created the local profile, and re-imported the journal at Steady. Home confirms 103 completed
  practices and 2,060 coins; future production-signed updates can now preserve this data.
  Documentation now spells out the review→production uninstall/re-import requirement
  ([RELEASES.md](../RELEASES.md)) — Coder/device verification — ✅
- [Phone open] The phone-side install error message has not been provided or inspected; the phone
  has no ADB connection here. Likely causes are the same review→production signature mismatch or
  Android's unknown-app install permission; exact error needed to narrow further — Coder — 🔄

---

## 2026-12-31 — B-009 Owner-Import Crash Hotfix (v1.0.1) and Phase 5 Start

- [B-009] The Approver reported production v1.0.0 crashed on a Pixel 8 immediately after choosing
  the correct `zen_monkey_owner_journal.json` (app returned to the phone Home screen). No phone
  logcat was available; the locked `file_selector_android 0.5.2+6` native path has known upstream
  crash fixes requiring Flutter 3.44 while this project is pinned to 3.41.9. Replaced the
  production owner-import picker with `file_picker` 13.6.3 (`3122e00`), added pre-read
  JSON/extension/size guards and unknown-size stream cap; analyzer clean, **623 tests passed**.
  Status remains `in_progress` pending the Approver's phone retest — Coder — 🔄
- [v1.0.1] Tag `v1.0.1` on `main` `7447c5c`; production workflow run
  [53012496776](https://github.com/lyndon-bot/chakra/actions/runs/53012496776) succeeded and
  published <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1> — asset 75,572,636 bytes,
  SHA-256 `15207458…dac4e`, checksum OK, zero `INTERNET`, production certificate, private-data scan
  clean. Official APK installed in place on `emulator-5554`; owner data persisted (103 practices /
  2,060 coins). API 36 Pixel 8 AVD also showed the owner preview (85 recorded / 18 inferred) with
  no crash — Coder/device verification — ✅
- [P5.1/P5.2+] Phase 5 post-release hardening is started under
  [PHASE5_PLAN.md](../PHASE5_PLAN.md); evidence in [PHASE5_EVIDENCE.md](../PHASE5_EVIDENCE.md).
  API 36 full smoke, production wiki seeding, 63-region mapping, credits/Spanish work, and v1.1.0
  readiness remain. No v1.1.0 tag is authorized — Planner/Coder — 🔄

---

## 2026-12-31 — v1.0.2 Owner-Import Mapping, Muscle Groups, and In-App Remap

- [B-009 closed] The Approver confirmed after installing v1.0.1: "my import works now". The
  owner-import crash is closed; phone logcat was unavailable, so the exact Pixel 8 failure path
  remains unconfirmed, while the known locked `file_selector` native crash path was removed —
  Approver confirmation — ✅
- [D-52 owner direction] The Approver reported imported exercises did not map to the approved
  catalog or show affected body parts and directed: "show their muscle groups and match
  everything allow me to remap in app as well". Implemented source muscle-group capture, schema
  v3 `owner_import_entries` (35 tables/28 indexes), deterministic name + muscle-group similarity
  matching for every exercise, session-level source/muscle/body-part cards, and a global
  Training → Log → Exercise mappings manager. Owner private file analysis: 957 exercise entries
  (37 canonical, 665 normalized/curated, 255 similarity-labelled, 0 unresolved); 103 sessions,
  2,545 sets. Remapping a source label updates all occurrences, rebuilds imported sets, and
  preserves manual sets and the append-only reward ledger — Coder — ✅
- [v1.0.2 release] Feature commit `0cdbcb2`, main merge/tag `5d661b8`; production run
  [53025938682](https://github.com/lyndon-bot/chakra/actions/runs/53025938682) succeeded and
  published <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.2> — asset 75,867,624 bytes,
  SHA-256 `3a0cd47…e0535a`, checksum OK, zero `INTERNET`, production certificate, private-data
  scan clean. Analyzer clean; **629 tests passed** — Coder/device verification — ✅
- [Owner data continuity] Local v1.0.2 production installed over v1.0.1; schema migrated to v3;
  owner re-import produced 103 sessions already present, 2,545 sets rebuilt, 103 rewards already
  recorded, 957 stored entries, 2,060 coins. Official v1.0.2 asset then installed over the local
  v1.0.2 build; counts remained unchanged. Pre-upgrade DB backed up under gitignored
  `private/backups/`; no private data entered Git or the APK — Coder/device verification — ✅
- [Open] B-010 remains in_progress pending the owner's phone confirmation of v1.0.2 mapping/remap
  UI. API 36 full P5.1 validation, P5.2 production wiki seeding, P5.3 63-region mapping, P5.4
  credits/legal/Spanish review, and P5.6 v1.1.0 readiness remain; no v1.1.0 tag is authorized —
  Planner/Coder — 🔄

---

## 2026-12-31 — Phase 6 Owner-Directed Expansion Candidate (1.1.0+4)

- [D-53 imported analytics] Owner-imported workout sessions now count in `M-WRK-01`–`M-WRK-04`;
  imported meals/sleep/water remain excluded. On `emulator-5554`, Home encouragement showed
  "2 strength sessions in the last 7 days" from imported owner history; Home muscle definition
  showed 66.7 / Level 4 while other D-06 dimensions remained missing — Coder/device verification — ✅
- [D-54 body composition] Schema **v4** extends `weight_logs` with optional body-fat percentage and
  self-rated muscle density; the v3 → v4 migration preserves all owner rows. Progress > Body logs
  and charts entries and derives lean mass; a test entry (82.4 kg, 18.5%, density 4/5 → lean mass
  67.2 kg) rendered correctly and was removed by restoring the pre-upgrade backup. Owner database
  preserved at 103 logs / 2,545 sets / 957 mapping entries / 2,060 coins. The owner-directed
  self-tracking view intentionally shows weight/lean mass numerically (D-54 exception recorded in
  DESIGN/SCORING/SPEC/REPOSITORIES) — Coder/device verification — ✅
- [D-55 cardio] Cardio points, 7-day comparison, daily/weekly chart structure, and logging render;
  points are local and explicitly not medical advice or Zen Coins. Owner-imported cardio with
  duration would count — Coder/tests — ✅
- [D-56 videos] 14 direct YouTube tutorials verified via oEmbed on 2026-12-31 with search fallback;
  production APK opens links externally and has zero `INTERNET`. Direct link and bench-page video
  card verified — Coder/device verification — ✅
- [D-57 positions] Bench detail shows the positional family card with approved target regions
  (flat/incline/decline/close-grip etc.); 12 curated families bundled — Coder/device verification — ✅
- [D-58 Bluetooth] Paired-phone RFCOMM room implemented with scoped permissions; lobby, permission
  request, host waiting room (adapter name), and paired-phone list verified on emulator. Real
  two-phone pairing/transfer remains untested because no second physical phone is available —
  Coder — 🔄
- [D-59 encouragement/motion/icon] Home encouragement card, shared page transitions, interactive
  chart touch, animated progress surfaces, onboarding brand mark, adaptive/legacy launcher icon,
  and splash artwork added. Splash/icon visible on emulator — Coder/device verification — ✅
- [Candidate checks] `fvm flutter analyze` clean; **648 tests passed**; production-signed candidate
  **1.1.0+4** (78,634,717 bytes, SHA-256 `8f0a207…efa4d9`, production cert) audit: zero `INTERNET`,
  only `BLUETOOTH`/`BLUETOOTH_ADMIN` (maxSdk 30) + `BLUETOOTH_CONNECT`, Bluetooth feature optional.
  Installed in place over official v1.0.2; schema migrated v3 → v4 with owner data intact. No
  v1.1.0 tag, `main` merge, or public release; both-phone test and Approver approval remain gates
  [PHASE6_EVIDENCE.md](../PHASE6_EVIDENCE.md) — Coder — 🔄

---

## 2026-12-31 — P5.1 API 36 Full Smoke on the 1.1.0+4 Candidate

- [P5.1 API 36] Clean booted `Pixel_8_API_36` (Android 16/SDK 36, headless, `-wipe-data`), installed
  production-signed **1.1.0+4**, created a local profile, and smoke-tested all core tabs. A
  transient System UI ANR on the clean emulator was dismissed with "Wait"; no app `FATAL EXCEPTION`
  or `ANR in com.lyndonbot.zen_monkey` was observed — Coder/device verification — ✅
- [Owner import on API 36] Pushed the private journal to Download, selected it through the system
  picker, previewed **85 recorded + 18 inferred sessions / 0 skipped / 0 duplicates**, and
  confirmed Steady. Import result: **103 sessions, 2,545 sets, 103 rewards, 0 reward failures,
  239 undated entries skipped**; database settled at `user_version=4`, 957 mapping entries, 103
  ledger rows and 2,060 coins. Core tabs showed imported sessions and loaded meal colors, sleep &
  water, and profile settings — Coder/device verification — ✅
- [Primary emulator restored] API 34 was stopped during the clean API 36 run to free resources,
  then restarted; candidate 1.1.0+4 and restored owner data are again present and Home is open.
  P5.1 is done for the candidate; P5.2/P5.3/P5.4 and the B-010 phone check remain — Coder — 🔄

---

## 2026-12-31 — P5.2 Production Wiki-Table Seeding (1.1.0+5 Candidate)

- [P5.2] Added `DriftWikiSeeder` over the accepted local `exercise_wiki.json`, `muscle_wiki.json`,
  and `wiki_terms.json` assets, wired into local boot after the approved quote seed. It validates
  dataset ids/states, counts, unique ids/keys, alias targets, and E1–E3 direct citation pairs, then
  atomically replaces wiki tables while preserving all other data. Accepted seeded counts:
  **2,985 claims, 106 citations, 4,115 direct links, 120 terms, 748 single-target aliases, 12,402
  localized rows**. The 190 multi-target/muscle-source aliases and indirect-citation context remain
  asset-only under the schema; search remains the accepted asset-backed local scan — Coder — ✅
- [Tests] New `test/drift_wiki_seeder_test.dart` covers counts, claim/citation joins, E1–E3
  source pairs, alias/label lookup, localized text, count-based skip, forced repair, and
  preservation of non-wiki localized text. Analyzer clean; full suite **649 tests passed** —
  Coder — ✅
- [Candidate] Production-signed **1.1.0+5** (versionCode 5) built: 78,929,629 bytes, SHA-256
  `5a69ac71…f6ffe20`, production certificate, zero `INTERNET`, same scoped Bluetooth permissions.
  Installed over 1.1.0+4 on `emulator-5554`: owner data preserved (103 logs / 2,545 sets / 957
  mapping entries / 2,060 coins); first +5 launch 5.9 s including seeding, second 4.1 s via the
  fast path; DB counts stable and claim IDs 1–2,985. API 36 was not re-run for +5 — Coder — 🔄
- [Goal] No v1.1.0 tag/release and no two-phone Bluetooth test yet. Remaining Phase 5: P5.3
  63-region mapping, P5.4 credits/legal/Spanish, P5.6 release approval; P5.1/P5.2 done for the
  candidate — Coder — 🔄

---

## 2026-12-31 — Bluetooth Scan-Grant Fix and Two-Emulator Room Verification (1.1.0+6)

- [Bluetooth defect found on device] The first real guest connection failed with the generic
  shared-workout error and no RFCOMM socket log. The plugin's native connect handler calls
  Android `cancelDiscovery()` before opening the socket; the app had removed BLUETOOTH_SCAN and
  requested only connect. That SecurityException occurs before the socket and was hidden by the
  generic UI error. Restored BLUETOOTH_SCAN (`neverForLocation` on API 31+), retained the plugin's
  legacy location declarations capped at API 30, removed only BLUETOOTH_ADVERTISE, and made the
  guest join request connect + scan. Host/paired-list reads still request connect only —
  Coder/device diagnosis — ✅
- [Two-emulator verification] Paired `Pixel_8_API_34` and `Pixel_8_API_36` via Android Bluetooth
  settings. Installed production 1.1.0+6 on both. Host API 36 → guest API 34 joined from the
  paired list; both showed the connected two-monkey room. Guest cheer reached host
  ("Partner: Keep going"); host logged a completed 3/4 Sit-Up set (10 reps) and guest's live
  Partner card showed "Strength · 1/1 sets". Discarded the test session; both resynced to no
  workout. No app crash/fatal — Coder/device verification — ✅
- [Permission scope] Final merged APK includes BLUETOOTH, BLUETOOTH_ADMIN and
  ACCESS_FINE/COARSE_LOCATION (all maxSdk 30), BLUETOOTH_SCAN (neverForLocation), BLUETOOTH_CONNECT;
  BLUETOOTH_ADVERTISE removed; network INTERNET still absent; hardware Bluetooth optional. This
  replaces the earlier no-scan/no-location claim in D-58 and related evidence — Coder — ✅
- [Candidate] Production-signed **1.1.0+6** (versionCode 6): 78,929,749 bytes, SHA-256
  `566f613f…6984abbd`, production certificate. Analyzer clean; full suite **649 tests passed** after the permission
  fix. Physical two-phone confirmation remains recommended; no v1.1.0 tag/release — Coder — 🔄

---

## 2026-12-31 — P5.3 Proposed 63-Region Body-Atlas Mapping (Design Review Pending)

- [P5.3 proposal] Added `assets/data/body_region_visual_map.json` and
  `lib/data/repositories/body_region_visual_map.dart` (exported from the repository barrel).
  Covers all 63 canonical regions and their 24 groups using only stable IDs from the approved
  vendored `flutter_body_atlas 0.2.3` SVGs. **28 regions mapped / 35 unresolved** with explicit
  reasons; status `proposed_mapping`, review_state `design_review_pending`. Rectus-segment
  upper/lower abs, pectoralis upper/mid, whole-muscle-only calves, deep muscles, and incomplete
  forearm/adductor/fibularis/toe-extensor groups are left unresolved rather than invented —
  Coder — 🔄
- [Tests] `test/body_region_visual_map_test.dart` validates all 63 region/group IDs, all
  front/back visual IDs against the actual SVG IDs, bilateral pairs, unresolved reasons, and
  representative mappings. Analyzer clean; full suite **650 tests passed**. The proposal is
  data-only, not wired into runtime highlighting, and intentionally not added to the already
  validated 1.1.0+6 candidate APK — Coder — 🔄
- [Goal] Candidate remains 1.1.0+6 (device/APK verified). P5.3 needs Design/owner review and UI
  wiring; P5.4 credits/Spanish and P5.6 release approval remain; local owner data untouched —
  Coder/Approver — 🔄

---

## 2026-12-31 — P5.4 Credits, Source Notices, and English/Spanish Screen (1.1.0+7 candidate)

- [P5.4 UI] Added `CreditsPage` reachable from Profile → **Sources & licenses**. It shows the
  required visible credits (including the exact RepDB credit) for RepDB, muscle-map,
  free-exercise-db, flutter_body_atlas/Ryan Graves, Fivefold Garden art, muscle/exercise wiki,
  quote sources, video links, local-only/Bluetooth behavior, packages, project terms, and the
  not-medical-advice notice. Added an English/Español toggle; the full credits copy exists in both
  languages (Spanish pending native review) — Coder/Design — ✅
- [Notices] Bundled `docs/licenses/REPDB.md`, `FREE_EXERCISE_DB.md`, `MUSCLE_MAP.md` (new,
  upstream MIT text), `FLUTTER_BODY_ATLAS.md`, `MUSCLE_WIKI_CITATIONS.md`, `QUOTE_SOURCES.md`
  (new), and `docs/ATTRIBUTIONS.md`. The page's **Open notices & software licenses** button
  registers them through `LicenseRegistry` and opens Flutter's license page alongside package
  licenses. No new network permission or launcher import — Coder — ✅
- [A11y/EN-ES audit] Quotes (62 EN/ES) and wiki/exercise content already have English/Spanish
  content; the new credits page is bilingual. Remaining primary chrome (tabs, onboarding,
  settings, logging, shared workout, encouragement, profile summary) is English-only; this is
  recorded as an open localization/native-Spanish review, not claimed complete — Design — 🔄
- [Tests] Added `test/credits_page_test.dart` (5 tests: notice assets, license registry stream,
  visible credits, Spanish switch, Profile navigation). Full suite **655 tests passed**; analyzer
  clean. On API 34 the production +7 build opened Profile → Sources & licenses, switched to
  Spanish, and the license page listed all seven "Zen Monkey — …" notices — Coder — ✅
- [Candidate] Built 1.1.0+7 (versionCode 7): 79,355,217 bytes, SHA-256
  `49fe27597d6c3bdd53e84c426f3b727c7e0bc9dd71d1f7f49e4a567f24faee7f`, production certificate,
  zero `INTERNET`, same scoped Bluetooth permissions. Installed in place on API 34; owner data
  preserved (103 logs / 2,545 sets / 957 owner entries / 2,060 coins), wiki tables intact. API 36
  remains on 1.1.0+6 (last paired Bluetooth run) — Coder — ✅
- [P5.3 carry] The proposed 28-mapped / 35-unresolved 63-region map is included in +7 as
  data-only; design review and runtime highlighting remain open — Coder — 🔄
- [B-012] Post-install cold start measured ~7–9.5s on API 34 and one very early tap triggered a
  transient input-dispatch ANR; no FATAL EXCEPTION and warm relaunch/credits/license flows were
  responsive. Logged as an open bug for startup measurement/physical-phone confirmation — Coder —
  🔄
- [Goal] No v1.1.0 tag/release. P5.4 legal review + native-Spanish/localization review, P5.3
  design review/wiring, B-012 startup follow-up, physical two-phone check, and P5.6 approval
  remain — Approver — 🔄

---

## 2026-12-31 — P5.6 Release Decision Packet and API 36 +7 Install Attempt

- [API 36 +7 attempt] Installed production-signed 1.1.0+7 on API 36 (Android 16) over its
  existing owner-copy data. Cold launch was ~20.6 s; the app reached Home/Profile, but the AVD
  produced repeated System UI / `system_server` ANRs (system processes, not app fatals), blocking
  the credits interaction. API 36 was stopped; the clean paired Bluetooth verification remains
  the +6 run. No app FATAL EXCEPTION was seen — Coder/device — 🔄
- [B-012 context] The API 36 system-process ANRs support the emulator-load explanation for the
  one transient API 34 cold-start input ANR, but B-012 stays in progress pending startup timing
  on a physical phone — Coder — 🔄
- [P5.6 packet] Added [P56_RELEASE_DECISION.md](../P56_RELEASE_DECISION.md): candidate identity
  (b6dc301, 1.1.0+7, 79,355,217 bytes, SHA-256 49fe2759…4faee7f), scope, verification in hand,
  open gates (explicit approval, legal/native-Spanish review, P5.3 review/wiring, B-010/B-011/
  B-012, P1.6, full license texts), recommended hold-vs-approve options, and the post-approval
  merge/tag/workflow steps. No tag/main merge/push was performed — Coder/Approver — 🔄
- [Goal] Waiting on explicit owner approval and the listed review/phone gates. The last candidate
  remains installed and open on API 34 at Profile → Sources & licenses; API 36 is stopped — 🔄

---

## 2026-12-31 — Phase 7 release (v1.1.0)

- [Phase 7] Implemented owner-directed offline workout image sharing (local 360×640 card →
  1080×1920 PNG + caption handed to Android's share chooser for WhatsApp; no upload or
  link-preview host), interactive muscle-group coverage image with tappable group tiles and
  animated percentage detail, shared finite image/number/chart motion (ZenReveal,
  ZenAnimatedNumber, ZenChartReveal, fl_chart durations), and `MonkeyAppearance` seeded from the
  immutable local profile identity/time with practice/activity/streak/level/stage-driven colour,
  form, height, and clothing from split approved stage assets plus original overlays — Coder — ✅
- [Verification] Analyzer clean; **668 tests passed**; privacy/offline guard still permits only
  `workout_share.dart` to import share_plus with PNG/mime and zero `INTERNET`; production-signed
  APK 1.1.0+11 audited (79,936,270 bytes, production certificate, no private data); API 34 install
  preserved owner data (103 logs / 2,545 sets / 957 owner entries / 2,060 coins) and verified the
  interactive coverage and Android share chooser with a generated PNG/caption. See
  `docs/PHASE7_EVIDENCE.md` — Coder — ✅
- [Release] Merged `develop` to `main` at `e5801c2`, tagged `v1.1.0` (tag object
  `ba9a65a`), production workflow run `53061486010` succeeded, and the release was published:
  <https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0>. Published APK 79,936,270 bytes,
  SHA-256 `1d850a6755040d121ca343b627b9dbf33b74d362462465ea88d95243fb1f2ed3`; downloaded artifact
  audited and installed over API 34 owner data. Release notes include Phase 6/7 features and the
  offline-sharing boundary — Coder/Approver — ✅
- [Open follow-ups] WhatsApp itself was not installed on the emulator (share chooser verified);
  physical two-phone Bluetooth check (B-011), B-012 cold-start device confirmation, B-010 phone
  confirmation, P5.3 design review/wiring, legal/native-Spanish review, and P1.6 branch protection
  remain open and were not waived — Coder/Approver — 🔄

---

## 2026-12-31 — Phase 8A facelift + Phase 8B feature-wave planning

- [Phase 8A · D-61] Implemented nav/theme facelift: removed duplicate shell AppBar, state-preserving
  animated tab stack, modern cards/typography/buttons/status bars; Home Today hero + quick actions
  (Start workout direct to Gym Mode, Log meal direct to MealEditorPage, Add water logs a cup),
  Daily reflection + quote library, Workout momentum card, Workouts progress tab (4/12/26-week
  charts), Gym Mode (elapsed/pause/rest/±15/skip/finish-stored duration, PopScope discard guard),
  and share-card duration rollover. New domain/widget tests; light history editor regression test
  restored — Coder — ✅ implemented; review
- [Subagents/roles] Planner produced a dependency-aware Phase 8B proposal (proposed F-020–F-035)
  and decision list; Design/UX produced motion, feedback, notification-permission, loader, tutorial
  and Gym Mode specs; Tester independently verified analyzer + 677 tests and recommended review,
  with findings fixed (back leak, unknown-as-zero, quick-start responsiveness, tab-only quick
  actions, empty-row counts, coverage text, reduced-motion, status bars). No feature-wave code was
  written pending decisions — Planner/Design/Tester/Coder — ✅ / 🔄
- [Verification] Analyzer clean; **677 tests passed**; production-signed local candidate
  **1.2.0+12** (80,544,034 bytes, SHA-256 `ff7f427c…b2ce28`, zero `INTERNET`, no new dependency or
  permission) installed on API 34; owner data verified (103 logs / 2,545 sets / 957 owner entries /
  2,060 coins; quotes 62; wiki intact). Committed on `develop` as `cc52acf` and pushed there only;
  no tag/main push/release. See
  [PHASE8_EVIDENCE.md](../PHASE8_EVIDENCE.md) and [PHASE8_PLAN.md](../PHASE8_PLAN.md) — Coder/Tester —
  🔄 review
- [Phase 8B decisions pending] Local notifications/permission, meal-photo model, injury-risk
  wording/data, shared dual-mode protocol, timing persistence/schema, and read-only explain mode
  need owner/Approver answers recorded in PHASE8_PLAN; no medical/safety/model claims or invented
  data will be implemented — Planner/Approver — ⏳

---

## 2026-12-31 — Phase 8B first batch (F-020/F-021/F-023/F-029/F-033)

- [Owner decisions] Safe-first sequence approved; local-only opt-in 08:00 inexact notifications;
  local plate-color meal scan (no food naming/calories/cloud/stored photo); neutral non-medical
  training-load caution; shared dual mode deferred until B-011; F-027/F-032/F-034 gated. Recorded
  in PHASE8_PLAN and PLAN D-62 — Approver — ✅
- [Data Analyst · F-023] Produced the muscle-progress contract (target-only equal split, month
  buckets, imported labels, coverage/unknown semantics, no schema/parallel engine). Router adopted
  the recommended rules. See F023_MUSCLE_PROGRESS_CONTRACT.md — Data Analyst — ✅
- [Coder A · F-020/F-021] Central feedback service + SharedPreferences toggles, root logged/reward
  overlay with ledger-only balances, explicit-activity scope, save-path wiring across meal/sleep/
  water/body/cardio/set/finish/Home; tests — Coder — ✅
- [Coder B · F-023] Pure M-WRK-04 decomposition, earliest-strength-set query, 24-group view with
  drill-down/month bars/text table/accessibility, 24 new tests; no ProgressPage edit — Coder — ✅
- [Coder C · F-033] Four-page FirstUseTutorial with skip/back/next/begin, semantics, 200% text,
  reduced motion, no timers; 11 tests; no shared-file edit — Coder — ✅
- [Coder D · F-029] Local plate-color analyzer using the five MealColors, bounded image decode,
  injectable picker/scanner, confirmation sheet with no persistence/network/permission; 20 tests;
  no shared-file edit — Coder — ✅
- [Router integration] Added fourth Progress tab (engine from Home both entries), MealEditor scan
  button, profile-creation tutorial auto-show + Settings replay; credits/ATTRIBUTIONS updated for
  shared_preferences — Router — ✅
- [Tester review] Full review found two real issues: Home quick-progress path missing the analytics
  engine; logged overlay dropped saves while a notice showed. Both fixed (queue/upgrade logic + 2
  overlay regression tests); follow-up review found logged/reward ordering duplication and wrong-
  pairing, fixed through `onSaved` before reward flush + newest-queued pairing. Analyzer clean;
  **762 tests pass**. B-012 startup measurement and real-device feedback/picker checks remain —
  Tester — ✅ done
- [Evidence] Local 1.2.0+13 production-signed candidate built (81,932,132 bytes, SHA-256
  `1ea148f0…a4c8ed7`, zero INTERNET); install/launch on API 34 and owner-data verification
  (103 logs / 2,545 sets / 957 owner entries / 2,060 coins / 62 quotes / schema 4) completed; cold
  launch TotalTime 3,645 ms. No tag/main/release. See PHASE8B_EVIDENCE.md — Router — ✅ done

---

## 2026-12-31 — Phase 8B batch 2 (F-025/F-026/F-028/F-030)

- [F-025] Repository latest/recent completed-set queries, new-set autofill of empty fields,
  “Last time” apply card, recent-exercise suggestions, stale guards, EN/ES keys, large-text form
  fixes, unit/widget coverage — Coder — ✅ Tester done
- [F-026] Quick Workout planner sheet with in-memory targets, reusable ExerciseBrowser, selected
  panel, quick list in focus session, per-exercise Add set, no plan rows; Home/Log one-tap
  preserved; tests — Coder — ✅ Tester done
- [F-028] Data Analyst contract + pure M-WRK-04 week-prefix selector, 1.25× gate, imported labels,
  neutral card above Workouts trend, transient week dismissal, engine injection, copy guards;
  owner threshold/surface + legal/ES review gates remain — Data Analyst/Coder — ✅ Tester done
  (gates open)
- [F-030] Design spec + pure wall-clock `WorkoutTimer`/`ManualDurationStopwatch`, SetEditor
  stopwatch wired to local clock + save fallback, independent rest pause/dismiss + paused banner,
  cardio stopwatch with minutes labels; tests incl. running-save, pause freeze, session-pause
  independence; no schema/persistence — Design/Coder — ✅ Tester done
- [Tester review] Initial review found cardio hint mismatch and F-030 integration gaps; fixed and
  follow-up verdict **done** for F-025/F-026/F-028/F-030. Analyzer clean; **855 tests passed**
  (`/tmp/phase8b_batch2_final_test.log`). Tester residuals: natural rest completion/dismiss and
  typed-duration precedence tests, single-select ExerciseBrowser, F-028 owner/legal gates — Tester
  — ✅
- [Candidate/device] Production-signed **1.2.0+14** (82,243,644 bytes, SHA-256
  `5a45c134…5e0ec129`, zero INTERNET/no new permissions/schema) installed and cold-launched on
  API 34; owner data preserved (103 logs / 2,545 sets / 957 owner entries / 2,060 coins / 62
  quotes / schema 4); Quick Workout sheet opened/closed without writes. No tag/main/release. See
  PHASE8B_BATCH2_EVIDENCE.md — Router — ✅ pending commit/backup

---

## 2027-01-01 — Phase 8B batch 3 (F-022 local daily-wisdom notifications)

- [F-022] Added opt-in local daily-wisdom notifications: pure 60-day device-local 08:00 planner,
  quote/attribution/license/gate content with generic fallback, SharedPreferences store, inexact
  plugin scheduler/timezone adapters, serialized permission/refresh/disable service, settings
  toggle with P1.8 disclosure/copy, Android desugaring/manifest/icon. No network, exact-alarm, or
  boot receiver. — Coder — ✅
- [Tester review] Initial F-022 review blocked on B-013 (plugin boot receiver replayed missed
  one-shot alarms → catch-up), flagged B-014 preference persistence, timezone/cancelAll/partial
  residuals. Fixed: removed boot receiver + RECEIVE_BOOT_COMPLETED; hardened enable/disable/load
  persistence with rollback/cleanup; fixed-offset GMT±HH:MM locations; copy qualifies device-local
  date. Tester follow-up verdict **F-022 DONE**; 39 targeted tests and **895 full tests** pass. — Tester
- [B-015] Release device verification found the custom notification icon was stripped by release
  resource optimization; added `res/raw/keep.xml` tools:keep. Final APK contains
  `drawable/ic_stat_daily_wisdom`; API 34 toggle scheduled 60 inexact alarms, disabling cleared
  pending alarms/cache, permission prompt/denial behaved honestly; owner DB unchanged. Tester
  re-check confirmed B-015 fix/F-022 done. B-013/B-014/B-015 record in BUGS.md as done.
- [Candidate] Production-signed **1.2.0+15** (83,948,554 bytes, SHA-256
  `0818b32a…ff9f8c56f`, zero INTERNET/no exact alarms/no boot receiver; POST_NOTIFICATIONS+VIBRATE)
  installed/cold-launched on API 34 with owner data preserved (103 logs / 2,545 sets / 957 owner
  entries / 2,060 coins / 62 quotes / schema 4). No release/tag/main push. See
  PHASE8B_BATCH3_EVIDENCE.md — Router — ✅ pending commit/backup

---

## 2027-01-01 — F-035 cross-module consistency audit

- [F-035] Added [CROSS_MODULE_CONSISTENCY.md](../CROSS_MODULE_CONSISTENCY.md) matrix covering
  feedback, logged/points, pause/timers, autofill/quick plan, notifications/caution, and deferred
  gaps; added static guards (`cross_module_consistency_test.dart`) for centralized haptics/sounds,
  all reward-save onSaved ordering, quick-plan wiring, load-check card, notification section,
  feedback switches, tutorial replay, and quick-plan model. No production behavior change; no
  schema/dependency/permission. F-024 core reviewed; deferred F-027/F-031/F-032/F-034 remain
  gated. — Router — ✅ audit; full suite 898 tests passed

---

## 2027-01-01 — Owner release approval and remaining-wave decisions

- Owner reviewed the local 1.2.0+15 candidate and approved **publishing v1.2.0 now** via develop →
  main → tag/GitHub Actions, accepting current F-022 quote/gate content and scoped F-028 neutral
  load-check behavior while P1.8/legal/ES and final F-028 legal/Exercise-Scientist/ES reviews stay
  documented gates. Owner also approved F-034 read-only formula-reference fields, authorized F-027
  schema v5 timing design/implementation, approved F-032 real-boot quote loading, and reported
  B-011 physical check passed to proceed with F-031 post-release. — Approver — ✅

---

## 2027-01-01 — v1.2.0 production release published

- Owner approved publishing v1.2.0 from main; production workflow run `53101086901` succeeded and
  published https://github.com/lyndon-bot/chakra/releases/tag/v1.2.0 (tag `v1.2.0`, main commit
  `ff7359d`). GitHub asset `zen-monkey-production-v1.2.0.apk` is 83,948,554 bytes, SHA-256
  `5c511bf791dcd45df5db53551a71a874b83f74a205752dd01c53a41b557b4038`; downloaded artifact checksum
  and production certificate verified. Installed on API 34 and owner data preserved (103 logs /
  2,545 sets / 957 owner entries / 2,060 coins / 62 quotes / schema 4); cold launch 1,629 ms.
  Release notes body used legacy workflow template (B-016); docs carry correct v1.2.0 highlights.
- Owner approved post-release work: F-034 read-only formula reference, F-027 schema v5 timing,
  F-032 real-boot quote loading, F-031 shared dual mode (B-011 reported passed). Goal remains
  active for that work. — Router/Approver — ✅ release; ⏳ post-release features

---

## 2027-01-01 — B-017 duplicate exercise-detail fix

- [B-017] Fixed the owner-reported duplicate exercise-detail UI (nested loading/loaded
  Scaffolds) by keeping one Scaffold/AppBar per state; added a widget regression test. Tester
  independently verified the fix on `review/3d-visual-passes` and marked it done; device check
  on the review build showed a single Exercise detail header. Committed to `develop` as
  `25adadb`; no production release/tag. F-036 review integration and asset sign-off remain on
  `review/3d-visual-passes`. — Router/Tester — ✅

---

## 2027-01-01 — F-036 3D visual-pass review integration (owner-approved)

- [F-036] Merged the 3D render proposal branch (`bbb8e90`) into `review/3d-visual-passes`, staged
  15 avatar WebPs, 120 idle PNGs (24 per stage), 23 body-atlas PNGs (2 bases + 21 masks), and 411
  exercise WebPs without deleting the accepted SVG/photo baselines; compile-time toggle defaults
  on for review and supports A/B via `--dart-define=ZEN_3D_VISUAL_PASSES=false`. Wired staged
  passes into avatar/idle, coverage and detail body maps, share/shared-room/review stage previews,
  and review/gate exercise diagrams; added reduced-motion, TickerMode/offstage, asset-path, and
  B-017 regression coverage. Review copy/credits identify the staged proposal and retain baseline
  credits. Full suite **907 tests passed**, analyzer clean; targeted A/B suite passed. — Router/Coder/Tester
- [P-018/P-019] Unstable review pre-releases published:
  https://github.com/lyndon-bot/chakra/releases/tag/review-36ae4c7 and
  https://github.com/lyndon-bot/chakra/releases/tag/review-32560f1 (latest run `53107502907`,
  asset `zen-monkey-review-profile-32560f1.apk`, 126,239,524 bytes, SHA-256 `5cf10e7c…`).
  Tester PASS on engineering (F-036) and B-017; no production release of F-036 at that point.
- [P-017] Full-app profile review APK at `32560f1` installed on fresh `Pixel_8_API_36_Review`
  emulator (installed APK SHA-256 `5cce8235…`, matching local artifact); staged avatar/idle and
  review body/exercise imagery verified on device; B-017 single-header detail verified.
- [Owner decision 2027-01-01] Approved replacing accepted assets and merging
  `review/3d-visual-passes` into `develop`; approved adding 3D technique illustrations to the
  production ExerciseDetailPage; required idle-frame packaging optimization before a production
  release; also approved publishing v1.2.1 now as a separate B-017 bugfix release. — Approver

---

## 2027-01-01 — v1.2.1 bugfix release + F-036 owner sign-off/merge

- [B-017] Production v1.2.1 bugfix release published from `main`:
  https://github.com/lyndon-bot/chakra/releases/tag/v1.2.1 (tag `v1.2.1`, commit `efc2473`,
  run `53109029739`). Artifact `zen-monkey-production-v1.2.1.apk` 83,948,550 bytes, SHA-256
  `fa50b22b4fef40e9432b83b53a3c39238011f38ca063379ac19fccf36924ddd6`, production cert
  `3446dedd…eef0`; downloaded checksum verified and installed over the owner API 34 app with
  data preserved (103 logs / 2,545 sets / 957 owner entries / 2,060 coins / 62 quotes / schema 4).
  The workflow release-notes template was updated before the tag, so the v1.2.1 release body
  now carries the corrected “New in v1.2.1” section (B-016); the historical v1.2.0 body remains
  unchanged. — Router — ✅
- [Owner decisions 2027-01-01] After reviewing F-036 pre-releases `review-36ae4c7` and
  `review-32560f1`, the owner approved replacing the accepted avatar/body/exercise assets and
  merging `review/3d-visual-passes` into `develop`; approved 3D technique illustrations on the
  production ExerciseDetailPage; required optimized idle packaging before a production release;
  and separately approved publishing v1.2.1 now (B-017). — Approver — ✅
- [F-036 follow-ups] Merged `review/3d-visual-passes` into develop (`cc903a6`); implemented
  production `ExerciseHowToCard` using approved local how-to data/3D illustrations with localized
  labels, credits, and step flow; packed the 120 idle frames from PNG masters (28,256,548 bytes)
  to WebP quality 92 (1,667,382 bytes) through `art/scripts/pack_idle_webp.py`; finalized
  owner-approved credit copy and retained baseline credits; version set to `1.3.0+17` for the
  next candidate. Full suite **910 tests passed**, analyzer clean; targeted A/B 20/20 pass.
  No F-036 production release yet — fresh review candidate and separate release approval remain.
  — Router/Coder/Tester

---

## 2027-01-01 — F-036 final review candidate and bundle decision

- [F-036] Final copy/localization fixes (`9d4bb2a`): Spanish F-036 credits now say
  “Renders 3D generados por el proyecto”; production how-to position labels localize
  Position/Hold (Air Bike, Cat Stretch, etc.); unreachable licensed-illustration fallback wording
  removed; regression tests added for Spanish labels and credits. Tester confirmed both defects
  resolved and PASS stands. CI review workflow `53116536392` succeeded; final pre-release
  `review-9d4bb2a` = 99,650,520 bytes, SHA-256 `62a6d0ce…`. Clean full-app review build
  `bce5dc1c…` (118,841,468 bytes) installed on emulator-5558; idle WebP animation verified.
- [Owner decision 2027-01-01] Chose to bundle F-036 with the remaining approved features
  F-034/F-027/F-032/F-031 before the next production release. No F-036 production tag/release
  now; the next bundled release will require its own fresh review candidate/pre-release and
  explicit release approval. — Approver + Router

---

## 2027-01-01 — Post-1.2.0 bundle implementation (F-027/F-031/F-032/F-034)

- [Planner memo] Read-only decision memo covered F-027/F-031/F-032/F-034 field, timing, boot,
  consent, and privacy gates. It flagged that D-64 approved the four features but not exact F-027
  start/rep semantics or F-031 shared fields; the Router asked the owner and received explicit
  choices (D-69/D-70). Minimum UAT/evidence and open B-012/P1.8/F-028 legal gates were recorded.
- [F-032] Implemented real-boot quote loading view while the profile gate loads, using the seeded
  local library, deterministic day index, attribution/license/P1.8 copy, honest empty/error
  fallback, reduced motion, and no artificial delay or profile blocking. Extracted shared quote
  day-index helper. Coder full suite 923 passed; merged with F-034, targeted 23 passed.
- [F-034] Implemented preferences-only read-only formula reference covering the seven D-64
  fields from live domain helpers (D-07/D-50, cardio, M-WRK-04, muscle attribution, F-028,
  streak, quote index), with no edit/debug/raw-dump controls. Coder full suite 924 passed;
  merged with F-032. English-only page copy; F-028/P1.8 legal/ES gates remain.
- [F-027] Implemented schema v5 automatic set timing after owner chose explicit Start set +
  optional Mark rep: monotonic foreground-active `timing_active_ms` on completed new sets,
  optional `workout_rep_timings` rows when mark count matches reps, no app-kill resume, edits
  never create timing, F-030 manual stopwatch independent, analytics source exposure only.
  Coder full suite 937 passed; generated final v5 snapshot (36 tables/28 named indexes/2
  triggers), v1/v2/v3/v4 -> v5 migration tests.
- [F-031] Implemented protocol v2 shared room after owner chose host-owned queue + latest set:
  hello/role/version handshake, both-phone explicit consent before any field, canonical queue
  (cap 20) with optional equipment, active-item set counts and latest reps/load/RPE, host queue
  control/guest read-only, strict v1/unknown/malformed rejection, immediate revoke/stop-sharing,
  in-memory-only partner state, no new permissions/schema/network. Coder full suite 926 passed.
  Limitation: local set rows have no equipment field, so per-item counts match by canonical
  exercise ID; equipment-aware counts would need later schema/contract work.
- [Integration] Merged F-032/F-034/F-031/F-027 into develop (merge commits `041438d`/`32ba98d`/
  `cbfaf74`/`c5feb66`). `flutter analyze` clean; integrated full suite **974 tests passed**.
  Tester review, two-device F-031 UAT, F-032 boot timing measurement, release-candidate build,
  and review pre-release remain. No production tag/main push.

---

## 2027-01-01 — Tester bundle review and F-031 malformed-input fix

- [Tester review, bundle 173667a] F-027, F-032, F-034, F-036 and integration/v1.2.1
  isolation PASS; F-031 had one blocking malformed-input defect (B-018): malformed
  `monkeyStage` could throw through `toInt()`, and session summaries accepted
  `completedSets > totalSets`. Targeted 129 tests passed; full suite 974 evidence inspected.
  Non-blocking F-027 nuance: editing reps on a completed set originally preserved rep rows whose
  count no longer matched saved reps.
- [B-018 fixed] Shared protocol now validates finite whole 1–5 stage, rejects
  `completedSets > totalSets`, and wraps decode in a catch-all for untrusted Bluetooth input;
  malformed raw JSON tests added. F-027 updateSet now preserves timing/rep rows only while the
  saved reps still match the stored rep-row count; changing reps preserves timing but clears
  mismatched rep rows. Targeted protocol/page and repository tests pass; Tester re-check and
  final full-suite rerun pending.

---

## 2027-01-01 — Bundle Tester sign-off, device UAT, and B-018 closure

- [Tester final, `dba899e`] F-027/F-031/F-032/F-034/F-036 PASS after B-018 fixes; B-018 marked
  done. Tester confirmed finite/whole 1–5 monkeyStage, completedSets ≤ totalSets, catch-all
  decode fail-closed behavior, and the F-027 rep-edit invariant. Analyzer clean; targeted 29/29
  passed; full suite 974 passed (Tester independently inspected and ran).
- [Device UAT, review build] `1.3.0+18` review build installed on review emulators 5558/5560:
  v4→v5 DB migration on 5558 confirmed schema 5 and 36 tables; F-027 saved set
  `3/4 Sit-Up` with timing_active_ms 12602 and rep rows 1258/990; F-034 read-only page opened;
  Bluetooth pairing (host/guest) completed protocol-v2 hello/consent, host queue, guest
  read-only queue, partner active-item count/latest-set summary, and Stop sharing clearing the
  room. Screenshots and DB notes are local under private/review/bundle-1.3.0. No production
  release or main push.
- [Release handoff] Final reviewed code commit is `dba899e`; fresh review pre-release and live
  final-build installation are next. Owner production release approval remains required; B-012
  startup/phone confirmation and P1.8/F-028 legal/ES gates remain open.

---

## 2027-01-01 — T5 interaction animations and v1.3.0 production release

- [Coder/Router] Integrated the T5 interaction-animation packages, loading/tutorial/feedback/
  scoreboard wiring, shared button feedback across 155 production call sites, and polished
  atlas/exercise assets. Merged to `develop` at `56d6978`; release prep at `78ded37`; main merge
  `cda8555`; tag `v1.3.0`.
- [Tester] Independent re-review PASS at `9cadec0`; analyze clean, 995/995 tests. Device UAT on
  review emulators covered the scoreboard idle glow, tutorial tap/swipe coach-marks, water-add
  burst, and release build/signing.
- [Approver] D-71 approved the Production v1.3.0 release and recorded T5 as the F-036
  interactive-motion extension. Production workflow run `53168022136` succeeded; release
  `zen-monkey-production-v1.3.0.apk` is 108,617,908 bytes, SHA-256
  `b43952ea5c02527243948ad5e7e5a5db174a64119e532e1c6d83cfa238140fc3`, production-signed,
  zero `INTERNET`. The owner API 34 data was not modified by the release step.

## 2027-01-01 — Shared body map reverted to 2D SVG

- [Coder] Owner directed reverting the 3D body map to a 2D image across the application.
  `bodyBaseDisplayAsset`/`bodyLayerDisplayAssetForId` now always select the accepted SVG body
  diagram; `assets/taxonomy/3d/` was removed from app packaging (masters retained under
  `art/renders/atlas/`); credits/review copy updated. 3D avatar and exercise-technique passes
  remain. Analyzer clean; 995/995 full suite and 18 targeted tests passed. Branch
  `fix/body-2d-map`; no patch/production release approved.
- [Approver direction] Owner request 2027-01-01 — D-72. No release approval implied.

## 2027-01-01 — T6 launch, ambient, shimmer, wipe, and offline sound integration

- [Coder] Implemented the owner-directed T6 motion/sound set on
  `feature/t6-motion-sound` (stacked on the unmerged `fix/body-2d-map`):
  merged the companion T6 art/docs (`2a4555c`, `945a3a5`, `18f39ba`; merge
  `f169e28`), packaged 264 animation frames under `assets/anim/` and the nine
  WAVs + manifest under `assets/sound/`, and wired the production main launch
  reveal, ambient parallax backdrop, card shimmer loading states, 300 ms tab
  mist wipe, and a local Android SoundPool channel with manifest-driven event
  map/gains/rate limits/silent-mode rules. Added tests for manifest/frame/audio
  parity, animation/reduced-motion behavior, ambient performance safeguards,
  sound service rules, and launch/routing integration.
- [Coder verification] `fvm flutter analyze --no-pub` clean; full suite
  **1013/1013** passed. Review-signed profile build and emulator spot checks are
  recorded in [PHASE14_T6_MOTION_SOUND.md](../PHASE14_T6_MOTION_SOUND.md);
  ambient rendering was fixed after a device pass (gapless frame swap +
  half-resolution decode + no full-screen Opacity layers). Independent Tester
  sign-off, audible sound/silent-mode check, mid-animation device capture, and
  real-device performance confirmation remain open. No release/tag/push/merge
  to `main`/`develop` is authorized.

## 2027-01-01 — v1.4.0 production release (T6 + 2D body-map baseline)

- [Owner/Approver] D-74: owner directed "push a deploy to production when done."
  Authorized v1.4.0+19 containing T6 launch/ambient/shimmer/wipe/sound and the
  D-72 2D body-map revert; owner API 34 production data was not modified.
- [Coder/Release] Merged `feature/t6-motion-sound` into `main` (`6ff5710`) and
  fast-forwarded `develop`; pushed main, develop, feature branch, and tag
  `v1.4.0`. Production workflow run `53187277329` completed success and
  published [v1.4.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.4.0).
  Published APK: 140,973,459 bytes, SHA-256
  `9d44b766e2f3618eca46219004f98fea8d66db247172fe2a60c5dcde0eff4bf1`,
  production certificate `3446dedd…eef0`, zero `INTERNET`, version 1.4.0+19,
  all T6 frame/sound assets present, no private profile/PDF assets. Download
  checksum verified; CI for main and develop passed. Evidence:
  [PHASE15_V1_4_0_RELEASE_EVIDENCE.md](../PHASE15_V1_4_0_RELEASE_EVIDENCE.md).
- [Open follow-ups] Independent Tester review of T6 and audible/silent-mode/
  real-device performance confirmation were not completed before the owner's
  direct production direction and remain documented, not waived. Existing
  legal/device/branch-protection/design gates remain open.

## 2027-01-01 — v1.4.1 animation-smoothness production hotfix

- [Owner/Approver] D-75: owner reported the animations flicker/are not smooth
  and directed a production hotfix. Authorized v1.4.1+20; owner API 34 data was
  not modified.
- [Coder] Root-caused the flicker to per-frame `Image` keys remounting image
  state and defeating `gaplessPlayback`; fixed with stable Image elements,
  four-frame prefetch, stable per-frame observation markers, and ambient decode
  skip while ticker-muted. Added regression tests for image-element identity
  across frame swaps and muted ambient behavior. Analyzer clean; 1015/1015 tests.
- [Release] Merged to main (`08be5c9`) and fast-forwarded develop; pushed main,
  develop, and tag `v1.4.1`. Production workflow run `53212701794` completed
  success and published [v1.4.1](https://github.com/lyndon-bot/chakra/releases/tag/v1.4.1):
  `zen-monkey-production-v1.4.1.apk`, 140,973,455 bytes, SHA-256
  `595ed3f490adb0d309cefc992ea7d7fa6eb9993a6ed555ac6a14cbe5f9d491be`,
  production certificate `3446dedd…eef0`, zero `INTERNET`, version 1.4.1+20,
  T6 assets present. Checksum verified; CI main passed. Evidence:
  [PHASE16_V1_4_1_ANIMATION_HOTFIX.md](../PHASE16_V1_4_1_ANIMATION_HOTFIX.md).
- [Open follow-ups] Independent Tester review and audible/silent-mode/
  real-device performance-smoothness confirmation remain documented follow-ups;
  existing legal/device/branch-protection/design gates remain open.

## 2027-01-01 — Navigation/tab research and floating-shell rework (D-76)

- [Owner/Planner] D-76: owner directed a research-driven rework of tabs and
  navigation using eight listed UI libraries. The brief was truncated at
  “7. magi…”; research covered the seven identifiable libraries plus Apple HIG,
  UXPin, and Oura mobile-navigation guidance. Direction: four primary dock
  destinations, Profile as top-bar avatar, separate quick-log bubble + sheet,
  and animated Training section tabs. No production release authorized.
- [Coder] Implemented on `feature/navigation-rework` (based on main at
  `e440bef`): `ZenTopBar`, `ZenDock`, `ZenQuickLogButton`, `ZenSegmentedTabs`
  and the presentation-only `QuickLogSheet`; moved the ambient backdrop behind
  the transparent AppShell; retained the T6 tab crossfade/mist wipe/sound and
  all local-only constraints. No new dependencies, permissions, schema, or
  network paths.
- [Verification] Analyzer clean; full suite **1023/1023** passed (1015
  pre-existing + 7 new navigation chrome tests + 1 full-shell quick-log water
  test). Review-signed profile APK installed over review data on
  `emulator-5558` (owner API 34 emulator untouched); Home, Training, quick-log
  sheet, and Profile checked at 1080×2400 with no Flutter/RenderFlex errors.
  See `docs/NAVIGATION_REWORK.md` and `docs/PLAN.md` D-76.
- [Next gate] Owner review; if approved, decide release version and run the
  production release process. Deferred: global typography/density pass,
  Progress tab restyle, tablet rail, EvilCharts-style chart tooltip pass, and
  the unresolved eighth library link.

## 2027-01-01 — v1.5.0 production release (navigation/tab rework)

- [Owner/Approver] D-77: owner directed “make next production release.”
  Authorized the D-76 navigation/tab rework as v1.5.0+21; owner API 34
  production data was not installed, cleared, or modified.
- [Coder/Verification] Release gate analyzer clean; full suite **1023/1023**
  passed. Local production-signed candidate: 140,973,483 bytes, SHA-256
  `8ef0cf7d4cacbfbc6e6a4472142f63979289f03409a5121fc32a2bb2e49520a7`,
  production certificate `3446dedd…eef0`, version 1.5.0+21, zero `INTERNET`,
  394 animation frames, all T6 assets/sound and starter profile present, no
  private profile/PDF files.
- [Release] Merged `feature/navigation-rework` to main (`4e756bf`) and
  fast-forwarded develop; pushed main, develop, feature branch, and tag
  `v1.5.0`. Production workflow run `53221719366` completed success and
  published [v1.5.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.5.0):
  `zen-monkey-production-v1.5.0.apk`, 140,973,483 bytes, SHA-256
  `7be71f5dd2e6089bc6f4c6e750d7ff6d6b22583e7128e9da3daa81d617ae8352`,
  production certificate `3446dedd…eef0`, zero `INTERNET`, version 1.5.0+21,
  394 animation frames, all T6 assets/sound. Checksum asset verified with
  `sha256sum -c`; release notes verified; CI main/develop at `4e756bfd` passed.
  Evidence: [PHASE17_V1_5_0_RELEASE_EVIDENCE.md](../PHASE17_V1_5_0_RELEASE_EVIDENCE.md).
- [Open follow-ups] Independent Tester review, audible/silent-mode and
  real-device smoothness confirmation remain documented follow-ups, not waived;
  the eighth library link from the D-76 brief remains unresolved; existing
  legal/device/branch-protection/design gates remain open.

## Standing rules

- Append new entries at the end (or under a new dated heading); do not rewrite history.
- Leave the previous entries intact when adding a new session.
- Sign-offs are written only by Tester or Approver and only after evidence is attached.
- Include at least one icon and the responsible agent for every item.

## 2027-01-01 — Home timeline/lazy revision and 3D accessories (unreleased)

- [Owner/Direction] D-78: owner directed fixing the tab transition, lazy-loading
  components with animation, a research-driven Home revision with last-5
  ledger/log timelines, and 3D monkey accessories. Implementation is on
  `feature/home-timeline-revision`; no production release, version bump, or
  main/develop mutation was authorized or performed.
- [Coder] Implemented lazy top-level and Training tab stack with a real
  outgoing+incoming crossfade, lazy retained Home slivers, a Recent Ledger/Logs
  hub (live ledger, first-select logs), the 30-day local-log service and full
  Recent logs page, latest-five timelines with show-all toggles for the ledger
  and workout Session log, and seven Blender-rendered accessory kinds with
  neutral base/accent layers tinted per profile seed. The legacy 2D accessory
  painter remains behind `kUse3dVisualPasses = false`.
- [Verification] Analyzer clean; full suite **1032/1032** (up from 1023; nine
  new tests). Visual review on emulator-5558 with a review-signed profile build
  and owner API 34 data untouched (see HOME_TIMELINE_REVISION.md for evidence).
- [Open follow-ups] Not released; feature branch review and any version/release
  choice remain owner decisions. Global typography audit, Progress tabs, tablet
  rail, chart tooltip pass, and animated accessory flipbooks remain deferred.

## 2027-01-01 — Loading loop v2 review proposal (unreleased)

- [Owner/Direction] D-79: owner forwarded the consolidated 3D Visual & Motion
  Package handoff and asked for the new animations. Audit found T1/T2/T4/T5/T6
  and the offline sound library already integrated; T3 body atlas remains
  reverted under D-72. Implemented only the missing loading-loop v2 package on
  `review/loading-v2`.
- [Coder] Added 48 transparent loading-v2 frames, manifest, render script and
  preview; kept loading v1 packaged and active by default; added
  `ZEN_LOADING_V2` A/B switch and boot-view wiring. 13 packaged animation
  variants / 442 frames now validated.
- [Verification] Analyzer clean; targeted asset/frame/boot tests 26/26 with
  both default v1 and `ZEN_LOADING_V2=true`; full suite **1035/1035**; a
  review-signed profile APK with v2 enabled was built and installed on
  emulator-5558 (review data preserved; owner API 34 untouched). Details and
  evidence in PHASE18_LOADING_V2_REVIEW.md.
- [Gate] No F-ID allocation or Approver sign-off recorded for loading v2; no
  production release, push, or GitHub pre-release was performed. Newer
  procedural motion-contract deltas in the handoff were not applied to the
  accepted T5/T6 baseline.

## 2027-01-01 — Home shared exercise room button

- [Owner/Direction] D-80: add the shared exercise room as its own button. Added
  a dedicated full-width **Shared exercise room** secondary action to the Home
  Today hero, wired through `AppShell` to the existing F-031 Bluetooth shared
  room; Training > Log's Shared workout entry stays.
- [Verification] One new Home-to-room navigation test; analyzer clean; full
  suite **1036/1036**. Review-signed profile APK built and installed on
  emulator-5558; the full-width Home button opens the shared-room lobby
  (`docs/evidence/shared_room/`). No schema, permission, network, dependency,
  or release change.

## 2027-01-01 — v1.6.0 production release

- [Owner/Approver] D-81: owner directed “publish release.” Release-scope
  confirmation selected **Enable loading v2 by default**. Authorized publishing
  D-78 Home timeline/lazy revision and 3D accessories, D-79 loading v2
  activation, D-80 Home shared-room button, and all earlier production behavior
  as v1.6.0+22. Owner API 34 production data was not installed, cleared, or
  modified by the release step.
- [Coder/Verification] Release-prep commit `3eb08cc`; analyzer clean; full suite
  **1036/1036** with loading v2 default; v1 A/B boot/asset target 26/26.
  Production-signed candidate: 153,362,346 bytes, SHA-256 `0c859a7d…a5fe`,
  production certificate `3446dedd…eef0`, zero `INTERNET`, version 1.6.0+22,
  442 animation frames, 13 manifests, nine 3D accessory WebPs, nine WAVs,
  starter profile present, no private profile/PDF assets.
- [Release] Merged `feature/shared-room-button` to main at `823d079`,
  fast-forwarded develop, pushed main/develop/tag `v1.6.0`. Production workflow
  [run 53241488678](https://github.com/lyndon-bot/chakra/actions/runs/53241488678)
  completed success and published
  [v1.6.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.6.0):
  `zen-monkey-production-v1.6.0.apk`, 153,362,346 bytes, SHA-256
  `b5131364210e6b69a9a8cb1594ab287e3583599dd530be78b8f55a6201f265d9`,
  production certificate `3446dedd…eef0`, zero `INTERNET`, version 1.6.0+22,
  442 animation frames, all T5/T6/loading-v2 assets and sound, starter profile
  present, no private assets. Checksum asset verified with `sha256sum -c`;
  release notes verified; CI main `53241481237` and develop `53241484380`
  passed at `823d079`. Evidence:
  [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](../PHASE19_V1_6_0_RELEASE_EVIDENCE.md).
- [Open follow-ups] Independent Tester review of the Home revision, loading v2
  activation, and shared-room Home button, plus a physical two-phone shared-room
  recheck, remain documented follow-ups and are not waived. Existing legal,
  device, branch-protection, and design gates remain open.

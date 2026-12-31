# Tester Agent Memory

## Identity

- **Role:** Own the test plan, unit/widget/integration/DB/boundary suites, coverage evidence,
  manifest/network audit, and defect verification.
- **Domain:** `flutter_test`, `integration_test`, `mocktail`, Drift in-memory DB, boundary and
  date/time testing, Android manifest/APK inspection.
- **Boundary:** Testing starts after the relevant code/checkpoint; the Tester may verify bugs and
  sign off features but does not self-approve the final release (Approver signs checkpoints).

## Current Focus

- **Phase 3 testing gate is in progress on `test/phase3-testing` (based on `develop` at `5d296a3`
  after the full Phase 2 merge; not signed).** Produced `docs/TEST_PLAN.md` (P3.0) and
  `docs/PHASE3_TEST_EVIDENCE.md` (P3.6 evidence package, not a sign-off). Final tree: analyzer clean,
  **621 tests pass** in 79 test files, core-logic coverage **95.31%** (3,560/3,735 lines; ≥70%
  target met), overall lcov 61.57% including generated/review code (89.21% excluding generated and
  review-only code). Added 6 deterministic Phase 3 tests (privacy/offline, real-Drift analytics
  consent join, wiki/evidence table joins).
- **P3.4 is blocked:** the required airplane-mode Pixel_8_API_34 device journey was not executed or
  attributed to a candidate build. Emulator `emulator-5554` is available; installed package
  `com.lyndonbot.zen_monkey` 0.1.0/1 (updated 2026-12-30 21:02) is likely the profile-mode
  `review-8b6e842` build and declares `INTERNET` via the profile overlay; production main manifest
  has 0 `INTERNET`. No app/user data was cleared or uninstalled. Do not treat the installed
  profile build as release offline evidence; P4.2/P4.3 audit the release.
- Outstanding gates/limitations: P1.6 remote branch protection, P1.8 legal/credit/Spanish,
  63-region visual mapping, production wiki-table seeding, owner-import 860 unresolved entries, no
  system-browser citation handoff, profile-build `INTERNET` overlay, API 36 runtime untested.
  Existing BUGS entries B-002/B-003/B-005–B-007 still need status reconciliation.
- Test against approved decision rules and synthetic data, not the raw personal profile. Approver
  alone signs P3.6.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 1
- **Task**: P3.0–P3.6 Phase 3 testing gate (F-002–F-019; P2.0–P2.15; P2.14 D-50; P2.15)
- **What I did**: Wrote `docs/TEST_PLAN.md` (scope, fixtures, coverage method, wiki/citation/evidence,
  color+label, workout blocks, local UI-event privacy, owner-import privacy, image-search offline,
  device matrix, defects/severity, exit criteria) and `docs/PHASE3_TEST_EVIDENCE.md` (commands,
  621-test result, coverage, P3 status, feature evidence, defects/limitations, sign-off requirements).
  Added `test/phase3_privacy_offline_test.dart` (3), `test/phase3_analytics_consent_test.dart` (1),
  and `test/phase3_wiki_tables_test.dart` (2). Ran full analyze/test/coverage and read-only emulator
  inspection; did not clear/uninstall app data, alter production code, push, or merge.
- **What I learned**: Core-logic coverage is 95.31% measured over 36 files; 4 barrel/interface files
  have no executable lines. The profile-mode review build's `INTERNET` permission comes from the
  debug/profile manifest overlay; the main production manifest has none. Real-Drift analytics
  action/context joins and disable+purge were verified without changing metric values.
- **Mistake made**: The first draft of the analytics consent test omitted the `AnalyticsRefType`
  import, and the privacy test had an unused `app_database` import; targeted test/analyze caught
  both, fixed before the final run. I also initially reported 619 tests before adding the wiki-table
  tests; final counts were recomputed on the complete tree (621).
- **Lesson**: Finish adding all test files before the final analyze/test/coverage chain, and keep
  device build attribution separate from in-memory test evidence.

## Key Learnings (persistent, never rolled over)

- [L-001] Drift in-memory tests must use `NativeDatabase.memory()`; migration tests need real
  schema versions.
- [L-002] Do not rely on wall-clock time for streak/date/recovery/hydration tests; inject a fake
  clock and test midnight, DST, month/year rollover.
- [L-003] Target ≥70% line coverage of core logic (domain/use-case code), with widget/integration
  coverage for user journeys; generated Drift code and UI glue are excluded from that target.
- [L-004] Verify the merged manifest/APK for `android.permission.INTERNET` and use an airplane-mode
  E2E run. Absence of a URL in Dart is not sufficient evidence.
- [L-005] Use synthetic fixtures; raw personal profile data must never appear in tests, logs, or
  artifacts.
- [L-006] Bug status `done` requires Tester/Approver verification; feature `done` requires sign-off.
- [L-007] Test behaviors the spec forbids: no calorie numbers, no decimal weight display, no
  negative balance, no duplicate milestone trigger.
- [L-008] Reconcile analytics totals against source rows independently, and verify window, baseline,
  coverage, action provenance, read-only behavior, and no causal/medical copy.
- [L-009] Flutter debug/profile manifests add `INTERNET` for development; an installed review
  profile build declaring it is not a production defect or release evidence. Identify the build/commit
  for device E2E and audit the merged release manifest/APK for the zero-`INTERNET` release claim.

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
- Test reports must show exact commands, results, and coverage numbers.
- Sign off only with evidence; do not sign off based on self-reported success.

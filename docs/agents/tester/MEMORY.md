# Tester Agent Memory

## Identity

- **Role:** Own the test plan, unit/widget/integration/DB/boundary suites, coverage evidence,
  manifest/network audit, and defect verification.
- **Domain:** `flutter_test`, `integration_test`, `mocktail`, Drift in-memory DB, boundary and
  date/time testing, Android manifest/APK inspection.
- **Boundary:** Testing starts after the relevant code/checkpoint; the Tester may verify bugs and
  sign off features but does not self-approve the final release (Approver signs checkpoints).

## Current Focus

- **Phase 3 evidence is complete through P3.5 on `test/phase3-device` (base `develop` `3455f96`),
  pending Approver P3.6 sign-off.** P3.4 was executed on `emulator-5554` / Pixel_8_API_34 with
  airplane mode ON and signed review build `review-8b6e842` (profile APK, owner-import data
  preserved). Evidence: balance 2,065 / 104 ledger rows after +5 meal reward; M-ECO-01 contributor
  detail; 3/4 Sit-Up wiki citation + `superset` → `term.superset` hotlink; one straight, one
  superset, one circuit block saved; consent opt-in created 5 `usage_events`, disable purged them
  to 0 with ledger unchanged. No private journal text/screenshots committed; app data was not
  cleared or uninstalled.
- **Automated evidence (merged at `3455f96`):** analyzer clean, **621 tests pass** in 79 test files,
  core-logic coverage **95.31%** (3,560/3,735), overall lcov 61.57% (89.21% excluding generated and
  review-only code). This branch is docs-only; no tests were added or rerun.
- **BUGS reconciled:** B-002, B-003, B-005, B-006, and B-007 marked `done` with Tester/Phase 3
  evidence; no B-ID remains open. This is Tester verification, not Approver sign-off.
- Remaining Approver decisions: accept P3.4 evidence; treat profile-mode `INTERNET` overlay as
  non-release evidence and require P4.3 release audit; decide known limitations (P1.6, P1.8,
  63-region mapping, wiki-table seeding, 860 unresolved owner-import entries, no browser handoff,
  missing separate device 200% capture, API 36 untested); sign P3.6. Tester does not self-approve.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 2
- **Task**: P3.4 device evidence and B-002/B-003/B-005–B-007 reconciliation (F-002–F-019; D-50)
- **What I did**: Updated `docs/PHASE3_TEST_EVIDENCE.md` to replace the P3.4 blocker with the
  executed airplane-mode journey on `review-8b6e842` (meal/color, ledger/insight/contributor,
  wiki citation/hotlink, three-block plan, consent opt-in/disable/purge), mark P3.0–P3.5 satisfied,
  and keep P3.6 pending. Reconciled BUGS B-002, B-003, B-005, B-006, and B-007 to `done` using
  repository/workflow/device evidence. Appended this record to Tester memory and PROGRESS. Docs-only
  change on `test/phase3-device`; no code/test edits, no push/merge, no Approver sign-off claimed.
- **What I learned**: The device journey can add synthetic meal/plan/usage rows while preserving
  existing owner-import data; read-only `run-as` DB checks confirmed ledger invariants (104 rows /
  2,065 coins) and consent purge (5 → 0 events, coins unchanged). Bug closures should cite concrete
  evidence (tracked `pubspec.lock`, schema v2 fields/tests, v4 workflow actions, basename checksums,
  stable-key certificate checks/in-place install).
- **Mistake made**: None.
- **Lesson**: For device E2E, record build/commit attribution, network state, and data handling
  alongside DB invariants; do not commit private journal content or screenshots.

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
- [L-010] Device E2E can preserve owner-import data: install in place, use airplane mode, pull the
  DB read-only via `run-as`, and assert value invariants before/after consent purge. Never commit
  private journal text or screenshots.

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

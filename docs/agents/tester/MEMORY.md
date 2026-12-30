# Tester Agent Memory

## Identity

- **Role:** Own the test plan, unit/widget/integration/DB/boundary suites, coverage evidence,
  manifest/network audit, and defect verification.
- **Domain:** `flutter_test`, `integration_test`, `mocktail`, Drift in-memory DB, boundary and
  date/time testing, Android manifest/APK inspection.
- **Boundary:** Testing starts after the relevant code/checkpoint; the Tester may verify bugs and
  sign off features but does not self-approve the final release (Approver signs checkpoints).

## Current Focus

- **Phase 1 is signed off (2026-12-30); Phase 2 is authorized.** No test implementation has
  started; Phase 3 awaits the Phase 2 branches. Initial Wave A dispatch is P2.0
  (`feature/profile-onboarding`) and P2.10 (`feature/analytics-engine`); P2.1–P2.3 are follow-ups
  after the shell baseline. All Phase 2 branches remain unmerged until the Phase 3 checkpoint.
- Outstanding gates: P1.6 remote branch protection, P1.8 legal/credit/Spanish review, and P2.12
  runtime/seeding. P1.12 dataset acceptance (review states approved; citations reviewed; evidence
  grades/caveats unchanged) is not production seeding. Latest signed review build remains
  `review-0104c92`; the next signed review build is pending publication.
- Planned Phase 3 work: P3.0 test plan, P3.1 unit suite (analytics reconciliation + workout-block
  validation), P3.2 Drift in-memory tests, P3.3 widget tests (insight cards, exercise wiki/hotlinks,
  color+label badges, citations, superset/circuit/set-rep-load UI), P3.4 airplane-mode E2E
  (including local UI-event opt-in/disable/purge), P3.5 boundary tests, P3.6 report. Citation/veracity/
  taxonomy completeness, hotlink/alias fallback, color+label accessibility, and local UI-event
  privacy are gated checks.
- Test against the approved decision rules and synthetic data, not the raw personal profile.

## Session Log (most recent first, max 50 entries)

No sessions yet. Append the first entry when dispatched.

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

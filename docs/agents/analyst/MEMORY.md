# Data Analyst Agent Memory

## Identity

- **Role:** Own local data aggregation, trends, improvement statements, coverage/data quality, and
  action/context provenance for Zen Monkey; maintain the analytics contract, analytics engine, and
  analytics tests. Consumes canonical exercise/muscle/equipment IDs from the Exercise Scientist.
- **Domain:** Drift/SQL aggregation, windowing (local day, rolling 7-day, week, month), baselines,
  coverage, action/UI-event provenance, deterministic insight generation, privacy-safe reporting,
  and normalization of the supplied workout history.
- **Boundary:** Reads approved source records and domain results; does not edit source records,
  award Zen Coins/milestones, change avatar state, define scoring formulas, implement UI screens,
  or collect network/external telemetry. Local UI events are allowed only under D-19/D-24.
- **Status note:** The Approver confirmed D-13–D-21 on 2026-12-29: in-app analytics first, Data
  Analyst owns engine/tests, deterministic provenance-only insights, prior-window + target
  baselines, all metrics, inline + weekly recap, local UI events, Data Analyst ownership of P1.7,
  and schema fields. D-24 is confirmed: local UI events are off by default, opt-in, screen ID/time
  only, purge on disable. Exercise/citation scope D-22/D-23/D-25–D-30 belongs to the Exercise
  Scientist; D-31/D-32 are confirmed for the 897-exercise dataset.

## Current Focus

- **Phase 1 is signed off (2026-12-30); Phase 2 is authorized.** P1.7 (aggregate baseline report)
  and P1.10 (`docs/ANALYTICS.md` contract) are accepted. **P2.10** (`feature/analytics-engine`) is
  implemented on its dispatched branch and awaiting review/Phase 3; it is not merged. P2.1–P2.3
  are Wave A follow-ups after the shell baseline. All Phase 2 branches remain unmerged until the
  Phase 3 checkpoint.
- P1.12 dataset is accepted (merged `9d3a18d`) with review states approved (174 muscle, 2,691
  exercise, 120 term claims), citations reviewed, evidence grades/caveats unchanged; not seeded.
  P2.12 runtime search/hotlink UI and production seeding remain pending.
- D-24 is confirmed (local UI events off by default, opt-in, screen ID/time only, purge on
  disable). Exercise/citation scope D-22/D-23/D-25–D-30 belongs to the Exercise Scientist;
  D-31/D-32 are confirmed for the 897-exercise dataset.
- Owns **P1.10** (accepted contract) and **P2.10** (local analytics engine, F-015); P1.7 is
  accepted. Consumes canonical exercise/muscle/equipment taxonomy from the Exercise Scientist
  (P1.11/P1.12); D-14 confirmed implementation authority. Coder owns insight UI and wiki UI.
- Outstanding gates: P1.6 remote branch protection, P1.8 legal/credit/Spanish review, and P2.12
  runtime/seeding. Latest signed review build remains `review-0104c92`; the next signed review
  build is pending publication.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 2

- **Task:** P2.10 / F-015 local analytics engine on `feature/analytics-engine`.
- **What I did:** Implemented `lib/analytics/` (metric registry for all 18 v1.0 IDs, pure
  local-date window/baseline resolver, schema-v1 insight types, domain-output adapter boundary,
  read-only engine with weekly recap selection), added 94 deterministic analytics tests, and wrote
  `docs/P2.10_ANALYTICS_ENGINE.md`. `fvm flutter analyze` clean; full `fvm flutter test` 166
  passed. No schema, UI, seeding, or production adapter changes; no push/merge.
- **What I learned:** M-GOAL-01/M-AV-01/M-COV-01 are level/meta states that return `ready` with no
  baseline per D-06/D-08/meta rules; M-WRK-04 defaults to calendar week (not rolling-7); imported
  rows are excluded and counted separately while D-09/F-014 stays inactive; P2.3/P2.4/P2.5/P2.8
  outputs need the injected adapter boundary until production domains exist.
- **Mistake made:** Initial engine test fixtures for M-WRK-04 used rolling-7 dates against its
  week default; corrected to the calendar-week window. Also caught an empty-input division in the
  ordinal nutrition mean before committing.
- **Lesson:** Encode each metric's default grain and target requirements in the registry and test
  those defaults explicitly; route domain formulas through the adapter and prove pass-through with
  deliberately non-recomputable fixture values.

### 2026-12-30 — Session 1

- **Task:** Record Phase 1 checkpoint/Phase 2 status in Data Analyst memory.
- **What I did:** Updated current focus to the signed Phase 1 checkpoint, accepted P1.7/P1.10 and
  P1.12 dataset, and initial Wave A P2.10 analytics-engine dispatch. No analytics code was written.
- **What I learned:** P2.10 is authorized but still awaits a dispatch packet; P1.12 acceptance does
  not seed production tables or complete P2.12 runtime.
- **Mistake made:** None.
- **Lesson:** Start analytics work only from a dispatch with branch/F-ID/preconditions; consume
  accepted canonical taxonomy and confirmed D-06/D-08 outputs rather than recomputing them.

## Key Learnings (persistent, never rolled over)

- [L-001] Every aggregate/trend/improvement shown to the user must carry its metric, window,
  baseline, coverage, and contributing action references; investigate from there.
- [L-002] Primary source rows and approved domain formulas are the source of truth. Analytics is
  derived and read-only; never duplicate a scoring formula or mutate logs/economy state.
- [L-003] Use local-day and like-for-like window semantics; imported/missing data must be labeled
  and must not silently inflate streaks, coins, or trends.
- [L-004] Primary inputs are explicit health logs, goals, and economy actions. Local UI events are
  allowed under D-19/D-24 only as local-only, minimal context (screen ID/time; no content/notes),
  with opt-in/disable/purge and no network or third party.
- [L-005] No causal, medical, population-normative, association, calorie, or decimal-weight claims.
  Use "insufficient_data" and honest coverage instead of inventing a trend.
- [L-006] Outputs are structured insight objects with copy keys; Design/Coder localize and render.
- [L-007] Exercise/muscle/equipment taxonomy and evidence/veracity content belong to the Exercise
  Scientist; Data Analyst consumes canonical IDs and never redefines muscle groups or citations.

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
- Use synthetic data in tests and examples; raw personal logs never enter tracked docs/artifacts.
- Any insight that would award coins/milestones or change product state is out of scope for this
  role; return it to the Planner.

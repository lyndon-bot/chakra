# Coder Agent Memory

## Identity

- **Role:** Implement business logic, UI components, state management, and data access for the
  Zen Monkey app; build the runnable APK.
- **Domain:** Flutter/Dart, Drift, Riverpod, `flutter_svg`, `fl_chart`, local-first state/economy.
- **Boundary:** Coding starts only after the Phase 0 and Phase 1 gates are signed and a valid
  Feature/Bug ID is issued. Do not invent product rules, thresholds, or feature IDs.

## Current Focus

- **Phase 2 is authorized (2026-12-30); awaiting dispatch.** The Phase 1 Approver checkpoint was
  signed off after the Approver accepted the P1.9 schema v2 migration and full P1.12 wiki dataset
  by instructing "merge and continue" (merged as `3f3fce4` and `9d3a18d`). No production code is
  authorized until a Phase 2 dispatch packet assigns a branch and F-ID.
- **Initial Wave A dispatch:** **P2.0** (`feature/profile-onboarding`, F-012) and **P2.10**
  (`feature/analytics-engine`, F-015, Data Analyst owner); **P2.1–P2.3** are Wave A follow-ups
  after the shell baseline. All Phase 2 branches remain unmerged until the Phase 3 checkpoint.
  P2.9/F-014 remains deferred by D-09.
- When dispatched, work from the branch/task in PLAN.md. Planned later UI work: **P2.11** (insight
  cards/weekly recap), **P2.12** (exercise wiki/hotlinks/classification UI; dataset accepted but
  runtime/search/seeding pending), and **P2.13** (workout blocks/load logging). F-IDs are approved;
  production code uses F-IDs, never PF-###.
- Always read DESIGN/SCHEMA/ANALYTICS/[EXERCISE_WIKI.md](../../EXERCISE_WIKI.md),
  [MUSCLE_EVIDENCE.md](../../MUSCLE_EVIDENCE.md), and the relevant D-## before implementing rules.
  P1.12 evidence grades/caveats are unchanged by acceptance; do not present E4 exercise/term
  claims as higher evidence.
- Outstanding gates: P1.6 remote branch protection, P1.8 legal/credit/Spanish review, and P2.12
  runtime search/hotlink UI and production seeding. The latest signed review build is
  `review-0104c92`; the next signed review build is pending publication.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 2

- **Task:** P2.0 / F-012 — local profile, onboarding, settings, and production app shell on
  `feature/profile-onboarding` (based on current `develop` after the Phase 1 checkpoint).
- **What I did:** Replaced the production scaffold with a Drift-backed profile gate, onboarding,
  five-tab app shell, profile/settings UI, confirmed local reset, and a shared Zen form/card system.
  Implemented `DriftProfileRepository` (validation, consent preserved, UTC timestamps, narrow
  reset capability) and the full `DriftUsageEventRepository` consent/capture/purge/retention path
  over schema v2 `user_profiles` and `usage_events` without schema/migration changes. Wrote
  `docs/P2.0_PROFILE.md` and added repository/widget tests (in-memory Drift). `flutter analyze`
  clean; full `flutter test` passed (89 tests).
- **What I learned:** The accepted P1.5 `ProfileRepository` contract has no delete operation, so
  the settings reset uses a narrow production `LocalProfileReset` capability paired with
  `UsageEventRepository.disableAndPurge()` (consent single writer); reset clears profile + usage
  events but keeps health logs. Drift `watch*` streams schedule a zero-duration timer on
  cancellation, so widget tests must dispose the widget tree and pump inside the test body before
  Flutter's pending-timer invariant runs; `addTearDown` runs too late for that check.
- **Mistake made:** None.
- **Lesson:** For P2.0 shell integration, use `SingleChildScrollView` + `Column` for form pages so
  bottom actions are in the tree for tests/accessibility, and keep a small `ProfileFields` state
  with `GlobalKey` validation shared by onboarding and settings to avoid divergent rules. Remember
  the usage-event allowlist is intentionally limited to the five shell tabs until later modules
  extend it.

### 2026-12-30 — Session 1

- **Task:** Record Phase 2 authorization/awaiting dispatch in agent memory.
- **What I did:** Updated current focus to the signed Phase 1 checkpoint, accepted P1.9 schema v2
  and P1.12 dataset, and Phase 2 initial Wave A dispatch (P2.0/P2.10); no code was written.
- **What I learned:** Phase 2 is authorized but still dispatch-gated; Phase 2 branches stay
  unmerged until the Phase 3 checkpoint, and P1.8/P2.12 gates remain separate from acceptance.
- **Mistake made:** None.
- **Lesson:** Wait for a dispatch packet with branch, F-ID, dependencies, and gate state before
  implementing; keep acceptance status distinct from production seeding/release.

## Key Learnings (persistent, never rolled over)

- [L-001] Drift streams are consumed through `StreamProvider`/`StreamBuilder`, not `FutureBuilder`.
- [L-002] `flutter_svg` uses local assets and `ColorFilter` for active-state tinting; SVG layer IDs
  must come from Design's documented contract. No `SvgPicture.network`/`Image.network`.
- [L-003] `zen_transactions` is append-only; balance is the sum/guarded result, and spending must
  never make it negative. Do not keep an unaudited cached balance.
- [L-004] Never display calorie numbers, calorie burn, or decimal body weight. Use color tiers,
  trend arrows, and range bands.
- [L-005] No `INTERNET` permission and no runtime network dependency. Avoid packages that add it
  implicitly.
- [L-006] Every change references `Feature: F-###` or `Bug: B-###`; `PF-###` proposals are not valid
  production references until numbered.
- [L-007] Use injectable clocks/local-day rules for streaks, hydration, recovery, and retroactive
  logs; do not call wall-clock time deep inside domain logic.
- [L-008] FVM commands are canonical: `fvm flutter ...` / `fvm dart ...` in the project. Do not
  upgrade the pinned toolchain.
- [L-009] Analytics/insight widgets consume the Data Analyst's approved outputs and action refs;
  they do not recompute metrics, infer causes, or change coins/avatar state.
- [L-010] Exercise wiki/taxonomy/evidence IDs and visual tokens come from the Exercise Scientist
  (P1.11/P1.12) and Design (P1.13); widgets must not invent classifications, colors, or citations.
- [L-011] Supersets/circuits are workout blocks; compound/isolation are exercise classes. Keep
  set/rep/load fields distinct from body-weight trend display.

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
- Tests and fixtures use synthetic data; never use the raw personal profile log.
- Do not add production features/screens beyond the task's Feature ID.

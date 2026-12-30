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

- **Task:** P2.2 / F-003 — meal color logging + diversity/processing score on
  `feature/nutrition-module`.
- **What I did:** Added production `DriftMealRepository` over schema v2 `meal_logs` (color token
  validation, nullable enums/ratings, whole-food ratio bounds, UTC/local date, origin),
  local-day color/processing domain measures with documented formulas, and the self-contained
  `NutritionModulePage`/`MealEditorPage` UI (day navigation, summary, add/edit/delete, approved
  colors with label+shape, optional ratings, notes, neutral empty/unknown/imported states). Added
  22 repository/domain/widget tests and `docs/P2.2_NUTRITION.md`. No schema, migration,
  dependency, manifest, main.dart, app_shell, coin/analytics/avatar code changes.
- **What I learned:** `meal_logs.color_tags_json` uses snake_case tokens
  (`red`, `orange_yellow`, `green`, `blue_purple`, `white_brown`); empty colors are unknown, not
  zero. `MealRepository`/P2.2 domain exclude imported rows from primary display measures (D-09)
  while still serving them labelled. There is no approved numeric “processing score” — display
  the M-NUT-03 processing mix with unknown separate and do not invent one. In Drift widget tests,
  don’t await a separate cached query stream (`.first`) inside the fake-async test zone; its
  stream-cache close timer can hang later pumps. Use plain reads (e.g. `readMeal`) and pump a
  short duration after disposing the widget tree to flush Drift’s zero-duration close timer.
- **Mistake made:** First widget-test draft awaited `watchMeals(...).first` and closed the
  in-memory database inside the fake-async test zone, leaving Drift’s cache-close timer pending
  and hanging the test; fixed by using plain reads and pumping after widget disposal (matching
  the existing P2.0 widget-test cleanup pattern).
- **Lesson:** Prefer plain repository reads for assertions in Flutter widget tests and let the
  Drift timer flush with a post-disposal pump; keep reward/analytics/avatar formulas out of P2.2
  and document the approved-measure boundary when a “score” is undefined.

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
- [L-012] Meal color storage tokens are snake_case (`red`, `orange_yellow`, `green`,
  `blue_purple`, `white_brown`). Empty color tags are unknown (never zero), unknown
  processing/quality stays null, and imported meals are labelled but excluded from primary
  nutrition summaries (D-09).
- [L-013] No numeric processing score is approved; show the M-NUT-03 processing mix with unknown
  separate. In Drift Flutter widget tests, avoid awaiting a separate cached query stream inside
  the fake-async zone and pump after disposing the widget tree so Drift’s zero-duration
  stream-cache close timer fires.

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

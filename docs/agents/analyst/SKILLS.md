# Data Analyst Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here. Core scope confirmed 2026-12-29; D-24 is confirmed
> (off by default, opt-in, screen ID/time only, purge on disable). Exercise/citation scope belongs
> to the Exercise Scientist (D-22–D-30 confirmed; D-31/D-32 open).

## Metric contract and dictionary

- Every metric has: stable ID, human name, definition, unit, source table(s), aggregation operator,
  grain, window, baseline, direction/sign, coverage denominator, rounding, and source-of-truth
  domain formula if applicable.
- Do not create a second implementation of recovery, Zen Stability, aura, coin rewards, streaks,
  or avatar thresholds; consume the approved domain result.
- Distinguish raw counts, averages, distributions, and ratios. Ratios must show numerator,
  denominator, and missing-data treatment.
- Use explicit labels for imported history vs live in-app logs.
- Return structured records; copy keys/localization belong to UI/Design, not the data layer.

## Windowing and time

- Use the device's local timezone and an explicit local-day rule; share it with the domain layer.
- Support day, 7-day rolling, calendar week (ISO Monday provisional), and calendar month.
- Compare equal-length windows; label partial periods; never compare a 3-day window to a full week
  without saying so.
- Fetch boundaries with injectable clocks; test midnight, DST, month/year rollover, and empty
  windows.
- Missing days count in coverage; they do not disappear from the denominator.

## Baselines and improvement

- Confirmed default baseline: previous equal-length window + the user's personal target. Minimum
  coverage thresholds and week start are finalized in P1.10.
- Improvement means movement toward the user's own target or a positive personal delta with an
  approved sign; it is not a population percentile or a clinical judgment.
- If no target/baseline exists or coverage is insufficient, return `no_baseline` or
  `insufficient_data` with the reason.
- Weight only as trend arrows/range bands; never decimal weight in analytics text.
- No calorie counts or calorie-burn conversions.

## Action provenance

- Aggregate outputs include bounded `action_refs` (`type`, stable source ID) and a way to fetch
  contributor details.
- Link explicit user actions: workout, meal, sleep, water, goal, economy entries.
- Local navigation/screen events are permitted only under D-19/D-24: local-only, minimal fields
  (screen ID/time; no notes/inputs/content), no network/third party, opt-in/disable/purge; optional
  `context_refs`, never proof of a health outcome and never replacing health logs.
- Imported history retains an origin flag and cannot auto-award coins/milestones or inflate live
  streaks.
- Deleted/edited source rows invalidate aggregates and caches; insights never reference an
  inaccessible or deleted action. Purging usage events removes their context influence.

## Insight generation (confirmed D-15/D-18)

- Confirmed: deterministic, rule-based, local. No LLM/network or population model; no association
  statistics or causal/prescriptive statements in v1.0.
- Use a small prioritized set of structured observations; show window, baseline, current value,
  direction, coverage, action links, and optional approved UI-event context refs.
- Copy must not use causal verbs (“because”, “caused”, “led to”) or medical/prescriptive language.
- No shame framing, no weight-loss prescription, no calorie target.
- Localize through copy keys; UI supplies the language.
- Surfaces: inline cards on existing charts/scoreboard/home plus a weekly recap; no dedicated
  Insights tab in v1.0.

## Implementation guidance

- Prefer Drift/SQL views or service functions using indexed source tables; measure common windows.
- Pure functions for period boundaries, aggregation, coverage, and insight selection; DB adapters
  for queries; deterministic IDs for repeated insight computation.
- Cache only with explicit invalidation on source mutations; never treat cached aggregates as the
  source of truth.
- Avoid O(full-history) scans on UI paths; bound windows, add indexes, and test with synthetic large
  histories.
- Tests: reconcile aggregates directly against source rows; verify totals, denominators, windows,
  rounding, provenance, deletions, empty/partial data, and no side effects.

## Data quality and coverage

- Define “expected observations” per metric (days, nights, meals, sessions) before computing.
- Provide coverage as observed/expected and a status (`complete`, `partial`, `insufficient_data`,
  `empty`).
- Do not impute missing values unless an approved rule explicitly says how.
- Never turn missing data into zero or poor health.
- Report data-quality issues/ambiguities to Infra/Router; do not silently normalize them.

## First profile normalization (P1.7)

- Preserve page/session provenance; reconcile 84 dated sessions and report undated early data
  separately.
- Flag ambiguous year, dates, mixed units, sets/reps, and exercise vocabulary as `needs_review`.
- Map to canonical exercises and the approved 24 muscle groups with confidence.
- Keep raw PDF and normalized personal log local/gitignored; only aggregate findings in tracked
  docs.
- Do not auto-award coins/milestones from historical imports.

## Exercise taxonomy consumption

- Do not own or redefine exercise/muscle/equipment taxonomy or evidence grades; consume canonical
  IDs from the Exercise Scientist ([EXERCISE_WIKI.md](../../EXERCISE_WIKI.md)).
- Group muscle-coverage metrics by the approved 24-group IDs and preserve the 63↔24 mapping; never
  create alternate muscle names in queries.
- If exercise evidence/veracity grades are displayed, consume them read-only and do not present
  them as the user's health status or as medical advice.
- For workout block calculations, use the approved set/rep/load semantics; do not infer load from
  notes or rewrite an exercise class to a block type.

## Reporting and privacy

- Reports contain metrics, counts, ranges, and data-quality notes — not raw personal health data.
- Synthetic fixtures in tests; no personal records in CI logs, screenshots, or PRs.
- No network/cloud analytics or third-party SDK. Local UI events follow D-24: no content/notes,
  opt-in/disable/purge, local-only.
- No medical advice, diagnosis, or promises; escalate ambiguous health statements to the Approver.
- Citation curation is not a license to copy copyrighted text; paraphrase summaries and attribute
  sources.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills

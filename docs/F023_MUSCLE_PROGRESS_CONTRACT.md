# F-023 — Muscle progress analytics contract (Data Analyst)

**Status:** Analyst proposal accepted by Router within approved F-023 scope; implementation contract.
**Owner scope:** training-load/volume trends by muscle group, not muscle size; no medical framing.
**Date:** 2026-12-31. Read with [ANALYTICS.md](ANALYTICS.md) and [PHASE8_PLAN.md](PHASE8_PLAN.md).

## Decisions adopted

- Primary metric: strength training volume (kg) from the M-WRK-04 domain; secondary: completed
  strength sets. This is a **decomposition of M-WRK-04**, not a new metric family or a second engine.
- Grain/window: calendar-month buckets using the existing month-grain rules. The 1/3/6/12/all
  selector changes the number of visible month buckets; it is not a trailing multi-month aggregate.
  The current month is partial and labelled. "All" is descriptive and has no all-time delta.
- Eligible sets: completed only (`completedAt != null`), parent session kind `strength`, bucketed by
  the set's captured local date. Incomplete/planned sets are excluded from values and expected counts.
- Volume per set: `reps × effectiveLoadKg` for `external` and `addedBodyweight` only. Effective load
  is kg or lb × 0.45359237. `addedBodyweight` counts added load only; body mass is never guessed.
  `assisted`, `bodyweight`, `band`, and `none` contribute no volume (assisted is not negative).
  Missing reps or duration-only sets contribute no volume; reps + duration uses reps and never
  converts duration. Reps = 0 is an explicit recorded zero; missing reps is unknown and lowers
  volume coverage. Never sum display-rounded per-group values to reconstruct the headline; the
  headline total comes from the engine.
- Attribution: resolve each set's canonical exercise ID through the approved taxonomy repository.
  `T` = target groups, `S` = supporting groups. Split a set's volume once, equally across `T`
  (`1/|T|` each). Supporting groups receive no volume. If `T` is empty, volume stays unattributed.
  Count each set once in the completed-set count for each group in `T ∪ S`. Additive, no double
  counting, no 100/60/30 activation weighting. Do not sum group volumes to reproduce M-WRK-04.
- Mapping source: approved taxonomy repository, not owner-import `groupsJson` source groups. A
  missing/deprecated exercise mapping is unresolved, not zero. Imported set remaps rebuild sets, so
  the view updates.
- Coverage/states: reuse M-WRK-03 mapping coverage (expected = all completed strength sets; observed
  = sets resolving to ≥1 canonical group; unmapped stays in the denominator) and M-WRK-04 volume
  coverage (expected = completed load-bearing sets; observed = valid load+reps). Inherit gates:
  ratio ≥0.8, ≥2 valid sessions, ≥1 valid load-bearing set. No trend/delta when a gate fails. A
  group/month with no mapped set is unknown/no data, never 0 kg and never a zero bar. A group with
  only bodyweight/band/assisted sets shows "sets recorded; volume not recorded". Only explicit
  0-rep/0-load data may show a recorded zero. Per-group trend requires ≥1 attributed set in each
  compared month. No bodyweight scaling, RPE load, 1RM estimates, calories, population norms,
  activation, or muscle-size claims.
- Engine gaps to address if extending M-WRK-04: it has no group/exercise decomposition; imported
  rows are included but workout `importedSourceRowCount` is currently hard-coded to 0 (D-53
  labelling gap); its sets component counts only observed load-bearing sets; expose total completed
  set count separately. Add an approved decomposition inside the existing analytics engine using
  the same set selection and shared volume helper, not a widget or new engine. No new metric ID
  without Planner/Approver approval.
- Local dates: use captured local dates only and inject the shared D-07 LocalDayService for today.
  Never re-project UTC. Month buckets are local civil months. Current month is partial; compare
  like-for-like previous-month prefixes. Rows after today are ignored. All-time starts at the
  earliest local date with a completed strength set, with no synthetic earlier months. Imported
  history is included and labelled; inferred import-date confidence is not available and is not
  shown (no schema/read-model change).
- Display unit: kg per M-WRK-04 (the workbooks prefer kg; no lb conversion in this view).
- UI: a Progress tab "Muscle progress", header "Training volume by muscle group. Not a measure of
  muscle size or recovery." Summary (month volume, baseline/direction, completed sets, mapping
  coverage, imported label, range selector), 24 group rows sorted by month volume then completed
  sets then canonical order; supporting-only groups show sets/volume not recorded; separate
  collapsed no-mapped-sets area when coverage permits. Tap group → exercises (same sort) → month
  bars/set counts. Chart: bars per month, partial month labelled, no bar for no qualifying set.
  Empty/no-volume/insufficient-mapping/insufficient-volume/no-baseline/source-unreadable states have
  icon+text. Never colour-only; include metric/month/baseline/coverage/origin semantics; charts
  have a text table alternative; respect large text and reduced motion. Avoid "gain", "hypertrophy",
  "neglect", "muscle size", or medical framing.
- Data access: no schema change. Read sessions/sets through the existing AnalyticsSourceRepository
  month range; do not copy WorkoutProgressTab's per-session read loop. Cache mappings per exercise.
  For all-time, add a small read-only earliest completed strength-set local-date query (no schema
  change). Owner data (~2.5k sets) is manageable; use bounded in-memory caches keyed by month,
  taxonomy revision, and today. Invalidate on analytics invalidation for workout sessions/sets and
  taxonomy; do not persist stale aggregates. Prefer a pure model with nullable values for unknown
  plus an analytics-layer decomposition.
- Tests: kg/lb; added-bodyweight excludes body mass; assisted/bodyweight/band/none count sets but
  not volume; null reps/duration-only count sets with unknown volume; incomplete sets excluded;
  reps+duration uses reps; multi-group equal split; supporting group set count only; unmapped set
  in total but not groups; remap changes attribution; coverage gates (7/10, 8/10, <2 sessions, no
  load-bearing, no volume vs explicit zero); windows (first/last day, partial month, leap day,
  DST/local-date differing from UTC date, year rollover, all-time earliest month, no pre-data
  buckets); imported/manual labels D-53; widget empty/insufficient/no-volume/large-text, chart
  semantics/text alternative, range labels, no zero bars, no muscle-size copy; optional large-
  history timing check.

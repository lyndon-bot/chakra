# Analytics and Insights — Contract v1.0

**Status:** P1.10 contract v1.0, approved and merged to `develop` on 2026-12-30 as `ed980e7`
(review `review-78a99fc`). The Approver confirmed the scope in D-13–D-21 and D-24 on 2026-12-29
and the technical details in D-47 on 2026-12-30. This document is now the normative analytics
contract.
**2026-12-31 amendment (D-53):** the owner directed that imported sessions count toward
analytics. `M-WRK-01`–`M-WRK-04` now include owner-imported workout sessions and sets in their
primary values and coverage. Imported meals, sleep, water, and usage context remain excluded and
continue to be reported separately; the D-50 owner import's explicit reward/streak path is
unchanged. The avatar's exercise/posture dimensions consume the updated workout metrics, but a
stage still requires all D-06 dimensions (which imported-only meal/sleep/water cannot supply).
**Owner:** Data Analyst (user analytics) with Planner/Router. Canonical exercise, muscle,
equipment, and evidence taxonomy comes from the **Exercise Scientist**
([EXERCISE_WIKI.md](EXERCISE_WIKI.md)).
**Authority:** P1.10 finalizes this into the analytics contract; the Phase 1 checkpoint approved it on 2026-12-30.
**Related:** [PLAN.md](PLAN.md), [SPEC.md](SPEC.md), [ECONOMY.md](ECONOMY.md),
[EXERCISE_WIKI.md](EXERCISE_WIKI.md), [DESIGN.md](DESIGN.md), [RISK.md](RISK.md),
[agents/analyst/SKILLS.md](agents/analyst/SKILLS.md)

This document defines how local Zen Monkey records become **aggregations, trends, and improvement
statements tied to explicit user actions**. It is not a specification for project-delivery metrics
or external/network telemetry. The review gate includes a synthetic contract preview; it does not
ship an analytics engine before P2.10.

---

## 1. Purpose and non-negotiables

The Data Analyst turns the user's own local logs into understandable progress views:

- What happened over a period (aggregation).
- Which direction it is moving (trend).
- How it compares with the user's own target or earlier baseline (improvement).
- Which explicit user actions contributed (provenance).
- Whether there is enough data to say anything at all (coverage).

Non-negotiables:

- **Local-only.** Runtime analytics is computed inside the app from local records; no network, no
  cloud analytics, no third-party SDK.
- **Read-only.** Analysis never awards Zen Coins, unlocks milestones, changes the avatar, or edits
  logs. It reads approved domain outputs and source records. D-07 rules are owned by
  [ECONOMY.md](ECONOMY.md); analytics consumes their outputs and does not replace the ledger or
  economy formulas.
- **Explicit actions first, local use events bounded.** Health logs, goals, and economy actions
  are the primary inputs. Local navigation/screen events are allowed by D-19 only as local-only,
  minimal usage data (screen ID/time; no notes, inputs, content, or network) with an in-app
  opt-in/disable/purge path defined in D-24. They never replace explicit user actions, and they
  are never evidence of a health outcome.
- **No causal or medical claims.** “You slept in your target range on 4 of 6 nights” is allowed;
  “improved because you meditated” or “do X to cure Y” is not.
- **No calorie counts, calorie burn, or decimal body weight.** The analytics layer follows P-003
  and the display rules in SPEC.md. It never converts training load to calories.
- **One source of truth.** Business scores/formulas (recovery, Zen Stability, aura, coin rewards,
  streak rules) are defined once in their domain layer. Analytics consumes those values; it does
  not recreate a competing formula. Where this contract defines an analytics calculation (e.g.,
  training volume, meal color diversity), it is the single analytics definition and P1.4 stores
  the supporting raw fields.
- **Unknown is not zero.** Missing coverage produces `insufficient_data`/unknown states, not a
  bad score.
- **Localization-ready.** Insight objects carry structured values and copy keys, not embedded
  prose; the UI resolves localized copy. Display copy must avoid clinical or causal language.

Deterministic, rule-based generation is **confirmed** for v1.0. AI/LLM-generated narratives,
labeled association statistics, and causal/prescriptive claims are out of scope; a remote model
would also violate P-002.

---

## 2. Core definitions

| Term | Definition |
|---|---|
| **User action** | An explicit local record the user created: workout session/set, meal, sleep, water, goal (when supported), or economy transaction. It has a stable source ID, UTC timestamp, and captured local date. |
| **Local UI event** | A local-only navigation/screen observation (screen ID + timestamp) allowed by D-19/D-24; no notes, inputs, content, network, or third-party SDK. |
| **Source record** | Primary row in the relevant Drift table; the authority for provenance and detail. |
| **Aggregation** | A value computed over a defined window and grain (for example, strength sessions per week). |
| **Grain** | Local calendar day, calendar week, calendar month, or rolling-7-day window. |
| **Window** | Inclusive local-date range for a metric. |
| **Baseline** | Previous equal-length window; the user's personal target is an additional comparison when the metric has one. |
| **Trend** | Direction and magnitude of change in a metric over a window relative to its baseline. |
| **Improvement** | Change toward a user's own target or a positive personal change, with the sign defined per metric in §4. It is not a population percentile or medical judgment. |
| **Coverage** | How complete the expected source data is for the window, using the mode defined for each metric in §4 and the gates in §5. |
| **Insight** | A structured, deterministic statement of a metric value/change plus coverage and contributing action references. |
| **Provenance / action link** | Stable references from an aggregate/insight back to the source rows the user can inspect. |

### 2.1 Window and local-day rules (final)

- The local timezone rule is the shared D-07/day-boundary rule. Every user-action row stores both
  the event's UTC timestamp and the local calendar date captured at logging time. Analytics
  buckets by the captured local date, not by re-projecting UTC at query time. A shared date
  service owns the conversion; analytics and economy must not implement separate date logic.
- A local day is `00:00:00–23:59:59.999` in the device's local timezone. A local week starts
  Monday and ends Sunday. A local month is the calendar month.
- Supported grains are **day**, **rolling-7** (seven local dates ending today, inclusive),
  **calendar week**, and **calendar month**. Rolling-7 windows are the default for
  frequency/coverage cards; calendar weeks are used by the weekly recap; months support longer
  trend cards.
- A window is inclusive at both ends. For a current calendar week/month, the window ends at
  today and is marked `partial: true`. Its baseline is the **same number of elapsed local dates
  from the previous equal-length period**, also marked `partial: true`; a partial week must never
  be compared silently to a full week.
- For `rolling-7`, the baseline is the immediately preceding seven local dates. For a complete
  calendar week, it is the prior calendar week. For a complete calendar month, it is the prior
  calendar month.
- `window.start` and `window.end` are local dates in ISO `YYYY-MM-DD`. The selected timezone is
  carried in the insight (`timezone: local` for v1.0); no network or server timezone is used.
- A metric with a natural nightly grain assigns a sleep record to the local date on which the
  sleep **ends** (wake date). A sleep crossing midnight is one night, not two. Other sleep
  statistics that need onset date use the source timestamps.
- Target changes: the personal target used for M-SLP-01 and M-HYD-01 is the target in the current
  local profile at generation time, and the insight carries that target value. Changing a target
  re-evaluates current and baseline comparisons together. No target-history table is introduced
  in v1.0; this behavior is explicit so past target-hit counts are not silently implied to be
  immutable.

### 2.2 Baseline and comparison rules

- **Default baseline:** the previous equal-length window. No population, other-user, clinical, or
  cross-metric comparison is allowed.
- **Personal target:** included whenever the user has one for the metric (sleep range, water
  target, an active goal, or an explicit plan target where available). The target is reported
  alongside the baseline, not substituted for it.
- **Like with like:** compare full windows with full windows; partial current periods use the
  same-length prefix of the prior period and carry `partial: true`.
- **Direction:** `up | down | stable` is the observed direction of change; it is not automatically
  “better”. The per-metric improvement sign in §4 defines whether a change is toward a target or
  positive personal change. Descriptive metrics use neutral language (“up/down/stable”) unless a
  target exists.
- **Magnitude:** `delta = value - baselineValue` and, when the baseline is non-zero,
  `deltaPercent = delta / baselineValue × 100`. Percentages are rounded for display only; raw
  values remain in the structured object.
- **Missing baseline:** if the baseline window lacks sufficient coverage, `display_state` is
  `no_baseline`; the current value can still be returned but no trend statement is made.

---

## 3. User-action model

Candidate action types for v1.0 (the final v1.0 model):

| Action type | Source table(s) | Example contribution |
|---|---|---|
| Workout session | `workout_logs` | Counts a strength/cardio session; holds duration, effort tag, origin |
| Workout sets | `workout_set_logs` (P1.11) | Completed sets/reps/load/RPE; resolves a canonical exercise for volume and muscle coverage |
| Meal | `meal_logs` | Colors, processing, and optional fiber/protein-source/water ratings; contributes to nutrition metrics |
| Sleep | `sleep_logs` | A local night contributes to duration/recovery/target-hit metrics |
| Water | `water_logs` | Cups contribute to daily hydration target-hit metrics |
| Goal | `goals` | Defines the target side of M-GOAL-01 |
| Economy | `zen_transactions` (D-07) | Reason/source links earned/spent coins; M-ECO-01/02 consume the ledger/scoreboard |
| Local UI event | `usage_events` | Screen/navigation context only; never notes/inputs/content; opt-in per D-24 |

Every analytics-facing row must have a stable source ID and event timestamp. The P1.10 schema
delta in §8 specifies the additional fields needed for local dates, origin, workouts, nutrition
dimensions, and usage events.

### 3.1 Provenance requirements

- Each aggregate/insight carries a bounded list of `action_refs` (`type` + source row ID), or a
  documented summary with a way to fetch all contributing rows. For v1.0 the structured object
  carries at most **50 action references**, sorted by the source row ID, plus
  `action_ref_count` when more exist; the contributor view can fetch the complete set through
  the metric/window query.
- Local UI events may appear as separately labeled `context_refs`, never as proof of a health
  outcome. Their cap is **20 references** per insight. Use of context refs is all-or-nothing with
  the user's local usage-event consent.
- The source rows remain authoritative; an insight is only a view.
- Imported history carries an origin flag. The owner-import workout exception (D-50/D-53) is
  explicit: owner-imported dated sessions earn the D-07 reward and their sessions/sets count in
  `M-WRK-01`–`M-WRK-04`; ordinary imported/starter history remains excluded. Imported meals,
  sleep, and water are not counted unless a separate owner decision activates them.
- Local navigation/screen events are permitted only under D-19/D-24: local-only, minimal fields
  (screen ID/time; no notes or text inputs), no network/third party, user opt-in/disable/purge.
  They are supporting context only and do not replace health logs, goals, or economy actions.
- No external/cloud analytics, heatmaps, session replay, or third-party tracking.
- Source edits/deletions must invalidate derived values and caches; an insight may never reference
  a deleted or unauthorized record. Disabling/purging usage events must remove their analytics
  influence and references immediately.
- General imported history remains labelled and excluded from economy/streak/milestones in
  ordinary paths. The D-50 owner import is the explicit exception for workout rewards/streak and,
  under D-53, workout analytics; it remains local and source-key idempotent.

### 3.2 Local UI-event model (D-24 final detail proposal)

- **Opt-in:** off by default. Enabling requires an explicit in-app action; the setting is local.
- **Data:** only `screen_id`, event timestamp/UTC, captured local date, and a local row ID. Screen
  IDs are an allowlisted registry; free-text is rejected. No notes, text inputs, health content,
  network identifiers, or third-party SDK data.
- **Retention:** events older than **30 local days** are purged automatically; disabling the
  setting purges all stored usage events immediately. Enabling starts a new event stream.
- **Use:** context refs only; never used as a source of a health metric, a health-outcome claim,
  a target, or a cause. Analytics computes no usage-based health metrics.
- **Display:** context refs are visibly labeled “local usage context”; no causal wording.

---

## 4. Final metric dictionary (v1.0)

All 15 confirmed metric families (D-17) are covered; decomposed IDs are used for the three
nutrition-quality dimensions, and M-ECO-02 adds the D-07 workout streak. The 18 metric IDs below
are the complete v1.0 set. P1.10 decomposed families but has not dropped any confirmed family.
Each metric below has a primary scalar value; optional `components` carry distributions or
sub-values.

Coverage modes:

- **calendar** — expected units are local days/nights in the window; observed units are those with
  a valid log/rating.
- **records** — expected/observed refer to source records (sessions or sets) and measure field
  completeness plus minimum evidence.
- **authoritative** — the source service/ledger is the system of record; no missing-day inference
  is made. If the service is readable, the metric is reportable; if no state exists, `empty`.
- **meta** — a coverage report over other metrics, not a trend target.

### 4.1 Workout

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-WRK-01** | Count of completed strength sessions; no components | sessions, integer | rolling-7 (week for recap) | records: expected strength sessions, observed sessions with valid date and ≥1 completed set | up (toward personal target when present) | At least 2 valid strength sessions in current and baseline; ratio ≥0.8. Includes D-50/D-53 owner-imported strength sessions |
| **M-WRK-02** | Sum of cardio `duration_min`; components: session count | minutes, integer | rolling-7 (week for recap) | records: expected cardio sessions, observed sessions with valid duration | up (toward target when present) | At least 2 valid cardio sessions in current and baseline; ratio ≥0.8. Includes owner-imported cardio sessions when they carry duration |
| **M-WRK-03** | Number of distinct canonical muscle groups receiving at least one completed strength exercise in the window; limit 24; components: group IDs, target/supporting split | groups, integer | rolling-7 (week for recap) | records: expected strength exercise entries, observed entries resolving to canonical exercise/group | up (toward coverage; no medical target) | At least 2 sessions; ratio ≥0.8. Coverage uses target and supporting source mappings; no duplicate group count. Includes owner-imported completed sets |
| **M-WRK-04** | Strength training volume: sum over completed load-bearing sets of `reps × effective_load_kg`; components: sets, reps, total load, excluded/assisted set counts | kg, nearest whole kg | week (also month) | records: expected load-eligible completed sets, observed sets with valid reps and load | up (training volume) | At least 2 valid sessions and 1 valid load-bearing set; ratio ≥0.8. Excludes assisted, bodyweight-only, band, and none-load sets from volume; never converts to calories. Includes owner-imported load-bearing sets |

### 4.2 Sleep

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-SLP-01** | Count of local nights with sleep duration inside the user's personal target range; components: nights logged, nights inside range | nights, integer | rolling-7 (week for recap) | calendar: expected nights, observed nights with a valid sleep log | up (toward target) | Ratio ≥0.5 and ≥ceil(0.5 × expected) observed nights; if no personal target range, `insufficient_data` reason `no_target` |
| **M-SLP-02** | Mean of the approved domain recovery score over valid nights; components: nights with score, quality average | domain score points; 1 decimal, scale from D-08 | rolling-7 (week for recap) | calendar: expected nights, observed nights with valid sleep and domain score | up (toward target; no population comparison) | Ratio ≥0.5 and ≥ceil(0.5 × expected) observed nights; consume the domain formula, never recompute |

### 4.3 Nutrition

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-NUT-01** | Mean number of distinct color categories per logged meal; components: share of meals containing each of the five color categories | colors/meal, 1 decimal | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal log | up (variety) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; colors are the five approved SPEC tiers |
| **M-NUT-02** | Count of meals with at least 3 color categories; components: share of logged meals | meals, integer | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal log | up (toward the 3-color target) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days |
| **M-NUT-03** | Share of logged meals tagged ultra-processed; components: counts/shares of whole, minimally processed, ultra-processed, unknown | ratio 0–1, 1 decimal on display; percent for copy | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal log | down (fewer ultra-processed meals) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; unknown processing is shown separately, never treated as whole/minimally processed |
| **M-NUT-04a** | Mean fiber-richness rating over meals with a rating (1 low, 2 medium, 3 high; null unknown); components: rating distribution | ordinal average, 1 decimal | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal carrying the rating | up (toward fiber richness) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; labels must display Low/Medium/High, not grams |
| **M-NUT-04b** | Mean protein-source-quality rating over meals with a rating (1 low, 2 mixed, 3 high; null unknown); components: rating distribution | ordinal average, 1 decimal | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal carrying the rating | up (toward source quality) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; no gram counting or protein claims |
| **M-NUT-04c** | Mean water-content rating over meals with a rating (1 low, 2 medium, 3 high; null unknown); components: rating distribution | ordinal average, 1 decimal | rolling-7 (week for recap) | calendar: expected days, observed days with ≥1 meal carrying the rating | up (toward water content) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; not a fluid-ounce or hydration-dose claim |

### 4.4 Hydration

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-HYD-01** | Count of local days where cups meet or exceed the user's current water target; components: cups total, target | days, integer | rolling-7 (week for recap) | calendar: expected days, observed days with a water log | up (toward target) | Ratio ≥0.5 and ≥ceil(0.5 × expected) days; if no water target, `insufficient_data` reason `no_target` |

### 4.5 Economy, streak, and goals

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-ECO-01** | Zen Coin balance at window end (sum of append-only ledger); components: earned and spent in window | coins, integer | week (also month) | authoritative: local ledger readable; no calendar imputation | neutral (balance; spending can be intentional) | General imported history never adds entries; the explicit D-50 owner import has its own stable reward keys. If the ledger is unreadable, `insufficient_data` |
| **M-ECO-02** | Current workout streak at window end, per D-07 (consecutive local days with at least one completed workout event); components: last workout local date | days, integer | week | authoritative: approved scoreboard/ledger state | up (attendance continuity; not a medical measure) | General imported history excluded; D-50 owner-import rewards can contribute through the ledger |
| **M-GOAL-01** | Progress ratio toward the active goal; components: goal type, current, target, period | ratio 0–1, 1 decimal / percent for copy | active goal period | authoritative: goal record and period readable | toward target; no target/period = `insufficient_data` reason `no_goal` | Goals are read from the approved goal domain; analytics does not change goal state |

### 4.6 Avatar and meta

| ID | Primary value and components | Unit / precision | Default grain | Coverage mode | Improvement sign | Minimum data / notes |
|---|---|---|---|---|---|---|
| **M-AV-01** | Zen Stability and avatar state from the approved domain service; components: avatar stage (1–5), Muscle Definition, Posture Lightness, Coat Luster, Mental Vitality, Zen Aura, plus the domain-defined four-dimension balance | domain score/state; scale and precision finalized by D-06/D-08 | week | authoritative: domain state readable | toward stability per the domain contract; no analytics recomputation | Formula and thresholds are D-06/D-08 deliverables; analytics only consumes and labels them |
| **M-COV-01** | Coverage ratio across active domains; components: per-domain coverage from each metric above | ratio 0–1; percent for copy | rolling-7 (week for recap) | meta: report only, no trend gate | neutral | Displays coverage states; does not replace each metric's own coverage gate |

**Analytics-specific terms**

- **Strength session:** a `workout_logs` row with `kind='strength'` that has at least one completed
  strength set resolving to a canonical exercise. The session count uses sessions, not sets.
- **Training volume:** sum of `reps × effective_load_kg` over completed **load-bearing** sets.
  Load modes `external` and `added_bodyweight` count; `assisted` is never counted as lifted
  volume; `bodyweight`, `band`, and `none` have no numeric load and are excluded from the volume
  numerator while still contributing to strength-session/muscle coverage. `lb` is converted to
  `kg` with `1 lb = 0.45359237 kg` for this calculation; no calorie conversion exists.
- **Muscle-group coverage:** a canonical group is covered if at least one completed strength
  exercise in the window maps to that group in the approved taxonomy, whether as a target or a
  supporting group. The mapping is the Exercise Scientist's canonical source mapping; analytics
  never derives groups from free text or exercise names. The 24-group denominator is fixed.
- **Color categories:** the five approved SPEC categories (Red, Orange/Yellow, Green, Blue/Purple,
  White/Brown). Unknown colors are not inferred.
- **Nutrition quality ratings:** per meal, optional ordinal ratings; `fiber_richness` and
  `water_content` use low/medium/high; `protein_source_quality` uses low/mixed/high. Unknown is
  null, not zero. Ratings are user-entered or feature-supplied; analytics never fabricates them.
- **Origin:** `manual` vs `imported`. General imported data cannot produce retroactive
  economy/streak/milestone awards (D-09). The owner-authorized import is the narrow D-50 reward
  exception and, under D-53, its workout rows count in `M-WRK-01`–`M-WRK-04`.

### 4.7 Exercise wiki and taxonomy dependency

Naming, equipment taxonomy, exercise classification, veracity/evidence grading, citation
standards, wiki hotlinks, and muscle/body-area details are defined by the **Exercise Scientist**
in [EXERCISE_WIKI.md](EXERCISE_WIKI.md). Analytics consumes those canonical IDs and source
contributions rather than redefining or reassigning them. The muscle-citation appendix is
[MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md). D-22–D-33 scope is confirmed.

---

## 5. Trend, coverage, and gating rules

### 5.1 Coverage gates

- **Calendar metrics:** `ratio = observedUnits / expectedUnits` over local days/nights in the
  window. Reportable when `ratio ≥ 0.5` and `observedUnits ≥ ceil(0.5 × expectedUnits)`. This is
  the minimum-data gate; below it the result is `insufficient_data`, not zero.
- **Record metrics:** expected records are the source records in scope for the metric; observed
  records are the complete records for the metric. Reportable when `ratio ≥ 0.8` and at least
  two valid sessions or at least two valid records, as listed per metric. Record coverage is
  completeness of the user's logs, not a claim that unlogged days had no activity.
- **Authoritative metrics:** reportable when the approved source service/ledger is readable;
  missing state is `empty`, not zero. No calendar completeness is invented for ledgers or
  domain-derived state.
- **Meta coverage:** displays domain coverage; it does not replace each metric's gate.

| Coverage mode | Expected | Observed | Reportable gate | Status values |
|---|---|---|---|---|
| calendar | local days/nights in window | units with a valid log/rating | ratio ≥0.5 and observed ≥ceil(0.5 × expected) | complete ≥0.8; partial 0.5–<0.8; insufficient below gate |
| records | source sessions/records in scope | complete metric records | ratio ≥0.8 and the metric's minimum valid sessions/records (at least 2) | complete =1.0; partial 0.8–<1.0; insufficient below gate |
| authoritative | source service state | readable source state | source readable | complete (or empty/insufficient if unreadable) |
| meta | domain coverage reports | domain reports | display-only | not_applicable |

- **Display states:** `ready` (current and baseline pass; baseline present), `insufficient_data`
  (current coverage below its gate, or missing target/required source), `no_baseline` (current
  reportable but baseline absent/below gate), `empty` (no records/source state). The optional
  `reason_code` distinguishes causes such as `no_target`, `no_goal`, `no_loaded_sets`,
  `source_unreadable`, or `partial_source_repair`.
- **Partial windows:** current partial periods compare to same-length baseline prefixes; both
  carry `partial: true`. The copy must label the partial comparison.
- **Trend/improvement:** improvement uses the per-metric sign in §4; direction alone is not a
  judgment. Do not compare to population norms, other users, or clinical ranges. Avoid
  “better/worse” labels for metrics that are merely descriptive or where no approved target
  exists; use “up/down/stable” plus context.
- **Minimum data:** below gate = `insufficient_data` or `no_baseline` as appropriate, never a
  zero-valued trend. Missing data must never be silently treated as zero.
- **Mixed imported/manual history:** the owner-import workout path is included under D-50/D-53;
  ordinary imported history remains excluded from economy/streak and other analytics domains.
  Imported meals/sleep/water are still labelled separately and excluded.
- **Unit normalization:** explicit per metric. Training load uses kg; lb converts to kg for
  training volume only. No calorie conversion. Body weight stays trend/range only and is never a
  metric in this contract.

### 5.2 Training-load progress review prototype (D-41)

This is the review-prototype growth definition; P1.10's final metric M-WRK-04 is a
window-based strength-volume trend and consumes the completed set fields. The D-41 session-level
group comparison is provisional and must not be substituted for the final windowed metric.

- For the review feature, session/group training load sums `sets × reps × load_kg` over parsed
  exercise entries whose source-mapped groups include the group; the latest session is compared
  with the previous session with a parsed group load.
- Missing/unparseable history produces explicit states, not zero; it is not muscle size, recovery,
  readiness, or medical status.
- The review prototype's parsed journal estimates are labelled as estimates; production M-WRK-04
  uses schema-backed completed sets and explicit load modes, not parsed notes.

---

## 6. Insight object contract (v1.0)

The analytics engine returns structured data; Design/Coder render localized text. `value` is the
primary scalar. `value_components` (object/map) carries distributions or component values without
embedding prose.

```json
{
  "schema_version": 1,
  "insight_id": "sha1:metric|window|baseline",
  "metric_id": "M-WRK-01",
  "window": {
    "grain": "week",
    "start": "2026-12-21",
    "end": "2026-12-27",
    "timezone": "local",
    "partial": false
  },
  "value": 3,
  "unit": "sessions",
  "value_components": null,
  "baseline": {
    "kind": "previous_equal_length",
    "value": 2,
    "window": {
      "start": "2026-12-14",
      "end": "2026-12-20",
      "partial": false
    },
    "target": null
  },
  "delta": 1,
  "delta_percent": 50.0,
  "direction": "up",
  "improvement_sign": "up",
  "coverage": {
    "mode": "records",
    "observed": 3,
    "expected": 3,
    "ratio": 1.0,
    "status": "complete",
    "minimum_met": true
  },
  "action_refs": [
    {"type": "workout_log", "id": 123},
    {"type": "workout_log", "id": 124},
    {"type": "workout_log", "id": 125}
  ],
  "action_ref_count": 3,
  "context_refs": [
    {"type": "screen_view", "screen_id": "home", "event_id": 987}
  ],
  "copy_key": "insight.workout.sessions_vs_previous",
  "display_state": "ready",
  "reason_code": null,
  "generated_at": "2026-12-27T18:00:00Z"
}
```

Field rules:

- `schema_version` is `1` for this contract. `insight_id` is a deterministic hash of the metric
  ID and the window/baseline bounds/coefficients; no random ID.
- `window` and baseline windows use captured local dates. `grain` and `partial` are explicit.
- `value` is numeric; for metrics with distribution/state components, use `value_components`.
  `unit` is a stable unit token (e.g., `sessions`, `minutes`, `groups`, `kg`, `nights`, `meals`,
  `days`, `coins`, `colors_per_meal`, `ratio`, `ordinal_average`, `domain_points`).
- `baseline` is absent or null only when `display_state` is `no_baseline`; `target` is included
  when the metric has a personal target. Target values must carry their unit and source label.
- `direction` describes the observed change; `improvement_sign` is copied from the metric
  dictionary and drives “toward target/positive direction” copy, not a causal attribution.
- `coverage` must include the mode, observed/expected where applicable, ratio where applicable,
  status, and `minimum_met`. Authoritative/meta modes use the same object with null ratio.
- `action_refs` are inspectable and capped at 50 in the object; `action_ref_count` reports the
  complete total. `context_refs` are capped at 20 and only present with opt-in consent. Both use
  stable source types and IDs.
- `copy_key` is a localization key; no embedded English sentence in the data layer. Copy keys use
  `insight.<metric_id>.<state-or-type>`; UI resolves locale-specific text.
- `display_state` is one of `ready | insufficient_data | no_baseline | empty`. No `cause`,
  `because`, `treatment`, `diagnosis`, or medical fields; no association/correlation fields.
- `reason_code` is optional and stable for UI/accessibility explanations; it is not user-facing
  prose.
- `generated_at` is the local generation timestamp in UTC; no network time source.
- Deleted source rows or purged usage events must not remain in `action_refs`/`context_refs`.
  Recache/recompute on those events before display.

### 6.1 Insight generation and surfaces (D-18)

- Generation is deterministic and bounded: compute metric and baseline, check coverage, compute
  direction/magnitude, attach refs, and return an insight object.
- Inline cards belong to their own metric/surface; there is **no dedicated Insights tab** in v1.0.
- The weekly recap selects at most **three** ready insights in this fixed priority order:
  `M-WRK-04`, `M-WRK-01`, `M-SLP-02`, `M-NUT-02`, `M-HYD-01`, `M-ECO-01`, `M-GOAL-01`, `M-AV-01`,
  `M-WRK-02`, `M-WRK-03`, `M-SLP-01`, `M-NUT-01`, `M-NUT-03`, `M-NUT-04a`, `M-NUT-04b`, `M-NUT-04c`,
  `M-ECO-02`, `M-COV-01`. Metrics without ready current+baseline state are skipped; ties/absence do
  not change the order. No magnitude-based or random ranking.
- If fewer than three insights are ready, the recap shows the available ones rather than
  inventing content.
- Weekly recap data overrides stay in the UI; the recap card must label its partial/full status and
  not diagnose or advise treatment.
- UI must expose coverage and a route to inspect contributing actions; local usage context is
  separate and labeled.

### 6.2 Copy and accessibility

- Copy keys must cover each metric, unit, direction, coverage status, and display state in EN/ES
  per D-28. Accessibility labels must state the metric, window, baseline, coverage, and whether
  the comparison is partial.
- No decimal body weight in analytics text; no calorie units; no “burn” numbers.
- Charts and cards use the approved P1.13 visual tokens; no color-only encoding; no fabricated
  citations or medical claims.

---

## 7. Deterministic generation and non-goals

Generation is deterministic and bounded (confirmed 2026-12-29):

1. Compute approved metrics for the selected window and baseline.
2. Check coverage and minimum-data rules.
3. Compute direction/magnitude and pick at most a small number of prioritized insights.
4. Attach action references, approved local UI-event context references, and a copy key.
5. Return structured objects; UI formats/localizes and links to source logs.

No LLM, no prediction, no population model, no remote service, and no association/correlation
statements. Causal/prescriptive claims are rejected for v1.0 (D-15, P-013).

---

## 8. P1.10 schema-change request for P1.4

This section specifies the analytics-owned schema delta. P1.11's exercise/taxonomy/workout-block
schema remains authoritative for its tables; P1.4 must reconcile the two without losing
semantics. Exact SQL names may change, but the following fields/constraints must survive.

### 8.1 User-action tables and local dates

- Every source row added or revised for analytics carries:
  - `id` stable local primary key;
  - `occurred_at`/`logged_at` UTC event timestamp;
  - `local_date` (captured at logging using the shared D-07 local-day service);
  - `origin CHECK IN ('manual','imported')`;
  - `created_at`, `updated_at` (UTC) for cache invalidation and provenance.
- Sleep records additionally carry the local night date (wake date) used by nightly metrics.
- Goal/ledger/domain state consumed as authoritative may use their existing domain tables, but
  must expose stable IDs and timestamps. The Zen Coin ledger fields are the D-07 ledger in
  [ECONOMY.md](ECONOMY.md), not the three-column draft in SPEC §12.

### 8.2 Workout logs and sets (D-21)

`workout_logs` (session):
```text
workout_logs(
  id PK,
  plan_id FK NULL,
  kind CHECK IN ('strength','cardio','mobility','other'),
  local_date TEXT NOT NULL,
  started_at_utc TEXT NULL,
  duration_min INTEGER NULL CHECK(duration_min >= 0),
  effort_tier CHECK IN ('light','steady','hard') NULL,
  rpe REAL NULL,
  notes TEXT NULL,
  origin CHECK IN ('manual','imported') NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

- The P1.11 `workout_set_logs` and `workout_block_items` supply set/load/RPE/round structure.
  P1.4 must ensure every completed strength set resolves to exactly one canonical `exercise_id`
  (via its block item or an added ad-hoc exercise item); an unlinked completed set is invalid.
- Analytics uses completed sets (`completed_at IS NOT NULL`) only; plan target sets are not
  actual volume.
- Load modes follow P1.11: `external`, `added_bodyweight`, `assisted`, `bodyweight`, `band`, `none`.
  Every numeric mode requires `load_value ≥ 0` and `load_unit IN ('kg','lb')`; non-numeric modes
  carry no numeric load. Volume excludes assisted/bodyweight/band/none as stated in §4.1.
- `effort_tier` supports D-07 workout rewards and is not a substitute for RPE. It can be null for
  historical records that were not logged with an effort tag; unknown is not invented.
- For cardio, `duration_min` is required for M-WRK-02; if it is missing, the session counts in
  coverage expected but not observed. Strength duration is optional.
- No numeric body-weight value may be stored as a set load; use the P1.11 load modes.

### 8.3 Nutrition quality fields (D-21)

Add to `meal_logs` (exact names may be normalized, semantics fixed):

```text
meal_logs(
  ... existing id, meal_type, color_tags_json, processing_level, whole_food_ratio, notes,
  local_date TEXT NOT NULL,
  fiber_richness CHECK IN ('low','medium','high') NULL,
  protein_source_quality CHECK IN ('low','mixed','high') NULL,
  water_content CHECK IN ('low','medium','high') NULL,
  origin CHECK IN ('manual','imported') NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

- `color_tags_json` is a JSON array of the five approved color category tokens, with no
  duplicates; unknown tags are rejected. Missing/empty color data is not inferred as a color.
- Unknown quality ratings stay null; analytics never turns null into 0 or a low rating.
- `processing_level` values are whole/minimally-processed/ultra-processed; unknown is kept
  separate from the three categories for M-NUT-03.

### 8.4 Local UI events (D-24)

```text
usage_events(
  id PK,
  event_type CHECK IN ('screen_view') NOT NULL,
  screen_id TEXT NOT NULL,              -- allowlisted registry, no free text
  occurred_at_utc TEXT NOT NULL,
  local_date TEXT NOT NULL,
  created_at TEXT NOT NULL
)
```

- Off by default; explicit opt-in; disable purges all rows immediately; automatic retention is 30
  local days; local-only with no network or third-party SDK. No notes/inputs/content columns.
- `screen_id` must come from an allowlist; no content-bearing text.
- Analytics uses usage events only as `context_refs`; they never produce a health metric or
  cause/outcome claim.

### 8.5 Other source rows and cross-cutting schema

- `sleep_logs`: preserve start/end timestamps and duration; add captured local night date and
  origin. The domain recovery score is read from the approved recovery output (D-08); analytics
  never recomputes the formula.
- `water_logs`: add captured local date, origin, and timestamps; daily totals are computed per
  local date against the current hydration target.
- `zen_transactions`: implement the D-07 ledger fields (append-only amounts, source event key,
  local date, balance_after, kind/reason), not the draft minimal columns.
- `goals`: expose goal type, target, current, period start/end, active state, and timestamps for
  M-GOAL-01. The goals domain owns rollover/completion.
- `monkey_state`/avatar domain: expose the approved stage and dimension state; P1.9/D-06/D-08 own
  the formula and cache contract. Analytics consumes it and does not store a competing score.
- `user_profile`: current sleep target range, hydration target, cup volume, weight unit, and
  local day/timezone setting; target values used in insights are reported explicitly.
- Imported-origin rows are labeled and excluded from economy/streak/milestone effects. They may
  appear only as a separately labeled origin segment after import activation.

### 8.6 Indexes, caches, and invalidation

- Indexes for: source IDs; `workout_logs(local_date, kind)`;
  `workout_set_logs(workout_log_id, completed_at)`; `meal_logs(local_date)`;
  `sleep_logs(local_night_date)`; `water_logs(local_date)`; `usage_events(local_date)`;
  `zen_transactions(local_date)`; exercise contribution lookups by canonical IDs.
- Indexes must support window queries and provenance joins (action refs by ID). Avoid unindexed
  JSON scans for primary filters.
- Derived caches/insights are not authoritative. Source edits/deletes, target/profile changes,
  and usage-event disable/purge invalidate or recompute the affected cache/insight. Delete
  provenance references when rows are deleted at the source; no insight may reference a
  deleted/unauthorized row.
- Do not add additional analytics tables beyond the approved usage-event/context store and
  explicitly derived/reference caches; P2.10 computes metrics from source records.

---

## 9. Ownership and tasks

- **P1.7 — First-profile analysis** (Data Analyst, D-20): normalize the dated sessions (latest
  review pass: 85; preliminary note: 84) into local aggregate evidence, reconcile ambiguity, and
  produce a **local baseline trend report** (monthly session frequency, category/muscle coverage,
  cardio composition, weight direction only) with page/date provenance and confidence flags. No
  in-app import or retroactive rewards until D-09/PF-004 activation.
- **P1.10 — Analytics contract** (Data Analyst): this document; metric dictionary, action +
  local-UI-event model, window/baseline/coverage rules, insight shape, schema requirements
  including D-21, copy-key ownership.
- **P1.11/P1.12 — Exercise science wiki/taxonomy/veracity contract and dataset** (Exercise
  Scientist + Design): canonical IDs and content. Analytics consumes them.
- **P2.10 — Local analytics engine** (Data Analyst, D-14/PF-005): deterministic queries and
  aggregation services, all confirmed metrics, coverage/action/context refs, tests.
- **P2.11 — Action-linked insight cards** (Coder; PF-006): inline cards + weekly recap,
  contributor detail view, opt-in-aware usage-event context.
- **P2.12 — Exercise wiki/hotlink/classification UI** (Coder; PF-008).
- **P2.13 — Workout block builder/load logging** (Coder; PF-009): straight sets, supersets,
  circuits, target/actual sets, reps, load units, RPE.
- **Coder:** no ad-hoc metric recomputation in widgets; use engine outputs and localization
  keys.
- **Infra:** schema, indexes, usage-event store/opt-in/disable/purge, exercise-wiki/citation data
  structures, cache invalidation hooks.
- **Design:** insight card anatomy, windows/coverage labels, tap-through to actions, color/label
  and hotlink system. D-18 surfaces.
- **Tester:** independent reconciliation against source rows, windows, coverage, missing data,
  provenance, local UI-event opt-in/disable/purge, citation/veracity completeness, wiki/hotlink
  behavior, color+label accessibility, and no-causal-language checks.
- **Planner:** approval of PF-005–PF-009 and scope; D-47 technical details are confirmed.

---

## 10. Resolved scope and remaining questions

Confirmed by the Approver on 2026-12-29 (mirrors PLAN.md D-13–D-21, D-24):

- **D-13:** in-app user analytics first; project-development metrics are optional and separate.
- **D-14:** Data Analyst owns metrics, analytics engine, and analytics tests; Coder owns UI.
- **D-15:** deterministic provenance + comparisons; no causal claims, labeled associations, or AI
  narrative in v1.0.
- **D-16:** previous equal-length window + personal target by default; below minimum coverage =
  `insufficient_data`.
- **D-17:** all metric families in §4 are required, including strength volume and nutrition
  quality; this contract decomposes them without dropping a family.
- **D-18:** inline cards on existing charts/scoreboard/home plus a weekly recap; no dedicated
  Insights tab.
- **D-19:** local navigation/screen events are allowed under D-24 guardrails.
- **D-20:** Data Analyst owns P1.7 with Design review.
- **D-21:** add sets/reps/load and nutrition quality fields; P1.10 specifies and P1.4 implements.
- **D-22–D-30:** exercise/muscle/equipment/WORKOUT taxonomy, evidence rubric, straight/superset/
  circuit semantics, EN/ES, hotlinks, opt-in usage events, Exercise Scientist ownership.
- **D-24:** off by default, opt-in, screen ID/time only, purge on disable.
- **D-31/D-32/D-33:** exercise source pin/no artwork, E4 exception, 63 canonical regions.
- **D-05/D-09:** features F-011–F-019; F-014/import inactive; P1.7 aggregate-only.
- **D-40–D-46:** accepted review extensions and D-07 rules; not production F-ID activation.
- **D-47 (confirmed 2026-12-30):** P1.10 window, coverage, metric-decomposition, insight-shape,
  30-day usage-event retention, and schema details in this document.

Open dependencies (not analytics open questions):

- **D-06/D-08:** avatar/Zen Stability thresholds and recovery-score normalization/scale are P1.9
  domain decisions; M-AV-01 and M-SLP-02 consume their outputs and cannot be numerically
  finalized until those values exist. P1.9 accepted these outputs in [SCORING.md](SCORING.md)
  (D-06/D-08 confirmed). The required `sleep_logs.recovery_feeling` and goal metric/lifecycle
  fields are applied in schema v2 ([SCHEMA.md](SCHEMA.md) §4); production recovery/goals domain
  services remain P2 work.
- **D-08 goals:** active goal progress/rollover is owned by the goals domain; M-GOAL-01 consumes
  it. D-08 also owns display bands for body weight; body weight is not an analytics metric here.
- **P1.12:** the 897-exercise wiki/evidence dataset, localized summaries, and terms are accepted
  (merged as `9d3a18d`; review states approved, citations reviewed, evidence grades/caveats
  unchanged); P2.12 runtime search/hotlink UI is implemented and P5.2 seeds the accepted wiki tables
  locally at startup (search remains the asset-backed local scan). Canonical IDs and source
  mapping are available for analytics queries.
- **F-014/D-09:** runtime history import remains inactive except the explicit D-50 owner-import
  file picker. Owner-imported workout rows count in workout analytics under D-53; general
  imported rows remain excluded from all other domain analytics/economy paths.

---

## 11. Explicitly out of scope for v1.0

- Network/cloud analytics, third-party tracking, remote telemetry, screen recording, or session
  replay. Local navigation/screen events are **in scope** under D-19/D-24 only.
- Causal inference, labeled association statistics, medical advice, diagnosis, population
  percentiles, or prescriptive claims.
- Remote or local LLM-generated narrative.
- Calorie/calorie-burn metrics and decimal body-weight displays.
- Automatic retroactive rewards/milestones from general imported history (the explicit D-50/D-53 owner import is documented separately).
- Any UI that exposes raw personal profile logs.
- Fabricated/unverifiable citations, placeholder links, or medical claims in exercise/muscle wiki
  content (Exercise Scientist ownership).

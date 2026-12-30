# Analytics and Insights — Working Draft v0.2

**Status:** Approver confirmed the core analytics scope on 2026-12-29 (D-13–D-21) and the Exercise
Scientist/workout decisions D-22–D-30. D-31/D-32, D-05, and D-09 were resolved later on 2026-12-29; D-33, D-34, and the exercise-detail prototype decisions D-40–D-43 are confirmed.

**Owner:** Data Analyst (user analytics) with Planner/Router. Canonical exercise, muscle,
equipment, and evidence taxonomy comes from the **Exercise Scientist** ([EXERCISE_WIKI.md](EXERCISE_WIKI.md)).  
**Authority:** P1.10 finalizes this into the analytics contract; the Phase 1 checkpoint approves it.
The contract must cover all confirmed metrics, local UI events under D-24, canonical taxonomy IDs,
and the approved D-21 schema fields.  
**Related:** [PLAN.md](PLAN.md), [SPEC.md](SPEC.md), [RISK.md](RISK.md),
[EXERCISE_WIKI.md](EXERCISE_WIKI.md), [agents/analyst/SKILLS.md](agents/analyst/SKILLS.md)

This document defines how local Zen Monkey records become **aggregations, trends, and
improvement statements tied to explicit user actions**. It is not a specification for project
delivery metrics or external/network telemetry.

---

## 1. Purpose and non-negotiables

The Data Analyst turns the user's own local logs into understandable progress views:

- What happened over a period (aggregation).
- Which direction is it moving (trend).
- How it compares with the user's own target or earlier baseline (improvement).
- Which explicit user actions contributed (provenance).
- Whether there is enough data to say anything at all (coverage).

Non-negotiables:

- **Local-only.** Runtime analytics is computed inside the app from local records; no network, no
  cloud analytics, no third-party SDK.
- **Read-only.** Analysis never awards Zen Coins, unlocks milestones, changes the avatar, or edits
  logs. It reads approved domain outputs and source records.
- **Explicit actions first, local use events bounded.** Health logs, goals, and economy actions
  are the primary inputs. Local navigation/screen events are allowed by D-19 only as local-only,
  minimal usage data (screen ID/time; no notes, inputs, content, or network) with an in-app
  opt-in/disable and purge path defined in D-24. They never replace explicit user actions.
- **No causal or medical claims.** “You slept in your target range on 4 of 6 nights” is allowed;
  “improved because you meditated” or “do X to cure Y” is not.
- **No calorie counts, calorie burn, or decimal body weight.** The analytics layer follows P-003
  and the display rules in SPEC.md.
- **One source of truth.** Business scores/formulas (recovery, Zen Stability, aura, coin rewards)
  are defined once in their domain layer. Analytics consumes those values; it does not recreate a
  competing formula.
- **Unknown is not zero.** Missing coverage produces `insufficient_data`/unknown states, not a
  bad score.
- **Localization-ready.** Insight objects carry structured values and copy keys, not embedded
  prose; the UI resolves localized copy.

Deterministic, rule-based generation is **confirmed** for v1.0. AI/LLM-generated narratives,
labeled association statistics, and causal/prescriptive claims are out of scope; a remote model
would also violate P-002.

---

## 2. Core definitions

| Term | Definition |
|---|---|
| **User action** | An explicit local record the user created: workout log, meal log, sleep log, water log, goal (when supported), or economy transaction. It has a stable source ID and timestamp. |
| **Local UI event** | A local-only navigation/screen observation (e.g., screen ID + timestamp) allowed by D-19/D-24; no notes, inputs, content, network, or third-party SDK. |
| **Source record** | Primary row in the relevant Drift table; the authority for provenance and detail. |
| **Aggregation** | A value computed over a defined window and grain (for example, strength sessions per week). |
| **Grain** | Local calendar day, week, month, or rolling window. Week start is provisional (ISO Monday) per P1.10. |
| **Window** | Inclusive local start/end timestamps/dates for a metric. |
| **Baseline** | Confirmed: previous equal-length window + user's personal target by default; minimum coverage threshold set in P1.10. |
| **Trend** | Direction and magnitude of change in a metric over a window relative to its baseline. |
| **Improvement** | Change toward a user's own target or a positive personal change, with direction defined per metric. Not a population percentile or medical judgment. |
| **Coverage** | How complete the expected data is for the window (observations vs expected units, e.g., days/nights). |
| **Insight** | A structured, deterministic statement of a metric change plus coverage and contributing action references. |
| **Provenance / action link** | Stable references from an aggregate/insight back to the source rows the user can inspect. |

### 2.1 Window rules (provisional)

- Use the device's local timezone and the user's local day; an injectable clock is required for
  tests.
- Support at least: **day**, **7-day rolling**, **calendar week**, **calendar month**.
- Compare like with like: prior equal-length window, never a partial week against a full week
  without labeling.
- A window that spans missing days reports coverage; it does not silently shrink to logged days.
- Timezone/day-boundary rules are shared with D-07/D-08; analytics must use the same rules, not
  create a duplicate date implementation.

---

## 3. User-action model

Candidate action types for v0.1:

| Action type | Source table | Example contribution |
|---|---|---|
| Workout | `workout_logs` | A strength session contributes to weekly frequency/coverage |
| Meal | `meal_logs` | A meal with red/green/blue tags contributes to color diversity |
| Sleep | `sleep_logs` | A night contributes to target-hit and recovery aggregates |
| Water | `water_logs` | Cups contribute to daily hydration aggregates |
| Goal | `goals` | A target defines the target side of an improvement comparison |
| Economy | `zen_transactions` | Reason/source links earned/spent coins to an action |
| Local UI event | `usage_events` (new local table; D-24) | Screen/navigation context only; never notes/inputs/content; opt-in per D-24 |

Provenance requirements:

- Each aggregate/insight carries a bounded list of `action_refs` (`type` + source row ID) or a
  documented summary with a way to fetch them. Local UI events may appear as separately labeled
  `context_refs`, never as proof of a health outcome.
- The source rows remain authoritative; an insight is only a view.
- Imported history, if ever allowed, carries an origin flag and is not silently counted as an
  in-app streak or award (D-09).
- Local navigation/screen events are permitted only under D-19/D-24: local-only, minimal fields
  (screen ID/time; no notes or text inputs), no network/third party, user opt-in/disable and purge.
  They are supporting context only and do not replace health logs, goals, or economy actions.
- No external/cloud analytics, heatmaps, session replay, or third-party tracking.

Deletions/edits of source rows must invalidate derived values and caches; an insight may never
reference a deleted or unauthorized record. Disabling/purging usage events must remove their
analytics influence and references.

---

## 4. Metric catalogue (v1.0 scope confirmed)

The P1.10 contract will give every metric an ID, semantics, unit, grain, direction, source,
coverage denominator, and rounding. **All metrics below were selected for v1.0 on 2026-12-29**;
P1.10 may decompose them but must not silently drop one.

| Candidate ID | Domain | Candidate metric | Source/derivation | Data status |
|---|---|---|---|---|
| M-WRK-01 | Workout | Strength sessions per week | Count of strength `workout_logs` in window | Existing fields sufficient |
| M-WRK-02 | Workout | Cardio minutes per week | Sum of cardio `duration_min` | Existing fields sufficient |
| M-WRK-03 | Workout | Muscle-group coverage per week | Distinct mapped groups from logged exercises, out of 24 | Needs exercise→group mapping |
| M-WRK-04 | Workout | Strength volume trend | Set/rep/load volume from logs | **D-21 approved:** P1.4 must add actual sets/reps/load fields; P1.10 defines semantics |
| M-SLP-01 | Sleep | Nights inside personal target range | Count of nights whose duration is in the user's range | Sleep target range exists |
| M-SLP-02 | Sleep | Average recovery score | Uses approved recovery-score output; do not recompute elsewhere | Domain formula is P1.9/D-08 |
| M-NUT-01 | Nutrition | Meal color diversity | Distribution of color tags per meal/day | Existing fields sufficient |
| M-NUT-02 | Nutrition | Meals with ≥3 colors | Count in window | Existing fields sufficient |
| M-NUT-03 | Nutrition | Processing mix | Count/share of whole/minimally/ultra-processed | Existing fields sufficient |
| M-NUT-04 | Nutrition | Fiber/protein-source/water-content dimensions | Non-numeric ratings | **D-21 approved:** P1.4 must add these fields; P1.10 defines scales/semantics |
| M-HYD-01 | Hydration | Target-hit days | Days where cups meet/exceed target | Existing fields sufficient; day-boundary rule needed |
| M-ECO-01 | Economy | Zen Coin earned/spent/balance | Sum of ledger entries; no cached balance drift | Existing fields sufficient; append-only |
| M-GOAL-01 | Goals | Progress toward a goal | Current vs target with approved goal period | Existing fields sufficient once PF-003 exists |
| M-AV-01 | Avatar | Dimension/stability state | Derived by the approved domain/avatar service | Must consume, not recompute |
| M-COV-01 | Meta | Data coverage per domain | Observed vs expected days/nights | Requires metric-specific denominators |

All selected metrics require action provenance. Muscle-coverage entries (M-WRK-03), equipment
coverage, and the muscle heatmap must resolve to the Exercise Scientist's canonical IDs and wiki
records (PF-007) with anatomical + colloquial names, equipment variants, summaries, and verified
citations. Local UI events may add engagement context (D-24) but never replace the health metrics
above.

---

## 4.1 Exercise wiki dependency

Naming, equipment taxonomy, exercise classification (compound/isolation), veracity/evidence
grading, citation standards, wiki hotlinks, and muscle/body-area details are defined by the
**Exercise Scientist** in [EXERCISE_WIKI.md](EXERCISE_WIKI.md). The Data Analyst must consume those
canonical IDs and evidence grades rather than redefining or reassigning them. The muscle-citation
appendix is [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md). Scope questions D-22–D-30 are confirmed;
D-31/D-32 are confirmed; D-33 is confirmed: all 63 source regions are canonical.

---

## 5. Trend and improvement rules (baseline confirmed)

- **Confirmed baseline:** previous equal-length window + the user's personal target by default;
  minimum coverage threshold and technical details are set in P1.10.
- Every trend states its window and baseline. A direction without those is incomplete.
- “Improvement” is directional toward the user's own target or positive personal change; the sign
  is metric-specific. For example, more fiber may be positive while more ultra-processed food may
  be negative, but the agreement on each sign belongs to the contract/approved rules.
- Do not compare to population norms, other users, or clinical ranges.
- Avoid “better/worse” labels for metrics that are merely descriptive or where no approved target
  exists; use “up/down/stable” plus context.
- Minimum data / coverage thresholds: if below threshold, the result is
  `insufficient_data`, not a trend. The exact threshold is D-16/P1.10.
- Mixed imported and manually logged history must be labeled; it cannot inflate streaks or coins.
- Unit normalization must be explicit; no calorie conversion, no decimal weight display.


### 5.1 Training-load progress (exercise-detail prototype, D-41)

This is a review-prototype definition and does not replace the final P1.10 metric contract.

- For a session and a group, sum `sets × reps × load_kg` over parsed exercise entries whose
  source-mapped groups include that group. Normalize lb to kg for training load only; never convert
  to calories.
- Compare the latest session with a parsed group load to the previous such session. That is the
  "growth since the last exposure" shown on exercise details. The source journal is parsed from
  raw lines, so missing sets/reps/load, unit typos, and combined-machine entries make values
  approximate; the UI labels this as training-load progress.
- States:
  - `ready` — two comparable parsed group exposures; show direction and percent change vs the
    previous date.
  - `firstComparable` — one parsed exposure; show the date, no percent.
  - `exposedNoLoad` — group appears in history but no session has parseable sets/reps/load; show
    no comparable load.
  - `noExposure` — no logged group exposure.
- This is **not** muscle size, hypertrophy, recovery, readiness, a medical measure, or a diagnosis.
  It does not use body-weight values and never appears in the production app until the feature is
  approved as a production F-ID. Do not sum overlapping group totals for analytics; P1.10 still
  defines the final deduplicated metric.

---

## 6. Insight object contract (proposed)

The analytics engine returns structured data; Design/Coder render localized text. This example is
shape-only, not a claim about a real user.

```json
{
  "insight_id": "string-deterministic",
  "metric_id": "M-WRK-01",
  "window": {
    "grain": "week",
    "start": "2026-12-21",
    "end": "2026-12-27",
    "timezone": "local"
  },
  "value": 3,
  "unit": "sessions",
  "baseline": {
    "kind": "previous_equal_length",
    "value": 2,
    "window": {"start": "2026-12-14", "end": "2026-12-20"}
  },
  "delta": 1,
  "direction": "up",
  "coverage": {
    "observed": 7,
    "expected": 7,
    "ratio": 1.0,
    "status": "complete"
  },
  "action_refs": [
    {"type": "workout_log", "id": 123},
    {"type": "workout_log", "id": 124},
    {"type": "workout_log", "id": 125}
  ],
  "context_refs": [
    {"type": "screen_view", "screen_id": "home", "event_id": 987}
  ],
  "copy_key": "insight.workout.sessions_vs_previous",
  "display_state": "ready"
}
```

Rules for the shape:

- `copy_key` is a localization key; no embedded English sentence in the data layer.
- `action_refs` must be inspectable by the UI (e.g., a contributor sheet).
- `context_refs` optional, separately labeled local UI-event references (screen ID/time only;
  never notes/inputs), invisible when the user opts out/purges usage events (D-24).
- `display_state`: `ready | insufficient_data | no_baseline | empty`.
- No `cause`, `because`, `treatment`, or medical fields.
- No association/correlation fields; D-15 confirmed deterministic comparisons only.

---

## 7. Insight generation

Generation is deterministic and bounded (confirmed 2026-12-29):

1. Compute approved metrics for the selected window and baseline.
2. Check coverage and minimum-data rules.
3. Compute direction/magnitude and pick at most a small number of prioritized insights.
4. Attach action references, approved local UI-event context references, and a copy key.
5. Return structured objects; UI formats/localizes and links to source logs.

No LLM, no prediction, no population model, no remote service, and no association/correlation
statements. Causal/prescriptive claims are rejected for v1.0 (D-15, P-013).

---

## 8. Data gaps and required schema review

The current draft data model (SPEC §12) predates the analytics role. The Approver approved D-21
(add fields) and D-19 (local UI events) on 2026-12-29. P1.10 must specify and P1.4 must implement:

1. **Strength volume (B-003):** `workout_logs` currently carries `duration_min`, `rpe`, and `notes`,
   but no actual sets, reps, or load. Add normalized fields/tables (e.g., actual sets/reps/load) or
   an approved equivalent so M-WRK-04 is real, not a placeholder.
2. **Nutrition dimensions (B-003):** `meal_logs` has colors, processing, and whole-food ratio but no
   fiber-richness, protein-source-quality, or water-content fields. Add the approved non-numeric
   fields so M-NUT-04 is real.
3. **Local UI events:** add a local-only `usage_events` store per confirmed D-24: off by default,
   opt-in, screen ID/time only, no notes/inputs/content, no network/third-party, purge on disable.
   Analytics may use it only as labeled context.
4. **Exercise/muscle wiki:** the Exercise Scientist's taxonomy/evidence data and hotlink term
   registry; P1.11 defines structure, P1.12 populates it, and P1.4/P1.5 expose the IDs.
5. **Provenance flags:** all analytics-facing records need stable IDs and timestamps; imported
   history needs an origin flag if PF-004 is approved. D-09.
6. **Corrections/deletions:** define how edits/deletes invalidate caches, insights, and UI-event
   references.
7. **Coverage denominators:** define expected days/nights for each metric.
8. **Indexes:** add query/index support for common windows and action/provenance joins; avoid
   separate analytics tables beyond the approved usage-event/reference data.

P1.10 produces the schema-change request; Infra revises P1.4. Tests must verify the new fields are
populated and that the analytics metrics are not synthetic placeholders.

---

## 9. Ownership and tasks

- **P1.7 — First-profile analysis** (Data Analyst, confirmed D-20): normalize the dated sessions (latest review pass: 85; preliminary note: 84)
  into local seed records, reconcile ambiguity, and produce a **local baseline trend report**
  (monthly session frequency, category/muscle coverage, cardio composition, weight direction only)
  with page/date provenance and confidence flags. No in-app import or retroactive rewards until
  PF-004/D-09.
- **P1.10 — Analytics contract** (Data Analyst): metric dictionary, action + local-UI-event model,
  window/baseline rules, coverage, schema requirements (including D-21 fields), insight shape/copy
  keys. It consumes canonical exercise/muscle/equipment IDs from the Exercise Scientist.
- **P1.11/P1.12 — Exercise science wiki/taxonomy/veracity contract and dataset** (Exercise
  Scientist + Design): [EXERCISE_WIKI.md](EXERCISE_WIKI.md) and the verified local wiki/evidence
  data. Analytics consumes the taxonomy; it does not own it.
- **P2.10 — Local analytics engine** (Data Analyst, confirmed D-14; PF-005): deterministic queries
  and aggregation services, all confirmed metrics, coverage/action/context refs, tests.
- **P2.11 — Action-linked insight cards** (Coder; PF-006): inline cards + weekly recap,
  contributor detail view, opt-in-aware UI-event context.
- **P2.12 — Exercise wiki/hotlink/classification UI** (Coder; PF-008): local wiki entries,
  hotlinks, color/label badges, equipment/body-area/class/evidence display.
- **P2.13 — Workout block builder/load logging** (Coder; PF-009): straight sets, supersets,
  circuits, target/actual sets, reps, load units, RPE.
- **Coder:** no ad-hoc metric recomputation in widgets; use engine outputs and localization keys.
- **Infra:** source IDs, indexes, schema changes, usage-event store/opt-in/disable/purge, exercise-wiki
  and citation data structures, cache invalidation hooks.
- **Design:** insight card anatomy, windows/coverage labels, tap-through to actions, and the
  color/label/hotlink system for the exercise wiki (P1.13).
- **Tester:** independent reconciliation against source rows, windows, coverage, missing data,
  provenance, local UI-event opt-in/disable/purge, citation/veracity completeness, wiki/hotlink behavior,
  color+label accessibility, and no-causal-language checks.
- **Planner:** approval of PF-005–PF-009 and scope.

---

## 10. Resolved scope and remaining questions

Confirmed by the Approver on 2026-12-29 (mirrors PLAN.md D-13–D-21):

- **D-13:** in-app user analytics first; project-development metrics are optional and separate.
- **D-14:** Data Analyst owns metrics, analytics engine, and analytics tests; Coder owns UI.
- **D-15:** deterministic provenance + comparisons; no causal claims, labeled associations, or AI
  narrative in v1.0.
- **D-16:** previous equal-length window + personal target by default.
- **D-17:** all metrics in §4 are required, including strength volume and nutrition quality.
- **D-18:** inline cards on existing charts/scoreboard/home plus a weekly recap; no dedicated tab.
- **D-19:** local navigation/screen events are allowed, under D-24 guardrails.
- **D-20:** Data Analyst owns P1.7 with Design review.
- **D-21:** add sets/reps/load and nutrition quality fields; P1.10 specifies and P1.4 implements.
- **D-22–D-30 (confirmed):** all 897 exercises + 24 groups/63 canonical muscle regions; 1 journal + 1 institutional
  source per supported claim with browser handoff; claim-level E1–E4, no numeric score; equipment-
  family colors + labels/icons; straight/superset/circuit with sets/reps/load/RPE (training load
  shown, body weight trend-only); English + Spanish; curated term-ID/alias hotlinks + search;
  opt-in local UI events; Exercise Scientist content/rubric ownership.
- **D-24 (confirmed):** off by default, opt-in, screen ID/time only, purge on disable.

Resolved on 2026-12-29:

- **D-31/D-32 (Exercise Scientist):** muscle-map/free-exercise-db exercise data, no artwork, and
  E4 exception for insufficient claims.
- **D-05/D-09:** features approved as F-011–F-019; F-014/import inactive; P1.7 aggregate-only.
- **Minor naming:** the role directory is `docs/agents/analyst/` and the title is "Data Analyst";
  say if you prefer `docs/agents/data-analysis/`.

---

## 11. Explicitly out of scope for v0.1

- Network/cloud analytics, third-party tracking, remote telemetry, screen recording, or session
  replay. Local navigation/screen events are **in scope** under D-19/D-24.
- Causal inference, labeled association statistics, medical advice, diagnosis, population
  percentiles, or prescriptive claims.
- Remote or local LLM-generated narrative.
- Calorie/calorie-burn metrics and decimal body-weight displays.
- Automatic retroactive rewards/milestones from imported history.
- Any UI that exposes raw personal profile logs.
- Fabricated/unverifiable citations, placeholder links, or medical claims in exercise/muscle wiki
  content (Exercise Scientist ownership).

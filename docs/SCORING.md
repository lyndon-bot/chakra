# Scoring, Recovery, Goals, and Weight Display — P1.9 Accepted Decisions

**Status:** Accepted 2026-12-30; P1.9 merged as `cc4f519` (release `review-97a4d6d`). **D-06 and
D-08 are confirmed.** D-07 is confirmed and was not reopened. The two accepted schema migrations
were accepted and merged as `3f3fce4` and are applied at schema v2
(`sleep_logs.recovery_feeling` and goal `metric_key`/`recurrence`/`status`/`completed_at`; see
[SCHEMA.md](SCHEMA.md) §4); schema v2 is current and the decision content below is unchanged. The
Phase 1 Approver checkpoint was signed off on 2026-12-30; Phase 2 is authorized.
**Date:** 2026-12-30 (America/Mexico_City)
**Owners:** Design + Infra; Data Analyst consult; Approver decision.
**Related:** [PLAN.md](PLAN.md) (D-06/D-08, P1.9), [ANALYTICS.md](ANALYTICS.md) §§2.1, 4.2, 4.5, 4.6,
5.1, 8.5, 10, [DESIGN.md](DESIGN.md) §§2.2, 4.7, 6, [SPEC.md](SPEC.md) §§2, 5, 7, 8,
[ECONOMY.md](ECONOMY.md), [SCHEMA.md](SCHEMA.md) §§2.1, 2.3, 5, [PROFILE_ANALYSIS.md](PROFILE_ANALYSIS.md)
§§7, 9, [PROFILE_EXTRACT.md](PROFILE_EXTRACT.md) §5, [RISK.md](RISK.md) R-014.

> **Decision boundary.** The formulas, thresholds, defaults, and migration recommendations below
> are now accepted D-06/D-08 decisions. This document remains a specification, not an
> implementation: no production code, schema, asset, or test was changed by the acceptance.
> D-09/F-014 import remains inactive.

---

## 1. Scope and shared source rules

This proposal closes the implementation gaps behind D-06 and D-08:

- **D-06:** five visual dimension scores, Zen Aura, Zen Stability, stage thresholds, and unknown /
  missing / imported / edited-data behavior.
- **D-08:** per-night recovery score normalization, goal period/rollover/completion semantics, and
  body-weight trend-arrow/range-band rules.

**Single implementation ownership (no duplicate formulas):**

| Concern | Single owner | Consumers |
|---|---|---|
| P1.10 metric values and coverage | Analytics engine (F-015/P2.10) | D-06, D-08, M-* |
| Five dimension scores, Aura, Stability, stage | Avatar domain service | `monkey_state`, M-AV-01, UI |
| Per-night recovery score | Sleep/recovery domain service | `sleep_logs.recovery_score`, M-SLP-02 |
| Goal current/progress/rollover | Goals domain service | `goals`, M-GOAL-01, goals UI |
| Weight arrow/band | Weight display domain rule | Weight UI only |
| Insight values/coverage | Analytics engine | Insight cards, weekly recap |

Rules used throughout:

1. **Manual origin only for scoring and weight display in v1.0.** Rows with `origin='imported'`
   are excluded from D-06 scores, D-08 recovery, goals, and weight arrow/band. They never seed a
   first-profile avatar, never create a goal value, and never earn D-07 coins/streaks/milestones
   (D-07/D-09). This applies to the starter/P1.7 aggregate.
2. **Captured local dates are authoritative.** Use the shared D-07 date service. Days are local
   calendar days; weeks are Monday–Sunday; months are calendar months. Sleep uses the captured
   local **wake date** (`sleep_logs.local_night_date`). Do not re-project UTC.
3. **Current targets at evaluation time.** Targets are the current profile/plan targets, matching
   ANALYTICS §2.1. No target-history table is introduced. Changing a target re-evaluates affected
   current windows and may change scores/goals; it does not rewrite source rows.
4. **Unknown is not zero.** A metric that is not reportable under its P1.10 current-window
   coverage gate produces an `unknown` dimension/score, never `0`. Baseline readiness is not
   required for a **level** score; only the current-window value and minimum evidence matter.
   This is a D-06 rule for avatar levels, not a change to P1.10 trend baselines.
5. **Read-only analytics.** Analytics consumes domain outputs; it never recomputes a D-06/D-08
   formula, rolls a goal, or mutates a weight/ledger row.

**P1.10 current-value rule.** A metric value may be consumed when its current-window value is
non-null and its current coverage is reportable (not `insufficient_data`/`empty`; records ratio
≥0.8 plus minimum evidence, calendar ratio ≥0.5 plus observed ≥ ceil(0.5 × expected)). If the
metric also has a baseline state of `no_baseline`, the current value is still usable for a level
score. Missing coverage is never filled with zero.

---

## 2. D-06 — Avatar dimensions, Zen Aura, Zen Stability, and stages

### 2.1 Score model

- **Four base visual dimensions:** Muscle Definition, Posture Lightness, Coat Luster, Mental
  Vitality, each 0–100.
- **Fifth visual dimension:** **Zen Aura**, 0–100, derived as the balanced combination of the four
  base dimensions (the "four-dimension balance" consumed by M-AV-01).
- **Zen Stability:** 0–100, the balanced headline score across the four health domains named in
  SPEC §1: exercise, diet, sleep, and water. It is not a sixth avatar layer; it is the score used
  for the five-stage progression.
- A dimension/score is `{status: known|unknown, score: 0–100, reason}`. `score` is null when
  unknown.

### 2.2 Exact dimension normalization

All inputs are the current **rolling-7 local-day** P1.10 values (manual origin, local dates ending
today inclusive) unless stated. `min(x, 1)` clamps. `T_s`, `T_c` are the targets below.

| Dimension | Inputs (D-06 consumes, never recomputes) | Sufficiency | Proposed 0–100 formula |
|---|---|---|---|
| **Muscle Definition** | `M-WRK-01` strength sessions (`S`); `M-WRK-03` distinct canonical groups (`G`) | Both current-reportable; valid `T_s`; current minimum sessions met | `F = 100 × min(S / T_s, 1)`; `C = 100 × G / 24`; **Muscle = 0.5F + 0.5C** |
| **Posture Lightness** | `M-WRK-02` cardio minutes (`M_c`) | Current-reportable; valid `T_c` | **Posture = 100 × min(M_c / T_c, 1)** |
| **Coat Luster** | `M-NUT-01` mean distinct colors/meal (`Cmean`); `M-NUT-02` share of logged meals with ≥3 colors (`S3`) | Both current-reportable; at least 3 color-tagged meals in window | `V = 100 × min(Cmean / 3, 1)`; **Coat = 0.5V + 0.5(100 × S3)** |
| **Mental Vitality** | `M-SLP-02` mean recovery score (`Rmean`); `M-SLP-01` target-hit nights / nights logged (`Hrate`) | Both current-reportable; valid two-bound sleep target; per-night recovery score exists | **Mental = 0.6 Rmean + 0.4(100 × Hrate)** |
| **Zen Aura** | Muscle, Posture, Coat, Mental | All four known | **Aura = (Muscle × Posture × Coat × Mental)^(1/4)** |
| **Zen Stability** | Exercise `E = sqrt(Muscle × Posture)`, Coat, Mental, Hydration (`H`) | All four domains known | **Stability = (E × Coat × Mental × H)^(1/4)** |

**Hydration pillar (not a visual layer, used by Stability):** let `H = 100 × (M-HYD-01 value /
coverage.observed)`, where `coverage.observed` is the number of logged water days. This is the
target-hit rate among logged days, so unlogged days are not scored as failures. Require a valid
water target, current-reportable M-HYD-01, and `coverage.observed > 0`.

**Targets used by D-06:**

| Target | Proposed value | Source / note |
|---|---|---|
| `T_s` | Active workout plan `target_frequency_per_week`; else **3 sessions / rolling 7 days** | Deterministic plan choice: active plan with latest `updatedAt`, tie lowest id. Product default, not a medical norm. |
| `T_c` | **90 cardio minutes / rolling 7 days** | Product default; no schema field exists for a cardio target. |
| Color target | **3 distinct colors per meal** | Aligns with D-07 meal-color threshold; no medical claim. |
| Sleep target | `user_profiles.sleep_target_min/max` | Both bounds must be valid; see §3. |
| Water target | `user_profiles.water_target_cups` | Current target. |

**Additional sufficiency notes:**

- A dimension is unknown if any listed required input is unknown, missing a valid target, or below
  its current P1.10 coverage gate. Do not compute a partial Coat/Aura/Stability from available
  pieces.
- **SPEC §2 tension requiring acceptance:** SPEC §2 lists "cardio + weight trends" as the Posture
  Lightness driver. This proposal intentionally uses cardio/movement only and excludes body weight
  from every avatar input, because the avatar must not reward weight loss and P1.7 weight history
  is undated. Approver acceptance of D-06.3 supersedes that part of the SPEC driver description.
- Muscle coverage uses the canonical 24-group denominator from M-WRK-03; no alternate group list.
- Coat Luster requires at least 3 meals with ≥1 color tag in the window. Meals without color tags
  are unknown data and are excluded from the mean/share for this rule. P1.10 M-NUT-01/02
  components must expose enough detail for this check; confirm with Data Analyst (see §9).
- Rest days are not logged in v1.0. A week with no source sessions is `empty`/`insufficient`, not a
  zero score. Absence is never treated as "did nothing."
- Scores and composites are rounded half-up to **1 decimal** before storage/stage evaluation.
  `M-AV-01` uses the same 1-decimal values.

### 2.3 Zen Aura vs Zen Stability

- **Aura** is the balance of the **four visual dimensions**. It drives the halo/aura visual layer
  and is the M-AV-01 "four-dimension balance" component.
- **Stability** is the balance of the **four health domains**: exercise (itself the balance of
  Muscle + Posture), nutrition (Coat), sleep (Mental), and water (Hydration). It drives the five
  stage thresholds and is the M-AV-01 primary value.
- They are correlated but not identical: with equal four visual dimensions and hydration below
  them, Aura is higher than Stability. Neither is derived from the other at runtime; both are
  produced by the same avatar domain service from the same current inputs.
- The geometric means are deliberate: a high dimension/domain cannot hide a low or unknown one,
  and no single domain can compensate for another. **No explicit over-target penalty is proposed**
  in v1.0 because no upper clinical boundary is approved; "excess" is represented by the capped
  0–100 scale and the balance property, not by a medical judgment.

### 2.4 Five stages, thresholds, hysteresis, and cadence

Stage names and art direction remain DESIGN §2.1 (Still Seed → First Breath → Rooted Balance →
Clear Radiance → Zen Bloom). Stage is derived from **Zen Stability**:

| Confirmed stage | Stability band | Entry from previous stage | Exit to previous stage |
|---:|---|---:|---:|
| 1 Still Seed | 0–19.9 | initial | — |
| 2 First Breath | 20–39.9 | ≥ 22.0 | < 18.0 |
| 3 Rooted Balance | 40–59.9 | ≥ 42.0 | < 38.0 |
| 4 Clear Radiance | 60–79.9 | ≥ 62.0 | < 58.0 |
| 5 Zen Bloom | 80–100 | ≥ 82.0 | < 78.0 |

- **Initial confirmation:** when there is no confirmed stage and Stability first becomes known, use
  the band table directly (no hysteresis), store `stage`, and record the local date. Before that,
  `stage` stays null and the UI shows the neutral Stage 1 base with "Not enough data yet."
- **After confirmation:** move up one stage only when Stability reaches the next stage's entry
  threshold; move down one stage only when it falls below the current stage's exit threshold.
  Between entry/exit values, hold the current stage.
- **Cadence:** dimension scores may recompute on app open and after a qualifying source change; the
  **stage** is evaluated at most once per local day (first evaluation on/after the local-date
  change), except a first confirmation may occur as soon as all required inputs are known. At most
  one stage step up/down per local day. This is lazy, on-device, and needs no background job.
- **Persistence:** no separate multi-day persistence gate is proposed. The rolling-7 inputs,
  hysteresis, and one-step-per-day cadence already prevent day-to-day flicker. A two-consecutive-
  day confirmation is a listed alternative in §7.
- **Visual layer levels:** for implementation, each dimension score maps to the same 0–100 bands
  for its visual layer: `level = min(5, 1 + floor(score / 20))` (0–19.9→1 … 80–100→5). The domain
  service supplies the level; widgets do not compute it. No new art/stages are introduced.
- **Visual constraints:** stage is decorative; no score, stage number, diagnosis, or treatment
  label appears on the avatar itself. Stage name and data status are text outside the asset. Keep
  the last confirmed visual on ordinary missing data (below); respect reduced motion (simple
  cross-fade); no pay-to-progress or locked stage. D-45 review stage previews remain previews and
  are not a history-derived state.

### 2.5 Unknown, missing, imported, edited, and first-profile behavior

| Event | Proposed behavior |
|---|---|
| **First profile / no data** | All dimensions/Stability unknown; `stage=null`; show neutral Stage 1 base plus explicit "Not enough data yet." No zero scores, no inferred stage. |
| **One missing dimension** | That dimension is unknown; Aura and Stability are unknown; stage does not advance/regress. Last confirmed stage remains visible with a "not enough data" label in the relevant detail view. |
| **All dimensions missing** | Same as first-profile state; no numeric values. |
| **Rest week / ordinary coverage gap** | Affected dimension becomes unknown; do not convert missing days to zero. Retain the last confirmed stage/layers, mark the detail view "not enough data." A new stage cannot be confirmed without complete domain inputs. |
| **Imported/starter only** | Excluded from every D-06 input. Never seeds a first-profile avatar. UI may label imported context separately, but no stage/score is derived from it. |
| **Mixed manual + imported** | Use manual rows only. Imported rows are not an input segment for D-06 in v1.0. |
| **Target/plan change** | Recompute affected dimensions with current targets; no target history. Stage re-evaluates under normal hysteresis/cadence. If a target is removed, the affected dimension is unknown (no_target); retain the last confirmed visual under the missing-data rule. |
| **Explicit source edit/delete** | Invalidate `monkey_state` and affected dimension caches (ANALYTICS §3.1/8.6); recompute from remaining valid manual rows. If the composite can no longer be computed, clear confirmed `stage` to null and show the neutral base/not-enough-data state. Do not retain a stage whose evidence was removed. If enough valid rows remain, apply normal stage rules. |
| **Weight change** | No effect on any D-06 input or score. Weight is never an avatar reward (see §5). |
| **Deleted profile/target rows** | Invalidate and recompute; missing configuration does not create a score. |

`monkey_state` is a derived cache, not source evidence. If source rows or targets change, the
domain service recomputes; analytics/UI must never read a stale cache as authoritative.

### 2.6 M-AV-01 consumption

ANALYTICS §4.6 owns the metric shell; D-06 owns its values:

- **Primary value:** Zen Stability (0–100, 1 decimal), unit `domain_points`.
- **Components:** confirmed stage (1–5 or null), four base dimension scores, Zen Aura (the
  four-dimension balance), and status/reason for unknown components. The domain also exposes the
  hydration pillar internally; it may be included as an extra component if Data Analyst agrees,
  but no new metric ID is required.
- **Coverage mode:** authoritative. If no domain state exists, `empty` (reason `no_avatar_state`);
  if some dimensions/Stability are unknown, `insufficient_data` (reason `incomplete_dimensions`);
  if a confirmed state exists, `ready`. No baseline is required for this level state.
- **No recomputation:** M-AV-01 copies the domain state; it does not derive dimension formulas,
  geometric means, or stage thresholds. Widgets render domain levels/labels.

### 2.7 Schema implication (D-06)

**No schema migration is proposed for D-06.** Existing `monkey_state` fields can hold the state:

- `stage` = last confirmed stage (1–5) or null.
- `coat_quality` = Coat Luster; `posture_score` = Posture Lightness; `aura_level` = Zen Aura;
  `zen_stability` = Zen Stability (last confirmed/1-decimal values).
- `muscle_profile_json` = per-group coverage/profile detail, not the normalized dimension.
- `dimension_state_json` = canonical versioned JSON: schema version, as-of local date, rolling
  window, target snapshot, five dimension entries (`status`, `score`, `reason`), hydration,
  Aura, Stability, stage metadata (last evaluation/change local date), unknown reasons.
- `last_computed_at` = last successful computation.

Mental Vitality and Muscle Definition numeric values live in `dimension_state_json`; typed columns
are optional later, not required for P1.9/P2.4. A JSON example (synthetic):

```json
{
  "schema_version": 1,
  "as_of_local_date": "YYYY-MM-DD",
  "window": {"grain": "rolling-7", "start": "YYYY-MM-DD", "end": "YYYY-MM-DD"},
  "dimensions": {
    "muscle_definition": {"status": "known", "score": 75.0, "reason": null},
    "posture_lightness": {"status": "unknown", "score": null, "reason": "insufficient_coverage"},
    "coat_luster": {"status": "known", "score": 75.0, "reason": null},
    "mental_vitality": {"status": "known", "score": 75.0, "reason": null}
  },
  "hydration": {"status": "known", "score": 75.0, "reason": null},
  "zen_aura": {"status": "unknown", "score": null, "reason": "incomplete_dimensions"},
  "zen_stability": {"status": "unknown", "score": null, "reason": "incomplete_dimensions"},
  "stage": {"confirmed": null, "last_eval_local_date": null, "last_change_local_date": null}
}
```

The exact JSON key names are a domain contract to be fixed in P2.4/P2.10; the fields above are the
required semantics.

---

## 3. D-08 — Recovery-score normalization

### 3.1 Proposed formula

SPEC §5 sets the weights: **0.4 duration, 0.35 quality, 0.25 recovery feeling**. All components
are 0–100, then combined.

Let a night's sleep target range be `[target_min, target_max]` in minutes (current profile values;
both bounds required and valid: `target_min > 0`, `target_max >= target_min`). Let `duration` be
the validated elapsed duration in minutes.

```text
Duration D = 100 × min(1, duration / target_min, target_max / duration)
Quality  Q = 20 × quality_score            (1→20, 2→40, 3→60, 4→80, 5→100)
Feeling  F = 20 × recovery_feeling         (1→20, 2→40, 3→60, 4→80, 5→100)
Recovery R = 0.4 × D + 0.35 × Q + 0.25 × F
```

- Inside the target range D = 100; below/above it decays smoothly using the user's own bounds (no
  fixed 8-hour norm). The ratio form needs no extra tolerance parameter.
- `duration` uses stored `sleep_logs.duration_min` when present; otherwise derive elapsed minutes
  from the UTC `sleep_start`/`sleep_end` instants with one shared duration function, rounded
  half-up to the nearest minute. Require `0 < duration ≤ 1440`; otherwise the duration component
  is invalid.
- Quality and recovery feeling must both be 1–5. The 20–100 linear mapping keeps a valid rating
  above zero and avoids treating a self-report as a failure; the 0–100 alternative is in §7.
- **All three components are required** for a valid per-night recovery score. If duration,
  quality, recovery feeling, or a valid sleep target is missing/invalid, the night's recovery
  score is **null/unknown**; do not zero-fill or renormalize weights. M-SLP-02 then has fewer
  observed nights and applies its coverage gate.
- `sleep_logs.recovery_score` stores R rounded **half-up to 1 decimal**. M-SLP-02 consumes those
  values; its mean is also rounded half-up to 1 decimal.

### 3.2 Local night, wake date, and target changes

- A sleep record belongs to the local date on which sleep **ends** (wake date). Crossing midnight
  is one night; use `sleep_logs.local_night_date` (captured local wake date), never the onset date.
  Validate/derive it from the local date of `sleep_end` via the shared date service; do not subtract
  local wall-clock times for duration.
- If multiple sleep rows map to the same local night, M-SLP-02 counts one night, not multiple
  rows. Proposed deterministic choice: use the row with the latest `updatedAt`, tie highest id,
  and flag the duplicate; no double-counting.
- Target-range changes re-evaluate nightly scores using the **current** profile range at
  evaluation time. There is no target-history table (ANALYTICS §2.1). A cached
  `sleep_logs.recovery_score` is a domain cache; invalidate/recompute affected nights when the
  target changes, and do not silently keep a score computed against a removed target. If the target
  becomes missing/invalid, scores become null (`no_target`), not zero.
- Imported sleep rows are excluded from recovery scoring in v1.0.
- Deleted/edited sleep rows invalidate their recovery score and any M-SLP-02 cache; never retain
  a score for a deleted row.

### 3.3 M-SLP-02 consumption

- **Value:** arithmetic mean of valid per-night recovery scores over the rolling-7 local nights
  (wake dates), unit `domain_points`, 0–100, 1 decimal.
- **Components:** nights with a score, quality average (existing P1.10 definition).
- **Coverage:** calendar mode; expected local nights (7), observed nights with a valid sleep log
  and a domain recovery score; gate ratio ≥0.5 and observed ≥ ceil(0.5 × expected). This is exactly
  P1.10 §4.2. A night missing quality/feeling/target reduces observed, not the score.
- **Consumption:** read the domain recovery outputs; never recompute the 0.4/0.35/0.25 formula in
  analytics or widgets. Improvement sign up; no population comparison; no personal recovery target
  is invented.
- **D-07 independence:** the sleep-target coin trigger uses D-07's target-hit rule, not the
  recovery score. A recovery score does not award coins, streaks, or milestones.

### 3.4 Schema implication (D-08 recovery) — **required migration recommendation**

`lib/data/app_database.dart`'s `sleep_logs` has `quality_score` and `recovery_score` but **no
recovery-feeling field**. The SPEC §5 formula cannot be computed from schema v1 alone.

**Recommended separate migration (do not edit schema in P1.9):** add

```text
sleep_logs.recovery_feeling INTEGER NULL CHECK (recovery_feeling IS NULL OR recovery_feeling BETWEEN 1 AND 5)
```

Optionally add `CHECK (recovery_score IS NULL OR (recovery_score >= 0 AND recovery_score <= 100))`
and document that `recovery_score` is a domain cache. Until this field exists, D-08 recovery is
uncomputable and M-SLP-02 must show `insufficient_data` rather than inventing a value.

**Migration status (applied at schema v2):** `sleep_logs.recovery_feeling` (1–5, nullable) and the
`recovery_score` 0–100 CHECK are present in schema v2; the v1 -> v2 migration clears any
out-of-range v1 recovery cache to NULL before adding the check. `recovery_score` remains a D-08
domain cache. See [SCHEMA.md](SCHEMA.md) §4.

---

## 4. D-08 — Goals, periods, rollover, and completion

### 4.1 Proposed goal model

Supported goal types remain the schema's `habit`, `trend`, `balance`. A goal is a **level target**
for its current period. Proposed supported period types: **day, week, month** in `goals.period`
(`YYYY-MM-DD` local dates in `period_start`/`period_end`).

**Required migration recommendation (D-08 goals; separate from this document):** the v1 `goals`
table has no metric binding, recurrence, or lifecycle distinct from the `active` boolean. Add:

```text
goals.metric_key     TEXT NULL       -- P1.10 metric ID or D-06 domain key
goals.recurrence     TEXT NOT NULL DEFAULT 'once' CHECK (recurrence IN ('once','periodic'))
goals.status         TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','completed','archived'))
goals.completed_at   TEXT NULL       -- local completion date (YYYY-MM-DD)
```

Keep existing `active` as a mirror of `status='active'` for the existing index/back-compat.
Domain-enforce one active goal (below) and validate that active goals have a valid period,
period dates, positive target, and metric key. A goal with a missing/invalid metric key or period
is `insufficient_data` (`invalid_goal`), not a zero-progress goal.

**Migration status (applied at schema v2):** the four goal fields and the active/status mirror
CHECK are present in schema v2. Migrated v1 `active=0` rows become `archived` with a null
`completed_at`; migrated rows keep `metric_key` NULL until the goals domain validates them. The
one-active-goal rule remains a goals domain/repository invariant (no partial unique index in v2);
legacy v1 rows with multiple active goals are preserved by the migration and must be reconciled
by the domain. See [SCHEMA.md](SCHEMA.md) §4.

**Metric binding:**
- `habit`: a P1.10 count metric, e.g. `M-WRK-01`, `M-WRK-02`, `M-SLP-01`, `M-NUT-02`, `M-HYD-01`.
- `trend`: a D-06 dimension/Aura/Stability key or an approved P1.10 numeric level metric.
- `balance`: `zen_stability` (v1.0).
- v1.0 supports **at-least** targets only. At-most/reduction goals are deferred; do not infer a
  direction from free text or title.

### 4.2 Period boundaries and rollover

- **Day:** `period_start = period_end =` the local date.
- **Week:** Monday through Sunday local dates, using the D-07/P1.10 week rule.
- **Month:** first through last calendar day local dates.
- **Alignment on creation:** a goal created during a period uses the current natural period's
  start and end. It counts all qualifying manual logs with local dates in that period, including
  logs already present before the goal was created. This is intentional (goals are not economy
  rewards; no retroactive coins/milestones) and avoids a special partial-first-period shape. A
  `once` goal may therefore be completed immediately on creation if the current period already
  meets its target; this is a goal-state event only, not a reward.
- **Rollover:** when `today > period_end`:
  - `recurrence='periodic'`: evaluate the ended period as of `period_end`; advance
    `period_start`/`period_end` directly to the natural period containing today, reset the
    domain-computed current, and keep the goal active. Do not replay intermediate missed periods
    and do not create history records in v1.0. A missed period has no penalty, no carry-over, and
    no effect on D-07.
  - `recurrence='once'`: if the target was met by `period_end`, mark `completed`; otherwise mark
    `archived` (ended without completion). Set `active=false`.
  - If the app was not opened for several periods, advance directly to the current period; do not
    loop period-by-period.
- **Goal current as of period end:** the goals domain must evaluate using the historical window
  (habit count; trend/balance domain/metric value at that period end), not today's value, so late
  evaluation does not silently change an ended period. Historical evaluation uses the same
  metric/domain functions with an as-of local date.
- **Local-day boundaries:** all rollover/completion checks use the shared D-07 local-date service;
  no UTC re-projection and no background job. Captured source local dates remain authoritative if
  the device timezone changes.

### 4.3 Current, target, and progress

All goals use the domain-computed `current_value` and `target_value`; **progress = clamp(current /
target, 0, 1)** for a positive target. `current_value` is a cache of the domain computation, not
independent user evidence.

| Type | Target | Current | Notes |
|---|---|---|---|
| **Habit** | Count of qualifying units in the period (e.g., target-hit days) | P1.10 count value over the goal period, manual origin | Example: 5 hydration-target days in a week. Partial current period is labeled partial; no target proration. |
| **Trend** | Target level for a D-06 dimension/score or approved P1.10 level metric | Latest approved level at evaluation date (or at period end for rollover) | v1.0 trend is a level target on a trended metric. Baseline-relative delta goals are deferred (see §7). |
| **Balance** | Target Zen Stability level | Latest Zen Stability at evaluation date (or at period end) | Uses D-06 domain output; no separate recomputation. |

- If the underlying metric/domain state is unknown/insufficient, the goal's current/progress is
  unknown and M-GOAL-01 is `insufficient_data`; do not treat it as 0.
- Changing a goal's target re-evaluates progress immediately; no target history. A target ≤ 0 is
  invalid.
- A completed/archived goal is retained for history; a new active goal may then be created.
- Goals do not feed back into D-06 avatar scores. A trend/balance goal may **read** D-06 scores,
  but the avatar does not read goals.

### 4.4 Lifecycle, misses, and limits

- **Active:** `status='active'`, `active=true`, with a valid current period. **Recommendation:
  at most one active goal overall in v1.0** so M-GOAL-01's "active goal" is unambiguous. The
  alternative (one per type/metric) is in §7.
- **Completed:** a `once` goal whose target is met. Proposed: detect on evaluation while active,
  set `status='completed'`, `active=false`, and `completed_at` to the local completion date.
- **Archived:** the user stops an active goal, or a `once` goal reaches `period_end` without meeting
  target. `status='archived'`, `active=false`. User-initiated archive is allowed at any time.
- **Periodic misses:** a periodic goal is never auto-completed or archived by a missed period; it
  rolls to the next period with a fresh current. Per-period hit/miss history is not stored in
  v1.0 (metrics only read the active goal). If history is later required, add a separate
  `goal_periods` migration rather than overloading fields.
- **Source edits/deletes:** the goals domain recomputes the current period's current value from
  remaining manual rows; active goal progress is invalidated and recomputed. An already
  completed/archived goal is not silently reopened; the user can create a new goal. This
  preserves lifecycle intent and avoids retroactive status changes.
- **Imported rows:** never count toward goal current.

### 4.5 M-GOAL-01 consumption

- **Input:** the goals domain snapshot for the active goal: goal id, type, metric key, current,
  target, period type/start/end, progress ratio, status.
- **Value:** the domain progress ratio 0–1 (1 decimal/percent for display), unit `ratio`.
- **Components:** goal type, current, target, period; include the goal id/action reference to the
  `goals` row so the card can link to the goal.
- **Window:** active goal period, `start=period_start`, `end=min(today, period_end)`, with
  `partial: true` while today is before `period_end`; all local dates.
- **Coverage:** authoritative. No active goal → `insufficient_data` reason `no_goal`; invalid goal
  → `insufficient_data` reason `invalid_goal`; underlying metric/domain not evaluable →
  `insufficient_data` with that metric's reason. `M-GOAL-01` never rolls periods, computes current,
  or alters goal state; the goals domain owns all of that.
- `M-GOAL-01` does not award coins, streaks, or milestones.

### 4.6 Schema implication summary (D-08 goals)

Required migration fields are in §4.1 (metric key, recurrence, status, completion date). No
`goal_periods` table is required for v1.0. Optional additions for later: a partial unique index
for the one-active-goal rule, period-type checks, and a period-history table if the product later
needs past-period browsing.

---

## 5. D-08 — Body-weight trend arrow and range band

### 5.1 Data eligibility

- Only `weight_logs` rows with `origin='manual'`, a valid captured `local_date`, positive value,
  and valid `kg`/`lb` unit are eligible. Convert internally to kg using
  `1 lb = 0.45359237 kg`; never display a numeric value or unit value.
- Multiple readings on one local date: use the latest `occurredAt` (tie highest id) for trend/band
  so one day is not weighted twice; other same-day rows remain in the log.
- Imported/undated readings are excluded. Do not invent dates for them. The P1.7 aggregate has 10
  readings, all early/undated, direction-only: it cannot produce an arrow or band, and its
  aggregate "down" direction is not rendered as ↓. No starter/first-profile weight display is
  derived.
- Missing unit/unit inconsistency (e.g., a reading with no printed unit) is not guessed; exclude
  it. The P1.7 unit inconsistency remains unresolved and import remains inactive.

### 5.2 Trend arrow

Let `today` be the local date. Use a **28-local-day** window `[today-27, today]` split into:

- earlier half: `[today-27, today-14]`
- recent half: `[today-13, today]`

Require at least **3 distinct eligible dated readings**, at least **1 reading in each half**, and
the earliest-to-latest reading span ≥ **14 days**. Let `E` = median of earlier-half readings and
`R` = median of recent-half readings (kg). Proposed direction:

```text
down ↓    if R < E × 0.99
up ↑      if R > E × 1.01
steady →  otherwise
```

The ±1% band is a noise guard, not a health threshold; it is not shown as a number. If the minimum
data is not met, show no arrow and a neutral "not enough dated readings" label. No rate of change,
goal, BMI, population comparison, or medical interpretation is displayed or implied. The arrow is
recomputed from current manual rows on read/edit/delete; there is no cached stale arrow.

### 5.3 Range band

Use a **90-local-day** personal reference window `[today-89, today]`, with the latest eligible
reading within the last 14 local days. Require at least **3 distinct eligible dated readings** in
the window and an earliest-to-latest span ≥ **14 days**. Sort values and compute the 25th and
75th percentile with linear interpolation (`index = (n-1) × p`), giving `Q1` and `Q3`.

| Latest reading vs personal reference | Label | Proposed color token |
|---|---|---|
| **< Q1** | "Below your recent range" | `clay` (warm accent) |
| **Q1–Q3 inclusive** | "Within your recent range" | `info` (neutral informational) |
| **> Q3** | "Above your recent range" | `clay` (warm accent) |

- Labels and band always appear together; color is never the only cue. Do not use `success`,
  `error`, red/green, "healthy/unhealthy," or any weight-goal language. Both outside directions use
  the same non-judgmental clay token so neither "up" nor "down" is coded as success.
- This is a **personal recent range**, not a clinical/BMI band and not a target. If the minimum
  data or recency rule is not met, show no band and "not enough dated readings."
- If the arrow is available, the band is normally available too; each still has its own
  data-sufficiency label. There is no weight goal, rate, trend-to-goal, or weight-based avatar
  input.

### 5.4 Display constraints and D-07

- Never display decimal body weight, an exact weight value, or a numeric rate. Show only the arrow
  (↑/↓/→), a neutral text label, and the range-band label (plus optional "last updated" date).
  **Phase 6 owner-directed exception (D-54):** the Progress > Body self-tracking tab may display
  the local weight and derived lean mass values it records (one decimal). All other surfaces and
  all avatar/economy/goal paths remain numeric-body-weight-free.
- The avatar must **not** reward weight loss: no weight value/direction/band enters any D-06
  dimension, Aura, Stability, stage, goal default, coin, streak, or milestone. The display exists
  only for body-respectful trend context.
- Weight is **not** a supported goal metric in v1.0. D-07 creates no weight reward; no weight
  change earns coins, streaks, or milestones.
- `weight_logs` schema already has `local_date`, `weight_value`, `weight_unit`, `origin`, and
  timestamps; **no migration is required for D-08 weight display**.

---

## 6. D-07 and cross-metric consistency

D-07 is confirmed in [ECONOMY.md](ECONOMY.md) and is not reopened. This proposal adds no economy
trigger and changes no ledger/streak/milestone rule.

- **No retroactive rewards:** imported/starter history never creates ledger entries, streaks, or
  milestones. D-06/D-08 exclude imported rows from avatar, recovery, goals, and weight display.
  No historical coin/milestone is inferred from the P1.7 profile.
- **Sleep target coin (+10):** D-07's target-hit rule, not the D-08 recovery score. Recovery is
  for M-SLP-02 and the Mental Vitality dimension only.
- **Meal ≥3 colors coin (+5):** the D-07 meal trigger, not Coat Luster. Coat Luster consumes
  nutrition metrics but awards nothing.
- **Workout rewards (10/20/30), weekly attendance, blind-spot bonus:** unchanged; avatar stage and
  D-06 scores do not alter them and do not earn rewards.
- **Goals:** no coins/streaks/milestones in v1.0. Goal completion is a goals-domain state only.
- **Weight:** no coins/streaks/milestones, no weight goal.

**Consumers of the proposed domain outputs:**

| Metric | Domain source | Proposed consumption | No-recompute rule |
|---|---|---|---|
| `M-AV-01` | Avatar domain (`monkey_state`) | Primary = Zen Stability; components = stage, five dimensions, Aura; display state from domain state | Analytics copies; widgets render; no D-06 math in analytics/widgets |
| `M-SLP-02` | Recovery domain (`sleep_logs.recovery_score` / domain service) | Mean of valid nightly scores over rolling-7 wake dates; 1 decimal; calendar coverage | Never recompute 0.4/0.35/0.25 in analytics/widgets |
| `M-GOAL-01` | Goals domain (`goals`) | Progress ratio, components, active goal period; authoritative coverage | Analytics does not roll over or compute goal current |
| Body weight | Weight display rule | Not an analytics metric (ANALYTICS §5.1/§10); UI-only arrow/band | No insight metric, no goal, no avatar input |

Source edits/deletes, target/profile changes, and weight edits invalidate the affected caches
(ANALYTICS §8.6). An insight may never reference a deleted row. The avatar, recovery, goals, and
weight display must each recompute from remaining valid manual rows; missing coverage remains
`insufficient_data`/unknown, not zero.

---

## 7. Decision table (recommended values and alternatives)

| ID | Decision | Proposed recommendation | Alternatives / risks if amended |
|---|---|---|---|
| **D-06.1** | Score scale and normalization | 0–100 per dimension; P1.10 current rolling-7 values; 1 decimal | 0–5 ordinal is simpler but loses granularity and conflicts with M-AV-01 scale needs. |
| **D-06.2** | Muscle Definition | 50% strength frequency vs plan/default target + 50% 24-group coverage | Use M-WRK-04 volume instead: load/equipment gaps, bodybuilder framing, missing data; not recommended. |
| **D-06.3** | Posture Lightness | Cardio minutes vs 90-min product default; **body weight excluded** | Direction-blind weight stability input: still risks weight pressure and has undated P1.7 data; not recommended. |
| **D-06.4** | Coat Luster | 50% mean color variety / 3 + 50% share of meals with ≥3 colors | Add ultra-processed share: more missing inputs and moralizing risk; nutritional-quality metrics remain available separately. |
| **D-06.5** | Mental Vitality | 60% M-SLP-02 recovery + 40% sleep target-hit rate among logged nights | Recovery only: simpler but ignores duration/target-hit; target-hit only: loses quality/feeling. |
| **D-06.6** | Aura vs Stability | Aura = GM of four visual dims; Stability = GM of exercise (Muscle+Posture), Coat, Mental, Hydration; Stage from Stability | Aura = arithmetic mean hides a low dimension; Stability = Aura only excludes water and makes the two identical. |
| **D-06.7** | Stage thresholds | 20/40/60/80 with ±2 hysteresis; initial confirmation uses bands; one step/day | Higher thresholds delay Stage 5; no hysteresis/or two-day persistence risks flicker or slows feedback. |
| **D-06.8** | Unknown data | Null/unknown; Aura/Stability unknown if any required input unknown; stage retained on ordinary gaps; deleted evidence clears stage | Zero-fill is forbidden by D-06; scoring partial composites risks false precision. |
| **D-06.9** | First profile/imports | Neutral Stage 1 base + "not enough data"; no confirmed stage; imported excluded | Hide avatar until data: calm but loses the companion/home anchor; seed from starter: violates no-retroactive/unknown rules. |
| **D-06.10** | Schema | No D-06 migration; use `monkey_state` + versioned `dimension_state_json` | Add typed Muscle/Mental columns: optional later for queries; not required now. |
| **D-08.1** | Duration normalization | `100 × min(1, duration/min, max/duration)` against personal range; both bounds required | Linear tolerance band needs a new parameter and can be harsher; single-bound target as point target changes semantics. |
| **D-08.2** | 1–5 mapping | `20 × rating` (20/40/60/80/100) | `(rating-1)/4 × 100` uses full 0–100 but maps a valid 1 to zero; risk of punitive feel. |
| **D-08.3** | Weights, rounding | SPEC 0.4/0.35/0.25; all three components required; 1 decimal half-up | Partial renormalization creates weights not approved by SPEC and false precision; missing = unknown is safer. |
| **D-08.4** | Target changes | Recompute nightly recovery with current target; no target history | Freeze at log time: conflicts with ANALYTICS target-change rule and makes M-SLP-01/02 inconsistent. |
| **D-08.5** | Sleep schema | Add `recovery_feeling` 1–5 (required migration) and optional 0–100 score check | Using `quality_score` for both loses the distinct SPEC field; JSON-only workaround has no column and weak validation. |
| **D-08.6** | Goal periods | Day/week/month; aligned to current natural period; week Mon–Sun; local dates | Partial first period starting at creation avoids counting prior logs but breaks natural boundaries and adds partial-target UX. |
| **D-08.7** | Rollover/misses | Periodic auto-advance to current period, reset current, no replay/history; once completes on hit or archives on miss | Persist every missed period: needs a history table; break periodic goals on miss: punitive and not requested. |
| **D-08.8** | Goal progress | `clamp(current/target, 0, 1)` for all types; habit count; trend/balance level targets | Baseline-relative trend progress: more meaningful trend but needs baseline state, `no_baseline`, and richer goal fields; defer. |
| **D-08.9** | Goal lifecycle/limits | One active goal overall; active/completed/archived; periodic stays active until archived | One per type/metric allows multiple goals but M-GOAL-01 is singular; needs multi-insight selection rules. |
| **D-08.10** | Goal schema | Add `metric_key`, `recurrence`, `status`, `completed_at` | Using `title`/`unit` as metric key is fragile and unlocalizable; manual-only goals defeat F-013/M-GOAL-01. |
| **D-08.11** | Weight arrow | 28-day window, ≥3 readings, 1 in each 14-day half, ≥14-day span, ±1% median band | Earliest-vs-latest only is noisier; fixed-kg threshold depends on body size/units; longer window reacts slower. |
| **D-08.12** | Weight range band | Personal Q1–Q3 from 90 days, ≥3 readings, latest in 14 days; neutral/clay labels; no clinical bands | Fixed weight categories require medical/population thresholds; no band at all removes requested context. |
| **D-08.13** | Imported/undated weight | Excluded; no arrow/band; no direction from P1.7 aggregate | Showing historical direction would require dates and would invite weight judgment; not recommended. |
| **D-08.14** | Weight goals/avatar | No weight goal, rate, or avatar input; no weight-loss reward | Weight-loss goal would conflict with body-respect rules and D-07 no-retroactive scope. |

---

## 8. Suggested deterministic test cases

Use synthetic fixtures only; no personal profile rows or weight values. All expected states below
are accepted P1.9 expectations (D-06/D-08 confirmed 2026-12-30).

### D-06 / avatar

1. **Complete balance:** all four base dims 75.0 and hydration 75.0 → Aura 75.0, Stability 75.0,
   initial stage 4 (band 60–79.9). Geometric-mean implementation uses the rounded 1-decimal
   values.
2. **One missing dimension:** Muscle 80, Posture 80, Coat 80, Mental unknown → Aura unknown,
   Stability unknown, stage unchanged (or null if never confirmed); no zero-filled mean.
3. **All missing:** no manual rows → all dimensions/Aura/Stability unknown; `stage=null`; UI
   Stage 1 base + "not enough data"; M-AV-01 `empty`.
4. **Rest/missing week:** previously confirmed stage 3; rolling-7 has no strength sessions →
   Muscle unknown, stage remains 3, detail says not enough data; no score of 0.
5. **Plateau/hysteresis:** confirmed stage 3; Stability 59.9 holds 3; 62.0 promotes to 4; 61.0
   holds 4; at stage 4, 57.9 demotes to 3 and 58.0 holds 4. Initial confirmation at 59.9 uses the
   band table (stage 3).
6. **One step per day:** Stability jumps from stage 1 to a level above stage 4 entry; only one
   stage step is applied on that local day; next evaluation may advance one more.
7. **Geometric balance:** dimensions `[100,100,100,25]` → Aura 70.7 (not arithmetic 81.25); shows
   high dimensions cannot hide a low one.
8. **Hydration missing:** all four base dims known, no water target/data → Aura known, Stability
   unknown, stage retained; no zero hydration.
9. **Target change:** sleep target range changes → recovery scores and Mental re-evaluate; stage
   uses hysteresis/cadence; no target-history rows.
10. **Deleted evidence:** delete the only workout rows supporting Muscle → muscle cache invalidated;
    if composite becomes unknown, confirmed stage clears to null and UI shows neutral base; no
    stage remains based on deleted rows. Edited rows follow the same invalidation.
11. **Imported-only history:** only imported/starter rows (including P1.7 weight aggregate) → all
    D-06 inputs unknown; no first-profile avatar stage; no coins.
12. **Target/profile removal:** remove a target → affected dimension unknown (`no_target`), last
    confirmed visual may remain with not-enough-data label; no score recomputed with a default.
13. **Avatar constraint:** rendered avatar has no numeric score/stage number/diagnosis; all status
    text is available outside the asset; no new stages/assets.

### D-08 recovery

14. **In-range night:** target 7–9h, duration 8h, quality 3, feeling 3 → D=100, Q=60, F=60,
    R=76.0.
15. **Below-target night:** target 7–9h, duration 6h, quality 4, feeling 4 → D=85.7, Q=80,
    F=80, R=82.3 after half-up 1-decimal rounding.
16. **Above-target night:** target 7–9h, duration 10h, quality 3, feeling 3 → D=90, Q=60, F=60,
    R=72.0.
17. **Missing quality/feeling:** any one of duration, quality, feeling, or target missing →
    recovery null; night excluded; M-SLP-02 coverage drops; no zero-weight fill.
18. **No target:** both sleep bounds absent or invalid → recovery null (`no_target`); M-SLP-02
    `insufficient_data`; no fixed 8h default.
19. **Wake-date night:** sleep crossing midnight counts once on the wake local date; duration is
    elapsed UTC time; a DST transition does not create two nights.
20. **Target change recompute:** changing sleep range recomputes affected nights/current/baseline;
    M-SLP-01 and M-SLP-02 both reflect the new target; no target history.
21. **M-SLP-02 mean:** four valid nights of seven, mean of stored 1-decimal scores rounded half-up
    to 1 decimal; gate 4/7 passes; three valid nights fails (`insufficient_data`), not zero.
22. **Imported sleep:** imported sleep rows do not produce recovery scores or M-SLP-02 coverage.
23. **Migration absence:** if `recovery_feeling` is unavailable, recovery/M-SLP-02 report
    `insufficient_data`; no proxy field is used.

### D-08 goals / weight

24. **Weekly habit:** water-target 5 days, period Mon–Sun; 3 logged target days by mid-period →
    progress 0.6, partial label; at rollover target met/missed is evaluated; periodic goal advances
    to the current Monday–Sunday period with current reset.
25. **Skipped periods:** periodic goal not opened for three periods → on next open it advances
    directly to the period containing today; no replay/history; current is recomputed.
26. **Once goal:** target reached → `completed`, `active=false`, no rollover; period ends without
    target → `archived`; user archive also works.
27. **Goal local boundary:** Sunday 23:59 local vs Monday 00:00 local determines period; UTC times
    are not re-projected; week starts Monday.
28. **Trend/balance goal:** level target 60, current 30 → progress 0.5; current 60+ → 1.0;
    unknown domain state → insufficient_data; no baseline is invented.
29. **Goal metric coverage:** underlying metric below its P1.10 gate → M-GOAL-01
    `insufficient_data`, never 0 progress.
30. **Goal limits:** creating a second active goal is rejected while one is active; a completed or
    archived goal frees the slot; no active goal → M-GOAL-01 `insufficient_data` reason `no_goal`.
31. **Weight arrow:** 3+ eligible readings spanning 14 days with readings in both 14-day halves;
    recent median above/below/within ±1% of earlier median → ↑ / ↓ / →; fewer readings or no
    earlier-half reading → no arrow. No weight value is displayed.
32. **Weight band:** 3+ readings over 90 days, latest within 14 days, latest below/inside/above
    Q1–Q3 → below/within/above label with paired color; insufficient data → no band.
33. **P1.7 import:** the 10 undated/direction-only readings produce no arrow and no band; the
    aggregate "down" direction is not rendered as ↓.
34. **Weight neutrality:** changing only weight direction/band leaves every D-06 dimension, Aura,
    Stability, stage, goal progress, coin balance, and streak unchanged.
35. **Weight deletion/edit:** deleting/editing the latest reading recomputes arrow/band immediately;
    no stale arrow and no numeric value.

### Cross-contract

36. **Domain-consumption checks:** M-AV-01, M-SLP-02, and M-GOAL-01 values/coverage equal the
    domain outputs in fixtures; no duplicate formula exists in analytics/widgets.
37. **No retroactive economy:** imported/starter fixtures produce zero D-07 ledger entries,
    streaks, and milestones; D-06/D-08 exclude imported rows and do not alter D-07.

---

## 9. Questions resolved by the Approver (2026-12-30)

All five were resolved as recommended by the Approver when P1.9 was accepted and merged as
`cc4f519`; the answers are confirmed decisions.

1. **Stage feel:** accept the 20/40/60/80 bands, ±2 hysteresis, initial band assignment, and
   one-step-per-day cadence? Alternatively prefer faster transitions or two-consecutive-day
   confirmation.
2. **Posture target:** accept the 90-minutes-per-rolling-7-days product default for cardio, or
   should Posture Lightness remain unknown until a personal movement target exists (which would
   require a new profile field/migration)?
3. **Goals:** confirm one active goal overall (vs one per type/metric), natural-period alignment
   that counts logs earlier in the current period, and periodic goals that auto-advance without
   per-period history.
4. **Recovery:** confirm all three components are required for a valid nightly score and the
   1–5 → 20–100 mapping; confirm both sleep target bounds are required (vs treating a single bound
   as a point target).
5. **Weight display:** accept the personal 90-day IQR range band and ±1% median trend guard, and
   confirm that v1.0 has no weight goal, weight rate, or weight/avatar reward.

**Data Analyst/Infra confirmations (not product choices):**

- Confirm P1.10 M-NUT-01/M-NUT-02 can expose the color-tagged-meal count/share needed for Coat
  Luster without treating empty-color meals as zero.
- Confirmed: the `sleep_logs.recovery_feeling` migration and the `goals` lifecycle/metric-key
  migration are accepted and applied at schema v2 (merged as `3f3fce4`) before P2.3/P2.8.
- Confirm that D-06/P2.4 can read current P1.10 metric values at an as-of local date for goal
  rollover evaluation.

---

## 10. Out of scope for this proposal

- No production code, schema, migration, asset, or test changes; no runtime import or F-014
  activation (D-09 inactive).
- No new economy reward, ledger, streak, or milestone rule; D-07 stays as approved.
- No weight goal, weight-rate target, BMI/clinical weight bands, calorie conversion, or weight-loss
  avatar reward.
- No at-most/reduction goals, baseline-relative delta goals, goal-period history table, or
  target-history table in v1.0.
- No diagnosis, treatment, population comparison, causal claim, or medical inference from any
  score, goal, recovery value, or weight trend.

**Status:** §7–§9 were accepted on 2026-12-30; P1.9 merged as `cc4f519`, and the two accepted
schema migrations are applied at schema v2 (merged as `3f3fce4`). Production recovery/goals
services remain P2 work.

# Profile Analysis — Aggregate Baseline Trend Report (P1.7)

**Status:** Phase 1 P1.7 accepted 2026-12-30 (merged `cc4f519`) — aggregate-only planning evidence. Not a production import, runtime seed, analytics insight, or medical assessment.

**Owner:** Data Analyst; Design review (D-20).

**Feature:** F-015 (P1.7 profile analysis). F-014 remains inactive (D-09).

**Date:** 2026-12-30 (America/Mexico_City).

**Sources:** [`assets/data/starter_profile.json`](../assets/data/starter_profile.json) (approved public starter, D-39), [`docs/PROFILE_EXTRACT.md`](PROFILE_EXTRACT.md), [`docs/ANALYTICS.md`](ANALYTICS.md), [`docs/MUSCLE_TAXONOMY.md`](MUSCLE_TAXONOMY.md), [`assets/data/exercise_muscles.json`](../assets/data/exercise_muscles.json), and decisions D-09/D-20/D-21/D-42.

> **Privacy and scope:** This report contains aggregate counts and ratios only. It does not reproduce
> raw journal lines, session entries, the cover image, or exact/decimal body-weight values. The raw
> PDF and private profile files are local-only and were not accessed for this report. No runtime
> import seed was produced, and no production code, schema, asset, or test was changed.

---

## 1. Source, method, and privacy limits

### 1.1 What is being analyzed

- **Primary source:** the public starter mapping in `assets/data/starter_profile.json`. It contains
  **85 date-stamped sessions**, **239 undated early lines**, and **18 inferred early sessions** that
  regroup those same 239 lines; the inferred sessions are not additional source records.
- **Reference mapping:** `assets/data/exercise_muscles.json` (897 exercises, 24 groups, 63 regions;
  `founden-bot/muscle-map` tag `1.2.2`) and the canonical group names in
  [`MUSCLE_TAXONOMY.md`](MUSCLE_TAXONOMY.md). The starter's group IDs are reference-mapping data,
  not P1.12 evidence claims.
- **Units of analysis:** date-stamped session headings; line kinds; session-level muscle-group
  presence; public `kind`/`tags` fields and explicit minute tokens in the public `raw` field; and
  the starter's aggregate metadata.
- **Accepted contracts:** P1.7 (PLAN), D-09 (no runtime import), D-20 (Data Analyst owner), D-21
  (sets/reps/load schema direction), D-42 (early date inference), and ANALYTICS v1.0 window/local-day,
  coverage, and metric definitions.

### 1.2 Privacy and access limits

- The raw PDF, private profile files, and private account/device data remain local-only and are not
  inputs to this report.
- Only aggregate starter fields are reported. No raw exercise lines, no session entry lists, and no
  personal measurements are reproduced.
- Body weight is reported as **reading count and direction only**. Per DESIGN §4.7 and SPEC, the app
  never displays decimal body weight; body weight appears only as trend arrow/range band and is not
  an ANALYTICS metric.
- The starter is a **provisional mapping**, not final P1.7/P1.12 import data. This report is a spike
  input, not a seed and not a runtime history import (D-09).

### 1.3 Analysis limits

- The source records **no year**; 2026 is inferred. The early section has **no recorded dates**.
- Dates are day-resolution only; there are no timestamps or timezone fields to support local-day
  conversion. Month buckets here use the starter's date string; they are not UTC re-projections.
- There is no structured cardio duration, no strength-session duration, no RPE, no rest-day log,
  no calorie data, and no food/color, sleep, or water data.
- This single-sided extract has no current window and no prior equal-length window. It does not
  define an ANALYTICS baseline or apply calendar/records coverage gates; it is descriptive baseline
  evidence for P1.9 and the analytics work.
- The raw PDF was not re-opened to verify the starter. The 85-versus-84 reconciliation is therefore
  a reconciliation of the public starter and the extraction notes, not a new PDF extraction.

---

## 2. Reconciliation: 85 dated sessions, 84 preliminary, and early inference

### 2.1 Date-stamped session count

| Check | Result | Confidence |
|---|---|---|
| Date-stamped session objects in the public starter | **85** | High for what the starter contains; not a new PDF verification |
| Distinct recorded dates among those 85 | **85** (no duplicate dates) | High |
| Preliminary aggregate note | **84** | Earlier pass |
| Difference | **+1** | Reconciled below |
| Attribution of the extra heading | The earlier pass missed a date heading with a `del` variant and a month typo, per [PROFILE_EXTRACT.md](PROFILE_EXTRACT.md) §2 | Medium; source confirmation remains local/Approver work |
| Count scope | Excludes the undated early section and all inferred dates | High |

The 85 count is the count of date-stamped sessions in the public starter. It is the baseline count
used in this report; the preliminary 84 is retained only as reconciliation provenance. The 85 do
not include the 239 undated lines or the 18 inferred early sessions.

**Cadence.** The dated range is June 23–December 28, 2026 (year inferred), spanning **189 days /
27.0 weeks**: **85 ÷ 27.0 = 3.15 dated sessions per week**. Across 28 Monday–Sunday weeks touched
by the range, the weekly counts are 0 (2 weeks), 1 (1), 2 (6), 3 (8), 4 (8), 5 (2), and 6 (1); the
median is **3** sessions per week. The data therefore support **roughly three dated sessions per
week**, not a two-sessions-per-week cadence. Weekly counts are descriptive only: they depend on the
inferred year and do not prove a planned schedule.

### 2.2 Year inference and weekday audit

The source year is not recorded. **2026 is inferred** from weekday alignment under D-42: the
approved basis is **78 of 80 weekday-labelled headings aligned with 2026, with two inconsistent
labels**. The two conflicts are both Monday labels in August 2026 that do not match the 2026
calendar. The year inference is **not** a source fact and must not be treated as recorded history.

> **P1.7 audit note:** A permissive recount of the public starter's `heading` text finds **83**
> headings carrying a weekday-like token: **81 align** with 2026 and the **same two** conflict;
> two headings use month-name text rather than a weekday. The three additional counted labels are
> typo/full-word forms; excluding three such labels reproduces the D-42 **80-heading** denominator
> (**78 align, two conflict**). This does not change the 2026 conclusion or the two inconsistencies,
> but the counting rule should be pinned in P1.9/Analytics before any rule depends on the exact
> label count.

### 2.3 Inferred early section and undated provenance

The 239 undated early lines were grouped in source order into **18 inferred sessions** dated
**May 12–June 20, 2026** on a **three-sessions-per-week Tuesday/Thursday/Saturday cadence**
(9 inferred sessions in May, 9 in June; 6 each of Tuesday, Thursday, and Saturday). Confidence is
**low**. There is no recorded date, session marker, timezone, or source year for these lines. The
original 239 lines remain in `undated_entries`; the `inferred_sessions` array is a regrouping of
the same 239 lines (verified: 239 flattened entries, same identity fields), not extra history.

- The 18 inferred early sessions are **held apart** from the 85 dated sessions. Do not add them to
  the dated count; any combined total would mix recorded date headings with low-confidence guesses.
- The 239 undated lines are retained **for provenance only** and are not reproduced in this report.
- If the Approver confirms the year/date range, these guesses should be replaced with source
  values or explicitly discarded. Until then they are labelled estimates (D-42).

---

## 3. Evidence classes

| Class | What this report treats as this class | Confidence / use |
|---|---|---|
| **Source fact** | 85 date-stamped session objects; 85 distinct dates; 239 undated lines; line kinds; group fields; `top_groups`; body-weight reading count and direction metadata | High for what the public starter contains; not a new PDF audit |
| **Inferred** | Year 2026; inferred early dates May 12–June 20; the 3-session/week early cadence; month attribution of early lines | Medium for the year; **low** for early dates |
| **Parsed estimate** | Sets/reps/load counts parsed from starter fields; explicit minute-token cardio classification; group-level presence derived from the reference mapping | Low–medium; not production metrics and not measured training volume |
| **Unknown** | Recorded year; early dates; structured cardio duration; strength duration; RPE; calories; food/color, sleep, water; weight measurement dates/conditions; canonical exercise identity for most lines; target/supporting split | Must remain unknown / not-enough-data; D-06 was confirmed after this report (see [SCORING.md](SCORING.md)) |

---

## 4. Monthly session frequency (dated sessions)

Month buckets use the recorded/inferred calendar date in the starter. June and December are partial
coverage at the ends of the dated range; July–November are full calendar months. The per-week
column is arithmetic context only (sessions ÷ days covered × 7), not an analytics metric.

| Month (2026, inferred) | Dated sessions | Coverage | Approx. sessions/week | Caveat |
|---|---:|---|---:|---|
| June | **2** | Jun 23–30 (8 days) | 1.8 | Partial: first dated session is in the final week |
| July | **13** | Full month (31 days) | 2.9 | Full calendar month |
| August | **15** | Full month (31 days) | 3.4 | Full calendar month |
| September | **12** | Full month (30 days) | 2.8 | Full calendar month |
| October | **12** | Full month (31 days) | 2.7 | Full calendar month |
| November | **12** | Full month (30 days) | 2.8 | Full calendar month |
| December | **19** | Dec 1–28 (28 days) | 4.8 | Dated records end December 28; not a full 31-day month |
| **Total** | **85** | **Jun 23–Dec 28 (189 days)** | **3.1** | 27.0-week inclusive span |

- Month counts are **not** comparable frequency rates for the partial June and December windows.
- All month attribution inherits the **year inference**. If the source year is not 2026, the
  calendar months and weekday alignment require re-bucketing.
- The December count is the highest monthly count in the dated range. That is a descriptive
  observation, not a claim about causation, program adherence, or health.
- No individual session dates or entries are listed here.

### 4.1 Inferred early sessions — separate, low confidence

| Month (2026, inferred) | Inferred early sessions | Date window | Confidence |
|---|---:|---|---|
| May | 9 | May 12–30 | Low; all dates guessed |
| June | 9 | Jun 1–20 | Low; all dates guessed |
| **Total** | **18** | **May 12–Jun 20** | **Low** |

These 18 are **not** added to the 85 dated sessions. Their month counts are shown only to make the
inference auditable; they are not source-recorded monthly frequency. The inferred grouping cadence
is three sessions per scheduling week (Tuesday/Thursday/Saturday), which is an assumption, not an
observed schedule; the 18 sessions span six such scheduling weeks and a 40-day calendar window.

---

## 5. Category and 24-muscle-group coverage

**Approximation:** group coverage below is **presence** in a dated session's mapped exercise lines.
It is not sets, reps, load, volume, activation, muscle size, recovery, or a medical assessment. The
starter collapses target/supporting roles and contribution levels into a group list, so a session
counts once per group if any listed exercise maps to it. No balance or “weak group” conclusion is
supported.

### 5.1 Line categories

| Line kind | Dated lines | Share of 1,062 dated lines | Inferred early lines | Share of 239 early lines |
|---|---:|---:|---:|---:|
| `exercise` (group-mapped) | **772** | 72.7% | **185** | 77.4% |
| `header` | 151 | 14.2% | 26 | 10.9% |
| `note` | 110 | 10.4% | 16 | 6.7% |
| `cardio` | 28 | 2.6% | 12 | 5.0% |
| `mobility` | 1 | 0.1% | 0 | 0.0% |
| **Total** | **1,062** | **100%** | **239** | **100%** |

- All 85 dated sessions contain at least one `exercise` line. **57** sessions have no cardio line;
  **28** sessions include cardio; no session is cardio-only. One mixed cardio/strength session also
  has the single `mobility` line.
- Headers, notes, cardio, and mobility lines are not mapped to muscle groups. They are structure or
  other activity lines, not strength coverage.
- The 239 early lines mirror the 239 undated provenance lines; they are not additional history.

### 5.2 24-group session coverage

The starter's `top_groups` array was recomputed from the dated sessions as the number of sessions
with at least one entry listing the group. The recomputation matches all 19 present group counts
(the starter's tie ordering of abs/obliques differs). **19 of 24 canonical groups appear**; **5 do
not appear**.

| Group | Sessions (of 85) | Share | Group | Sessions (of 85) | Share |
|---|---:|---:|---|---:|---:|
| `core` (Core) | 79 | 92.9% | `hamstrings` (Hamstrings) | 40 | 47.1% |
| `forearms` (Forearms) | 77 | 90.6% | `quadriceps` (Quadriceps) | 40 | 47.1% |
| `trapezius` (Trapezius) | 76 | 89.4% | `calves` (Calves) | 26 | 30.6% |
| `abs` (Abdominals) | 65 | 76.5% | `adductors` (Adductors) | 17 | 20.0% |
| `obliques` (Obliques) | 65 | 76.5% | `abductors` (Hip abductors) | 14 | 16.5% |
| `biceps` (Biceps) | 61 | 71.8% | `neck` (Neck) | 13 | 15.3% |
| `glutes` (Glutes) | 59 | 69.4% | `hip-flexors` (Hip flexors) | 3 | 3.5% |
| `deltoids` (Shoulders) | 56 | 65.9% | `ribs` (Ribs) | 0 | 0.0% |
| `lower-back` (Lower back) | 54 | 63.5% | `rotator-cuff` (Rotator cuff) | 0 | 0.0% |
| `upper-back` (Upper back) | 52 | 61.2% | `serratus` (Serratus) | 0 | 0.0% |
| `triceps` (Triceps) | 50 | 58.8% | `shins` (Shins) | 0 | 0.0% |
| `chest` (Chest) | 41 | 48.2% | `tendons` (Tendons) | 0 | 0.0% |

- **Top observed presence:** core, forearms, trapezius, abs, and obliques.
- **Lowest observed presence:** hip-flexors, neck, abductors, adductors, and calves.
- **Absent from dated sessions:** ribs, rotator-cuff, serratus, shins, and tendons.

“Top” and “lowest” here mean session presence, not training importance, weakness, or medical status.
Because supporting groups are counted with target groups, presence is broad; it cannot show whether a
group received meaningful volume.

The inferred early section covers 18 groups: all of the dated groups except `hip-flexors`, and it
does not add any of the five absent groups. It remains low-confidence and is not merged into the
table.

### 5.3 Mapping gaps and unresolved vocabulary

- **Group mapping:** every dated `exercise` line has a non-empty group list (772 of 772); every early
  `exercise` line does too (185 of 185). Across dated plus inferred early, **957 group-mapped
  exercise lines**; no group-level “unmapped exercise” line was found. The gap is at the **canonical
  exercise identity** level: only **26 of 772 dated** (3.4%) and **11 of 185 early** (5.9%) exercise
  lines carry `canonical_id`; **37 of 957 (3.9%)** overall. One additional dated `note` line carries
  a `canonical_id` field and is excluded from exercise counts.
- **Vocabulary:** the 772 dated exercise lines use **401 distinct raw exercise labels**. Typos,
  synonyms, machine-specific names, and combined names noted in PROFILE_EXTRACT §4 require a
  controlled canonical-exercise pass before production identity/volume claims.
- **Weighting/role loss:** the starter exposes group IDs only; target/supporting roles and the
  reference map's 100/60/30 contribution levels are not preserved in these group lists. Region-level
  coverage (63 regions) is therefore not auditable from the starter.
- **Body-map layer gap:** the reference map notes that `lower-back`, `serratus`, and `ribs` have no
  direct body-map layer yet. `lower-back` appears in sessions; `serratus` and `ribs` are among the
  five absent groups. This is a P1.2/P1.12 visualization gap, not a change to the 24-group
  denominator.
- **Early tag/kind conflict:** one inferred early line is `kind: exercise` but is tagged `cardio`;
  all 28 dated cardio lines are consistently `kind: cardio` and tagged `cardio`.
- **Blank names:** no exercise line lacks a name; six dated note lines lack a name, and one early
  note line lacks a name.

---

## 6. Cardio composition

### 6.1 Reproducible rule

1. A dated session counts as **cardio** if at least one line has `kind == "cardio"` **or** has
   `"cardio"` in `tags`. All 28 dated cardio sessions have one such line; all 28 dated lines are
   `kind: cardio` and tagged `cardio`.
2. A cardio line is **short 10-minute** if its public `raw` text matches the explicit minute token
   `\b10\s*(min|mins|minute|minutes|minutos?)\b` (case-insensitive).
3. A cardio line is **longer explicit** if its public `raw` text contains another explicit minute
   token. A cardio line with no explicit minute token is **unknown duration**.
4. Counts are session counts. The starter has **no structured `duration_min` field**; these are
   text-token patterns over the public asset, not a duration field and not a sum of cardio minutes.

### 6.2 Dated cardio composition

| Dated cardio pattern | Sessions | Share of cardio sessions (28) | Share of all dated sessions (85) |
|---|---:|---:|---:|
| Short 10-minute bout | **19** | **67.9%** | **22.4%** |
| Longer explicit-minute bout | **8** | **28.6%** | **9.4%** |
| No explicit minute token (unknown) | 1 | 3.6% | 1.2% |
| No cardio line | 57 | — | 67.1% |
| **Total dated sessions** | **85** | — | **100%** |

The eight longer explicit tokens are 15 minutes (5), 40 minutes (1), and 45 minutes (2). That is a
count distribution of text tokens, not a claim that every bout was measured or comparable. One
dated cardio session has no explicit minute token.

- **28 of 85 dated sessions (32.9%) include cardio**; 57 of 85 (67.1%) do not.
- Among cardio sessions, roughly two-thirds carry a 10-minute token and just under one-third carry a
  longer explicit token. These shares are approximate by construction and exclude the one unknown.
  Shares are rounded and may not sum to 100%.
- No total cardio minutes, calorie burn, heart-rate, intensity, or distance is calculated. Distance
  units are ambiguous and the starter has no structured duration. Do not convert these tokens into
  an analytics `duration_min` value.

### 6.3 Inferred early cardio (separate, low confidence)

**13 of 18 inferred early sessions** carry a cardio line/tag: 11 have a 10-minute token and 2 have
no explicit minute token; no longer explicit token appears. One of the 13 cardio-tagged lines is the
`kind: exercise` line noted in §5.3. These numbers inherit the low-confidence early grouping and are
not merged into the dated cardio counts.

---

## 7. Body-weight direction only

- **Reading count:** **10** body-weight readings.
- **Direction:** **down**.
- All readings are in the undated early section per PROFILE_EXTRACT §2. Their dates, measurement
  conditions, and time ordering are unknown; the aggregate metadata does not provide per-session
  weight values.
- No exact or decimal body-weight values, no rate of change, no goal, and no medical or causal
  conclusion is reported or supported. Body weight is a trend/range-only display concept
  (DESIGN §4.7, SPEC), not an ANALYTICS metric; D-08 band/arrow rules were confirmed after this report (see [SCORING.md](SCORING.md)).
- The unit inconsistency documented in PROFILE_EXTRACT §2 remains an open normalization issue and is
  not resolved by this report.

---

## 8. Baseline and confidence summary

Confidence rubric: **High** = directly counted from public starter fields; **Medium** = depends on
an accepted inference or mapping; **Low** = best-guess grouping or ambiguous parse; **Unknown** = no
source field. This is a descriptive starter baseline, not a production metric with coverage gates.

| Signal | Aggregate result | Basis | Confidence | Use / limit |
|---|---|---|---|---|
| Dated sessions | **85** (preliminary 84; +1) | `sessions`; all distinct dates | High for starter count | Excludes early undated/inferred; PDF not re-opened |
| Year | **2026 inferred** | D-42 weekday alignment; audit note above | Medium; **not recorded** | Do not treat as recorded or use for streaks/plans without confirmation |
| Dated cadence | **3.15/week**; median 3 | 85 over 189 days / 27 weeks | Medium-high arithmetic | Not ~2/week; year-dependent |
| Early sessions | **18 inferred**, May 12–Jun 20; 9 May / 9 Jun | 239 undated lines grouped at 3/week | **Low** | Held apart from 85; no source dates |
| Undated provenance | **239 lines** | `undated_entries`; mirrored by `inferred_sessions` | High for retention | Provenance only; not counted; not reproduced |
| Dated line composition | 1,062 = 772 exercise + 151 header + 110 note + 28 cardio + 1 mobility | `kind` field | High | Structure lines not muscle-mapped |
| Group coverage | **19/24 groups**; top core 79/85; 5 absent | Session-level group union; matches `top_groups` | Medium for mapping; low for actual balance | Presence only; target/supporting collapsed |
| Group mapping identity | **37/957** group-mapped lines carry `canonical_id`; 957 have groups | Starter fields | Medium | Canonical exercise identity mostly unresolved |
| Parsed sets/reps/load | **428/957 complete** (360 dated, 68 early); 750 sets, 666 reps, 672 load fields non-null | Parsed starter fields | Low–medium | Parser estimates; not production M-WRK-04 volume |
| Cardio composition | 28/85 sessions; **19 short 10-minute**, 8 longer explicit, 1 unknown | `kind`/`tags` + explicit `raw` minute token | Medium for count; low for duration semantics | No structured duration; no total minutes/calories |
| Body-weight direction | **10 readings**, direction **down** | `meta.body_weight` aggregate | Medium for direction; low for timing | All early undated; no rate/goal/medical claim; no exact values |
| Missing dimensions | Food/color, sleep, water, RPE, strength duration, structured cardio duration, rest days, calories | Not recorded | High that absent | Must remain unknown/not-enough-data, not zero (D-06) |

---

## 9. Contract fit and validation needed for P1.9 / Analytics

### 9.1 Relation to ANALYTICS v1.0

This report does **not** produce a reportable ANALYTICS insight: there is no current window, no
previous equal-length baseline, no target, no captured local timestamps/timezone, and no formal
coverage gate. The metric mapping below is advisory for the next stage.

- **M-WRK-01 (strength sessions):** all 85 dated sessions contain at least one `exercise` line;
  57 have no cardio and 28 mix strength with cardio. A production strength session still requires a
  completed strength set resolving to a canonical exercise; the starter's parsed completeness varies
  (see M-WRK-04), so do not certify the starter as 85 production strength sessions without review.
- **M-WRK-02 (cardio duration):** there is no structured `duration_min` field. The 19 short / 8
  longer / 1 unknown classification is text-token evidence only and cannot populate the metric.
- **M-WRK-03 (muscle-group coverage):** 19/24 groups appear in dated sessions, but roles/weights are
  collapsed and canonical exercise IDs are mostly absent. The 19-group count is an approximation,
  not a validated production coverage metric.
- **M-WRK-04 (strength volume):** 428/957 group-mapped lines have all three of sets, reps, and load
  as parsed estimates. Missing fields, unclear units, superset headers, and typos make this
  unsuitable as production volume. The D-41 session-level review comparison is a separate
  prototype and not M-WRK-04.
- **M-ECO-02 / streaks / economy:** imported or starter history must not generate retroactive coins,
  streaks, or milestones (D-09). This report awards nothing.
- **Body weight:** not an ANALYTICS metric; remains trend/range-only (D-08, DESIGN, SPEC).
- **Unknown dimensions:** food/color, sleep, and water are absent; a complete Zen Aura baseline is
  not derivable. D-06 must define the unknown/data-insufficient state; this report does not score
  missing dimensions as zero.

### 9.2 Recommended validation steps

1. **Approver / source confirmation:** confirm the year, the dated range, and whether the early
   undated section has any recoverable dates. If confirmed, replace the inferred values; if not,
   keep early sessions excluded from dated counts and label the year as inferred.
2. **Pin the weekday-label rule:** record whether the 80-heading D-42 denominator or the 83-label
   permissive scan is the audit basis, and preserve the two August conflicts.
3. **Validate the 85-versus-84 reconciliation** against the local source if permitted, without
   adding the PDF or raw lines to Git. Treat the starter count as the public-asset baseline until
   then.
4. **P1.9 / D-06:** decide unknown-data display/scoring for Muscle Definition, Posture Lightness,
   Coat Luster, Mental Vitality, and Zen Aura; decide whether any starter history may seed a
   first-profile display at all, and keep missing values as `unknown`/`insufficient_data`, not zero.
5. **P1.9 / D-08:** define recovery normalization, goal periods/rollover, and body-weight
   range-band/trend-arrow rules, including how a direction-only, undated 10-reading aggregate may be
   displayed without a rate, goal, or medical implication.
6. **Canonical exercise normalization:** resolve exercise identity for the 920 group-only lines
   (957 minus 37 with `canonical_id`), review the 401 dated labels, and confirm whether the five
   absent groups are true absence or vocabulary coverage gaps. Preserve target/supporting roles for
   analytics.
7. **Parsed-load audit:** validate sets/reps/load parsing, unit normalization, superset handling,
   and header-derived sets before using 428/957 estimates as volume. Keep source-estimate labels.
8. **Cardio metadata:** add structured duration (and any approved intensity metadata) in future
   logs; one dated cardio session has unknown duration and one early line has a tag/kind conflict.
   Do not parse raw minute tokens as production `duration_min` or invent calories.
9. **Local-day policy:** obtain timestamps/timezone or an explicit date-capture policy before
   applying ANALYTICS local-day/week boundaries. Current month/week figures are date-string counts
   with an inferred year.
10. **Coverage gates:** because there are no rest-day logs, do not infer expected days or compute
    calendar coverage ratios from this extract. Future analytics must use captured logs and the
    approved coverage modes.

---

## 10. P1.7 acceptance mapping

| P1.7 / task requirement | Evidence in this deliverable |
|---|---|
| Aggregate-only baseline trend report | This document uses counts, shares, session-level presence, and text-token patterns only |
| Provenance and confidence | Sources listed in the header; method in §1; reconciliation in §2; evidence classes in §3; confidence table in §8 |
| Reconcile 85 dated vs preliminary 84 | 85 starter sessions; +1 explained from extraction notes; count scope excludes early lines (§2.1) |
| Early inference / undated provenance | 18 inferred early sessions held apart; 239 undated lines retained as provenance, not reproduced; low confidence (§2.3) |
| Monthly session frequency | Dated monthly table with coverage caveats and separate low-confidence early table (§4) |
| Category and 24-muscle-group coverage | Line categories, 24-group presence table, top/underrepresented/absent groups, mapping gaps (§5) |
| Cardio composition | Reproducible kind/tag + minute-token rule; 28 cardio sessions; 19 short / 8 longer / 1 unknown; no calories or invented duration (§6) |
| Body-weight direction only | 10 readings, direction down; no exact values, rate, goal, or medical claim (§7) |
| No runtime import seed / no F-014 activation | No seed created; no import code or runtime path enabled; D-09 respected |
| No raw data in Git | No new raw/private data; only aggregate counts in this doc; raw PDF/private files not accessed; no raw log lines or exact body weights reproduced; approved public starter asset unchanged |
| No production code/schema/assets/tests changed | Docs-only change; no Flutter build required |
| P1.9/Analytics handoff | Contract fit, unknown states, and validation steps in §9 |

---

## 11. Reproduction and method note

All counts below are recomputed from the public asset
[`assets/data/starter_profile.json`](../assets/data/starter_profile.json). The following compact
Python check verifies the report's headline aggregates without printing raw entries or measurements.

```python
import json, re
from collections import Counter

j = json.load(open("assets/data/starter_profile.json"))
dated, early, undated = j["sessions"], j["inferred_sessions"], j["undated_entries"]

assert len(dated) == 85 and len({s["date_iso"] for s in dated}) == 85
assert len(early) == 18 and len(undated) == 239
assert sum(len(s["entries"]) for s in early) == 239

assert dict(Counter(s["date_iso"][:7] for s in dated)) == {
    "2026-06": 2, "2026-07": 13, "2026-08": 15, "2026-09": 12,
    "2026-10": 12, "2026-11": 12, "2026-12": 19,
}
assert dict(Counter(s["date_iso"][:7] for s in early)) == {
    "2026-05": 9, "2026-06": 9,
}

mapped = [e for s in dated for e in s["entries"] if e.get("groups")]
early_mapped = [e for s in early for e in s["entries"] if e.get("groups")]
assert len(mapped) == 772 and all(e["kind"] == "exercise" for e in mapped)
assert len(early_mapped) == 185

sessions_with = Counter()
for s in dated:
    for g in {g for e in s["entries"] for g in (e.get("groups") or [])}:
        sessions_with[g] += 1
assert sessions_with == Counter({g["id"]: g["count"] for g in j["top_groups"]})
assert len(sessions_with) == 19

all_mapped = mapped + early_mapped
complete = [e for e in all_mapped
            if all(e.get(k) is not None for k in ("sets", "reps", "load_kg"))]
assert len(all_mapped) == 957 and len(complete) == 428

cardio_sessions = [
    s for s in dated
    if any(e.get("kind") == "cardio" or "cardio" in (e.get("tags") or [])
           for e in s["entries"])
]
assert len(cardio_sessions) == 28

def is_ten(e):
    return re.search(r"\b10\s*(?:min|mins|minute|minutes|minutos?)\b",
                     (e.get("raw") or "").lower()) is not None

short = [
    s for s in cardio_sessions
    if any(is_ten(e) for e in s["entries"]
           if e.get("kind") == "cardio" or "cardio" in (e.get("tags") or []))
]
assert len(short) == 19
assert j["meta"]["body_weight"]["reading_count"] == 10
assert j["meta"]["body_weight"]["direction"] == "down"
print("aggregate assertions passed")
```

Key definitions used by the checks:

- `top_groups` is **session-level** presence (a group counts once per dated session), not an
  exercise-line, set, or volume count. Recomputed counts match the starter's values.
- A group-mapped line is any entry with a non-empty `groups` list; in the starter all such lines are
  `kind: exercise`.
- “Complete parsed” means `sets`, `reps`, and `load_kg` are all non-null. It does not mean the parse
  is correct, positive, unit-normalized, or production-ready.
- Cardio short/longer classification uses the explicit minute-token rule in §6; it is not a
  structured duration.
- Body-weight values are never read or printed by this report; only the aggregate metadata count
  and direction are used.

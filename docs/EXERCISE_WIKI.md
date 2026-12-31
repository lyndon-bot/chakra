# Exercise Science Wiki, Taxonomy, and Veracity Contract — v1.0

**Version:** 1.0 (contract)
**Date:** 2026-12-29 (America/Mexico_City)
**Status:** Contract finalized by the Exercise Scientist for Phase 1 review. D-22–D-35 and D-05/D-09
are resolved; feature proposals are approved as F-011–F-019. **The P1.12 dataset is accepted**
(2026-12-30 after the Approver merge): 897 exercises, 24 groups, 63 regions, and 120 terms are
delivered in `assets/data/exercise_wiki.json`, `muscle_wiki.json`, `exercise_catalog.json`, and
`wiki_terms.json`; P2.12 UI/search/hotlink runtime was implemented and, under Phase 5 P5.2
(2026-12-31), the accepted wiki tables are seeded locally at startup. Search remains the local
asset-backed scan; no full-text index is claimed.
**Owner:** Exercise Scientist (content/rubric/contracts), with Design (naming/summaries/visual
tokens), Coder (UI/data layer), and Infra (schema).
**Normative appendix:** [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md) — canonical 63 regions, 24 groups,
IDs, names, group roll-ups, aliases, and body-area crosswalk.
**Related:** [PLAN.md](PLAN.md), [SPEC.md](SPEC.md), [ANALYTICS.md](ANALYTICS.md),
[MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md), [ATTRIBUTIONS.md](ATTRIBUTIONS.md),
[DESIGN.md](DESIGN.md), [agents/exercise-scientist/SKILLS.md](agents/exercise-scientist/SKILLS.md)

This document defines the local **Exercise Science Wiki** and the taxonomy that keeps exercise
library entries, workout plans, logs, analytics, and UI labels coherent. It is the content and
contract authority; production UI and schema are P2.12/P2.13 and P1.4.

**Key clarification:** “compound” vs “isolation” is an **exercise property**. “Superset” and
“circuit” are **workout structures** (blocks of multiple exercises), not properties of a single
exercise. Both are in scope, but they belong to different data models and UI surfaces.

---

## 1. Purpose

The Exercise Scientist maintains a **localized (English + Spanish), summarized, citation-backed wiki**
covering all **897 reference exercises**, **24 muscle groups**, and **63 canonical muscle/region
entries** that:

1. Explains exercises, muscle groups/regions, equipment, movement patterns, and key training terms.
2. Hotlinks curated words in app copy to those wiki entries (tap → local entry → back).
3. Records how confident the evidence is for exercise claims (veracity/evidence grading) and
   which sources support them.
4. Catalogs the equipment families/subtypes that perform each movement: selectorized/plate-loaded
   machines, cable stacks, Smith/guided machines, free weights, weighted calisthenics,
   bodyweight/calisthenics, bands/suspension, cardio machines, and conditioning tools.
5. Provides canonical labels/IDs (and, with Design in P1.13, colors/labels/icons) so exercises are
   easy to distinguish: equipment family, compound/isolation, body areas, block format, and
   evidence grade.

It is **educational, not medical advice**. It does not diagnose, treat, prescribe, or promise
outcomes.

---

## 2. Non-negotiables

- **Local-only.** Wiki content, hotlink resolution, and evidence metadata work offline. No network
  request is required to read a summary or show a citation. D-23 confirmed explicit system-browser
  hand-off for citation links; the app still declares no `INTERNET` permission.
- **Cited, not invented.** Every substantive claim (e.g., primary muscles trained, movement
  description, equipment mechanics) maps to attributable sources. No fabricated/placeholder links.
  The reference exercise catalog is provenance, **not** evidence; see §5.1.
- **Claim-level evidence.** “Veracity” is a transparent evidence grade for a claim, not a
  “truth percentage,” not an exercise-wide grade, and not a promise that an exercise is best for a
  person.
- **No medical advice.** No diagnosis, treatment, rehabilitation prescription, pain-management
  advice, or guaranteed outcome. Users should seek qualified care for medical concerns.
- **Color is never the only signal.** Every badge also has text and/or an icon, shape, or position;
  the design must pass contrast and color-blind checks (P1.13).
- **Localization-ready.** Entries, aliases, summaries, labels, and hotlink terms are keyed by locale
  and fall back explicitly; source citations remain in their original bibliographic language.
- **Curated hotlinks.** Only approved term IDs/aliases become links. We do not auto-link every
  occurrence of a common word.
- **One canonical taxonomy.** The Exercise Scientist owns canonical IDs and terminology; the Data
  Analyst consumes them for muscle/equipment coverage and never redefines them; Design labels and
  colors them; Coder renders them.

---

## 3. Wiki content model

### 3.1 Entities

| Entity | Required content |
|---|---|
| **Exercise** | canonical ID and source ID, localized canonical names/aliases, source name, plain summary, exercise class, source training category, movement pattern, joint action (when isolation), region-level muscle contributions, derived group/body-area roll-ups, equipment variants with one primary variant, setup/technique summary, evidence claims + citations, revision date |
| **Muscle / region** | canonical region ID, tissue type (muscle/tendon), anatomical/common names, readable summary, group membership (all groups; primary group), role in movement, evidence claims + citations, revision date |
| **Muscle group** | canonical group ID, localized display name, member regions, body-area roll-up, readable summary, evidence claims + citations, revision date |
| **Equipment** | family + subtype IDs, localized label, icon/color token (P1.13), examples of use; variants map an exercise to a subtype and one primary variant |
| **Workout structure** | straight set, superset, circuit definitions, grouping/validation rules, set/rep/load semantics |
| **Glossary term** | stable `term.*` ID, term type, localized label/aliases, summary, related terms, evidence claims + citations where substantive |
| **Evidence claim** | `claim_id`, subject entity, claim type, localized claim text, evidence grade, source IDs, caveats, review state, last reviewed |
| **Citation** | `citation_id`, title (source language), authors/organization, year, journal/publisher, DOI/PMID/URL, source kind, localized takeaway, language, last verified |

D-22 confirmed all **897 reference exercises**, 24 groups, and 63 canonical muscle/region entries
for the exercise library, workout builder, and inline app terms. A term may be shown differently
by locale, but its canonical ID stays stable. Canonical IDs, names, group membership, aliases, and
body-area mapping are published in the normative [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md).

### 3.2 Exercise record

The record below is illustrative; values are examples only and the actual ES/claims are P1.12
content. IDs use the pinned source exercise ID for traceability (D-31). `[...]` denotes fields
defined in the tables of §3.4–§6, not a literal placeholder.

```json
{
  "exercise_id": "Barbell_Curl",
  "source": {
    "project": "founden-bot/muscle-map",
    "pin": "1.2.2",
    "source_id": "Barbell_Curl",
    "source_name": "Barbell Curl",
    "source_category": "strength",
    "source_equipment": "barbell",
    "source_tokens": ["biceps", "brachialis:0.6", "forearms:0.3"]
  },
  "localized_names": {"en": "Barbell Curl", "es": "Curl con barra"},
  "exercise_class": "isolation",
  "training_category": "strength",
  "movement_pattern": "joint_action",
  "joint_action": "elbow_flexion",
  "muscle_contributions": [
    {"region_id": "biceps-long-head", "contribution": 1.0},
    {"region_id": "biceps-short-head", "contribution": 1.0},
    {"region_id": "brachialis", "contribution": 0.6},
    {"region_id": "brachioradialis", "contribution": 0.3},
    {"region_id": "wrist-flexors", "contribution": 0.3},
    {"region_id": "pronators", "contribution": 0.3},
    {"region_id": "wrist-extensors", "contribution": 0.3}
  ],
  "primary_equipment_subtype_id": "barbell",
  "equipment_variants": [
    {"equipment_subtype_id": "barbell", "is_primary": true},
    {"equipment_subtype_id": "ez_bar", "is_primary": false}
  ],
  "body_areas": ["upper_body"],
  "summary_key": "wiki.exercise.barbell_curl.summary",
  "technique_summary_key": "wiki.exercise.barbell_curl.technique",
  "evidence_claim_ids": [
    "claim.exercise.Barbell_Curl.muscle_target",
    "claim.exercise.Barbell_Curl.technique"
  ],
  "review_state": "reviewed",
  "last_reviewed": "YYYY-MM-DD"
}
```

Rules for this record:

- **Exercise IDs:** retain `free-exercise-db`/`muscle-map` IDs exactly (`Barbell_Curl`);
  display/localized names can vary. Do not re-slug IDs.
- **Muscle contributions:** store only the 63 canonical **region** IDs; expand source group tokens
  with the precedence rule in §3.3. An exercise must have at least one contribution.
- **Primary/secondary display:** contribution `1.0` = primary; `0.6` and `0.3` = secondary
  (assist/light). Contributions are a teaching emphasis model, not measured activation percentages.
- **Equipment:** at least one variant; exactly one variant is primary. The primary variant
  determines the card's equipment family. Every variant's subtype and family must exist in
  §4. P1.12 must resolve the 137 source rows with null equipment; do not guess silently.
- **Class/category:** `exercise_class` uses the five-value domain in §6. `training_category` retains
  the source category for provenance and filtering. Source `stretching` → `mobility`; source
  `cardio` → `cardio`; resistance/plyometric categories → `compound` or `isolation` by joint
  involvement; `balance` is used only when balance is the exercise's primary objective.
- **Claims:** every substantive statement shown in a summary/technique/citation context must map to
  a claim in §5. The exercise's source muscle mapping is a reference model, not a substitute for
  claim-level evidence.
- **Review:** final P1.12 content must be `reviewed` or `approved`; `draft` content is never shown
  as verified.

### 3.3 Muscle contributions: normalization and group roll-up

1. Start from the pinned source row's muscle tokens.
2. If a token is a canonical **region ID**, assign its weight to that region.
3. If a token is a canonical **group ID**, expand it to all member regions using
   [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md), assigning the token's weight.
4. If the same region receives both a direct region token and one or more group expansions, the
   direct region token wins. Otherwise take the maximum group-derived weight. This mirrors the
   source map's “a muscle named by itself wins over its group” rule.
5. Store the resulting region contributions. Derive primary/secondary display, group roll-ups, and
   body-area tags; do not store group IDs in the region column.
6. Preserve the source tokens in provenance fields for audit. Values are restricted to the source
   levels `1.0`, `0.6`, and `0.3`; any future weight change requires a contract revision.

Group and body-area values for display are derived with the max-contribution rule; they are not
additive. **Analytics must not sum overlapping group totals**; P1.10 must use region-level
contributions or explicitly deduplicated views. The group/region lookups and the one namespace
collision (`obliques`) are defined in [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md).

### 3.4 Workout structures and set/rep/load model

**Block types**

| Structure | Definition | Example |
|---|---|---|
| **Straight set** | Perform all sets of one exercise before moving on | 4 × 8 leg press |
| **Superset** | Two or more exercises performed back-to-back for rounds before resting; can target opposing or related areas | Leg press + leg curl |
| **Circuit** | A sequence of two or more exercises performed for rounds, generally with minimal rest between stations | Squat → press → row × 3 rounds |

- `compound`/`isolation` are exercise classes, **not** block types. `straight`, `superset`, and
  `circuit` are the only v1.0 block types.
- A block has ordered exercise positions, elapsed rounds (when a superset/circuit), target
  prescriptions per position, and optional notes.
- A round is one pass through every position in a superset/circuit. In a straight block, the
  prescription is the number of target sets; there is no round grouping.

**Validation rules (v1.0):**

| Rule | Straight | Superset | Circuit |
|---|---|---|---|
| Exercise positions | exactly 1 | 2 or more | 2 or more |
| Rounds | not used | required, integer ≥1 | required, integer ≥1 |
| Target sets per position | 1–20 | must equal rounds | must equal rounds |
| Duplicate exercise IDs in the block | n/a | rejected | rejected |
| Missing/zero rounds | n/a | rejected | rejected |
| Order indexes | unique | unique | unique |
| Rest | optional per position | optional per position | optional per position |

- A one-exercise superset or circuit is invalid. The structure is explicit user intent; do not
  infer it from exercise count, class, or color.
- Superset positions may be antagonist, same-area, or another deliberate pairing; the structure
  label and order are preserved. Do not silently reorder positions.
- Circuit/superset targets are validated per position against the block's rounds. A schedule with
  unequal target sets must be represented as straight blocks or with a future approved variant.
- Do not cap exercise order count below 2; practical limits are a UI concern, not a data rule.
  A 2+ exercise circuit with one round is valid but the UI may discourage it.

**Target/plan fields per position:** sets, reps range (`target_reps_min`, `target_reps_max`),
optional duration, load mode/value/unit, optional RPE, optional rest seconds, optional notes.
At least one of reps or duration is required. Reps are integers ≥0 with `min ≤ max`; duration is
seconds >0.

**Load semantics — training load is not body weight:**

- `load_mode` values:
  - `external` — external resistance (barbell, dumbbell, plate, cable/stack, kettlebell, etc.);
  - `added_bodyweight` — external load added to a bodyweight movement (vest/belt/plate);
  - `assisted` — assistance that reduces bodyweight loading (assisted machine/band);
  - `bodyweight` — no external load recorded; body weight itself is never entered as a set load;
  - `band` — variable band tension, no numeric mass;
  - `none` — no load (e.g., mobility/balance).
- `external`, `added_bodyweight`, and `assisted` require a numeric `load_value` ≥0 and a
  `load_unit` of `kg` or `lb`. `bodyweight`, `band`, and `none` have no numeric load value/unit.
- Store the entered value and unit; do not silently convert or mix kg/lb. Any display conversion
  must preserve the original and state the unit.
- RPE, when present, is 1–10 in 0.5 increments. Rest is optional minutes/seconds (store seconds).
- `assisted` load must not be counted as lifted training volume; P1.10 defines analytics treatment.
- Training load may be displayed exactly for planning/logging and strength-volume analytics.
  **Body weight remains a separate concept, trend arrows/range bands only** (no decimals) and is
  never stored as a set load.
- Set/rep/load formulas for analytics belong to P1.10; this contract defines the operational
  semantics only.

**Actual logging:** a completed set records reps and/or duration, load mode/value/unit, optional
RPE, completion time, and the block position/round (or a straight-set index). Partial blocks are
allowed; a missing set is not a zero. Do not reconstruct actuals from targets. The P1.10 contract
owns any derived volume/load metric.

---

## 4. Equipment taxonomy (final families/subtypes; colors P1.13)

Equipment families are broad color/icon classes; subtypes are filterable labels. D-26 confirmed
primary color by equipment family, broad families/subtypes (not every vendor model), and
labels/icons/shapes for class/body area/block/evidence. Final palette tokens are P1.13.

| Family ID | Display name (EN) | Subtypes (canonical IDs) |
|---|---|---|
| `machine` | Machine | `selectorized_machine`, `plate_loaded_machine`, `cable_machine`, `smith_machine`, `leg_press_machine`, `hack_squat_machine`, `leg_extension_machine`, `leg_curl_machine`, `abduction_adduction_machine`, `chest_press_machine`, `lat_pulldown_machine`, `seated_row_machine`, `pec_deck_machine`, `shoulder_press_machine`, `calf_raise_machine`, `glute_kickback_machine`, `assisted_machine`, `back_extension_machine`, `ab_crunch_machine`, `other_machine` |
| `free_weights` | Free weights | `barbell`, `dumbbell`, `kettlebell`, `ez_bar`, `weight_plate`, `landmine`, `trap_bar`, `other_free_weights` |
| `weighted_calisthenics` | Weighted calisthenics | `weight_vest`, `dip_belt`, `chains`, `weighted_bodyweight`, `other_weighted_calisthenics` |
| `bodyweight_calisthenics` | Bodyweight / calisthenics | `bodyweight`, `floor`, `pull_up_bar`, `dip_bars`, `parallettes`, `rings`, `bench`, `box`, `stability_ball`, `ab_wheel`, `foam_roller`, `wall`, `other_bodyweight` |
| `bands_suspension` | Bands / suspension | `resistance_band`, `resistance_tube`, `suspension_trainer`, `other_bands_suspension` |
| `cardio_equipment` | Cardio equipment | `treadmill`, `stationary_bike`, `elliptical`, `rower`, `stair_climber`, `skierg`, `arm_ergometer`, `other_cardio_equipment` |
| `conditioning_functional` | Conditioning / functional | `sled`, `battle_rope`, `medicine_ball`, `farmer_handles`, `sandbag`, `tire`, `plyo_box`, `other_conditioning_functional` |

- A subtype belongs to exactly one family. Examples: foam roller is a bodyweight/calisthenics
  subtype; resistance band is bands/suspension; exercise ball is `stability_ball`.
- Every exercise has at least one equipment variant and exactly one primary variant. Other valid
  variants remain listed even when they cross families. The primary family determines the primary
  card color; all variants keep their labels.
- **Source mapping:** `body only` → `bodyweight_calisthenics/bodyweight`; `barbell` →
  `free_weights/barbell`; `dumbbell` → `free_weights/dumbbell`; `kettlebells` →
  `free_weights/kettlebell`; `e-z curl bar` → `free_weights/ez_bar`; `cable` →
  `machine/cable_machine`; `bands` → `bands_suspension/resistance_band`; `medicine ball` →
  `conditioning_functional/medicine_ball`; `exercise ball` →
  `bodyweight_calisthenics/stability_ball`; `foam roll` → `bodyweight_calisthenics/foam_roller`.
  Source `machine` is not a subtype: use the specific machine subtype where the name/instructions
  support it (including `treadmill`, `stationary_bike`, etc. when the card's primary subject is
  cardio equipment); otherwise use the appropriate `other_*` subtype. **Null source equipment must
  be resolved by P1.12 with provenance, not guessed.**
- Weighted calisthenics variants (e.g., weighted pull-up) are additional variants; bodyweight
  remains the base variant when both are valid. The primary variant is the default display, not the
  only one.
- Equipment is never free text. Family/subtype IDs are shared with filters, color/icon tokens,
  analytics, and exercise cards.

---

## 5. Veracity and evidence grading (final)

### 5.1 Reference data vs. evidence

`founden-bot/muscle-map` and `free-exercise-db` provide the reference exercise list, IDs, names,
muscle mappings, and source provenance. They are **not** peer-reviewed/journal/institutional
evidence and do not satisfy D-23. The exercise wiki must add verified claim-level citations.

### 5.2 Claim types

Every substantive display claim is typed:

| `claim_type` | Covers |
|---|---|
| `definition` | What a term/entity is; glossary/equipment definitions |
| `anatomy_function` | Anatomical location, muscle action, tendon role |
| `classification` | Exercise class, movement pattern, training category, equipment mapping |
| `muscle_target` | Primary/secondary muscle participation in an exercise |
| `technique` | Setup, execution, range of motion, breathing/cueing |
| `equipment` | Equipment requirement/mechanic or variant detail |
| `training_effect` | Adaptation or performance outcome, with limitations |
| `safety_consideration` | General evidence-based precaution stated without diagnosis, treatment, or prescription |

- Do not present `training_effect` or `safety_consideration` claims as universal or medical advice.
- No “best exercise,” comparative ranking, or guaranteed outcome without direct comparative
  evidence; default to neutral wording.
- Claims are localized text referenced by a stable key; the grade, sources, caveats, and last
  reviewed date attach to the claim, not to an exercise as a whole.

### 5.3 Grades

| Grade | Meaning | Source expectation |
|---|---|---|
| **E1 — Strong** | Consistent direct evidence from high-quality peer-reviewed reviews/meta-analyses or an authoritative position statement, supported by additional independent evidence | At least 1 peer-reviewed journal systematic review/meta-analysis or journal-published authoritative position statement **and** 1 institutional educational source; additional independent sources expected; no major unresolved conflict |
| **E2 — Moderate** | Direct peer-reviewed evidence or strong anatomical/biomechanical consensus | At least 1 peer-reviewed journal study/review **and** 1 institutional educational source; limitations noted |
| **E3 — Limited** | Limited, mixed, or indirect evidence | At least 1 peer-reviewed journal source **and** 1 institutional educational source; caveats required |
| **E4 — Insufficient** | No adequate direct evidence; show provisional or omit | No two-source requirement (D-32); any optional citations are labelled indirect; never present as established fact |

- D-23 applies the 1+ peer-reviewed journal + 1+ `.edu`/institutional educational source rule to
  supported claims (E1–E3). D-32 allows E4 to omit those sources.
- A grade reflects evidence for the claim, not the exercise's value, safety for a person, or
  medical appropriateness.
- Display: grade label + evidence glyph + citation links + last-review date + caveats. No numeric
  truth score; no single exercise-wide grade; no exercise-wide grade filter.
- If a claim cannot be supported, remove or downgrade it; never invent a source. If evidence
  remains insufficient, use E4 and say so.

### 5.4 Citation requirements

Every citation stores: stable ID; title in its original language; authors/organization; year;
journal/publisher; DOI/PMID and/or stable URL where available; `source_kind`; a short readable
takeaway; language; `last_verified`; review state. Source kinds:

- `journal` — peer-reviewed journal article, review, meta-analysis, or journal-published position
  statement.
- `institutional_education` — `.edu`, government, or established professional-body educational
  source with editorial provenance.
- `reference_work` — anatomy textbook/reference; supplemental, not counted toward the D-23
  journal/institutional minimum.

Rules:

- E1–E3 claims require ≥1 `journal` and ≥1 `institutional_education` citation. `reference_work`
  never substitutes for either.
- Each citation has a readable takeaway; bibliographic fields stay in the source's language, while
  the takeaway/localized claim text may be EN/ES.
- No predatory, anonymous content-farm, unsupported wellness-blog, or unverifiable sources.
- Citation links open only by explicit user tap in the system browser; no in-app network or
  `INTERNET` permission is added.
- Retain attribution and retrieval dates; recheck links before release.

---

## 6. Exercise classification, movement vocabulary, and body areas

### 6.1 Exercise class

`exercise_class` is one of:

`compound`, `isolation`, `cardio`, `mobility`, `balance`

- `compound` = multi-joint; `isolation` = single-joint.
- `training_category` preserves the source category: `strength`, `stretching`, `plyometrics`,
  `cardio`, `powerlifting`, `strongman`, `olympic_weightlifting`.
- Mapping: source `stretching` → `mobility`; source `cardio` → `cardio`; source
  `strength`/`powerlifting`/`strongman`/`olympic_weightlifting`/`plyometrics` → `compound` or
  `isolation` by joint involvement. `balance` is assigned when balance is the primary objective,
  even if the source category is strength/plyometrics. The source category stays stored either way.
- P1.12 must classify all 897 exercises; the class is never derived from a workout block type.

### 6.2 Movement pattern vocabulary (final)

`movement_pattern` is exactly one of:

`squat`, `lunge`, `hinge`, `horizontal_push`, `vertical_push`, `horizontal_pull`,
`vertical_pull`, `carry`, `rotation`, `anti_rotation`, `anti_extension`,
`anti_lateral_flexion`, `locomotion`, `jump`, `throw`, `stretch`, `balance`, `joint_action`,
`other`

- Use `joint_action` for single-joint isolation work, with a required `joint_action` value.
- Use `stretch` for mobility/stretching; `joint_action` stays null.
- Use `locomotion` for gait/cardio patterns; `other` only when no listed pattern fits.
- Do not invent values; the vocabulary is extensible only by a contract revision approved by the
  Exercise Scientist.

`joint_action` (required when `movement_pattern = joint_action`) is one of:

`shoulder_flexion`, `shoulder_extension`, `shoulder_abduction`, `shoulder_adduction`,
`shoulder_horizontal_abduction`, `shoulder_horizontal_adduction`, `shoulder_external_rotation`,
`shoulder_internal_rotation`, `scapular_elevation`, `scapular_depression`,
`scapular_protraction`, `scapular_retraction`, `elbow_flexion`, `elbow_extension`,
`forearm_pronation`, `forearm_supination`, `wrist_flexion`, `wrist_extension`, `grip`,
`neck_flexion`, `neck_extension`, `neck_rotation`, `neck_lateral_flexion`, `trunk_flexion`,
`trunk_extension`, `trunk_lateral_flexion`, `trunk_rotation`, `hip_flexion`, `hip_extension`,
`hip_abduction`, `hip_adduction`, `hip_external_rotation`, `hip_internal_rotation`,
`knee_flexion`, `knee_extension`, `ankle_dorsiflexion`, `ankle_plantarflexion`,
`ankle_inversion`, `ankle_eversion`, `toe_flexion`, `toe_extension`, `other`.

If `movement_pattern` is not `joint_action`, `joint_action` must be null. For class `isolation`,
`movement_pattern` must be `joint_action` and `joint_action` must be present.

### 6.3 Primary and secondary muscles

- A region contribution of `1.0` is a primary muscle region; `0.6`/`0.3` are secondary.
- A group is displayed as primary when at least one member region is primary; the group contribution
  is the maximum of member contributions. Never sum members into a group score.
- Group roll-ups and aliases come from [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). All groups are
  retained; `primary_group` is a compact display/filter convenience, not the only group.
- The body map uses the same region IDs; no duplicate anatomical IDs may be created for
  wiki/avatar/analytics.

### 6.4 Body areas

Body-area tags are display/filter roll-ups, not physiological measures. Group crosswalk from
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md):

| Tag | Groups |
|---|---|
| `upper_body` | chest, deltoids, trapezius, upper-back, rotator-cuff, neck, biceps, triceps, forearms, serratus, ribs |
| `lower_body` | glutes, abductors, hip-flexors, quadriceps, adductors, hamstrings, calves, shins, tendons |
| `core` | lower-back, core, abs, obliques |

For each exercise, the stored tags are the union of the crosswalk groups for all region
contributions. `full_body` is derived when the exercise has at least one contribution in an
upper-body group and at least one in a lower-body group; it is not a stored muscle group. A core
tag alone does not create `full_body`. These tags support chips and filters; they do not imply a
causal or medical statement.

### 6.5 Anatomical and colloquial naming

Every region, group, and exercise must show a canonical display name and at least one recognized
alias/colloquial name where the exercise has one; P1.12 adds the verified EN/ES pair and wiki
summary. The 63 source names and the 89 retained source aliases are published in
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). P1.12 may add sourced aliases but may not silently change
canonical IDs. `Muscle` vs `Tendon` tissue kind must be preserved; tendons are not muscles.

---

## 7. Color, label, and design semantics (P1.13 final tokens)

We need a **multi-channel** system rather than “color-only” categories:

1. **Equipment family color** — primary color code for the 7 families in §4; each has an icon and
   text label. Subtypes retain labels and filters.
2. **Exercise class shape/icon** — compound/isolation/cardio/mobility/balance indicated by a
   badge shape/glyph plus the word.
3. **Body-area visualization** — muscle map/heatmap with labeled region chips; no single color
   carries success/failure or medical meaning.
4. **Workout structure connector** — supersets/circuits use explicit group brackets/connectors and
   labels (“Superset”, “Circuit ×3”), not just a color.
5. **Evidence grade glyph** — E1–E4 as letter/glyph + label + citation link, not color alone.
6. **Wiki hotlink** — consistent inline link treatment (e.g., underline/dotted underline + link
   icon) with accessible contrast; tapping opens the local entry.

D-26 confirmed primary color by equipment family; class, body-area, block-format, and evidence
grade use additional labeled/icon/shape channels. The final token set is in
[DESIGN.md](DESIGN.md) §5 (P1.13 accepted and merged): seven desaturated
equipment-family base/soft pairs with unique icons, neutral class shapes, warm body-area chips,
bracket/loop block cues, and muted claim-level evidence badges. No exact color overlaps with the
food, avatar, or action/status lanes; a color-blind simulation shows some family hues can converge,
so labels and icons are mandatory and color is never the sole identifier. P1.13 finalizes these
tokens; Coder never invents category colors or alternate hues.

**Review prototype (2026-12-29, D-40):** an exercise-detail prototype maps all 897 reference
exercises at group level with source contribution percentages (100/60/30), separates targeted from
supporting groups, and lists contributing canonical regions. It uses the approved body-atlas group
layers (front/back) and must not be read as P1.12 content or evidence. The exact 63-region
visual-ID mapping, localized summaries, claim-level grades, and verified citations remain P1.12
deliverables. The prototype's training-progress growth is defined in D-41 and is independent of
muscle size.

**Review how-to guides (D-44):** each exercise gains an English step-flow guide sourced from the
public-domain free-exercise-db JSON, plus a RepDB free-tier flat illustration where an exact or
safe base movement matches. Base-movement images are labelled; free-exercise-db image files are
not used because their copyright is unresolved. These are review aids, not P1.12 wiki summaries,
claim-level evidence, EN/ES content, or verified citations. The two source exercises with no original steps use review-authored paraphrase; P1.12 must verify and replace them.

---

## 8. Local wiki, search, hotlinks, and localization

### 8.1 Hotlink contract

- Canonical terms use `term.*` IDs (for example `term.superset`, `term.rpe`) and are separate from
  the 63 region/24 group entity namespaces.
- A term has a localized label, optional localized aliases, a summary, related term links, and
  citation-backed claims where substantive.
- Only aliases explicitly flagged `hotlink_enabled` for the current locale may be linked. P1.12
  enables a curated subset; the source alias registry in MUSCLE_TAXONOMY is search/normalization
  input, not an automatic hotlink list.
- Match whole tokens/phrases only, case/accent-insensitively, longest approved alias first. Do not
  link short common words, equipment brand names, or multi-target ambiguous aliases by default.
- App-authored copy may use an explicit term reference; runtime auto-linking is limited to the
  curated registry and must not link every occurrence of a common word (D-29).
- Tapping a hotlink opens a local sheet/page with a back path; no network fetch is required.
- No reading telemetry or analytics outside the opt-in D-24 local-UI-event policy. Wiki reads are
  not a new tracking feature.

### 8.2 Search and filters

- **Search scope:** canonical/localized exercise names and aliases; muscle group/region names and
  aliases; equipment family/subtype labels; glossary term labels and aliases. Search is local,
  locale-aware, and accent-insensitive for Spanish.
- **Filters:** equipment family, body area, exercise class, and source training category. A
  claim-level evidence-grade filter is available only inside claim/citation browsing; there is
  **no exercise-wide evidence-grade filter** because D-25 grades claims, not exercises.
- Filters may combine; multiple selected values within one filter are OR, across filters are AND.
  Empty result sets show a neutral empty state, never a diagnosis/failure message.
- Search results show type (exercise, region, group, equipment, term), label, short description,
  and matching key; no raw profile data or network search.

### 8.3 Localization

- D-28: English + Spanish for entry text, aliases, labels, and wiki UI strings; citations remain
  in the source language.
- Required fields must exist in both `en` and `es` for the v1.0 dataset. Fallback order is
  requested locale → `en`; if a fallback is actually used, the UI marks that the content is shown
  in English. Citations' bibliographic data does not translate; their localized takeaway may.
- Locale keys are stable and reviewed with the content. Do not store localized prose as an
  unversioned, unreviewed field.

---

## 9. Integration points

- **Exercise library / workout builder:** filter by equipment, body area, class; show badges;
  select variants; add to straight sets, supersets, and circuits with target sets/reps/load.
- **Logging:** actual sets, reps, load mode/value/unit, RPE; block structure stored with the plan.
- **Analytics:** consume canonical exercise/region/group/equipment IDs for coverage and
  strength-volume metrics; exercise veracity grades are not user-performance metrics; do not
  double-count overlapping groups.
- **Avatar:** muscle group mapping uses the same 24-group canonical IDs and 63 region roll-up.
- **Insights:** may hotlink term references to wiki entries; never present evidence grades as a
  user health status.
- **Profile normalization:** maps PDF exercise vocabulary to canonical exercise/taxonomy IDs via
  P1.11/P1.12; aggregate-only, no raw profile content in Git.
- **Design:** P1.13 consumes these labels/IDs; P2.12/P2.13 consume the schema and content; no color
  or label may contradict this contract.

---

## 10. Tasks and ownership

- **P1.11 — Exercise Science Wiki/taxonomy/veracity contract** (Exercise Scientist; Design review):
  this document v1.0 plus [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). D-22–D-30 confirmed;
  D-31/D-32/D-33 were resolved on 2026-12-29. **This contract is complete; the P1.12 dataset was
  accepted on 2026-12-30 after the Approver merge.**
- **P1.12 — Exercise wiki dataset** (Exercise Scientist + Design): populate all **897 exercises**,
  24 groups, 63 canonical regions; EN/ES names/summaries, equipment variants, body areas, classes,
  claim-level evidence/citations, review dates, and completeness reports. No placeholders.
- **P1.13 — Exercise taxonomy/wiki visual system** (Design): colors/icons/labels/badges, wiki
  cards, hotlink styling; accessible and coherent with food/avatar colors.
- **P2.12 — Exercise wiki/hotlink/classification UI** (Coder; F-018/PF-008): entry sheets, term
  hotlinks, filters, color/label badges, evidence/citations; no network.
- **P2.13 — Workout block builder and load logging** (Coder; F-019/PF-009): straight sets,
  supersets, circuits, target/actual sets, reps, load modes/units, RPE; validation.
- **P1.10/P2.10 analytics** consumes the canonical taxonomy; it does not own exercise evidence or
  redefine muscle/equipment IDs.
- **Tester:** checks every displayed entity's names, citations, body areas, equipment variants,
  color+label accessibility, hotlink resolution/back path, block validation, and offline behavior.
- **Approver:** approves the wiki scope, evidence standard, veracity rubric, any medical-adjacent
  wording, and the final P1.11/P1.12 content before Phase 2.

---

## 11. Confirmed scope and source decisions

Confirmed by the Approver on 2026-12-29 (D-22–D-30):

- **D-22:** all 897 exercises + 24 groups + 63 canonical muscle/region entries; wiki/hotlinks
  surfaced across the exercise library, workout builder, and inline app terms.
- **D-23:** 1+ peer-reviewed journal + 1+ `.edu`/institutional educational source per supported
  claim; readable per-citation takeaway; explicit browser hand-off allowed.
- **D-24:** local UI events off by default, opt-in, screen ID/time only, purge on disable.
- **D-25:** claim-level E1–E4 grades + citations, no numeric score, no exercise-wide grade.
- **D-26:** primary color by equipment family; labels/icons/shapes for class/body area/block/
  evidence; broad families/subtypes.
- **D-27:** straight sets, supersets, circuits; sets, reps, load units, rest, RPE; training load
  display allowed, body weight trend-only.
- **D-28:** English + Spanish now, localization-ready for more.
- **D-29:** curated term IDs + aliases, local sheet, search/filter, no broad auto-linking.
- **D-30:** Exercise Scientist owns content/rubric/contracts; Coder implements UI/data layer.

Resolved on 2026-12-29:

- **D-31:** pin [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) exercise data
  at **tag 1.2.2** (commit `e88b959104a10209901834404c7e6160af413a3b`); IDs/names base from
  [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db) (Unlicense/public domain);
  **do not use muscle-map artwork**; use the approved body SVG; attribute both projects; verify the
  897 count and mapping; no runtime network dependency.
- **D-32:** claims with no adequate direct evidence may be shown as E4 without the two-source
  requirement (or omitted); E1–E3 claims still require 1 journal + 1 institutional source.
- **D-33:** all **63 group-bearing source regions** are canonical (61 muscle + 2 tendon); 24 groups
  remain canonical; the source README's 50 count is superseded. Names, aliases, and 63→24
  memberships are published in MUSCLE_TAXONOMY; the visual-ID mapping remains the P1.2 design
  contract to finalize before body-map implementation.
- **D-34:** debug/profile Flutter tooling INTERNET permission is allowed; release must be clean.

**P1.11 completion evidence (contract only):** source counts verified (63/2/24, 897 unique
exercises, 67/67 muscle tokens resolved, 60/63 regions reachable by source exercise expansion),
normative IDs/names/aliases published, class/movement/body-area vocabularies fixed, block and
load rules fixed, evidence/citation rubric fixed, hotlink/search/localization contracts fixed, and
schema requirements stated. The P1.12 datasets were accepted on 2026-12-30 after the Approver
merge; see §13 for the completeness gates and the accepted reports.

---

## 12. Schema requirements for P1.4 (explicit delta from the SPEC draft)

P1.4 must implement (or map equivalently) the following semantic tables. Exact SQL names may
change, but columns, keys, checks, and referential rules must not lose these semantics. P1.10 owns
additional analytics fields and D-24 usage events; P1.11 owns these wiki/taxonomy/workout-structure
requirements.

```text
muscle_groups(id PK, display_name_key, sort_order)
muscle_regions(id PK, tissue_type CHECK IN ('muscle','tendon'),
               canonical_name_key, short_name_key, primary_group_id FK, sort_order)
muscle_group_memberships(group_id FK, region_id FK, is_primary, membership_order,
                         PRIMARY KEY (group_id, region_id))
body_areas(id PK, display_name_key, sort_order)
muscle_group_body_areas(group_id FK, body_area_id FK, PRIMARY KEY (group_id, body_area_id))

equipment_families(id PK, display_name_key, sort_order)
equipment_subtypes(id PK, family_id FK, display_name_key, icon_key, sort_order)

exercise_entries(id PK, source_id UNIQUE, source_name, source_ref,
                 canonical_name_key, exercise_class CHECK IN (...),
                 training_category CHECK IN (...), movement_pattern CHECK IN (...),
                 joint_action CHECK IN (...) NULL, primary_equipment_subtype_id FK,
                 summary_key, technique_summary_key, review_state, last_reviewed)
exercise_muscle_contributions(exercise_id FK, region_id FK,
                              contribution CHECK (contribution IN (0.3,0.6,1.0)),
                              PRIMARY KEY (exercise_id, region_id))
exercise_equipment_variants(exercise_id FK, equipment_subtype_id FK, is_primary,
                            source_label, PRIMARY KEY (exercise_id, equipment_subtype_id))
exercise_body_areas(exercise_id FK, body_area_id FK)  -- derived/materialized only
exercise_source_tokens(exercise_id FK, source_token, source_token_weight, ordinal)

wiki_claims(id PK, subject_kind CHECK IN (...), subject_id,
            claim_type CHECK IN (...), claim_text_key, evidence_grade CHECK IN ('E1','E2','E3','E4'),
            caveat_key NULL, review_state, last_reviewed)
wiki_citations(id PK, title, authors_or_org, year, venue, doi_or_pmid, url,
               source_kind CHECK IN ('journal','institutional_education','reference_work'),
               language, takeaway_key, last_verified, review_state)
wiki_claim_citations(claim_id FK, citation_id FK, PRIMARY KEY (claim_id, citation_id))

wiki_terms(id PK, term_type, label_key, summary_key, review_state, last_reviewed)
wiki_term_aliases(term_id FK, locale, alias, normalized_alias, hotlink_enabled, sort_order,
                  PRIMARY KEY (term_id, locale, alias))
localized_text(key, locale, text, review_state, last_reviewed, PRIMARY KEY (key, locale))

workout_blocks(id PK, plan_id, block_type CHECK IN ('straight','superset','circuit'),
               order_index, rounds NULL, notes)
workout_block_items(id PK, block_id FK, exercise_id FK, equipment_subtype_id FK NULL,
                    order_index, target_sets, target_reps_min, target_reps_max,
                    target_duration_seconds NULL, target_load_mode CHECK IN (...),
                    target_load_value NULL, target_load_unit CHECK IN ('kg','lb') NULL,
                    target_rpe NULL, rest_seconds NULL)
workout_set_logs(id PK, workout_log_id FK, block_item_id FK NULL, round_index NULL,
                 set_index, reps NULL, duration_seconds NULL, load_mode CHECK IN (...),
                 load_value NULL, load_unit CHECK IN ('kg','lb') NULL, rpe NULL, completed_at)
```

Required constraints and invariants:

- `exercise_entries.id` is the pinned source ID and unique; `source_id` retained for provenance.
- `exercise_muscle_contributions` contains region IDs only; every exercise has at least one.
- Exactly one `exercise_equipment_variants.is_primary = 1` per exercise; at least one variant.
- `movement_pattern='joint_action'` ⇔ `joint_action IS NOT NULL`; class `isolation` requires
  `joint_action`; all enum values are from §6.
- `wiki_claims.subject_kind` includes `exercise`, `muscle_region`, `muscle_group`,
  `equipment_family`, `equipment_subtype`, `glossary_term`, and `workout_structure`; references
  must resolve and are checked by tests. `last_reviewed` is not null for displayable content.
- E1–E3 claims must have at least one `journal` and one `institutional_education` citation at the
  application validation layer; no exercise-wide grade column exists.
- One primary `wiki_terms`/alias registry per locale; normalized alias uniqueness must be validated;
  hotlink-enabled aliases must be unambiguous.
- Block constraints in §3.4 must be enforced in the repository/domain layer and tested;
  `workout_blocks.rounds` is required for superset/circuit and null for straight. Target sets per
  non-straight position equal rounds. Duplicate exercises and missing rounds are rejected.
- `workout_set_logs` belongs to a block item where a plan exists; ad-hoc logs must use the same
  set/load validation. A set's load mode/value/unit combination follows §3.4.
- Localized fields must have both `en` and `es` for required v1.0 fields; fallback is explicit.
- Indexes are required for exercise name/category/equipment/body-area search, region/group
  membership, claim/citation joins, and block ordering. The implementation must not rely on
  unindexed JSON scans for primary filters.

**SPEC draft reconciliation:** the draft `exercise_entries(... primary_muscles_json,
secondary_muscles_json, movement_pattern, ...)`, `exercise_equipment`, and
`exercise_evidence_claims` shapes are replaced/superseded by the normalized tables above. The
existing `workout_blocks` draft is retained but extended with the round/load/validation fields.
`workout_logs` and analytics fields remain P1.10/P1.4.

---

## 13. Dataset requirements and completeness gates for P1.12

P1.12 must deliver a complete local EN/ES dataset and a review/completeness report. No placeholders
or fabricated citations.

> **Acceptance record (2026-12-30):** The Approver's merge-and-continue instruction accepted the
> P1.12 datasets after review: `exercise_catalog.json`, `muscle_wiki.json`, `exercise_wiki.json`,
> and `wiki_terms.json`. E4 exercise and term claims remain E4; muscle E2/E3 grades and all citation
> coverage are unchanged; machine-assisted Spanish and line-by-line human-review caveats remain.
> P2.12 UI/search/hotlink runtime is implemented, and Phase 5 P5.2 (2026-12-31) now seeds the
> accepted wiki tables locally at startup (2,985 claims, 106 citations, 4,115 direct links, 120
> terms, 748 table-storable aliases, 12,402 localized rows). Search remains the accepted local
> asset-backed scan. The review rule in §3.2 is unchanged: final content must be `reviewed` or
> `approved`, and `draft` content is never shown.

- **Coverage:** 897 source exercises by pinned ID; 24 groups; 63 canonical regions; 7 equipment
  families and their subtypes; curated terms.
- **Names:** canonical/common names and EN/ES localized names for every displayed entity; source
  IDs/names preserved; anatomical/common pairs verified.
- **Exercise records:** class, training category, movement pattern/joint action classified for all
  897; at least one equipment variant and exactly one primary; region contributions normalized;
  body-area tags derived; no group ID in a region list.
- **Source gaps:** the 137 null source-equipment rows resolved with provenance; the 3 regions with no
  source exercise association (`intercostals`, `iliotibial-band`, `achilles-tendon`) get wiki
  entries but no fabricated exercise mapping.
- **Claims/citations:** every substantive displayed statement has claim type, grade, caveats, and
  citation links; E1–E3 have ≥1 journal + ≥1 institutional source; E4 may omit; no placeholders.
- **Localization:** EN/ES for required fields; citation titles remain source-language; locale
  fallback verified by tests.
- **Hotlinks/terms:** curated registry populated; unambiguous aliases only; search and filters
  verified; no broad auto-linking.
- **No medical advice:** clinical/medical-adjacent wording reviewed; no diagnosis, treatment,
  rehabilitation prescription, or guaranteed outcome.
- **Attribution/license:** source pin, licenses, attributions, and review dates recorded; no
  muscle-map artwork copied.
- **Readability/tone:** plain-language summaries reviewed by Design; evidence-grade and
  limitations wording reviewed by Exercise Scientist/Approver.

### Verification checklist for P1.11/P2.12

- [ ] D-22/D-23 recorded and approved (done).
- [ ] Canonical taxonomy list exists for the chosen scope (done — MUSCLE_TAXONOMY).
- [ ] Every required entity has anatomical + colloquial name(s), EN/ES.
- [ ] Every required entity has a readable summary.
- [ ] Every required entity meets the D-23 citation count/type standard.
- [ ] Each citation has complete, verifiable provenance and a `last_verified` date.
- [ ] No fabricated/placeholder links; no medical advice; no unsupported causal claims.
- [ ] Link hand-off, if allowed, does not add app `INTERNET`; offline content still works.
- [ ] Approver/Design readability review complete.
- [ ] Tester confirms coverage on every displayed entity and the absence of missing citations.

---

## 14. Explicit out-of-scope for v1.0

- Diagnosis, treatment, rehabilitation prescriptions, or guaranteed outcomes.
- Remote/networked wiki fetching, third-party analytics, or tracking wiki reads outside the D-24
  opt-in policy.
- Calorie/calorie-burn metrics or decimal **body-weight** display.
- Unsourced or fabricated citations; “best exercise” rankings presented as universal truth.
- Individualized medical clearance or injury-risk prediction.
- Claiming evidence grades are medical advice or a user health score.

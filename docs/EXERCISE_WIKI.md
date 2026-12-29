# Exercise Science Wiki, Taxonomy, and Veracity — Draft v0.2

**Status:** Scope, rules, source/license, and evidence exception confirmed by the Approver on
2026-12-29 (D-22–D-32, D-33, D-34). Feature proposals are approved as F-011–F-019. Content is not
populated yet. D-05/D-09 are resolved (F-014/import inactive).  
**Owner:** Exercise Scientist (content/rubric/contracts), with Design (naming/summaries/visual
tokens), Coder (UI/data layer), and Infra (schema).  
**Related:** [PLAN.md](PLAN.md), [SPEC.md](SPEC.md), [ANALYTICS.md](ANALYTICS.md),
[MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md), [agents/exercise-scientist/SKILLS.md](agents/exercise-scientist/SKILLS.md)

This document defines the local **Exercise Science Wiki** and the taxonomy that keeps exercise
library entries, workout plans, logs, analytics, and UI labels coherent. It is the evidence/content
contract; production UI and schema are P2.12/P2.13 and P1.4.

**Key clarification:** “compound” vs “isolation” is an **exercise property**. “Superset” and
“circuit” are **workout structures** (blocks of multiple exercises), not properties of a single
exercise. Both are in scope, but they belong to different data models and UI surfaces.

---

## 1. Purpose

The Exercise Scientist maintains a **localized (English + Spanish), summarized, citation-backed wiki**
covering all **897 reference exercises**, 24 muscle groups, and 63 canonical muscle/region entries that:

1. Explains exercises, muscle groups/areas, equipment, movement patterns, and key training terms.
2. Hotlinks curated words in app copy to those wiki entries (tap → local entry → back).
3. Records how confident the evidence is for exercise claims (veracity/evidence grading) and
   which sources support them.
4. Catalogs the equipment families that perform each movement: selectorized/plate-loaded machines,
   cable stacks, Smith/guided machines, free weights, weighted calisthenics, bodyweight/calisthenics,
   bands/suspension, cardio machines, and conditioning tools.
5. Provides canonical colors/labels/icons (in partnership with Design) so exercises are easy to
   distinguish: equipment family, compound/isolation, body areas, block format, and evidence grade.

It is **educational, not medical advice**. It does not diagnose, treat, prescribe, or promise
outcomes.

---

## 2. Non-negotiables

- **Local-only.** Wiki content, hotlink resolution, and evidence metadata work offline. No network
  request is required to read a summary or show a citation. D-23 confirmed explicit system-browser
  hand-off for citation links; the app still declares no `INTERNET` permission.
- **Cited, not invented.** Every substantive claim (e.g., primary muscles trained, movement
  description, equipment mechanics) maps to attributable sources. No fabricated/placeholder links.
- **Claim-level evidence.** “Veracity” is a transparent evidence grade for a claim, not an
  “truth percentage” or a promise that an exercise is best for a person.
- **No medical advice.** No diagnosis, treatment, rehabilitation prescription, pain management
  advice, or guaranteed outcome. Users should seek qualified care for medical concerns.
- **Color is never the only signal.** Every badge also has text, icon/shape, and/or position; the
  design must pass contrast and color-blind checks.
- **Localization-ready.** Entries, aliases, summaries, labels, and hotlink terms are keyed by locale
  and fall back explicitly; source citations remain in their original bibliographic language.
- **Curated hotlinks.** Only approved terms/aliases become links. We do not auto-link every
  occurrence of a common word.
- **One canonical taxonomy.** The Exercise Scientist owns canonical IDs and terminology; the Data
  Analyst consumes them for muscle/equipment coverage and never redefines them; Design labels and
  colors them; Coder renders them.

---

## 3. Wiki content model

### 3.1 Entities

| Entity | Required content |
|---|---|
| **Exercise** | canonical name, aliases (localized), plain summary, exercise class (compound/isolation/cardio/mobility/balance), movement pattern, primary/secondary muscle IDs, body areas, equipment variants, setup/technique summary, evidence claims + citations, revision date |
| **Muscle / muscle group** | anatomical name, colloquial name(s), summary, group roll-up (63 muscle/region IDs ↔ 24 groups), role in movement, citations |
| **Equipment** | equipment family + subtype, label/icon/color token, examples, which exercise variants can use it |
| **Workout structure** | straight set, superset, circuit definitions, grouping rules, set/rep/load semantics |
| **Glossary term** | terms/aliases that can be hotlinked (e.g., compound, isolation, superset, circuit, RPE, progressive overload, body area, machine type) |
| **Evidence claim** | claim text/ID, linked entity, evidence grade, source IDs, caveats, last reviewed |

Confirmed D-22: all **897 reference exercises**, 24 groups, and 63 canonical muscle/region entries, surfaced in
the exercise library, workout builder, and inline app terms. Exercise names include anatomical and
colloquial terms where applicable. A term may be shown differently by locale, but its canonical ID
stays stable.

### 3.2 Proposed exercise record

```json
{
  "exercise_id": "stable_id",
  "canonical_name": "Leg press",
  "localized_names": {"en": "Leg press", "es": "Prensa de piernas"},
  "exercise_class": "compound",
  "movement_pattern": "knee_extension_compound",
  "primary_muscles": ["quadriceps"],
  "secondary_muscles": ["gluteus_maximus", "hamstrings"],
  "body_areas": ["lower_body", "quadriceps"],
  "equipment_variants": [
    {"equipment_id": "plate_loaded_leg_press", "family": "machine"},
    {"equipment_id": "selectorized_leg_press", "family": "machine"}
  ],
  "summary_key": "wiki.exercise.leg_press.summary",
  "technique_summary_key": "wiki.exercise.leg_press.technique",
  "evidence_claims": [
    {
      "claim_id": "claim_leg_press_primary_quads",
      "claim_key": "wiki.claim.leg_press_primary_quads",
      "evidence_grade": "E2",
      "citation_ids": ["citation_1", "citation_2"],
      "caveats": "grade/limitations text key"
    }
  ],
  "last_reviewed": "YYYY-MM-DD"
}
```

**Sets, reps, and load:** plan targets and actual logs use structured fields, not prose. A planned
block carries target sets/reps/load (or RPE); a completed set carries reps + load + unit. Confirmed
D-27: **training load** (weights lifted) may be displayed exactly for planning/logging and
strength-volume analytics; **body weight** remains a separate concept shown only as trend
arrows/range bands.

### 3.3 Workout structures — distinct from exercise classes

| Structure | Definition | Example |
|---|---|---|
| **Straight set** | Perform all sets of one exercise before moving on | 4 × 8 leg press |
| **Superset** | Two or more exercises performed back-to-back before resting; could target opposing or related areas | Leg press + leg curl |
| **Circuit** | A sequence of exercises performed for rounds, generally with minimal rest between stations | Squat → press → row × 3 rounds |

- `compound` is an exercise class (multi-joint), not a block type.
- A block has a structure type, ordered exercises, target sets, reps range, load/unit or RPE, rest
  (optional), and notes. Logs record actual sets/reps/load/RPE.
- Superset/circuit validation must catch single-exercise supersets, duplicate exercise positions,
  and missing rounds. D-27 confirmed straight sets, supersets, circuits, sets/reps/load/RPE and
  variants; exact variant rules are P1.11.

---

## 4. Equipment taxonomy (confirmed scope D-26)

Equipment families are broad color/icon classes; subtypes carry labels and can be filtered. D-26
confirmed primary color by equipment family, broad families/subtypes (not every vendor model),
and labels/icons/shapes for class/body area/block/evidence; final palette tokens are P1.13.

| Family | Included subtypes (examples) | Colloquial example |
|---|---|---|
| **Machine** | selectorized/pin-loaded, plate-loaded, cable stack, Smith/guided, leg press, hack squat, leg extension/curl, hip abduction/adduction, chest press, lat pulldown, seated row, pec deck, shoulder press, calf raise, glute kickback | “the leg press machine” |
| **Free weights** | barbell, dumbbell, kettlebell, EZ bar, weight plates, landmine | “free weights” |
| **Weighted calisthenics** | weight vest, dip belt/plate, chains, weighted bodyweight | “weighted pull-ups” |
| **Bodyweight / calisthenics** | pull-up bar, dip bars, parallettes, rings, bench, box, ab wheel, floor | “bodyweight” |
| **Bands / suspension** | resistance bands/tubes, suspension trainer/rings | “bands” |
| **Cardio equipment** | treadmill, cycle, elliptical, rower, stair climber, ski/arm ergometer | “the bike” |
| **Conditioning / functional** | sled, battle ropes, medicine ball, farmer’s handles, sandbag | “conditioning” |

Every exercise should identify which equipment variants can perform it, not only one default
machine. This supports filtering, substitutes, and consistent color-coded cards.

---

## 5. Veracity / evidence grading (confirmed D-25)

“Veracity” is graded **per claim** (e.g., “leg press primarily trains the quadriceps”) rather than
one opaque score for an exercise. Proposed grades:

| Grade | Meaning | Source expectation |
|---|---|---|
| **E1 — Strong** | Consistent direct evidence from multiple high-quality reviews/position stands | Multiple systematic reviews/meta-analyses or authoritative position statements |
| **E2 — Moderate** | Direct peer-reviewed evidence or strong anatomical/biomechanical consensus | At least peer-reviewed studies or an authoritative anatomy reference; limitations noted |
| **E3 — Limited** | Limited, mixed, or indirect evidence | Small/heterogeneous studies or expert-level educational sources; caveats required |
| **E4 — Insufficient** | No adequate direct evidence; claim shown as provisional or omitted from user-facing claims | No source; do not present as fact |

- Display: grade label + evidence icon + citation links + last-review date. Do not show a fake
  “truth percentage.”
- D-23 requires 1+ peer-reviewed journal source **and** 1+ `.edu`/institutional educational source
  per supported claim, with a readable per-citation takeaway. No predatory or unsupported sources.
- A grade reflects the evidence for the claim, not the exercise's value or medical suitability.
- Every citation stores title, authors/organization, year, journal/publisher, DOI/PMID/URL (when
  available), source kind, a short readable takeaway, and `last_verified` date.
- If a claim cannot be supported, it is removed or downgraded; never invent a citation.

Confirmed 2026-12-29: claim-level E1–E4 display with citations/caveats/review dates, no numeric
truth score, and no single exercise-wide grade. D-23 confirmed 1 peer-reviewed journal + 1
institutional educational source per supported claim; D-32 covers insufficient E4 claims.

---

## 6. Exercise classification and body areas

- **Exercise class:** compound, isolation, cardio, mobility, balance. Confirmed: a compound flag
  marks multi-joint exercises (e.g., squat, deadlift, bench press, row) while isolation marks
  single-joint work (e.g., leg extension, biceps curl, lateral raise).
- **Movement pattern:** squat, hinge, horizontal push/pull, vertical push/pull, carry, rotation,
  anti-rotation, locomotion, etc. The final controlled vocabulary is P1.11.
- **Body areas affected:** primary muscles, secondary muscles, and regional roll-ups (e.g., upper
  body, lower body, core, full body). Every exercise displays a body-area chip plus a muscle map.
- **Anatomical/colloquial naming:** each muscle/group and exercise has an anatomical name plus
  common name(s), e.g., *gluteus maximus* / “glutes”; *quadriceps femoris* / “quads.” D-22 confirmed
  this for all 24 groups, 63 canonical muscle/region entries, and 897 exercises.

---

## 7. Color, label, and design system (confirmed semantic mapping D-26; final tokens Design P1.13)

We need a **multi-channel** system rather than “color-only” categories:

1. **Equipment family color** — the primary color code (machine, free weights, weighted
   calisthenics, bodyweight/calisthenics, bands/suspension, cardio, conditioning). Each also has a
   distinct icon and text label.
2. **Exercise class shape/icon** — compound vs isolation etc. indicated by a badge shape/glyph plus
   the word. If a user cannot distinguish colors, the class is still readable.
3. **Body-area visualization** — muscle map/heatmap with labeled region chips; no single color
   carries success/failure or medical meaning.
4. **Workout structure connector** — supersets/circuits use explicit group brackets/connectors and
   labels (“Superset”, “Circuit ×3”), not just a color.
5. **Evidence grade glyph** — E1–E4 as letter/glyph + label + citation link, not a color alone.
6. **Wiki hotlink** — a consistent inline link treatment (e.g., underline/dotted underline + link
   icon) with accessible contrast; term tap opens the local wiki entry.

Confirmed D-26: primary color encodes equipment family; class, body-area, block-format, and
evidence grade use additional labeled/icon/shape channels; equipment scope is broad families plus
subtypes, not every vendor model. The palette must be visibly distinct from food color semantics
and tested for contrast/color-blind accessibility. Design (P1.13) defines final tokens; Exercise
Scientist defines category labels and IDs; Coder never invents category colors independently.

### 7.1 Candidate equipment color cues (D-26; not final tokens)

| Equipment family | Proposed color cue | Text label / icon (always present) |
|---|---|---|
| Machine (all subtypes) | Teal | “Machine” + machine glyph; subtype label/filter |
| Free weights | Amber | “Free weights” + dumbbell glyph |
| Weighted calisthenics | Orange | “Weighted calisthenics” + vest/belt glyph |
| Bodyweight / calisthenics | Green | “Bodyweight” + body glyph |
| Bands / suspension | Violet | “Bands” / “Suspension” + band/ring glyph |
| Cardio equipment | Rose | “Cardio” + pulse/heart glyph |
| Conditioning / functional | Slate | “Conditioning” + sled/rope glyph |

Exercise class (compound/isolation/cardio/mobility/balance) uses a **shape/icon + label**; block
format (straight set/superset/circuit) uses **connectors/brackets + label**; evidence grades use a
letter/glyph + label. These are additional channels, not replacements for color. D-26 confirmed
equipment-family color as the primary color dimension; P1.13 validates final tokens, contrast,
color-blind separation, and distinction from food/avatar colors.

---

## 8. Local wiki and hotlink behavior (confirmed D-28/D-29)

- Wiki entries are local assets/tables with stable canonical IDs, localized display names, aliases,
  summaries, and cross-references.
- **Hotlinks:** D-29 confirmed curated term IDs + alias registry; app copy links approved terms;
  tapping opens a local sheet/page with a back-path and related terms. Auto-linking is limited to
  curated terms/aliases with locale-aware matching (avoid false positives like “press”).
- **Search/filter:** confirmed browse/filter by equipment family, body area, exercise class, and
  evidence grade. Search scope details are finalized in P1.11.
- **Localization:** D-28 confirmed English + Spanish for entry text, aliases, labels, and wiki UI
  strings; citations stay in source language. Fallback is explicit (e.g., English if a locale entry
  is missing).
- **Accessibility:** text alternative for every icon/color, focusable links, scalable text, and
  readable summaries.
- **No network needed:** summaries/citations/flags work offline; D-23 explicit browser hand-off
  never adds app `INTERNET`.

---

## 9. Integration points

- **Exercise library / workout builder:** filter by equipment, body area, class; show badges;
  select variants; add to straight sets, supersets, and circuits with target sets/reps/load.
- **Logging:** actual sets, reps, load/unit, RPE; block structure stored with the plan.
- **Analytics:** consume canonical exercise/muscle/equipment IDs for coverage and strength-volume
  metrics; exercise veracity grades are not user-performance metrics.
- **Avatar:** muscle group mapping uses the same 24-group canonical IDs.
- **Insights:** may hotlink term references to wiki entries; never present evidence grades as the
  user's health status.
- **Profile normalization:** maps PDF exercise vocabulary to the canonical exercise/taxonomy IDs
  via P1.11/P1.12.

---

## 10. Tasks and ownership (confirmed)

- **P1.11 — Exercise science wiki/taxonomy/veracity contract** (Exercise Scientist; Design review):
  this document v1.0; finalize entity/claim/equipment/classification/veracity/hotlink contracts and
  schema requirements. D-22–D-30 confirmed; D-31/D-32 affect the dataset.
- **P1.12 — Exercise wiki dataset** (Exercise Scientist + Design): populate v1.0 scope with all
  **897 exercises**, 24 groups, 63 canonical muscle/region entries; EN/ES names/summaries, equipment variants, body areas,
  classes, evidence grades, and verified citations; local dataset. Depends on D-31/D-32.
- **P1.13 — Exercise taxonomy/wiki visual system** (Design): color/icon/label system, badges,
  wiki cards and hotlink styling; accessible and coherent with food/avatar colors.
- **P2.12 — Exercise wiki/hotlink/classification UI** (Coder; PF-008): entry sheets, term
  hotlinks, filters, color/label badges, evidence/citations; no network.
- **P2.13 — Workout block builder and load logging** (Coder; PF-009): straight sets, supersets,
  circuits, target/actual sets, reps, load units, RPE; validation.
- **P1.10/P2.10 analytics** consumes the canonical taxonomy; it does not own exercise evidence or
  re-define muscle/equipment IDs.
- **Tester:** checks every displayed entity's names, citations, body areas, equipment variants,
  color+label accessibility, hotlink resolution/back path, block validation, and offline behavior.
- **Approver:** approves the wiki scope, evidence standard, veracity rubric, and any medical-adjacent
  wording.

## 11. Confirmed scope and remaining questions

Confirmed by the Approver on 2026-12-29 (D-22–D-30):

- **D-22:** all 897 exercises + 24 groups + 63 canonical muscle regions; wiki/hotlinks surfaced across exercise
  library, workout builder, and inline app terms.
- **D-23:** 1+ peer-reviewed journal + 1+ `.edu`/institutional educational source per supported
  claim, readable per-citation takeaway, explicit browser hand-off allowed.
- **D-24:** local UI events off by default, opt-in, screen ID/time only, purge on disable.
- **D-25:** claim-level E1–E4 grades + citations, no numeric score.
- **D-26:** primary color by equipment family; labels/icons/shapes for class/body area/block/
  evidence; broad family/subtype equipment catalog.
- **D-27:** straight sets, supersets, circuits; sets, reps, load units, rest, RPE; training load
  display allowed, body weight trend-only.
- **D-28:** English + Spanish now, localization-ready for more.
- **D-29:** curated term IDs + aliases, local sheet, search/filter, no broad auto-linking.
- **D-30:** Exercise Scientist owns content/rubric/contracts; Coder implements UI/data layer.

Confirmed for P1.12 and later:

- **D-31:** pin [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) exercise data
  (IDs/names/muscle mapping from
  [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db), Unlicense/public domain);
  **do not use muscle-map artwork**; use our approved body SVG. Attribute both projects, verify the
  897 count and mapping, and enrich equipment families/subtypes.
- **D-32:** claims with no adequate direct evidence may be shown as E4 without the 2-source
  requirement (omission allowed); E1–E3 claims still need 1 journal + 1 institutional source.
- **D-05/D-09:** feature proposals approved and numbered F-011–F-019 (PF labels retained as
  aliases); F-014/runtime import remains inactive. P1.7 uses aggregate-only findings.
- **Open content risk:** 897 exercises × claims × citations × EN/ES; see R-038. No placeholders.
- **D-33 — 63-region scope:** all 63 group-bearing source regions are canonical (61 muscle regions +
  2 tendon regions). P1.11 must publish canonical names, aliases, and the 63→24 roll-up.
- **Source effort:** 897 exercises × claims × 2 sources × EN/ES is a large content workload;
  confirm the evidence-complete gate remains required for v1.0.

## 12. Explicit out-of-scope for v0.1

- Diagnosis, treatment, rehabilitation prescriptions, or guaranteed outcomes.
- Remote/networked wiki fetching, third-party analytics, or tracking of wiki reads outside the
  D-24 opt-in policy.
- Calorie/calorie-burn metrics or decimal **body-weight** display.
- Unsourced or fabricated citations; “best exercise” rankings presented as universal truth.
- Claiming evidence grades are medical advice or a user health score.

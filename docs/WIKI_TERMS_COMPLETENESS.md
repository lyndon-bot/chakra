# P1.12 Wiki Terms and Hotlink Registry — Completeness Report (Accepted)

**Status:** P1.12 accepted on 2026-12-30 after the Approver merge instruction; dataset scope and E4/no-medical-advice standard approved, **not a line-by-line Exercise Scientist/Design or native-Spanish review**.  
**Date:** 2026-12-30 (America/Mexico_City)  
**Feature/task:** F-017 / P1.12  
**Owner:** Exercise Scientist (content/evidence) + Design (naming/readability); Coder implements the data layer.  
**Dataset:** [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json) — single file, no split.  
**Builds on:** [`assets/data/exercise_catalog.json`](../assets/data/exercise_catalog.json) (equipment families/subtypes and source labels), [`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json) (89 source aliases and canonical targets), and [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json) (read-only terminology reference).  
**Contract:** [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §§3.4, 4, 6, 8, 11–13; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md); [SCHEMA.md](SCHEMA.md) §2.5.  
**Validation:** [`test/wiki_terms_test.dart`](../test/wiki_terms_test.dart).  
**Generator:** [`tool/build_wiki_terms.py`](../tool/build_wiki_terms.py) — deterministic rebuild of the JSON from the pinned inputs and this registry's authored dictionaries.

This slice adds the **curated glossary/workout-structure terms, canonical equipment terms, and
locale-aware hotlink/search alias registry** over the existing P1.12 muscle, catalog, and
exercise-wiki assets. It is accepted for P1.12 (approval recorded 2026-12-30 after the Approver
merge instruction): D-23/E4 honesty and no-medical-advice scope were accepted, while line-by-line
Exercise Scientist/Design review and native-Spanish review remain quality caveats. At acceptance (2026-12-30), no production UI, P2.12 search/hotlink runtime, schema/migration,
or seeding was included; those were follow-ups. **Phase 5 update 2026-12-31:** P2.12 runtime is
implemented and P5.2 seeds the accepted wiki tables locally at startup (2,985 claims, 106
citations, 4,115 direct links, 120 terms, 748 table-storable aliases, 12,402 localized rows);
search remains the accepted asset-backed local scan. No medical advice, diagnosis, treatment, or
prescription content is created.

## 1. Deliverables in this slice

| File | Purpose |
|---|---|
| `assets/data/wiki_terms.json` | Single documented JSON dataset: 120 terms, 120 E4 project-definition claims, 0 citations, 938 locale-aware alias rows (89 preserved muscle source aliases plus curated Spanish/equipment/glossary aliases), equipment coverage/usage metadata, alias policy, seeding contract, counts, review notes, gaps, and attribution. |
| `test/wiki_terms_test.dart` | Deterministic Dart/Flutter validation of required term IDs, equipment coverage, ID collisions, EN/ES labels/summaries, claim/citation rules, alias normalization/uniqueness/target resolution, muscle target preservation, Spanish alias coverage, hotlink ambiguity/generic-word rules, counts, and placeholders. |
| `docs/WIKI_TERMS_COMPLETENESS.md` | This report. |
| `tool/build_wiki_terms.py` | Deterministic generator reading the pinned catalog and muscle alias registry; writes only `assets/data/wiki_terms.json`. |
| Cross-links in `docs/MUSCLE_WIKI_COMPLETENESS.md`, `docs/EXERCISE_WIKI_COMPLETENESS.md`, and `docs/EXERCISE_CATALOG_COMPLETENESS.md` | Point the existing P1.12 completeness reports at this terms/hotlink dataset. |

No production widget/UI, Drift schema/migration, pubspec, `exercise_catalog.json`,
`exercise_howto.json`, `exercise_wiki.json`, or `muscle_wiki.json` was changed. No image files
were added. No new external citation or license record was added, so
[ATTRIBUTIONS.md](ATTRIBUTIONS.md) is unchanged.

## 2. Coverage

| Check | Result |
|---|---:|
| Curated glossary/workout-structure/classification terms (`term.*`) | **47** |
| Equipment family terms | **7 / 7** |
| Equipment subtype terms | **66 / 66** |
| Total wiki terms | **120** |
| Terms with EN/ES labels | **120 / 120** |
| Terms with EN/ES summaries | **120 / 120** |
| Terms with related-term links | **120 / 120** |
| Terms with review state and `last_reviewed` | **120 / 120** |
| Terms with `review_state: approved` | **120 / 120** |
| Claims (one `definition` claim per term) | **120** |
| Claims with EN/ES text and EN/ES caveat | **120 / 120** |
| Claims graded `E4` | **120 / 120** |
| Claims with `review_state: approved` | **120 / 120** |
| Claims graded `E1`–`E3` | **0** |
| Citations added | **0** |
| Alias rows | **938** (EN 476, ES 462) |
| Hotlink-enabled alias rows | **359** (EN 170, ES 189) |
| Search-only alias rows | **579** (EN 306, ES 273) |
| Multi-target alias rows (all search-only) | **42** |
| Preserved muscle source aliases | **89 / 89** |
| Muscle source aliases with at least one Spanish alias | **89 / 89** |

### 2.1 Terms by type

| `term_type` | Count | Examples |
|---|---:|---|
| `workout_structure` | 5 | `term.straight_set`, `term.superset`, `term.circuit`, `term.round`, `term.workout_block` |
| `workout_variable` | 7 | `term.set`, `term.reps`, `term.load`, `term.rpe`, `term.rest`, `term.tempo`, `term.range_of_motion` |
| `classification_concept` | 4 | `term.exercise_class`, `term.training_category`, `term.movement_pattern`, `term.joint_action` |
| `exercise_class` | 5 | `term.class.compound`, `term.class.isolation`, `term.class.cardio`, `term.class.mobility`, `term.class.balance` |
| `training_category` | 7 | `term.category.strength`, `term.category.stretching`, `term.category.plyometrics`, `term.category.cardio`, `term.category.powerlifting`, `term.category.strongman`, `term.category.olympic_weightlifting` |
| `movement_pattern` | 19 | `term.pattern.squat`, `term.pattern.hinge`, `term.pattern.anti_rotation`, `term.pattern.joint_action`, `term.pattern.other` |
| `equipment_family` | 7 | `term.equipment.machine`, `term.equipment.free_weights`, … |
| `equipment_subtype` | 66 | `term.equipment.barbell`, `term.equipment.selectorized_machine`, `term.equipment.other_machine`, … |
| **Total** | **120** | |

Required terms are present with their stable `term.*` IDs: `term.straight_set`, `term.superset`,
`term.circuit`, `term.round`, `term.set`, `term.reps`, `term.load`, `term.rpe`, `term.rest`,
`term.tempo`, and `term.range_of_motion`. IDs are unique, use the `term.*` namespace, and do not
collide with the 24 muscle-group IDs, 63 muscle-region IDs, 897 exercise IDs, equipment family
IDs, or equipment subtype IDs.

## 3. Equipment coverage

All 7 families and all 66 subtypes from `docs/EXERCISE_WIKI.md` §4 and
`exercise_catalog.json` are present as canonical equipment terms. Each equipment term keeps the
canonical equipment ID in `equipment_family_id`/`equipment_subtype_id`, while its wiki term ID is
`term.equipment.<canonical-id>`. Family terms link to their subtype terms; subtype terms link back
to their family.

| Family term | EN label | ES label | Subtypes in catalog | Subtypes defined | Subtypes with catalog variant usage |
|---|---|---|---:|---:|---:|
| `term.equipment.machine` | Machine | Máquina | 20 | 20 | 16 |
| `term.equipment.free_weights` | Free weights | Peso libre | 8 | 8 | 7 |
| `term.equipment.weighted_calisthenics` | Weighted calisthenics | Calistenia con peso | 5 | 5 | 4 |
| `term.equipment.bodyweight_calisthenics` | Bodyweight / calisthenics | Peso corporal / calistenia | 13 | 13 | 10 |
| `term.equipment.bands_suspension` | Bands / suspension | Bandas / suspensión | 4 | 4 | 2 |
| `term.equipment.cardio_equipment` | Cardio equipment | Equipo de cardio | 8 | 8 | 6 |
| `term.equipment.conditioning_functional` | Conditioning / functional | Acondicionamiento / funcional | 8 | 8 | 7 |
| **Total** | | | **66** | **66** | **52** |

- **All 7 families currently have at least one catalog variant**, so there is no zero-usage family
  in this accepted dataset. Coverage is deliberately **taxonomy-complete, not usage-driven**.
- **14 subtypes have no current catalog variant usage** and are still fully defined: 
  `selectorized_machine`, `lat_pulldown_machine`, `glute_kickback_machine`, `assisted_machine`,
  `landmine`, `weighted_bodyweight`, `floor`, `parallettes`, `wall`, `resistance_tube`,
  `other_bands_suspension`, `skierg`, `arm_ergometer`, and `plyo_box`. The dataset lists them in
  `equipment_coverage.subtypes_without_catalog_variant_usage`.
- Every exercise variant in the catalog resolves to a covered equipment subtype term.
- The `other_*` catch-all subtypes are present and searchable but never hotlink-enabled.
- Labels for used subtypes align with the existing accepted exercise-wiki dataset, with one
  documented exception: `skierg` uses the generic label **Ski ergometer** / **Ergómetro de esquí**
  here (and **SkiErg** is a search-only alias), while `exercise_wiki.json` still uses the source
  label `SkiErg`. The exercise-wiki file was not modified. The brand/source surface is not
  hotlink-enabled.

## 4. Locale-aware alias registry and hotlink curation

### 4.1 Shape and normalization

Each alias row has `alias_id`, `alias`, `normalized_alias`, `locale`, one or more `targets`
(`target_kind` + `target_id`), `hotlink_enabled`, `search_only`, `sort_order`, `sources`, and
`source_aliases`. Normalization is lowercase + diacritic stripping + non-alphanumeric-to-space +
whitespace collapse; the Dart test independently recomputes every stored key. The unique key is
`locale + normalized_alias`.

Documented target kinds:

- `wiki_term` — term ID in `terms[]` (glossary, classification, and equipment terms);
- `muscle_group` — canonical group ID from `muscle_wiki.json`;
- `muscle_region` — canonical region ID from `muscle_wiki.json`.

Muscle targets preserve the source registry mapping: `group:<id>` → `muscle_group` and
`region:<id>` → `muscle_region`. The original hyphenated source spelling is retained in
`source_aliases`; the English matching surface uses spaces. Multi-target source aliases remain
search-only.

### 4.2 Counts

| Locale | Alias rows | Hotlink-enabled | Search-only | Multi-target (within search-only) |
|---|---:|---:|---:|---:|
| `en` | 476 | 170 | 306 | 19 |
| `es` | 462 | 189 | 273 | 23 |
| **Total** | **938** | **359** | **579** | **42** |

Target references across alias rows: 760 `wiki_term`, 117 `muscle_group`, 120 `muscle_region`
(alias rows can have multiple targets). Alias rows by target category:

- **748** rows have exactly one `wiki_term` target and can map to `wiki_term_aliases`;
  **301** of those are hotlink-enabled and **447** are search-only.
- **6** rows have multiple `wiki_term` targets (for example the EN/ES `cardio` class/category and
  `balance` class/movement-pattern labels, and Spanish `estiramiento` category/pattern); all are
  search-only.
- **184** rows involve at least one muscle-group/region target; **58** of these are hotlink-enabled
  anatomical aliases and **126** are search-only. These are registry/search inputs rather than
  `wiki_term_aliases` rows (see §6).

### 4.3 Hotlink selection rationale

The allowlist is a **conservative curated subset**: hotlink rows are fewer than half of the alias
rows in each locale. A surface is hotlink-enabled only when:

1. the normalized surface is on the authored allowlist;
2. it resolves to exactly one target;
3. it is not a short/common word, generic equipment word, body-location-only word, brand/source
   label, or multi-target surface; and
4. the local test's independent generic/search-only list does not contain it.

Enabled examples include `superset`, `circuit`, `RPE`, `range of motion`, `straight set`,
`training load`, `training category`, `movement pattern`, distinctive class/category/movement
phrases, distinctive equipment labels such as `barbell`, `dumbbell`, `kettlebell`, `treadmill`,
`rowing machine`, and conservative muscle anatomy terms such as `anterior deltoid`, `bicep`,
`glute`, `hamstring`, and `quadriceps femoris`. Spanish examples include `superserie`, `circuito`,
`RPE`, `rango de movimiento`, `serie directa`, `barra de pesas`, `mancuerna`, `cinta de correr`,
and `bíceps`. `circuit` and `RPE` are deliberately enabled as distinct workout-structure/training
terms; the generic variables `set`, `reps`, `rest`, `load`, `round`, and `tempo` stay search-only
to avoid broad auto-linking.

Deliberately **search-only** examples include:

- short/common or generic terms: `set`, `reps`, `rep`, `rest`, `load`, `round`, `tempo`, `other`,
  `cardio`, `balance`, `stretch`, `stretching`;
- generic equipment surfaces: `machine`, `bench`, `box`, `wall`, `floor`, `bodyweight`, `rings`,
  `chains`, `sled`, `tire`, `landmine`, and `other_*` labels;
- source/brand surfaces: `SkiErg`, `skierg`, `ski erg`;
- multi-target aliases such as `arms`, `back`, `legs`, `thighs`, `waist`, `pecs`,
  `biceps brachii`, `gastrocnemius`, `rectus abdominis`, `Cardio`, `Balance`, Spanish
  `Estiramiento`, `Equilibrio`, `Cardio`, `máquina de remo` (rower vs seated-row machine), and
  other source multi-target aliases;
- broad colloquial/body-location mappings inherited from the muscle registry, such as `spine`,
  `stomach`, `shoulder`, `calf`, `shin`, `butt`, `trap`, `traps`, `lat`, `lats`, `quad`, `quads`,
  `pecs`, and `hams`.

The muscle candidates keep their source canonical targets even where the colloquial mapping is
broad (for example `lower chest` → `mid-chest`, `spine` → `erector-spinae`, `stomach` → `abs`).
Those broad surfaces stay search-only; a conservative set of specific anatomy terms is
hotlink-enabled. The source `hotlink_candidate` flag is not carried over.

### 4.4 Spanish alias coverage

- **89 / 89** existing muscle-group/region source aliases have at least one curated Spanish alias
  (95 Spanish muscle-alias rows, some shared across source aliases after normalization).
- **120 / 120** terms have Spanish labels and Spanish summaries.
- Spanish aliases were added for defensible anatomical, fitness, and equipment terminology
  (for example `deltoides anterior`, `isquiotibiales`, `banda iliotibial`, `pesa rusa`, `mancuerna`,
  `cinta de correr`, `prensa de piernas`). Regional variants such as `caminadora`/`trotadora` are
  included as search/hotlink candidate aliases.
- Spanish is authored/machine-assisted content accepted for P1.12; it has **not** completed
  native-speaker, Design, or Exercise Scientist review, and acceptance is not a translation-quality
  upgrade.

### 4.5 Equipment labels and aliases

Equipment labels and definitions use the contract/catalog taxonomy. The Spanish labels for used
subtypes align with `exercise_wiki.json`'s generated labels (for example `barra`, `mancuerna`,
`máquina de poleas`, `cinta de correr`), except `skierg` as noted in §3. Source equipment labels
from the catalog (`body only`, `bands`, `cable`, `exercise ball`, `foam roll`, `e-z curl bar`, etc.)
are included as search aliases; some are intentionally hotlink-disabled because they are generic,
short, or brand-adjacent.

## 5. Claims, evidence, and citation status

Every term has one `definition` claim with EN/ES text equal to its summary and an EN/ES caveat.
All 120 claims are:

- `evidence_grade: E4` (project-defined teaching vocabulary; no adequate direct journal/institutional
  evidence was established for these definitions);
- `review_state: approved`;
- without citation IDs (`citation_ids: []`), with source references pointing to the relevant
  contract section and/or `exercise_catalog.json` equipment data.

| Claim type | E1 | E2 | E3 | E4 | Total |
|---|---:|---:|---:|---:|---:|
| `definition` | 0 | 0 | 0 | 120 | 120 |
| **Total** | **0** | **0** | **0** | **120** | **120** |

- **No E1–E3 claims** and **no citation records** were created. No journal, institutional, or
  reference-work citation was invented or copied into this slice.
- The definitions describe project vocabulary (workout structures, load/rest/RPE/tempo semantics,
  class/category/movement-pattern vocabularies, and equipment labels); they are not presented as
  peer-reviewed biomechanical evidence. Acceptance did not change the E4 grades, caveats, or
  zero-citation coverage.
- No `training_effect` or `safety_consideration` claim type is used. The test rejects
  medical/diagnostic/treatment/prescription wording in term summaries and claims.
- If any definition is later upgraded to E1–E3, it needs a verified claim-specific peer-reviewed
  journal source plus an institutional educational source and full human verification. The current
  slice deliberately makes no such claim.

## 6. Seeding contract and schema notes

The dataset is accepted for P1.12, but **production seeding is not included; do not seed production
tables from it** without a separate approved seeding task. The dataset documents its intended
mapping:

- `terms[]` → `wiki_terms` (stable `term.*` ID, `term_type`, label/summary keys, review state,
  last reviewed; inline EN/ES text can populate `localized_text`).
- `aliases[]` rows with exactly one `wiki_term` target → `wiki_term_aliases` (term ID, locale,
  alias, normalized alias, hotlink flag, sort order).
- Multi-target aliases and muscle-group/region-target aliases are **registry/search inputs**, not
  rows in the current `wiki_term_aliases` shape (which requires a single `term_id`). This includes
  58 hotlink-enabled muscle-target aliases; exposing those as entity hotlinks requires a P2.12
  search/adapter or a schema decision. No schema change is made here.
- All aliases remain search candidates; only `hotlink_enabled` aliases may auto-link, matching
  whole tokens/phrases longest-first and case/accent-insensitively. No runtime search or UI is
  included in this dataset; P2.12 runtime remains pending.
- Proposed localization keys are documented as `wiki.term.<slug>.label`,
  `wiki.term.<slug>.summary`, `wiki.term.<slug>.claim.definition`, and the shared
  `wiki.term.caveat.project_definition`. The dataset is inline accepted text, not seeded
  `localized_text` rows.

## 7. Review state and verification

### Review states

**Acceptance:** The Approver accepted P1.12 on 2026-12-30 with the merge instruction, and the
dataset is merged to `develop` as `9d3a18d`. Acceptance covers dataset scope, E4 honesty, and the
no-medical-advice review; it is not a claim that every label, definition, alias, or translation
received line-by-line human review. Evidence grades, caveats, and citation coverage are unchanged.

| Record | State | Meaning |
|---|---|---|
| Dataset | `approved` (`status: accepted`) | Accepted for F-017/P1.12 on 2026-12-30 after the Approver merge; not production seeded. |
| Terms | `approved` | Authored definitions/labels/aliases accepted; Exercise Scientist/Design/native-Spanish quality-review caveats remain. |
| Claims | `approved` | E4 project definitions with caveats; all 120 remain E4 and uncited; line-by-line human review remains a caveat. |
| Citations | none | No external citation records in this slice; citation coverage unchanged at zero. |
| Hotlink flags | accepted | Curated conservative allowlist accepted for the dataset; runtime behavior remains pending P2.12. |

**What was verified:** contract/catalog/muscle-alias alignment; 7/7 families and 66/66 subtypes;
all required glossary/classification IDs; IDs do not collide with group/region/exercise/equipment
namespaces; EN/ES labels/summaries and caveats; alias normalization and per-locale uniqueness;
target resolution to known terms/groups/regions; 89/89 preserved muscle targets and Spanish
coverage; multi-target aliases are search-only; hotlink-enabled aliases resolve to exactly one
target and exclude the documented generic/brand/ambiguous surfaces; no placeholder strings; no
term-level medical claims; top-level counts are internally consistent; deterministic generator
reproduction of the accepted state; Approver acceptance recorded on 2026-12-30. Validation results
are in §9.

**What was not verified:** line-by-line Exercise Scientist review of definitions and the hotlink
allowlist; Design readability/label review; native-Spanish review; full-text or external evidence
review (none was added); runtime search/hotlink/sheet behavior; production table seeding; UI
integration; accessibility; browser citation hand-off. The `exercise_wiki.json` label `SkiErg`
and the generic label used here remain an open consistency caveat. Acceptance is not a
translation-quality or evidence upgrade.

## 8. Unresolved gaps and what remains for P1.12

- **Human review:** Approver acceptance of scope, E4 honesty, and no-medical-advice wording was
  recorded on 2026-12-30. Exercise Scientist (definitions, classification vocabulary, equipment
  labels, hotlink allowlist), Design (readability and label/alias wording), and native Spanish
  review remain quality caveats.
- **Evidence:** all term claims are E4 project definitions with no citations. No claim was
  upgraded or fabricated. If evidence is desired later, RPE/rest/tempo/range-of-motion and
  equipment definitions would need claim-specific verified sources; do not add journal citations
  merely to appear sourced.
- **Hotlinks/UI:** the allowlist is a curated conservative subset accepted with P1.12, not runtime
  behavior. P2.12 still needs
  whole-token/phrase matching (longest alias first), locale-aware exact/accent-insensitive matching,
  local term/equipment/region sheets with a back path, search/filter wiring, and offline behavior.
  Muscle-target aliases need an adapter/schema decision before they can be hotlinked in UI.
- **Language:** Spanish labels, summaries, and aliases are authored/machine-assisted and
  unverified; acceptance does not change that caveat, and regional terms and grammar need
  native-speaker review.
- **Label consistency:** `skierg` uses generic `Ski ergometer` here while `exercise_wiki.json`
  retains `SkiErg`; the source/brand label is search-only. Reconcile at review without hotlinking a
  brand.
- **Inherited muscle mappings:** source aliases such as `lower-chest`, `spine`, `stomach`,
  `shoulder`, and `calf` keep their original canonical targets but are search-only where the
  surface is generic/broad. Do not treat those mappings as new anatomical claims.
- **Unused equipment subtypes:** 14 subtypes have no current catalog variant usage; all are
  defined and approved as terms, and no exercise mapping was fabricated.
- **Schema/seeding:** no Drift schema/migration, pubspec, production P2.12 UI, or table seeding is
  changed. P2.12 runtime/search/hotlink behavior and production seeding remain pending.
  `wiki_term_aliases` can only represent single-term aliases; multi-target and muscle alias rows
  are documented registry/search inputs.
- **Final P1.12 acceptance:** recorded on 2026-12-30 after the Approver merge. The terms/hotlink
  dataset is approved; Design/native-Spanish quality-review caveats, P2.12 UI/search/hotlink
  runtime, and production seeding remain pending. E4 grades and zero-citation coverage are
  unchanged.

## 9. Validation

Executed on 2026-12-30 in this worktree after the acceptance-state update:

- `fvm flutter analyze` → **No issues found.**
- `fvm flutter test test/wiki_terms_test.dart` → **9 tests passed.**
- `fvm flutter test` → **72 tests passed** (full suite, including the 9 wiki-terms tests).
- `python3 tool/build_wiki_terms.py` rerun twice with identical SHA-256 output, reproducing the
  accepted dataset.

The new test parses `assets/data/wiki_terms.json`, `assets/data/exercise_catalog.json`, and
`assets/data/muscle_wiki.json` and fails on:

- missing/duplicate/colliding term IDs, missing required glossary/classification IDs, or wrong
  term-type counts;
- missing equipment families/subtypes, wrong family mappings, or lost coverage of the 14 unused
  subtypes;
- missing EN/ES labels/summaries, untranslated summaries, missing related-term/claim links, or
  review/date drift;
- non-E4/non-definition claims, missing EN/ES caveats, citation IDs, medical-claim wording, or
  term-level evidence-grade fields;
- non-normalized or duplicate aliases, unresolved targets, multi-target aliases marked hotlink,
  term labels missing from the alias registry, or target-kind drift;
- missing/lost muscle source aliases, missing Spanish muscle aliases, or changed canonical targets;
- hotlink-enabled generic/short/brand/ambiguous surfaces, cross-locale conflicting hotlink
  targets, hotlinks that are not a conservative subset, or a zero hotlink registry;
- top-level counts, coverage metadata, review states, or evidence status drifting from the data;
- placeholder markers, invented citation URLs, or any citation record in this slice.

`python3 tool/build_wiki_terms.py` is the documented reproducible build command. This is the
**accepted P1.12 terms/hotlink dataset**; acceptance was recorded on 2026-12-30 after the Approver
merge. All 120 term claims remain E4 with no citations, and machine-assisted Spanish and
line-by-line human-review caveats remain. P2.12 search/hotlink runtime and production seeding
remain pending.

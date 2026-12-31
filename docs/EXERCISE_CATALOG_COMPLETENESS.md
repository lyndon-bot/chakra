# P1.12 Exercise Catalog — Structural Base Completeness Report (Accepted)

**Status:** P1.12 accepted on 2026-12-30 after the Approver merge instruction; the catalog remains a **structural base only** (no embedded wiki prose/citations), **not Design-readability or native-Spanish reviewed**.  
**Date:** 2026-12-30 (America/Mexico_City)  
**Feature/task:** F-017 / P1.12  
**Owner:** Exercise Scientist (content/evidence) + Design (naming/readability); Coder implements the data layer.  
**Dataset:** [`assets/data/exercise_catalog.json`](../assets/data/exercise_catalog.json)  
**Contract:** [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §§3, 4, 6, 11–13; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md); [SCHEMA.md](SCHEMA.md) §§2.4–2.5.  
**Validation:** [`test/exercise_catalog_test.dart`](../test/exercise_catalog_test.dart).

This slice is the **structural exercise catalog base for all 897 source exercises**. It contains IDs,
source provenance, EN/ES names, training category, class, movement pattern/joint action, region
contributions, derived group/body-area rollups, equipment variants, and stable summary/technique
keys. It does **not** embed wiki summaries, technique prose, evidence claims, citations, or curated
glossary terms/hotlinks; those are delivered in separate accepted P1.12 assets. Approver acceptance
of P1.12 was recorded on 2026-12-30. **Phase 5 update 2026-12-31:** P2.12 runtime is implemented
and P5.2 seeds the accepted wiki tables locally at startup; search remains the accepted
asset-backed local scan.

> **Update 2026-12-30:** The exercise-wiki prose, technique summaries, claims, and citations for
> all 897 IDs are delivered in a separate accepted dataset:
> [EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md) and
> [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json). This catalog remains the
> structural base; its `wiki_status` and `content_status` fields scoped to this file still report
> embedded content as pending. Terms/hotlinks are accepted separately; Design/native-Spanish
> quality-review caveats, P2.12 UI/search/hotlink runtime, and production seeding remain; P1.12
> dataset acceptance is recorded 2026-12-30.

> **Update 2026-12-30 (terms/hotlinks):** The curated P1.12 term/hotlink registry defines
> canonical terms for all 7 equipment families and 66 subtypes, plus glossary/workout-structure
> terms and the locale-aware alias registry:
> [WIKI_TERMS_COMPLETENESS.md](WIKI_TERMS_COMPLETENESS.md) and
> [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json). This structural catalog is
> unchanged. Approver acceptance of P1.12 was recorded on 2026-12-30; Design/native-Spanish
> quality-review caveats, P2.12 UI/search/hotlink runtime, and production seeding remain pending.

## 1. Deliverables in this slice

| File | Purpose |
|---|---|
| `assets/data/exercise_catalog.json` | Single structural catalog: top-level meta/schema/taxonomy/equipment/counts plus 897 exercise records. |
| `test/exercise_catalog_test.dart` | Deterministic validation of IDs, enums, invariants, taxonomy/body-area derivations, source tokens, equipment, names, and pending-content flags. |
| `docs/EXERCISE_CATALOG_COMPLETENESS.md` | This report. |

This catalog has no deterministic generator; it is maintained by direct edit. The exercise-wiki
and terms-registry assets are rebuilt by their documented Python generators.

No change was made to `muscle_wiki.json`, `exercise_muscles.json`, `exercise_howto.json`, the Drift
schema, UI/product code, or pubspec assets (no assets beyond this data file). No new source was added,
so [ATTRIBUTIONS.md](ATTRIBUTIONS.md) was left unchanged; the pinned free-exercise-db source and
muscle-map source are already recorded there.

## 2. Coverage

| Check | Result |
|---|---:|
| Source exercises | **897 / 897** |
| Unique source IDs | **897** |
| Unique English source names | **897** |
| EN localized names | **897 / 897** |
| ES localized names | **897 / 897** |
| Canonical muscle groups in taxonomy | **24 / 24** |
| Canonical regions in taxonomy | **63 / 63** |
| Regions with exercise associations | **60 / 63** |
| Groups with exercise associations | **22 / 24** |
| Source muscle-token records | **3,368** (1,874 region-kind, 1,494 group-kind) |
| Null-equipment source rows | **137 / 137 resolved**, 0 unresolved |
| Source `machine` rows refined to a subtype | **69 / 69** |
| Equipment variants | **917** (every exercise has ≥1; exactly one primary) |

The three canonical regions without source exercise association are preserved as taxonomy entities
and are **not** mapped to any exercise: `achilles-tendon`, `iliotibial-band`, `intercostals`. Their
only groups are `tendons` and `ribs`, which therefore also have no exercise associations. This
matches the contract's source-gap rule; no mapping was fabricated.

Source token coverage is the documented **67/67** token set: 49 region tokens plus 18 group tokens.
`obliques` is the one slug shared by a group and a region; the source token is resolved as a direct
region (namespace collision recorded on the token record), consistent with precedence in
[EXERCISE_WIKI.md](EXERCISE_WIKI.md) §3.3. The catalog stores raw source token strings and their
ordinal/weight records.

## 3. Classification distribution

Source categories are preserved as `training_category` using the P1.11 enum
(`olympic weightlifting` → `olympic_weightlifting`).

| Training category | Count |
|---|---:|
| `strength` | 584 |
| `stretching` | 121 |
| `plyometrics` | 63 |
| `powerlifting` | 38 |
| `cardio` | 35 |
| `olympic_weightlifting` | 35 |
| `strongman` | 21 |
| **Total** | **897** |

| Exercise class | Count |
|---|---:|
| `compound` | 472 |
| `isolation` | 267 |
| `mobility` | 121 |
| `cardio` | 35 |
| `balance` | 2 |
| **Total** | **897** |

All 267 isolation records use `movement_pattern: joint_action` with a non-null joint action. All
non-isolation records have `joint_action: null`. The only `joint_action: other` record is
`Isometric_Neck_Exercise_-_Front_And_Back`, because the source movement combines isometric neck
flexion and extension.

### Movement patterns

| Movement pattern | Count |
|---|---:|
| `joint_action` | 267 |
| `stretch` | 121 |
| `hinge` | 81 |
| `horizontal_push` | 77 |
| `locomotion` | 52 |
| `vertical_push` | 49 |
| `vertical_pull` | 45 |
| `squat` | 40 |
| `horizontal_pull` | 38 |
| `jump` | 32 |
| `other` | 28 |
| `rotation` | 22 |
| `throw` | 16 |
| `lunge` | 14 |
| `anti_extension` | 6 |
| `carry` | 5 |
| `balance` | 2 |
| `anti_rotation` | 1 |
| `anti_lateral_flexion` | 1 |
| **Total** | **897** |

### Joint actions (isolation subset)

| Joint action | Count | Joint action | Count |
|---|---:|---|---:|
| `elbow_flexion` | 50 | `shoulder_horizontal_adduction` | 16 |
| `elbow_extension` | 43 | `shoulder_flexion` | 15 |
| `trunk_flexion` | 23 | `shoulder_abduction` | 14 |
| `ankle_plantarflexion` | 13 | `shoulder_horizontal_abduction` | 12 |
| `wrist_flexion` | 9 | `knee_flexion` | 8 |
| `hip_extension` | 8 | `scapular_elevation` | 7 |
| `shoulder_extension` | 7 | `wrist_extension` | 6 |
| `hip_flexion` | 5 | `trunk_lateral_flexion` | 4 |
| `hip_adduction` | 3 | `shoulder_external_rotation` | 3 |
| `grip` | 3 | `trunk_rotation` | 3 |
| `shoulder_internal_rotation` | 2 | `knee_extension` | 2 |
| `neck_flexion` | 2 | `forearm_pronation` | 1 |
| `forearm_supination` | 1 | `other` | 1 |
| `neck_lateral_flexion` | 1 | `neck_extension` | 1 |
| `scapular_retraction` | 1 | `scapular_depression` | 1 |
| `ankle_dorsiflexion` | 1 | `hip_abduction` | 1 |
| **Total** | **267** | | |

## 4. Rules and overrides

### 4.1 Class rules

Applied in this order:

1. Source category `stretching` → `mobility` (121).
2. Source category `cardio` → `cardio` (35).
3. Explicit balance cases → `balance` (2): `Balance_Board`, `Downward_Facing_Balance`.
   Olympic-lift drills with "balance" in the name (`Snatch Balance`, `Jerk Balance`, etc.) are not
   treated as balance exercises because balance is not their primary objective.
4. Source `mechanic` is the base class for resistance categories: `isolation` → `isolation` (247),
   `compound` → `compound` (464).
5. Documented source-mechanic overrides:
   - **Source compound → isolation (20):** `Drag_Curl`, `High_Cable_Curls`,
     `External_Rotation_with_Band`, `Cable_Internal_Rotation`, `Hip_Extension_with_Bands`,
     `Hip_Flexion_with_Band`, `Glute_Kickback`, `Back_Flyes_-_With_Bands`,
     `Incline_Dumbbell_Flyes`, `Incline_Dumbbell_Flyes_-_With_A_Twist`,
     `Decline_Dumbbell_Flyes`, `Cross_Over_-_With_Bands`, `Around_The_Worlds`,
     `Front_Raise_And_Pullover`, `Bent-Arm_Barbell_Pullover`, `Bent-Arm_Dumbbell_Pullover`,
     `Straight-Arm_Dumbbell_Pullover`, `Wide-Grip_Decline_Barbell_Pullover`,
     `Barbell_Incline_Shoulder_Raise`, `Isometric_Chest_Squeezes`.
   - **Source isolation → compound (8):** `Alternating_Kettlebell_Row`, `Incline_Bench_Pull`,
     `Lying_Cambered_Barbell_Row`, `Plank`, `Side_Bridge`, `Pallof_Press`, `Suspended_Fallout`,
     `Advanced_Kettlebell_Windmill`.

These overrides correct clear conflicts between the source mechanic field and joint involvement
(e.g., rows marked isolation, planks/anti-rotation work marked isolation, and single-joint curls/
flyes marked compound). They are candidate judgments; see §7.

### 4.2 Movement/joint-action rules

- `mobility` → `stretch`; `cardio` → `locomotion`; `balance` → `balance`.
- `isolation` → `movement_pattern: joint_action`. Explicit joint-action rules are applied first (165 isolation records, including the 20
  class overrides); otherwise ordered name keyword rules are used (102 records).
- `compound` → ordered name keyword rules for `squat`, `lunge`, `hinge`, `horizontal_push`,
  `vertical_push`, `horizontal_pull`, `vertical_pull`, `carry`, `rotation`, `anti_rotation`,
  `anti_extension`, `anti_lateral_flexion`, `locomotion`, `jump`, `throw`; explicit overrides are
  applied first (72 records, including the 8 class overrides). A press fallback uses the source
  primary muscles when no keyword matched (9 records).
- Unmatched compound rows are recorded as `other` (28). They are listed in
  `classification.other_movement_pattern_ids` and are not silently forced into a pattern:
  - Core/trunk flexion or hip-flexion combinations (18): `3_4_Sit-Up`,
    `Wind_Sprints` (source name "Alternating Hanging Knee Raises"), `Bent-Knee_Hip_Raise`,
    `Bottoms_Up`, `Butt-Ups`, `Cocoons`, `Decline_Reverse_Crunch`, `Exercise_Ball_Pull-In`,
    `Flat_Bench_Leg_Pull-In`, `Flutter_Kicks`, `Gorilla_Chin_Crunch`, `Hanging_Pike`,
    `Jackknife_Sit-Up`, `Leg_Pull-In`, `Otis-Up`, `Press_Sit-Up`,
    `Seated_Flat_Bench_Leg_Pull-In`, `Side_Jackknife`.
  - Multi-part Olympic-lift/complex or mixed patterns (7): `Clean_and_Jerk`, `Clean_and_Press`,
    `One-Arm_Kettlebell_Clean_and_Jerk`, `Kettlebell_Turkish_Get-Up_Lunge_style`,
    `Kettlebell_Turkish_Get-Up_Squat_style`, `Rack_Delivery`, `Iron_Cross`.
  - Other equipment-specific combinations (3): `Battling_Ropes`, `Kettlebell_Halo`,
    `Kettlebell_Halo_With_Overhead_Extension`.

The fixed P1.11 movement vocabulary has no compound trunk-flexion/hip-flexion or multi-part
Olympic-lift value; these 28 are the explicit vocabulary-gap list for Exercise Scientist review.

### 4.3 Muscle roll-up and body areas

- Region contributions come directly from `exercise_muscles.json`; values are restricted to
  `1.0`, `0.6`, and `0.3`.
- Group contributions use the maximum member-region contribution (never summed).
  `primary_group_id` is the max-contribution group, tie-broken by the number of primary member
  regions, then taxonomy sort order, then ID. It is a display/filter convenience, not a score.
- Body-area tags are the union of the crosswalk body areas for contributing groups; `full_body` is
  added only when at least one upper-body and one lower-body group contribute. A core-only
  exercise does not become `full_body`. Every exercise has at least one contribution; no group ID
  appears in a region list.
- The 60 reachable regions and 22 reachable groups are those reached by the source mapping. The
  three unassociated regions and two resulting unassociated groups are explicitly reported in
  top-level `taxonomy.region_coverage` / `taxonomy.group_coverage`.

### 4.4 Equipment rules

- Source mapping per [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §4: `body only` → `bodyweight`,
  `barbell` → `barbell`, `dumbbell` → `dumbbell`, `kettlebells` → `kettlebell`,
  `e-z curl bar` → `ez_bar`, `cable` → `cable_machine`, `bands` → `resistance_band`,
  `medicine ball` → `medicine_ball`, `exercise ball` → `stability_ball`,
  `foam roll` → `foam_roller` (691 rows, `source_mapped`).
- Source `machine` is refined from exercise name/instructions to the closest canonical machine or
  cardio subtype (69 rows, `source_machine_refined`). No source `machine` row was left at a
  generic family-only value.
- Source `null` equipment (137 rows) is resolved from name/instructions with record-level
  `basis` and `confidence` (137 resolved, 0 unresolved). The three regions with no source exercise association were not used to invent equipment mappings.
- Every exercise has at least one variant and exactly one primary variant. Additional variants are
  recorded only where the name/instructions support them (e.g., band-assisted pull-up, weighted
  pull-up, weighted bench dip, weighted squat, sled/chain combinations). The full raw source
  equipment label is preserved on the primary variant; the 137 resolved rows carry
  `source_label: null` and explicit resolution metadata.

## 5. Equipment distributions

| Primary equipment family | Count |
|---|---:|
| `free_weights` | 371 |
| `bodyweight_calisthenics` | 291 |
| `machine` | 142 |
| `conditioning_functional` | 44 |
| `bands_suspension` | 29 |
| `cardio_equipment` | 16 |
| `weighted_calisthenics` | 4 |
| **Total** | **897** |

Equipment resolution status and confidence:

| Resolution status | Count | Confidence | Count |
|---|---:|---|---:|
| `source_mapped` | 691 | `high` | 860 |
| `source_machine_refined` | 69 | `medium` | 37 |
| `resolved_from_name_and_instructions` | 137 | | |
| **Total** | **897** | **Total** | **897** |

The 37 medium-confidence equipment calls are the rows where no exact canonical subtype exists or
the implement is not named precisely. They are **resolved candidates**, not unresolved rows:

- Medium null-equipment rows (19): `Aqua_Jogging`, `Bicycling`, `Chain_Press`,
  `Chest_And_Front_Of_Shoulder_Stretch`, `Crucifix`, `Donkey_Calf_Raises`, `Foot-SMR`,
  `Inverted_Row`, `Kickboard_Swimming`, `Knee_Hip_Raise_On_Parallel_Bars`, `London_Bridges`,
  `Otis-Up`, `Power_Stairs`, `Rope_Climb`, `Round_The_World_Shoulder_Stretch`, `Rucking`,
  `Seated_Head_Harness_Neck_Resistance`, `Skating`, `Wrist_Roller`.
- Medium machine refinements (18): `Assault_Runner`, `Calf_Press`,
  `Calf_Press_On_The_Leg_Press_Machine`, `Calf-Machine_Shoulder_Shrug`, `Chair_Squat`,
  `Dip_Machine`, `Fan_Bike`, `Glute_Ham_Raise`, `Leverage_Deadlift`, `Leverage_High_Row`,
  `Leverage_Shrug`, `Lying_Machine_Squat`, `Machine_Bicep_Curl`, `Machine_Preacher_Curls`,
  `Machine_Triceps_Extension`, `Recumbent_Bike`, `Reverse_Hyperextension`,
  `Reverse_Machine_Flyes`.

The top primary subtypes are `bodyweight` (220), `barbell` (170), `dumbbell` (123),
`cable_machine` (82), `kettlebell` (56), `resistance_band` (23), `smith_machine` (21),
`medicine_ball` (17), `foam_roller` (14), and `box` (14). The full primary subtype count map is in
`counts.primary_equipment_subtype_counts` in the JSON.

## 6. Source, provenance, and attribution

- **Reference IDs/names/categories/muscle tokens/taxonomy:** `founden-bot/muscle-map` tag `1.2.2`,
  commit `e88b959104a10209901834404c7e6160af413a3b` (MIT code/name/group data; artwork excluded).
  Raw source token strings were recovered from the pinned `src/exercise-rows.ts` exercise rows and
  their group/region expansion was validated against `assets/data/exercise_muscles.json` for all
  897 records.
- **Enrichment fields (`force`, `mechanic`, `level`, category cross-check):**
  `free-exercise-db` commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1` (Unlicense exercise data
  JSON). Instructions were read only for classification/equipment judgment and are **not** copied
  into the catalog; images were not used.
- **Taxonomy/body-area membership:** read from the accepted read-only
  `assets/data/muscle_wiki.json` slice and checked against [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md).
  This catalog does not modify that asset and does not import its claims/citations.
- **Attribution/license:** the pinned sources are already documented in
  [ATTRIBUTIONS.md](ATTRIBUTIONS.md) and
  [licenses/FREE_EXERCISE_DB.md](licenses/FREE_EXERCISE_DB.md). No new source or notice was added.
  No Humanome/Z-Anatomy/BodyParts3D artwork, free-exercise-db images, or RepDB images are used.
- **No citations/medical advice:** this structural base adds no claims and no citations. It uses
  reference data for traceability only; reference data does not satisfy the D-23 evidence standard.
  It contains no diagnosis, treatment, rehabilitation prescription, or guaranteed-outcome wording.

## 7. Confidence, review state, and unresolved judgment calls

- **Top-level `status: structural_base`, `review_state: approved`**, `last_reviewed: 2026-12-30`,
  and per-record `review_state: approved`. The `content_status` flags for summary, technique,
  claims, citations, and terms remain `pending` because those fields are not embedded in this
  file; `approver_review` is `approved`, while Design/native-Spanish review and production seeding
  remain pending. `evidence_claim_ids` is empty on every record. No summary or technique prose is
  claimed to exist in this file; only stable keys are present.
- **Classification is a candidate pass.** Source `mechanic` is inconsistent for some rows, so the
  documented class overrides and keyword rules above are judgment calls. The 28 `other` movement
  rows and the one `joint_action: other` row are explicitly flagged. P1.12 acceptance on
  2026-12-30 covers scope and the evidence standard; Exercise Scientist line-by-line review of
  these classification judgments remains a caveat.
- **Joint actions and equipment subtype refinements are candidate judgments.** The catalog does
  not claim that keyword rules or closest-subtype choices are biomechanically perfect. Medium
  confidence equipment calls are listed in §5. Acceptance did not re-adjudicate them.
- **Spanish names are authored translations, not machine placeholders.** They preserve the source
  semantics and use Spanish fitness terminology, but they have not completed native-speaker,
  Design, or Exercise Scientist review. One standard loanword (`Burpees`) is intentionally
  identical to the English source name; all other ES names differ from EN and no `¿` tokens or
  placeholder markers remain. Spanish naming review remains pending.
- **Source data quirk preserved:** IDs are never re-slugged. For example, the source ID
  `Wind_Sprints` currently carries the source name "Alternating Hanging Knee Raises"; both the ID
  and the source name are preserved.
- **Unresolved source gaps:** 0 unresolved null-equipment rows; 3 canonical regions and 2 groups
  have no source exercise association and are intentionally not mapped. No fabricated mapping or
  citation was added.

## 8. Still pending (not part of this structural base)

> **Update 2026-12-30:** The summary/technique prose, claims, citations, and terms listed below
> are delivered and accepted in separate P1.12 assets, not embedded in this structural catalog.
> Approver acceptance was recorded on 2026-12-30. Design/native-Spanish quality-review caveats,
> P2.12 UI/search/hotlink runtime, and production seeding remain pending; the structural catalog
> itself is unchanged.

- Wiki summary prose and technique prose for all 897 exercises (delivered in `exercise_wiki.json`
  and accepted; the `summary_key`/`technique_summary_key` fields here remain stable keys).
- Evidence claims with types, E1–E4 grades, caveats, and EN/ES claim text (delivered and accepted
  in `exercise_wiki.json`; all 2,691 exercise claims remain E4).
- Citations (journal + institutional minimum for E1–E3, source-language bibliographic metadata,
  per-citation takeaways, `last_verified` dates; delivered and accepted in `exercise_wiki.json`).
- Curated glossary/term IDs, aliases, hotlink registry, and localized term summaries (delivered
  and accepted in `wiki_terms.json`; all 120 term claims remain E4).
- Design readability, native-Spanish, and Exercise Scientist line-by-line quality-review caveats;
  P2.12 UI/search/hotlink runtime; Drift schema/migration and production table seeding; UI
  localization wiring.
- The three unassociated regions (`intercostals`, `iliotibial-band`, `achilles-tendon`) are
  delivered as wiki entries and remain without fabricated exercise associations.

## 9. Validation

Validation is deterministic and local; it reads the JSON assets and checks:

- exactly 897 unique pinned source IDs and 897 unique English names;
- category/class/movement/joint-action enum validity and the isolation/joint-action invariant;
- 24 groups and 63 regions in the taxonomy (matching the accepted muscle-wiki membership/body-area
  data), with 60 regions/22 groups reached and the exact 3/2 unassociated IDs;
- region contributions and source-token expansion (direct-region precedence and group expansion);
- derived group maxima, primary group, body-area crosswalk, and `full_body` derivation;
- equipment family/subtype resolution, exactly one primary variant, 137 resolved null rows, 0
  unresolved, and the 691/69/137 status split;
- EN/ES name presence, uniqueness, no placeholder markers, review states, and pending-content
  flags scoped to this structural file;
- internal consistency of top-level counts and the 28 `other` movement IDs.

Executed on 2026-12-30 after the acceptance-state update:

- `fvm flutter analyze` → **No issues found.**
- `fvm flutter test test/exercise_catalog_test.dart` → **6 tests passed.**
- `fvm flutter test` → **72 tests passed**.

This is the **accepted P1.12 structural base**; no citations or prose are embedded in this file.
P1.12 acceptance was recorded on 2026-12-30 after the Approver merge. The catalog has no generator
and is edited directly; Design/native-Spanish review caveats, P2.12 UI/search/hotlink runtime, and
production seeding remain pending.

# P1.12 Exercise Wiki — Prose, Claims, and Citations Completeness Report (Accepted)

**Status:** P1.12 accepted on 2026-12-30 after the Approver merge instruction; dataset scope and E4 evidence standard approved, **not a line-by-line Exercise Scientist/Design or native-Spanish review**.  
**Date:** 2026-12-30 (America/Mexico_City)  
**Feature/task:** F-017 / P1.12  
**Owner:** Exercise Scientist (content/evidence) + Design (naming/readability); Coder implements the data layer.  
**Dataset:** [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json) — single file, no split.  
**Builds on:** [`assets/data/exercise_catalog.json`](../assets/data/exercise_catalog.json) (structural base), [`assets/data/exercise_howto.json`](../assets/data/exercise_howto.json) (public-domain step flows), and [`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json) (read-only muscle slice and citation library).  
**Contract:** [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §§3, 5, 11–13; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md); [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md); [EXERCISE_CATALOG_COMPLETENESS.md](EXERCISE_CATALOG_COMPLETENESS.md).  
**Validation:** [`test/exercise_wiki_test.dart`](../test/exercise_wiki_test.dart).

This slice is the **exercise-wiki prose, technique, claim, and citation layer for all 897 pinned
exercise IDs**. It builds on the structural catalog and the 24-group/63-region muscle slice. It is
accepted for P1.12 (approval recorded 2026-12-30 after the Approver merge instruction): the curated
term/hotlink registry is delivered in a separate accepted asset, while Design/native-Spanish and
line-by-line Exercise Scientist quality-review caveats remain. **Phase 5 update 2026-12-31:**
P2.12 runtime is implemented and P5.2 seeds the accepted wiki tables locally at startup; search
remains the accepted asset-backed local scan.

> **Update 2026-12-30 (terms/hotlinks):** The curated glossary/workout-structure/equipment term
> and hotlink registry is a separate accepted dataset:
> [WIKI_TERMS_COMPLETENESS.md](WIKI_TERMS_COMPLETENESS.md) and
> [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json). It does not modify
> `exercise_wiki.json`; the `skierg` label difference between the two accepted datasets is noted
> there. Approver acceptance was recorded 2026-12-30; Design/native-Spanish quality-review
> caveats, P2.12 UI/search/hotlink runtime, and production seeding remain pending.

## 1. Deliverables in this slice

| File | Purpose |
|---|---|
| `assets/data/exercise_wiki.json` | Single documented JSON dataset: 897 exercise records, 2,691 claim records, 106 citation records, counts, method, translation disclosure, review notes, unresolved gaps, and attribution metadata. |
| `test/exercise_wiki_test.dart` | Deterministic Dart/Flutter validation of coverage, required EN/ES fields, claim/citation references, claim types/grades, E1–E3 source rules, E4 caveats, translation/placeholder checks, instruction-copy limits, and counts. |
| `docs/EXERCISE_WIKI_COMPLETENESS.md` | This completeness report. |
| `tool/build_exercise_wiki.py` | Deterministic generator that reads the pinned catalog, how-to steps, and muscle citation library and writes the JSON dataset. |
| `docs/EXERCISE_CATALOG_COMPLETENESS.md` | Added a status/cross-link to this companion dataset; the catalog remains the structural base. |
| `docs/ATTRIBUTIONS.md`, `docs/licenses/MUSCLE_WIKI_CITATIONS.md` | Citation/attribution ledger updated for the reuse of the 104 muscle citations and the two new reference-work records. |
| `docs/MUSCLE_EVIDENCE.md`, `docs/MUSCLE_WIKI_COMPLETENESS.md` | Added short cross-links; the muscle slice and `muscle_wiki.json` were not changed. |

No production UI, Drift schema/migration, Drift code, pubspec, `exercise_catalog.json`,
`exercise_howto.json`, or `muscle_wiki.json` was changed. No image or diagram payload was added.

## 2. Coverage

| Check | Result |
|---|---:|
| Pinned source exercise IDs | **897 / 897** |
| Unique exercise IDs; EN/ES names equal to the catalog | **897 / 897** |
| EN/ES summaries | **897 / 897** |
| EN/ES technique summaries | **897 / 897** |
| Exercises with exactly three claims | **897 / 897** |
| Claims | **2,691** |
| Citation records | **106** (104 reused + 2 new reference works) |
| Claims with at least one direct citation | **2,691 / 2,691** |
| Exercise records with no exercise-wide evidence grade | **897 / 897** |
| `review_state: approved` exercises | **897 / 897** |
| `review_state: approved` claims | **2,691 / 2,691** |
| `review_state: reviewed` citations | **106 / 106** |
| Dataset-level `review_state` / `status` | **approved** / **accepted** |
| Catalog `summary_key` and `technique_summary_key` retained | **897 / 897** |

Every exercise summary is exactly the concatenation of its `classification` claim text and its
`muscle_target` claim text, and every technique summary is exactly its `technique` claim text.
The Dart test enforces this so that displayed prose is claim-backed.

### Technique step origins

| Origin | Exercises | Note |
|---|---:|---|
| `free-exercise-db` (public-domain steps) | 895 | Paraphrased as structured setup/cue summaries. |
| Review-authored project steps (`exercise_howto.json`) | 2 | `Iron_Cross`, `Side_Jackknife`; these claims carry a separate caveat stating that the free-exercise-db citation covers identity/metadata only. |
| **Total** | **897** | |

### Technique-summary extraction scope

- Start-position/support extraction uses the first three instruction steps and the exercise name
  only when the steps leave the position unstated. It resolves 888 exercises to a concrete
  position/support and 9 to the explicit generic "starting position described by the source
  steps" fallback because the source steps do not state a clear position
  (`Isometric_Neck_Exercise_-_Front_And_Back`, `Isometric_Neck_Exercise_-_Sides`, `Plate_Pinch`,
  and six preacher-curl variations).
- 718 of 897 technique summaries include an extracted cue or repetition sentence; 179 contain the
  setup/equipment/exercise-name/pattern sentence without a separately detected cue. This is
  transparent and preferable to inventing tempo, breathing, or safety instructions.
- Summaries describe catalog class/category/movement/equipment and the source muscle emphasis;
  technique summaries describe setup, grip/incline/support, selected source cues, the exercise
  name, and the catalog movement-pattern label. They are high-level structured paraphrases, not a
  sentence-by-sentence translation of every instruction.

The structural catalog's classification judgments (including 28 `movement_pattern:
other` rows and one `joint_action: other` row) are inherited unchanged and remain quality-review
caveats under acceptance; the prose labels those rows "(flagged for review)" rather than silently
forcing a pattern. Acceptance did not re-adjudicate the classification or upgrade any evidence.

## 3. Claims and evidence grades

Each exercise has exactly three claim records:

1. `classification` — class, training category, movement pattern, joint action, equipment, and
   additional equipment variants. It also serves as the exercise identity/definition claim.
2. `technique` — the EN/ES technique summary, grounded in the public-domain step flow.
3. `muscle_target` — primary/secondary muscle emphasis from the pinned source muscle mapping.

| Claim type | E1 | E2 | E3 | E4 | Total |
|---|---:|---:|---:|---:|---:|
| `classification` | 0 | 0 | 0 | 897 | 897 |
| `technique` | 0 | 0 | 0 | 897 | 897 |
| `muscle_target` | 0 | 0 | 0 | 897 | 897 |
| **Total** | **0** | **0** | **0** | **2,691** | **2,691** |

Claim subject kind is `exercise` for all 2,691 records. Claim types `definition`,
`anatomy_function`, `equipment`, `training_effect`, and `safety_consideration` are not used in
this slice; no medical, diagnostic, treatment, rehabilitation, or guaranteed-outcome claim was
created.

### E4 honesty and D-23 status

- **No E1–E3 claims were created.** Exercise-specific classification, equipment, technique, and
  muscle mapping depend on the pinned reference works and project teaching rules, not on direct
  peer-reviewed exercise-specific evidence with a journal + institutional source pair.
- **All 2,691 claims are E4** and carry EN/ES caveats. Direct citations on E4 claims are
  `reference_work` only (2 for classification, 1 for technique, 1 for muscle_target).
- **Reference works do not satisfy D-23.** The dataset states this in `sources.reference_status`
  and in every classification/muscle caveat; no E1–E3 claim is manufactured from a reference work.
- **Optional indirect citations are labelled.** `muscle_target` claims may carry
  `indirect_citation_ids` plus a localized `indirect_citation_note`. Those citations are the
  reused muscle/region journal and institutional sources; they describe the named muscles
  generally and are not exercise-specific evidence. All direct citations for these claims remain
  the `muscle-map` reference work.
- **No exercise-wide grade.** Exercise records and the top-level dataset have no evidence-grade
  field; the test checks its absence.
- **No exercise-specific safety screening.** Technique caveats state that the summaries are not
  individualized coaching, safety screening, or medical advice; source steps may omit setup or
  safety details.

## 4. Citation provenance

| Source kind | Count | Provenance |
|---|---:|---|
| `journal` | **64** | Reused unchanged from the 24-group/63-region muscle slice (`assets/data/muscle_wiki.json`); PubMed/NCBI metadata verified in that slice on 2026-12-30. |
| `institutional_education` | **40** | Reused unchanged: 36 NCBI Bookshelf StatPearls chapters + 4 OpenStax *Anatomy and Physiology 2e* sections. |
| `reference_work` | **2** | New for this slice: pinned `muscle-map` tag 1.2.2 and `free-exercise-db` commit a304abf2. |
| **Total** | **106** | |

The 104 muscle/region citations are copied into the exercise-wiki citation table without
altering their metadata, takeaways, verification notes, or review states (`origin:
muscle_wiki.json`). The test compares every field of each reused record against the muscle
dataset.

### New reference-work records (verified 2026-12-30)

| Citation ID | Pin | URL | License / attribution |
|---|---|---|---|
| `cite.reference_work.muscle_map_1_2_2` | `founden-bot/muscle-map` tag 1.2.2, commit `e88b959104a10209901834404c7e6160af413a3b` | <https://github.com/founden-bot/muscle-map/commit/e88b959104a10209901834404c7e6160af413a3b> | MIT for code and name/group data (© 2026 Humanome); artwork CC BY-SA 4.0 excluded. |
| `cite.reference_work.free_exercise_db_a304abf` | `yuhonas/free-exercise-db` commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1` | <https://github.com/yuhonas/free-exercise-db/commit/a304abf2afcf2d2e89db658431f2a1ae52b5ebf1> | Unlicense for exercise data JSON; exercise images not used. |

Verification performed for these two records: GitHub tag/commit API responses, repository
READMEs, and license files checked on 2026-12-30. The free-exercise-db commit API returned a
commit dated 2026-12-20 and the LICENSE file matched the Unlicense. The muscle-map tag API
returned commit `e88b959…`; its LICENSE and README export the MIT code/name/group terms and CC
BY-SA 4.0 artwork terms.

### Citation usage

| Usage | Count / IDs |
|---|---:|
| Direct citations on claims | **2** (`cite.reference_work.muscle_map_1_2_2`, `cite.reference_work.free_exercise_db_a304abf`) |
| Unique indirect citations linked from `muscle_target` claims | **100** of the 104 muscle citations |
| Muscle-wiki-only citations (no exercise association) | **4**: `cite.journal.intercostals`, `cite.journal.it_band`, `cite.statpearls.iliotibial_band`, `cite.statpearls.achilles` |
| Muscle citations directly referenced by an exercise claim | 0 (they are indirect context only) |

Indirect links are capped at 10 per `muscle_target` claim. The four muscle-only citations belong
to the three canonical regions with no source exercise association (`intercostals`,
`iliotibial-band`, `achilles-tendon`); no exercise mapping was fabricated for them. The test
asserts that every citation is direct, indirect, or in the documented muscle-only set.

Attribution and license handling are recorded in [ATTRIBUTIONS.md](ATTRIBUTIONS.md) and
[licenses/MUSCLE_WIKI_CITATIONS.md](licenses/MUSCLE_WIKI_CITATIONS.md). No muscle-map artwork,
free-exercise-db images, RepDB images, or other image files are included.

## 5. Method, translation, and review-state honesty

### Method

- **Summaries:** generated from the unchanged catalog fields (class, training category, movement
  pattern, joint action, equipment family/subtype, and region contributions) plus the localized
  muscle short names from `muscle_wiki.json`.
- **Technique summaries:** generated by extracting setup position/support, grip, and selected
  instruction cues (tempo, pause/hold, breathing, range, side switching, repetition) from the
  free-exercise-db steps, and labeling the exercise name and catalog movement pattern. The
  generator does not copy source sentences: the test rejects any shared 8-word span.
- **Claims:** generated alongside the prose so every displayed summary/technique/muscle statement
  maps to a claim; claim text, caveats, review states, and last-reviewed dates are stored in the
  dataset.
- **Determinism:** `python3 tool/build_exercise_wiki.py` rebuilds the JSON from the pinned
  inputs; the committed output was produced by that script.

### Translation disclosure

The English source language is the catalog and free-exercise-db instruction language. Spanish
names come from the catalog; Spanish summaries, technique summaries, claim texts, caveats, and
citation takeaways were produced with **machine-assisted template translation** using
deterministic EN/ES label dictionaries. This is disclosed in the dataset's `localization`
block. **Spanish has not completed native-speaker, Design, or Exercise Scientist review.**
The Spanish text is original generated project wording, not a copied translation of long source
passages.

### Review states

**Acceptance:** The Approver accepted P1.12 on 2026-12-30 with the merge instruction, and the
dataset is merged to `develop` as `9d3a18d`. Acceptance covers dataset scope and the E4 evidence
standard; it is not a claim that every generated sentence received line-by-line human review.
Evidence grades, caveats, citations, and medical wording are unchanged by acceptance.

| Record | State | Meaning |
|---|---|---|
| Dataset | `approved` (`status: accepted`) | Accepted for F-017/P1.12 on 2026-12-30 after the Approver merge; not production seeded. |
| Exercise records | `approved` | Structural fields checked against the catalog; prose accepted, with human quality-review caveats noted below. |
| Claims | `approved` | Generated reference/teaching claims; all 2,691 remain E4 with EN/ES caveats unchanged; line-by-line Exercise Scientist review remains a caveat. |
| Citations | `reviewed` | Reused muscle citations inherit their muscle-slice metadata verification; the two new reference works were metadata-checked on 2026-12-30. Citation verification state is unchanged. |
| Technique summaries | Approved claims | High-level structured paraphrases; not full technique manuals. |

**What was checked:** pinned IDs/names/structural-field equality against the catalog; 897/897
prose and claim coverage; EN/ES presence; claim/citation referential integrity; no E1–E3 claims;
E4 caveats; direct citations are reference works for E4; indirect citations are labelled
journal/institutional context; no shared 8-word source span in technique summaries; citation
metadata for the two new reference works; exact reuse of the 104 muscle citations; deterministic
counts and review states; deterministic generator reproduction of the accepted state; Approver
acceptance recorded on 2026-12-30.

**What was not checked:** line-by-line human Exercise Scientist review of each of the 897
technique paraphrases and classification/equipment judgments; Design readability review;
native Spanish language review; full-text line-by-line re-verification of the 104 muscle citations
in this slice (they are inherited from the muscle slice); clinical or medical-adjacent wording
review beyond the explicit no-medical-advice framing; runtime/UI behavior and production seeding.
Approver acceptance on 2026-12-30 does not upgrade E4 claims or convert machine-assisted Spanish
into human-reviewed translation.

## 6. Unresolved items and what remains for P1.12

- **Curated terms and hotlinks:** delivered and accepted separately in
  [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json); search/filter wiring and hotlink
  runtime remain P2.12 work.
- **Human review:** Exercise Scientist line-by-line review of prose accuracy and all 897
  classification/muscle mapping judgments; Design review of naming/readability; native Spanish
  review; Tester review of future runtime surfaces. Approver acceptance of the evidence standard,
  E4 honesty, and scope was recorded on 2026-12-30.
- **Evidence upgrade:** if individual exercise claims are later upgraded to E1–E3, they will need
  real peer-reviewed journal evidence plus an institutional educational source and full-text
  verification. This slice deliberately creates none and does not present reference works as
  D-23 evidence.
- **Technique depth:** summaries are high-level setup/cue paraphrases. Rare or complex exercises
  may need exercise-specific rewriting after Exercise Scientist review; the 9 generic-start and
  179 no-cue cases are explicit candidates for that review.
- **Classification/equipment judgments:** the catalog's 28 `other` movement-pattern rows, one
  `other` joint-action row, medium-confidence equipment refinements, and 137 resolved null
  source-equipment rows remain candidate judgments. They are inherited unchanged; this slice
  does not re-adjudicate them.
- **Unassociated regions:** `achilles-tendon`, `iliotibial-band`, and `intercostals` remain
  muscle-only wiki entries with no fabricated exercise association.
- **UI/integration:** wiki cards/sheets, citation-link hand-off, offline behavior, search/filter,
  and accessibility remain P2.12/UI work; no production widget or app permission was changed.
- **Schema/seeding:** no Drift schema, migration, production table, or seeding script was added;
  the dataset is accepted for P1.12, but production seeding remains pending and must not be done
  without a separate approved task.
- **Visual tokens:** exercise/evidence/body-area colors and icons remain P1.13/Design work.
- **Final P1.12 acceptance:** the 897-prose/claim/citation layer was accepted on 2026-12-30 after
  the Approver merge. P2.12 UI/search/hotlink runtime and production seeding remain pending, along
  with the quality-review caveats above. All exercise claims remain E4 and citation coverage is
  unchanged.

## 7. Validation result

Executed on 2026-12-30 in this worktree after the acceptance-state update:

- `fvm flutter analyze` → **No issues found.**
- `fvm flutter test test/exercise_wiki_test.dart` → **7 tests passed.**
- `fvm flutter test` → **72 tests passed** (full suite, including the 7 exercise-wiki tests).
- `python3 tool/build_exercise_wiki.py` rerun twice with identical SHA-256 output, reproducing the
  accepted dataset.

The new test parses `assets/data/exercise_wiki.json`, `assets/data/exercise_catalog.json`,
`assets/data/exercise_howto.json`, and `assets/data/muscle_wiki.json` and fails on:

- missing/duplicate exercise IDs, ID/name drift from the catalog, or missing EN/ES summaries or
  technique summaries;
- an exercise summary or technique summary not backed by its claim records;
- missing/duplicate claim IDs, wrong subject references, missing localizations/caveats, or
  missing direct/indirect citation references;
- invalid claim types, grades, source kinds, review states, dates, or citation fields;
- any E1–E3 claim without journal + institutional direct citations, E4 claims without caveats,
  E4 claims with non-reference-work direct citations, or unlabeled indirect citations;
- exercise-wide evidence-grade fields;
- placeholder markers, missing Spanish translations, or a technique summary sharing an 8-word
  span with source instructions;
- citation table counts, altered reused muscle citations, broken reference-work URLs/pins, or
  citation-usage gaps;
- counts, review states, unresolved-gap metadata, or source-status statements that drift from
  the dataset.

`python3 tool/build_exercise_wiki.py` is the documented reproducible build command. This is the
**accepted P1.12 exercise-wiki dataset**; acceptance was recorded on 2026-12-30 after the Approver
merge. All 2,691 exercise claims remain E4, citation coverage is unchanged, and machine-assisted
Spanish and line-by-line human-review caveats remain. P2.12 UI/search/hotlink runtime, production
seeding, and the separate accepted term registry remain as described above.

# P1.12 Muscle Wiki — Completeness Report (Accepted)

**Status:** P1.12 accepted on 2026-12-30 after the Approver merge instruction; dataset scope and evidence standard approved, **not a line-by-line human content/medical, Design readability, or native-Spanish review**.  
**Date:** 2026-12-30 (America/Mexico_City)  
**Feature/task:** F-017 / P1.12  
**Owner:** Exercise Scientist (content/evidence) + Design (naming/readability).  
**Dataset:** [`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json)  
**Contract:** [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §§3, 5, 11–13; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md); [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md).  
**Validation:** [`test/muscle_wiki_test.dart`](../test/muscle_wiki_test.dart).

This slice covers the **24 muscle groups and 63 canonical muscle/region entities** only. The
897-exercise catalog, exercise wiki, and curated term/hotlink registry are delivered in separate
accepted P1.12 assets. **Phase 5 update 2026-12-31:** P2.12 runtime is implemented and P5.2 seeds
the accepted wiki tables locally at startup; search remains the accepted asset-backed local scan.

> **Update 2026-12-30:** The separate 897-exercise prose/claim/citation dataset is accepted:
> [EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md) and
> [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json). This report remains
> scoped to the 24-group/63-region muscle slice; its 104 citations are reused unchanged in the
> exercise dataset. Terms/hotlinks are accepted separately; Design/native-Spanish quality-review
> caveats, P2.12 UI/search/hotlink runtime, and production seeding remain separate.

> **Update 2026-12-30 (terms/hotlinks):** The curated P1.12 glossary/equipment term and hotlink
> registry is a separate accepted dataset:
> [WIKI_TERMS_COMPLETENESS.md](WIKI_TERMS_COMPLETENESS.md) and
> [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json). It preserves all 89 source
> aliases and their canonical targets, adds curated Spanish aliases, and does not modify
> `muscle_wiki.json`. Approver acceptance was recorded 2026-12-30; Design/native-Spanish
> quality-review caveats, P2.12 UI/search/hotlink runtime, and production seeding remain
> pending.

## 1. Deliverables in this slice

| File | Purpose |
|---|---|
| `assets/data/muscle_wiki.json` | Single, documented JSON dataset: 24 groups, 63 regions, 174 claim records, 104 citations, 89 source aliases, attribution and review metadata. No split file is used. |
| `test/muscle_wiki_test.dart` | Deterministic Dart/Flutter validation of IDs, references, EN/ES coverage, grade values, and D-23 source kinds. |
| `docs/MUSCLE_WIKI_COMPLETENESS.md` | This report. |
| `docs/MUSCLE_EVIDENCE.md` | Updated appendix/cross-reference to the populated slice. |
| `docs/ATTRIBUTIONS.md`, `docs/licenses/MUSCLE_WIKI_CITATIONS.md` | Source/license notes for the citation families. |

No production widget, Drift schema, migration, exercise dataset, or seeding code was changed.

## 2. Entity and field coverage

| Check | Result |
|---|---:|
| Canonical muscle groups | **24 / 24** |
| Canonical regions | **63 / 63** |
| Muscle regions | 61 |
| Tendon regions | 2 (`iliotibial-band`, `achilles-tendon`) |
| Regions reachable by source exercise expansion | 60 / 63 (unchanged; 3 without source exercise association are still included as wiki entities) |
| Groups with EN/ES display name, anatomical name, common names, summary | 24 / 24 |
| Regions with EN/ES canonical/short/anatomical/common names and summary | 63 / 63 |
| Entities with at least one claim | 87 / 87 |
| Claims per entity | 2 (every entity) |
| Claims with EN/ES claim text | 174 / 174 |
| Claims with EN/ES caveat | 174 / 174 |
| Citations with title, authors/org, year, venue, language, source kind, EN/ES takeaway, last verified, review state | 104 / 104 |
| Citations with a stable URL | 104 / 104 |
| Journal citations with PMID (and DOI where available) | 64 / 64 |
| Source aliases resolved to canonical targets | 89 / 89 |

Every region record carries `tissue_type`, `primary_group_id`, all `group_ids`, derived
`body_areas`, names, summary, and claim references. Every group record carries its member
region IDs, body-area roll-up, names, summary, and claim references. The `obliques` slug is used
by both one group and one region, as allowed by the taxonomy; `kind`/`subject_kind` disambiguates
references.

## 3. Claims and evidence grades

| Claim type | E1 | E2 | E3 | E4 | Total |
|---|---:|---:|---:|---:|---:|
| `definition` | 0 | 49 | 14 | 0 | 63 |
| `anatomy_function` | 0 | 47 | 40 | 0 | 87 |
| `classification` | 0 | 0 | 0 | 24 | 24 |
| **Total** | **0** | **96** | **54** | **24** | **174** |

By subject kind:

| Subject kind | E1 | E2 | E3 | E4 | Total |
|---|---:|---:|---:|---:|---:|
| `muscle_group` | 0 | 0 | 24 | 24 | 48 |
| `muscle_region` | 0 | 96 | 30 | 0 | 126 |

### Grade interpretation

- **E2 (96):** direct anatomical/function claims supported by at least one peer-reviewed journal
  source and at least one institutional educational source, with limitations/caveats recorded.
- **E3 (54):** aggregate/display groupings, position-dependent or debated anatomy, or limited
  biomechanical evidence, with the limitation stated in the claim caveat.
- **E4 (24):** one `classification` claim per group, stating the project taxonomy roll-up. These
  are **not biomedical evidence claims**; they are marked `approved`, carry no citations, and are
  labelled in the claim caveat. Member-muscle evidence is recorded on each group's
  `anatomy_function` claim. Acceptance did not change the E4 grade or caveat.
- **E1 (0):** no claim was graded E1. The review did not establish a systematic
  review/meta-analysis or authoritative position statement plus additional independent evidence
  that met the E1 threshold. Anatomy-consensus claims were capped at E2 to avoid overclaiming.
  The Approver may upgrade individual claims after full-text review.

## 4. Citation source-kind distribution

| Source kind | Count | Subtypes |
|---|---:|---|
| `journal` | **64** | Peer-reviewed journal articles/reviews retrieved from PubMed. PMIDs recorded for all 64; DOIs recorded where PubMed supplied one. |
| `institutional_education` | **40** | 36 NCBI Bookshelf **StatPearls** anatomy chapters + 4 **OpenStax** *Anatomy and Physiology 2e* sections. |
| `reference_work` | **0** | Not used. |
| **Total** | **104** | Every citation is used by at least one claim; no dead citations. |

### D-23 compliance

- **150 / 150 E1–E3 claims** cite at least one `journal` and at least one
  `institutional_education` source. `reference_work` is never used as a substitute.
- **Every E1–E3 claim** also cites an OpenStax section. StatPearls chapters are classified as
  `institutional_education` because NCBI Bookshelf is a government educational platform with
  editorial provenance; if the Approver prefers to treat StatPearls as `reference_work`, the
  D-23 institutional minimum is still satisfied by OpenStax on every E1–E3 claim.
- **24 E4 claims** omit citations as permitted by D-32. They are taxonomy/classification claims,
  not evidence claims, and are marked `approved`; the E4 grade and caveat are unchanged.
- No E1–E3 claim lacks a journal source; no E1–E3 claim lacks an institutional source.

## 5. Review state and verification level

**Acceptance:** The Approver accepted P1.12 on 2026-12-30 with the merge instruction, and the
dataset is merged to `develop` as `9d3a18d`. Acceptance covers the dataset scope and evidence
standard; it does not claim a line-by-line human content/medical review, Design readability
review, or native-Spanish review.

| Record type | State | Count | Notes |
|---|---|---:|---|
| Entities (groups/regions) | `approved` | 87 | Names, taxonomy fields, and summaries checked against the taxonomy and cited sources. |
| Claims | `approved` | 174 | E1–E3 claims were reviewed at source-metadata/abstract/outline level; the 24 E4 taxonomy claims are approved as taxonomy/classification statements. E2/E3/E4 grades and caveats are unchanged. |
| Citations | `reviewed` | 104 | Metadata, URLs, and abstracts/outlines checked on 2026-12-30; citation verification state remains `reviewed`. |
| Dataset as a whole | `approved` | — | Top-level `review_state: approved`, `status: accepted`; accepted 2026-12-30 after the Approver merge. |

Claim-level review states are authoritative for individual claims. Acceptance does not change any
evidence grade, caveat, citation, or medical wording. The 24 E4 taxonomy/classification claims
remain E4 and uncited by design (D-32); they are now displayable because their review state is
`approved`.

**What was verified:** canonical IDs and memberships against `docs/MUSCLE_TAXONOMY.md`; PubMed
records and available abstracts via NCBI E-utilities; NCBI Bookshelf StatPearls chapter records via NCBI
E-utilities; OpenStax section URLs and book metadata; EN/ES coverage and citation referential
integrity by the Dart test.

**What was not verified:** full-text line-by-line review of every article or chapter; a
line-by-line human content/medical-wording review (acceptance covers scope and the evidence
standard, not every sentence); Design readability review; native-Spanish review; production
seeding; P2.12 UI/search/hotlink runtime. The 897-exercise, equipment, and term layers were
verified in their separate accepted P1.12 reports.

## 6. Evidence gaps and unresolved items

- **No E1 claims.** See §3. This is a conservative choice, not a claim that anatomy evidence is
  weak.
- **24 E4 taxonomy claims have no citations.** They are the group classification claims, remain
  E4 and uncited, and are marked `approved` as taxonomy/classification statements. Approver
  acceptance on 2026-12-30 did not upgrade their evidence grade.
- **No E1–E3 claim lacks sources.** No entity lacks a claim.
- **Three regions without source exercise associations** (`intercostals`, `iliotibial-band`,
  `achilles-tendon`) have full wiki entries; no exercise association was fabricated.
- **Source limitations:** some cited anatomy studies are cadaveric, small-sample, fetal, or
  focused on a clinical population. Claims were limited to general anatomy/function and caveats
  note limitations where relevant (for example rhomboids/levator scapulae use fetal morphometric
  data; triceps medial head and iliotibial band carry limited-evidence caveats).
- **StatPearls classification** is documented in §4 and in the dataset; an Approver may prefer a
  different source-kind classification.
- **Spanish names/aliases:** Spanish display/anatomical/common names are provided for all 87
  entities. The 89 source aliases are English-language source strings; locale-specific Spanish
  alias curation and hotlink enablement belong to the term registry (P1.12/P2.12), not this
  slice.
- **Visual-ID mapping:** the 63-region→`flutter_body_atlas` visual mapping is not part of this
  JSON and remains pending (the attribution ledger notes that three groups have no direct atlas
  layer).
- **Equipment and terms:** no equipment families/subtypes, exercise records, curated
  `wiki_terms`, or hotlink aliases are included in this slice; those are delivered in separate
  accepted P1.12 assets.

## 7. Remaining work after acceptance

The original P1.12 data deliveries are now accepted in separate assets (catalog, exercise wiki,
and terms registry); the muscle slice itself is complete for its scope. Remaining work is outside
this dataset:

1. **P2.12 UI/search/hotlink runtime:** wiki sheets, curated hotlinks, search/filter wiring,
   citation-link hand-off without app `INTERNET`, offline behavior, accessibility, and the
   63-region visual-ID mapping.
2. **Localization UI integration:** EN/ES display and fallback wiring; the accepted JSON remains
   data-only.
3. **Quality-review caveats:** Design readability review, native-Spanish wording review, and
   optional full-text citation recheck remain caveats. Optional E1 upgrades require new evidence;
   none were made here. Exercise and term claims remain E4.
4. **Production seeding:** P5.2 (2026-12-31) now maps the accepted words into the approved wiki
   tables at local startup; P2.12 runtime/UI search/hotlinks is implemented. Search remains the
   accepted asset-backed local scan; multi-target/muscle aliases remain asset-only.
5. **Unassociated regions:** `intercostals`, `iliotibial-band`, and `achilles-tendon` remain wiki
   entries with no fabricated exercise association.

## 8. Validation result

Validation was rerun on 2026-12-30 after the acceptance-state update. `fvm flutter test
test/muscle_wiki_test.dart` passed (7 tests), the full `fvm flutter test` suite passed (72 tests),
and `fvm flutter analyze` reported no issues. This file has no deterministic generator and is
maintained by direct edit. The test parses
`assets/data/muscle_wiki.json` and fails on:

- missing or duplicate canonical group/region IDs, wrong counts, or loss of the documented
  `obliques` collision;
- missing EN/ES entity names, summaries, claims, or caveats;
- broken entity→claim or claim→citation references;
- invalid claim types, evidence grades, source kinds, review states, or date formats;
- E1–E3 claims without at least one `journal` and one `institutional_education` citation;
- claims other than E4 with no citations;
- unused citations or alias targets that do not resolve;
- summary counts or review-state expectations that drift from the dataset.

See also [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md) for the source appendix and the current
verification checklist.

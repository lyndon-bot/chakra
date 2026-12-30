# P1.12 Muscle Wiki — Completeness Report (Review Candidate)

**Status:** P1.12 review candidate; **not approver-reviewed or design-reviewed**.  
**Date:** 2026-12-30 (America/Mexico_City)  
**Feature/task:** F-017 / P1.12  
**Owner:** Exercise Scientist (content/evidence) + Design (naming/readability).  
**Dataset:** [`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json)  
**Contract:** [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §§3, 5, 11–13; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md); [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md).  
**Validation:** [`test/muscle_wiki_test.dart`](../test/muscle_wiki_test.dart).

This slice covers the **24 muscle groups and 63 canonical muscle/region entities** only. It
does **not** include the 897-exercise dataset, equipment enrichment, the curated term/hotlink
registry, or production table seeding. Those remain P1.12/P2.12 work.

> **Update 2026-12-30:** The separate 897-exercise prose/claim/citation review candidate now
> exists: [EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md) and
> [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json). This report remains
> scoped to the 24-group/63-region muscle slice; its 104 citations are reused unchanged in the
> exercise dataset. Terms/hotlinks, human review, UI, and seeding remain separate.

> **Update 2026-12-30 (terms/hotlinks):** The curated P1.12 glossary/equipment term and hotlink
> registry is now a separate review candidate:
> [WIKI_TERMS_COMPLETENESS.md](WIKI_TERMS_COMPLETENESS.md) and
> [`assets/data/wiki_terms.json`](../assets/data/wiki_terms.json). It preserves all 89 source
> aliases and their canonical targets, adds curated Spanish aliases, and does not modify
> `muscle_wiki.json`. Approver/Design/Spanish review, UI, and seeding remain pending.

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
  are **not biomedical evidence claims**; they are marked `draft`, carry no citations, and are
  labelled in the claim caveat. Member-muscle evidence is recorded on each group's
  `anatomy_function` claim.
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
  not evidence claims, and are marked `draft`.
- No E1–E3 claim lacks a journal source; no E1–E3 claim lacks an institutional source.

## 5. Review state and verification level

| Record type | `reviewed` | `draft` | Notes |
|---|---:|---:|---|
| Entities | 87 | 0 | Names, taxonomy fields, and summaries checked against the taxonomy and cited sources. |
| Claims | 150 | 24 | E1–E3 claims are `reviewed` at source-metadata/abstract/outline level; the 24 E4 taxonomy claims are `draft`. |
| Citations | 104 | 0 | Metadata, URLs, and abstracts/outlines checked on 2026-12-30. |
| Dataset as a whole | — | — | Top-level `review_state: candidate`; approver/design review pending. |

Entity-level `review_state: reviewed` covers entity names, taxonomy fields, and summaries. Claim-level
review states are authoritative for individual claims; group entities include one draft E4 taxonomy
claim as described in §3.

**What was verified:** canonical IDs and memberships against `docs/MUSCLE_TAXONOMY.md`; PubMed
records and available abstracts via NCBI E-utilities; NCBI Bookshelf StatPearls chapter records via NCBI
E-utilities; OpenStax section URLs and book metadata; EN/ES coverage and citation referential
integrity by the Dart test.

**What was not verified:** full-text line-by-line review of every article or chapter; human
Approver/Design readability review; clinical/medical review of wording (the slice avoids
diagnosis/treatment/prescription); production seeding; the 897-exercise dataset.

## 6. Evidence gaps and unresolved items

- **No E1 claims.** See §3. This is a conservative choice, not a claim that anatomy evidence is
  weak.
- **24 E4 taxonomy claims have no citations.** They are the group classification claims and are
  intentionally marked `draft`; they need taxonomy/approver sign-off before display as reviewed.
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
  `wiki_terms`, or hotlink aliases are included in this slice.

## 7. P1.12 remaining work

1. **897 exercise records** by pinned source ID: EN/ES names, source name/provenance, class,
   training category, movement pattern, joint action, region-level muscle contributions,
   primary/secondary display, body areas, equipment variants, setup/technique summaries,
   claim-level evidence/citations, and review dates.
2. **Equipment taxonomy and gap resolution:** 7 families/subtypes, primary-variant rules, and
   provenance-based resolution of the 137 null source-equipment rows; do not silently guess.
3. **Curated terms and hotlinks:** `wiki_terms`/`wiki_term_aliases`, locale-specific aliases,
   normalized uniqueness, unambiguous hotlink-enabled aliases only; no broad auto-linking.
4. **Exercise claims/citations:** 1+ journal + 1+ institutional source for every E1–E3 exercise
   claim; E4 only where direct evidence is insufficient; no fabricated associations for the three
   regions without source exercises.
5. **Localization and UI integration:** EN/ES display, fallback, citation link hand-off without
   app `INTERNET`, offline behavior, accessibility, and P2.12 sheet/hotlink surfaces.
6. **Review gates:** Exercise Scientist/Approver wording and evidence review; Design readability
   review; full-text citation recheck; optional E1 upgrades where justified.
7. **Schema/seeding:** map the JSON to the approved P1.4 tables in a later approved task; do not
   seed production tables from this review candidate.

## 8. Validation result

`fvm flutter test test/muscle_wiki_test.dart` passed on 2026-12-30 (7 tests). The full
`fvm flutter test` suite also passed (43 tests), and `fvm flutter analyze` reported no issues
for the repository. The new test parses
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

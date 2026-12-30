# Muscle Reference and Citation Library — Appendix v1.0 (P1.12 review candidate)

**Status:** The **24-group / 63-region muscle slice** is populated in
[`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json) as a **review candidate**. This
is not approver-reviewed or design-reviewed. The separate 897-exercise prose/claim/citation
review candidate is recorded below; equipment enrichment and the term/hotlink registry remain
P1.12/P2.12 work.

**Date:** 2026-12-30 (America/Mexico_City)  
**Owner:** Exercise Scientist (evidence/citation verification) + Design (anatomical/colloquial
naming and readable summaries).  
**Related:** [PLAN.md](PLAN.md) (P1.12, D-22/D-23/D-25/D-28/D-29/D-30/D-32),
[EXERCISE_WIKI.md](EXERCISE_WIKI.md), [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md),
[MUSCLE_WIKI_COMPLETENESS.md](MUSCLE_WIKI_COMPLETENESS.md),
[ATTRIBUTIONS.md](ATTRIBUTIONS.md), [licenses/MUSCLE_WIKI_CITATIONS.md](licenses/MUSCLE_WIKI_CITATIONS.md),
[test/muscle_wiki_test.dart](../test/muscle_wiki_test.dart).

> **Update 2026-12-30:** The 897-exercise wiki prose, technique summaries, claims, and citations
> are now in a separate review candidate: [EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md)
> and [`assets/data/exercise_wiki.json`](../assets/data/exercise_wiki.json). This appendix's 104
> citations are reused unchanged in that dataset; the muscle slice itself is unchanged.
> Terms/hotlinks, human review, UI, and seeding remain separate; final P1.12 completion is not
> claimed.

The Approver requires that every displayed muscle entity include all of the following:

- anatomical name and common/colloquial name(s);
- a readable educational summary;
- educational and medical-journal citation links with provenance;
- no fabricated links, diagnosis, treatment advice, or unsupported claims.

---

## 1. Confirmed scope (D-22–D-30, D-31–D-33) and remaining gaps

Confirmed by the Approver on 2026-12-29:

- **Coverage:** 24 muscle groups, 63 canonical muscle/region entries, and all 897 reference
  exercises; map the 63 canonical muscle/region entries to the 24 groups explicitly.
- **Surface:** muscle heatmap detail, exercise library, workout builder, and curated inline app
  terms; names/citations precede each entity where it is displayed.
- **Evidence standard:** per supported claim, 1+ peer-reviewed journal article/review and 1+
  `.edu`/institutional educational source with a readable per-citation takeaway; claim-level
  E1–E4 grading; no opaque numeric score.
- **Language:** English + Spanish now; citations remain in source language.
- **Link behavior:** citation links may open in the system browser only by explicit tap; the app
  remains without `INTERNET`.
- **Naming:** anatomical + common/colloquial pairs and accepted aliases for curated hotlinks.
- **P1.11 contract:** the confirmed 63 source regions (61 muscle + 2 tendon) and 24 groups,
  names, aliases, 63→24 memberships, and body-area crosswalk are published in
  [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). Source counts were validated against
  `muscle-map@1.2.2`: 897 unique exercises, 63 regions, 24 groups, 67/67 muscle tokens resolved.
- **D-31 attribution/license:** source reference data is not D-23 evidence. `muscle-map` artwork
  is excluded.
- **D-32:** claims with no adequate direct evidence may be shown as E4 without the two-source
  requirement; E1–E3 claims still require 1 journal + 1 institutional source. Omission is allowed
  when safer.
- **Remaining content work (P1.12):** the muscle slice is populated (see §2); the 897-exercise
  prose/claim/citation layer is now a separate review candidate
  ([EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md)). Equipment subtype enrichment
  (137 source rows with null equipment), the curated term/hotlink registry, human review,
  UI/localization integration, and seeding remain.

## 2. Populated P1.12 review-candidate muscle slice

**Dataset:** [`assets/data/muscle_wiki.json`](../assets/data/muscle_wiki.json)  
**Completeness report:** [MUSCLE_WIKI_COMPLETENESS.md](MUSCLE_WIKI_COMPLETENESS.md)  
**Validation:** [`test/muscle_wiki_test.dart`](../test/muscle_wiki_test.dart)

| Item | Count |
|---|---:|
| Muscle groups | 24 |
| Canonical muscle/region entities | 63 (61 muscle + 2 tendon) |
| Claim records | 174 |
| Citation records | 104 |
| — `journal` | 64 |
| — `institutional_education` | 40 (36 StatPearls + 4 OpenStax) |
| — `reference_work` | 0 |
| Source aliases in the registry | 89 (72 single-target, 17 multi-target search-only) |
| E1–E3 claims with ≥1 journal + ≥1 institutional source | 150 / 150 |
| E4 claims without citations | 24 (group `classification` claims, marked `draft` under D-32) |
| E1 claims | 0 |

### Review-state and verification honesty

- **Citation verification:** all 104 citation records were checked at metadata/URL/abstract-or-
  outline level on 2026-12-30 using PubMed/NCBI E-utilities, NCBI Bookshelf, and OpenStax. This
  was **not** a full-text line-by-line source review. Citation metadata is marked `reviewed` at
  that level.
- **Claim verification:** the 150 E1–E3 claims are marked `reviewed` at the same source-
  verification level and carry caveats. The 24 E4 taxonomy classification claims are marked
  `draft`; they intentionally have no citations because they are project taxonomy/display
  claims, not biomedical evidence claims.
- **Not yet reviewed:** human Approver sign-off, Design readability review, clinical/medical
  wording review, and production seeding. The slice is a **review candidate**.
- **No E1 claims:** anatomy-consensus claims were capped at E2 because the slice did not
  establish a systematic review/meta-analysis or authoritative position statement plus
  additional independent evidence meeting the E1 threshold. This avoids overclaiming.
- **StatPearls source-kind note:** StatPearls chapters are classified as
  `institutional_education` because NCBI Bookshelf is a government educational platform with
  editorial provenance. Every E1–E3 claim also cites an OpenStax section, so if the Approver
  prefers to treat StatPearls as `reference_work`, the D-23 institutional minimum is still met.
- **Three regions without source exercise associations** (`intercostals`, `iliotibial-band`,
  `achilles-tendon`) have wiki entries; no exercise association was fabricated.

### Claim grade distribution (this slice)

| Claim type | E1 | E2 | E3 | E4 | Total |
|---|---:|---:|---:|---:|---:|
| `definition` | 0 | 49 | 14 | 0 | 63 |
| `anatomy_function` | 0 | 47 | 40 | 0 | 87 |
| `classification` | 0 | 0 | 0 | 24 | 24 |
| **Total** | **0** | **96** | **54** | **24** | **174** |

## 3. Source standard and citation families

Every citation stores: stable ID; title in its original language; authors/organization; year;
journal/publisher; DOI/PMID and/or stable URL where available; `source_kind`; a short readable
takeaway (EN/ES); language; `last_verified`; review state.

- **`journal`** — peer-reviewed journal article, review, meta-analysis, or journal-published
  position statement. All 64 have PMIDs; DOIs are included where PubMed supplied them.
- **`institutional_education`** — `.edu`, government, or established professional-body
  educational source with editorial provenance. This slice uses NCBI Bookshelf StatPearls
  chapters and OpenStax *Anatomy and Physiology 2e* (Rice University, CC BY 4.0).
- **`reference_work`** — anatomy textbook/reference; supplemental and never a substitute for the
  D-23 journal/institutional minimum. Not used in this slice.

Rules applied:

- E1–E3 claims require ≥1 `journal` and ≥1 `institutional_education` citation.
- Each citation has a readable EN/ES takeaway; bibliographic fields stay in the source language.
- No predatory, anonymous content-farm, unsupported wellness-blog, or unverifiable sources.
- Citation links open only by explicit user tap in the system browser; no in-app network or
  `INTERNET` permission is added.
- Summaries state what the muscle/group is and what the cited evidence reports; they do not
  diagnose, treat, or prescribe.
- Citation text is paraphrased; no article, chapter, or textbook text is copied into the dataset.

## 4. Record shape used in `assets/data/muscle_wiki.json`

The dataset is one documented JSON object with `groups`, `regions`, `claims`, `citations`, and
`aliases` arrays plus scope/attribution/review metadata. It is shaped for later mapping to the
P1.4 `muscle_groups`, `muscle_regions`, `muscle_group_memberships`, `wiki_claims`,
`wiki_citations`, `wiki_claim_citations`, `localized_text`, and term/alias tables. It does not
seed those tables in this review candidate.

- **Group record:** canonical group ID, EN/ES display/anatomical/common names, member region IDs,
  body-area roll-up, EN/ES summary, claim IDs, review state, last reviewed.
- **Region record:** canonical region ID, tissue type, EN/ES canonical/short/anatomical/common
  names, primary group + all group memberships, body areas, EN/ES summary, claim IDs, review
  state, last reviewed.
- **Claim record:** unique `claim_id`, `subject_kind`/`subject_id`, `claim_type`, EN/ES
  `claim_text`, evidence grade E1–E4, EN/ES caveat, review state, last reviewed, citation IDs,
  verification note.
- **Citation record:** stable `citation_id`, title, authors/organization, year, venue,
  DOI/PMID, stable URL, `source_kind`, language, EN/ES takeaway, last verified, review state,
  verification note.
- **Localization:** EN/ES required for names, summaries, claims, caveats, and citation takeaways;
  citation titles/authors/venues remain in their source language.

## 5. Verification checklist status

- [x] D-22/D-23 recorded and approved.
- [x] Canonical taxonomy list, IDs, names, aliases, and 63→24 mapping exist
      ([MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md)); visual-ID mapping remains pending.
- [x] Every muscle-slice entity has anatomical + colloquial name(s), EN/ES.
- [x] Every muscle-slice entity has a readable EN/ES summary.
- [x] Every muscle-slice E1–E3 claim meets the D-23 citation count/type standard.
- [x] Every muscle-slice citation has provenance metadata and a `last_verified` date.
- [x] No fabricated/placeholder links, medical advice, or unsupported causal claims in the
      muscle slice (wording reviewed by the Exercise Scientist; Approver/Design review pending).
- [ ] Link hand-off does not add app `INTERNET`; offline content still works (no UI change in
      this slice; P2.12).
- [ ] Approver/Design readability review complete.
- [ ] Tester confirms coverage on every displayed entity and the absence of missing citations
      for the full 897-exercise dataset (the muscle-wiki test covers the 24/63 slice; the
      exercise-wiki test covers prose/claim coverage for the 897 exercises; runtime/UI testing
      remains pending).
- [ ] Full 897-exercise dataset, equipment enrichment, and term/hotlink registry complete.

## 6. Ownership and delivery

- **P1.11 (Exercise Scientist + Design):** finalized the broader exercise wiki/taxonomy/veracity
  contract in [EXERCISE_WIKI.md](EXERCISE_WIKI.md), including this appendix.
- **P1.12 (Exercise Scientist + Design):** populated the 24-group/63-region muscle slice in
  this review candidate; the 897-exercise prose/claim/citation layer is now a separate review
  candidate ([EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md)), while terms/hotlinks,
  human review, UI, and seeding remain pending.
- **P2.12 (Coder; PF-008):** render the wiki/hotlink/exercise classification UI (surface per
  D-22) after the dataset is approved.
- **Tester:** validate completeness, links/provenance, no medical advice, and offline behavior.
- **Approver:** approve the final source standard and content set.

This appendix now records a populated, source-verified **review candidate** for the 24 muscle
groups and 63 regions. No citation in this file should be treated as approver-certified; the
897-exercise prose/claim/citation layer is a separate review candidate
([EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md)), not a completed P1.12 release.

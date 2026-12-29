# Muscle Reference and Citation Library — Appendix v0.2

**Status:** Muscle-citation appendix; **citations and summaries are not populated yet**. The P1.11
contract is finalized in [EXERCISE_WIKI.md](EXERCISE_WIKI.md), and the canonical 63-region/24-group
taxonomy is published in [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). P1.12 under the Exercise
Scientist populates this appendix. D-22–D-35 are confirmed; feature approvals are F-011–F-019
(F-014 inactive). This file does not yet claim any citation is complete or verified.  
**Owner:** Exercise Scientist (evidence/citation verification) + Design (anatomical/colloquial
naming and readable summaries).  
**Related:** [PLAN.md](PLAN.md) (PF-007/PF-008, P1.11–P1.13, P2.12/P2.13),
[EXERCISE_WIKI.md](EXERCISE_WIKI.md), [RISK.md](RISK.md),
[agents/exercise-scientist/SKILLS.md](agents/exercise-scientist/SKILLS.md).

The Approver requires that every displayed muscle entity include all of the following:

- anatomical name and common/colloquial name(s);
- a readable educational summary;
- educational and medical-journal citation links with provenance;
- no fabricated links, diagnosis, treatment advice, or unsupported claims.

---

## 1. Confirmed scope (D-22–D-30) and remaining gaps

Confirmed by the Approver on 2026-12-29:

- **Coverage:** 24 muscle groups, 63 canonical muscle/region entries, and all 897 reference exercises; map the
  63 canonical muscle/region entries to the 24 groups explicitly.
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
- **Remaining content work (P1.12):** populate names (EN/ES), summaries, claims, and verified
  citations for every canonical region/group. Three regions (`intercostals`, `iliotibial-band`,
  `achilles-tendon`) have no source exercise association; do not fabricate one. 137 source rows
  have null equipment and need enrichment with provenance.
- **Attribution/license:** [ATTRIBUTIONS.md](ATTRIBUTIONS.md) records the pinned source projects;
  source reference data is not D-23 evidence.

## 2. Proposed per-entity record

Exact schema is P1.11/P1.4; this shape is provisional and must be validated with D-22.

```json
{
  "entity_id": "stable_id",
  "scope_kind": "muscle_group | muscle_region",
  "tissue_type": "muscle | tendon | n/a",
  "anatomical_name": "e.g. anatomical name",
  "colloquial_names": ["common name(s)"],
  "summary": "plain-language educational summary; no diagnosis or treatment advice",
  "citations": [
    {
      "citation_id": "stable_id",
      "title": "source title",
      "authors_or_org": "authors or organization",
      "year": 2024,
      "journal_or_publisher": "journal/publisher",
      "doi_or_pmid": "DOI/PMID when available",
      "url": "https://... or null",
      "summary": "one-sentence readable takeaway",
      "source_kind": "peer_reviewed | educational_institution | reference_work",
      "last_verified": "YYYY-MM-DD"
    }
  ],
  "review_state": "draft | verified | approver_reviewed",
  "last_reviewed": "YYYY-MM-DD"
}
```

Rules:

- If no verified citation exists for an entity, the entity is not "ready"; do not fill the gap with
  a placeholder or an invented link.
- Do not use predatory journals, unverifiable pages, or generic wellness blogs as medical evidence.
- Summaries state what the muscle/group is and what the cited evidence reports; they do not
  diagnose, treat, or prescribe.
- Keep source metadata/attribution and a review date. Recheck links and claims before release.
- Raw personal profile data is never included here.

## 3. Verification checklist for P1.11/P2.12

- [ ] D-22/D-23 recorded and approved.
- [x] Canonical taxonomy list, IDs, names, aliases, and 63→24 mapping exist
      ([MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md)); visual-ID mapping remains a P1.2/P1.12 item.
- [ ] Every required entity has anatomical + colloquial name(s).
- [ ] Every required entity has a readable summary.
- [ ] Every required entity meets the D-23 citation count/type standard.
- [ ] Each citation has complete, verifiable provenance and a `last_verified` date.
- [ ] No fabricated/placeholder links; no medical advice; no unsupported causal claims.
- [ ] Link hand-off, if allowed, does not add app `INTERNET`; offline content still works.
- [ ] Approver/Design readability review complete.
- [ ] Tester confirms coverage on every displayed entity and the absence of missing citations.

## 4. Ownership and delivery

- **P1.11 (Exercise Scientist + Design):** finalize the broader exercise wiki/taxonomy/veracity
  contract in [EXERCISE_WIKI.md](EXERCISE_WIKI.md), including this muscle appendix.
- **P1.12 (Exercise Scientist + Design):** populate the approved v1.0 muscle/exercise dataset.
- **P2.12 (Coder; PF-008):** render the wiki/hotlink/exercise classification UI (surface per D-22).
- **Tester:** validate completeness, links/provenance, no medical advice, and offline behavior.
- **Approver:** approve the final source standard and content set.

P1.11 has now finalized the contract and canonical taxonomy. This appendix remains intentionally
unpopulated until P1.12 populates and verifies the EN/ES content; no citation on this page should
be treated as verified yet.

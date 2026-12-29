# Muscle Reference and Citation Library — Working Draft v0.1

**Status:** Muscle-citation appendix/seed only; **not populated yet**. It is absorbed into the
broader [EXERCISE_WIKI.md](EXERCISE_WIKI.md) contract; P1.11/P1.12 under the Exercise Scientist
produce the dataset. D-22–D-32 are confirmed; feature approvals are F-011–F-019 (F-014 inactive). This file does not yet claim
any citation is complete or verified.  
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

- **Coverage:** 24 muscle groups, 50 individual muscles, and all 897 reference exercises; map the
  50 muscles to the 24 groups explicitly.
- **Surface:** muscle heatmap detail, exercise library, workout builder, and curated inline app
  terms; names/citations precede each entity where it is displayed.
- **Evidence standard:** per supported claim, 1+ peer-reviewed journal article/review and 1+
  `.edu`/institutional educational source with a readable per-citation takeaway; claim-level
  E1–E4 grading; no opaque numeric score.
- **Language:** English + Spanish now; citations remain in source language.
- **Link behavior:** citation links may open in the system browser only by explicit tap; the app
  remains without `INTERNET`.
- **Naming:** anatomical + common/colloquial pairs and accepted aliases for curated hotlinks.
- **Remaining gaps:** D-31 source/license for the 897-exercise catalog and D-32 E4 exception for
  claims with insufficient direct evidence. D-05/D-09 (feature numbering and import policy) remain
  open for the broader plan.

## 2. Proposed per-entity record

Exact schema is P1.10/P1.11; this shape is provisional and must be validated with D-22.

```json
{
  "entity_id": "stable_id",
  "scope_kind": "group | muscle",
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
- [ ] Canonical taxonomy list exists for the chosen scope.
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

This draft intentionally remains unpopulated until the next iteration resolves D-22/D-23 and P1.11
runs. No citation on this page should be treated as verified.

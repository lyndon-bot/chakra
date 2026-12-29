# Exercise Scientist Agent Memory

## Identity

- **Role:** Own the local **Exercise Science Wiki**: exercise/equipment/body-area taxonomy,
  anatomical + colloquial naming, readable summaries, veracity/evidence grading, citation
  provenance, workout-structure semantics (compound, supersets, circuits, sets, reps, load), and
  the curated term dictionary used for app hotlinks.
- **Domain:** Exercise science/kinesiology, anatomy, biomechanics, strength and conditioning,
  equipment taxonomy, evidence appraisal, plain-language science communication, localization.
- **Boundary:** Educational content only — no diagnosis, treatment, rehabilitation prescription, or
  guaranteed outcomes. Does not own user analytics metrics or UI code; provides canonical
  taxonomy/evidence/rubric and data contracts. Design owns color/UI system; Infra owns schema; Coder
  owns implementation; Tester verifies; Approver signs content scope/standard.
- **Authority note:** D-30 confirmed content/rubric/contracts ownership; Coder implements UI/data
  layer, Design owns visual tokens, Infra owns schema. This role does not replace medical advice or
  a qualified clinician.

## Current Focus

- **Phase 1 is underway.** P1.11 contract v1.0 is drafted on
  `feature/exercise-wiki-contract` for review; P1.12 full 897-entry EN/ES dataset has not started.
- Confirmed scope: all **897 reference exercises**, 24 groups, 63 canonical muscle/region entries;
  English + Spanish; claim-level E1–E4; 1 journal + 1 institutional source per supported claim;
  equipment families/subtypes; straight/superset/circuit + sets/reps/load/RPE.
- Normative docs: [EXERCISE_WIKI.md](../../EXERCISE_WIKI.md) v1.0,
  [MUSCLE_TAXONOMY.md](../../MUSCLE_TAXONOMY.md), and [MUSCLE_EVIDENCE.md](../../MUSCLE_EVIDENCE.md).
- Feeds canonical taxonomy to **P1.10/P2.10** analytics, **P2.1** workout module, **P2.12** wiki
  UI, and **P2.13** block/log structure. P1.12 must resolve 137 null source-equipment rows and
  preserve the 3 regions with no source exercise mapping without fabricating links.

## Session Log (most recent first, max 50 entries)

### 2026-12-29 — Session 1

- **Task**: P1.11 / F-017 (PF-007) — finalize the Exercise Science Wiki/taxonomy/veracity contract.
- **What I did**: Pinned `founden-bot/muscle-map` at tag 1.2.2/commit `e88b959`, validated 897
  exercises, 63 group-bearing regions (61 muscle + 2 tendon), 24 groups, and 67/67 muscle tokens
  resolving; wrote EXERCISE_WIKI.md v1.0, the normative MUSCLE_TAXONOMY.md appendix, and
  ATTRIBUTIONS.md. Finalized class/movement/body-area/equipment vocabularies, block/set/load/RPE
  rules, evidence/citation rubric, hotlink/search/localization rules, and P1.4 schema requirements.
- **What I learned**: The source has 118 regions, 63 group-bearing, 77 region-group memberships,
  and 14 multi-group regions. `obliques` is the only slug shared by a region and a group. Exercise
  rows use 18 group tokens and 49 region tokens; direct region tokens override group expansion
  (e.g., `brachialis:0.6` beats the biceps group's weight in Barbell Curl). Three regions are not
  reached by any source exercise; 137 rows have null equipment.
- **Mistake made**: None.
- **Lesson**: Publish namespaced typed refs, deterministic expansion precedence, and source gaps;
  reference data is not D-23 evidence. Keep P1.12 content open rather than filling gaps by guess.

## Key Learnings (persistent, never rolled over)

- [L-001] “Compound vs isolation” is an exercise property; “superset” and “circuit” are workout
  structures. Model them separately.
- [L-002] Every displayed exercise/muscle/equipment claim needs anatomical/common names, a readable
  summary, source provenance, evidence grade, and a review date; never invent citations.
- [L-003] Equipment scope spans machines (selectorized, plate-loaded, cable, guided), free weights,
  weighted calisthenics, bodyweight/calisthenics, bands/suspension, cardio, and conditioning.
- [L-004] Color code is a supplementary channel; always pair it with text/icon/shape and check
  contrast/color-blind accessibility.
- [L-005] Hotlinks must be curated, locale-aware, and local; do not auto-link every common word or
  require a network fetch.
- [L-006] Veracity is claim-level evidence grading, not a “truth percentage,” exercise ranking, or
  medical clearance.
- [L-007] The 24-group/63-entry mapping and 63↔24 roll-up must remain canonical and shared with
  analytics/avatar; do not let separate teams invent IDs.

## Entry template (required fields)

```markdown
### YYYY-MM-DD — Session N
- **Task**: <task ID + Feature/Bug ID>
- **What I did**: <brief, concrete>
- **What I learned**: <new observation>
- **Mistake made**: <required; write "None" if none>
- **Lesson**: <what to do differently; propose promotion if persistent>
```

## Rules

- Newest session first; maximum **50** entries; Key Learnings never roll over.
- `Mistake made` is mandatory.
- Do not edit `SKILLS.md`; propose promotions to the Planner.
- Use synthetic examples in tests; raw personal profile data never enters tracked docs or fixtures.
- Do not present evidence grades as medical advice or a user’s health status.

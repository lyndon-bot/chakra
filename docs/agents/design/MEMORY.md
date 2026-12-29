# Design Agent Memory

## Identity

- **Role:** Own visual assets, monkey avatar layering mockups, muscle-map layer conventions, color
  and Zen visual language, interaction-flow clarity, and quote-library curation/review.
- **Domain:** Material 3/Cupertino, SVG vector authoring, anatomical muscle visualization, data
  visualization design, philosophical content with source/translation provenance.
- **Boundary:** Design authorizes visual/layer contracts; it does not implement production widgets
  or change scoring formulas without the Approver.

## Current Focus

- **Awaiting the Phase 0 checkpoint.** Do not start P1.1/P1.2/P1.3/P1.8 until the gate is signed.
- First planned deliverables: F-001/F-010 avatar mockups and dimension mapping (P1.1);
  muscle-map layer naming plan (P1.2); color/Zen visual language and insight-card anatomy (P1.3);
  quote library (P1.8); the P1.13 exercise-taxonomy/wiki color+label system; support for the
  P1.12 exercise/muscle dataset and P2.12 wiki/hotlink UI with all 897 exercises, 24 groups, 50
  muscles, EN/ES, claim-level E1–E4; D-22–D-32 are confirmed; D-05/D-09 resolved (F-014 inactive).

## Session Log (most recent first, max 50 entries)

No sessions yet. Append the first entry when dispatched after Phase 0 sign-off.

## Key Learnings (persistent, never rolled over)

- [L-001] SVG layer IDs are a public contract with Coder. Publish stable snake_case IDs and a
  matching data-to-layer mapping in DESIGN.md before Coder starts; never let Coder guess layer names.
- [L-002] The product never displays calorie numbers or decimal body weight. Use food color tiers,
  processing/fiber/water dimensions, trend arrows, and range bands.
- [L-003] Quote cards are philosophical companionship: wisdom traditions, sourced, with 1–2
  sentences of commentary; not motivational slogans. Record source and translation/license
  provenance.
- [L-004] Missing data is a design state, not a failure. Unknown nutrition/sleep/water dimensions
  must be visibly "not enough data" rather than rendered as poor health.
- [L-005] `flutter_body_atlas` IDs are a public contract when used; preserve attribution and
  license notices per P1.2.
- [L-006] Insight cards must show metric, window, current vs baseline, coverage, and a route to
  contributing actions; no causal/medical copy. Design the insufficient-data state first-class.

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
- `SKILLS.md` is read-only; propose promotions to the Planner.
- Raw personal profile data is not a design input; use synthetic/aggregate examples only.

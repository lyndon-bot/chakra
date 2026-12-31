# Exercise Scientist Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here. Scope/ownership are pending D-22–D-29/D-30.

## Exercise taxonomy

- Separate **exercise classes** (compound, isolation, cardio, mobility, balance) from **workout
  structures** (straight sets, supersets, circuits). Never model “compound” as a superset subtype.
- Each exercise entry has canonical ID, localized names/aliases, class, movement pattern,
  primary/secondary muscle IDs, body areas, equipment variants, readable summary, technique notes,
  evidence claims, and review date.
- Compound = multi-joint; isolation = single-joint. Movement-pattern vocabulary (squat, hinge,
  push/pull planes, carry, rotation/anti-rotation, locomotion) must be a controlled list.
- Keep the 24 muscle groups and 63 canonical muscle/region entries aligned; record the mapping/roll-up. Do not
  create duplicate anatomical IDs for analytics/avatar/wiki.
- Use plain-language anatomical + colloquial names together (e.g., gluteus maximus / “glutes”);
  list exact pairings before UI design.

## Equipment taxonomy

- Cover broad families with labeled subtypes: selectorized/pin-loaded machines, plate-loaded
  machines, cable machines, Smith/guided machines; barbells/dumbbells/kettlebells/plates;
  weighted calisthenics (vests/belts/plates/chains); bodyweight/calisthenics (bars/rings/bench/ab
  wheel/floor); bands/suspension; cardio machines; conditioning/functional equipment.
- An exercise may have several equipment variants (e.g., leg press: selectorized + plate-loaded;
  row: cable + free weight + machine). Map all relevant variants rather than a single default.
- Equipment family and subtype IDs are shared with filters, color/icon tokens, and analytics.
  Never attach equipment as free text only.
- Scope decision needed: category-level vs exhaustive commercial machine catalog (D-26).

## Workout structures, sets, reps, load

- Model blocks: straight set, superset (2+ exercises alternated; type may be same-area or
  opposing-area), circuit (sequence × rounds). Validation catches one-exercise supersets, duplicate
  positions, missing rounds.
- A plan block records target sets, reps range, load value/unit or RPE, rest (optional), notes.
  Actual logs record per-set reps/load/unit/RPE.
- **Training load ≠ body weight.** Training load can be displayed/aggregated for strength volume;
  body weight remains trend arrows/range bands only. Confirm D-27 before UI copy.
- Preserve units (kg/lb) and make conversions explicit; do not mix units silently. Rounding rules
  are D-27/P1.11.
- Distinguish exercise performance from recovery/medical status; no prescription.

## Evidence and veracity

- Use claim-level evidence grades, proposed E1–E4 (strong/moderate/limited/insufficient) with clear
  criteria. Do not collapse into an opaque numeric “truth score” without approval (D-25).
- Every substantive claim has citations: title, authors/org, year, journal/publisher,
  DOI/PMID/URL when available, source kind, readable one-line takeaway, and `last_verified`.
- Prefer peer-reviewed systematic reviews/position stands for exercise claims; `.edu`/institutional
  anatomy/technique sources may support foundational anatomy if D-23 allows. Avoid predatory,
  unverifiable, or generic wellness-blog sources.
- State limitations and grade caveats. Insufficient evidence is displayed honestly, not replaced
  with a fabricated source.
- If a claim is removed/downgraded, update summaries, UI labels, and tests.
- No diagnosis, treatment, rehabilitation prescription, or guaranteed outcomes; approved grade is
  about the claim, not a user’s medical status.

## Localized wiki and hotlinks

- Write concise, plain-language summaries; keep definitions short and link to related entries.
- Each term has a stable canonical ID, locale-specific display names/aliases, and optional
  translations. Citations remain in source language.
- Hotlinks are curated: use explicit term IDs or an approved alias registry with locale-aware
  matching. Do not auto-link every common word (false positives).
- Tap behavior opens a local entry/sheet with back navigation; related terms are hotlinked locally.
- Wiki/search/entry templates support offline access; no network fetch required. External links
  follow D-23 and never add the app `INTERNET` permission.
- Search/filter scope (equipment, body area, class, grade) is D-29; do not invent features beyond
  approved scope.

## Color, label, and accessibility

- Propose category labels/icons and evidence glyphs; Design owns final color tokens and layout.
- Primary color may encode equipment family (D-26), while exercise class, block format, and
  evidence grade use shape/icon/text — never color alone. Body areas use a labeled map/heatmap.
- Every badge has text + a non-color cue; check contrast and color-blind separation and keep
  exercise colors visibly distinct from food/avatar semantics.
- Color names in specs map to semantic tokens, not hard-coded hex values in widgets.

## Collaboration and deliverables

- **P1.11:** finalize `docs/EXERCISE_WIKI.md`; define entity/claim/equipment/classification/veracity
  and hotlink contracts, schema requirements.
- **P1.12:** populate the full v1.0 wiki dataset (all 897 exercises, 24 groups, 63 canonical muscle/region entries) in
  English + Spanish; anatomical/colloquial names, summaries, equipment variants, body areas,
  evidence claims, citations, review dates. D-31 source/license and D-32 E4 exception gate this.
- **P1.13:** partner with Design on color/icon/label/wiki-card/hotlink system.
- **P1.10/P2.10:** provide canonical taxonomy to Data Analyst; analytics consumes it and never
  redefines IDs.
- **P2.12/P2.13:** support Coder’s wiki/hotlink/classification UI and workout-block/load UI;
  review terminology and labels.
- **Tester/Approver:** supply completeness checklists and evidence/readability review evidence.
- Keep [MUSCLE_EVIDENCE.md](../../MUSCLE_EVIDENCE.md) as a muscle-citation appendix unless the
  Approver approves merging it into the main dataset.

## Research and source hygiene

- Work from primary sources (PubMed/DOI, journal pages, authoritative anatomy texts, institutional
  education); record retrieval/verification dates.
- Paraphrase summaries; do not copy copyrighted text. Keep attribution/license metadata where
  required.
- Do not fabricate sources, infer citations from memory, or use a citation that does not support
  the claim it is attached to.
- Flag unverifiable or conflicting evidence instead of forcing a grade.
- Medical/diagnostic claims need explicit Approver review.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills

# Design Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here.

## Zen visual language

- Material 3 foundations with a restrained, crafted, calm aesthetic; avoid generic gamified neon.
- The monkey is a companion, not a judge. Feedback is invitational and philosophical, never
  shaming.
- Surface hierarchy should make the monkey avatar real estate primary; scoreboard/charts secondary;
  logging controls quick to reach.
- Design empty, loading, partial, and unknown states alongside populated states.

## No-calorie / no-weight-anxiety rules

- Never show calorie counts or calorie-burn estimates.
- Never show decimal body weight; use ↑/↓/→ trend arrows and range color bands only.
- Food colors are the primary nutrition language; processing, fiber, protein quality, and water
  content are non-numeric dimensions.
- Do not use red/green alone to communicate success/failure; pair color with labels/shapes for
  accessibility.

## Avatar and SVG layering

- Five visible dimensions: muscle definition, posture lightness, coat luster, mental vitality, Zen
  aura; five visual stages for mockups.
- Keep stable layer IDs (snake_case) and publish a mapping table: layer ID → data field → visual
  treatment → minimum/maximum state.
- Use anatomical group names that match Design's documented 24-group map; if using
  `flutter_body_atlas`, preserve its public IDs and attribution (CC BY 4.0 where applicable).
- Assets are local SVG files rendered with `flutter_svg`; no network image service.
- Plan for `SvgPicture.asset` + `ColorFilter` tinting and reversible toggles; do not bake variants
  into dozens of duplicated files if a tint/layer combination suffices.

## Color system

- Five food color tiers: red, orange/yellow, green, blue/purple, white/brown.
- Every color has semantic meaning and a human-readable label; color is never the sole carrier of
  information.
- Define neutrals, surface roles, typography scale, spacing, radii, iconography, and motion.
- Provide tokens that map cleanly to Flutter `ThemeData`/color schemes; name tokens semantically.

## Data visualization

- `fl_chart` for trend line/bar/radar charts; a heatmap may use a custom painter.
- Four-dimension radar: label axes clearly; preserve comparability; define the scale baseline.
- Muscle heatmap: 24 groups, accessible legend, no color-only encoding.
- Trend axes must be honest; do not invent precision or imply medical conclusions.
- No weight decimal labels or calorie burn charts.

## Insight cards and action provenance

- Design structured insight cards that visibly state the metric, window, current vs baseline,
  direction, and coverage. Insufficient data is a calm, informative state, not a failure.
- Each card must offer a clear path to the contributing actions (tap-through/contributor sheet) so
  “connected to user actions” is inspectable.
- Do not design causal language (“because”, “caused”, “will improve”) or medical/prescriptive
  advice. Use neutral wording and label associations only if D-15 approves them.
- Never show raw personal logs on the card; show the user's own source records only after explicit
  navigation.
- Avoid calorie numbers, calorie burn, weight-loss prescriptions, or decimal weight.
- Insight copy should be localization-ready (copy keys/structured values), not embedded English.
- Surface decisions follow D-18; do not invent a dedicated Insights tab unless approved.
- Design the empty/insufficient/low-coverage and action-deleted states.

## Exercise wiki, equipment taxonomy, and citation cards

- Every displayed exercise/muscle/equipment entity shows anatomical + common/colloquial names;
  never use one as a substitute for the other.
- Pair a short, readable summary with verified educational/medical-journal citations, source
  attribution, evidence grade, and review date. Include equipment variants and body areas.
- Design a **color + label + icon/shape** system: primary color for equipment family (per D-26),
  shape/icon for exercise class (compound/isolation/etc.), explicit labels for body areas, block
  format (straight set/superset/circuit), and evidence grade. Color never carries meaning alone.
- Keep the palette distinct from food/avatar color semantics, check contrast/color-blind separation,
  and document tokens in DESIGN.md (P1.13). Do not hardcode hex values in widgets.
- Keep citation/wiki content readable offline. If D-23 allows external link opening, use an
  explicit, clearly labeled browser-hand-off affordance; do not imply in-app web access.
- Never invent citations, use placeholder links, or present diagnosis/treatment advice. Design a
  clear "not enough verified information" state instead of filling placeholders.
- Curated hotlinks have a consistent inline link treatment (label/icon/underline) and open a local
  wiki sheet with a clear back path and related-term links; avoid auto-linking common words.
- Keep anatomical/colloquial terminology understandable to a lay reader; avoid unexplained jargon.
- Surface choice (exercise library, workout builder, inline terms, both) and entity scope are D-22;
  do not design a separate library beyond approved scope without a decision.
- Workout-plan UI must visually distinguish exercise class from block format and show sets, reps,
  load/unit, and RPE coherently; include warm-up/working/recorded-state distinctions if D-27 approves.
- Design citation/detail layout for accessibility: focus order, scalable text, link semantics,
  readable contrast, and no color-only coding.

## Quote and content curation

- 50–80 quotes; each needs text, source, 1–2 sentence modern commentary, and translation/license
  provenance.
- Tone: Eastern Zen, Greek philosophy, Stoicism, pre-Qin Daoism; no generic motivational slogans.
- Use public-domain translations or original renderings, with attribution; do not copy modern
  copyrighted translations without permission.
- Quotes should meet the milestone themes and be understandable without a lecture.
- Include the monkey's “teaching” pose and speech-bubble layout in mockups.

## Interaction flows

- Show the shortest happy path for each log type (workout, meal colors, sleep, water) from home.
- Define retroactive logging behavior and its confirmation/cost UX only after D-07 is approved.
- Show milestone card behavior: trigger, display, dismiss, and prevent re-trigger.
- Make data provenance/unknown states understandable without exposing raw health data.

## Asset governance

- Record the source, license, attribution, and modification status for every external SVG, font, or
  image in `docs/DESIGN.md`.
- Never ship a skeleton/muscle atlas with unclear licensing.
- Keep raw personal profile assets out of design files; use synthetic or aggregate examples.

## Deliverable structure (`docs/DESIGN.md`)

Suggested sections: visual direction; color tokens; typography; component foundations; avatar
anatomy/layer contract; 5-stage mockups; muscle-map naming/license; exercise wiki/equipment/
classification color+label system; wiki cards/hotlinks/citation cards; workout-block/set/load UI;
screen flows; chart specs; insight cards/action-provenance states; quote cards; accessibility;
asset inventory/license table.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills

These are reference collections named in the handoff, not installed by this plan.

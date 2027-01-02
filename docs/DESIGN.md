# Design System — Zen Monkey Wellness Simulator

**Version:** 1.7 (2026-12-30; Phase 1 checkpoint signed off; P1.9 schema v2 and P1.12 dataset accepted; P1.13, P1.4/P1.8/P1.10/P1.5/P1.7/P1.9 accepted)
**Date:** 2026-12-30 (America/Mexico_City)  
**Scope:** P1.1 avatar mockups, P1.2 muscle-map layering plan, P1.3 color/Zen visual language,
display rules, insight-card anatomy, the P1.13 exercise taxonomy/wiki visual system, the accepted
2026-12-29 exercise-detail extension, and its follow-up how-to/monkey/economy review.

**Owners:** Design (owner); Exercise Scientist (taxonomy/content review); Planner (gate).
**Status:** Living design system. The Phase 1 Approver checkpoint was signed off on 2026-12-30;
Phase 2 is authorized. D-06/D-08 are confirmed, with accepted formulas in [SCORING.md](SCORING.md).
P1.12 content and citations are accepted (merged as `9d3a18d`); P2.12 runtime search/hotlink UI is
implemented and P5.2 seeds the accepted wiki tables locally at startup. P1.8 legal/credit and
Spanish review remain release gates.

---

## 1. Visual direction

Zen Monkey is a calm, grounded companion — not a clinical dashboard and not a punitive tracker.
The visual language borrows from a warm paper-and-ink palette, quiet geometry, and a seated monkey
in simple monk robes. Meaning is carried by labels and shape first; color is a supportive channel.

Principles:

1. **Quiet by default.** Low-saturation surfaces, generous spacing, a single clear action per view.
2. **Progress, not punishment.** Missing data is a neutral "not logged" state, never a red failure.
3. **Body respect.** No calorie numbers, no decimal body-weight readout, no body-shaming language.
4. **Readable first.** Text and icons remain legible without color; semantic colors always have a
   label and a non-color cue.
5. **Local and stable.** Assets/fonts are bundled or platform-provided; no runtime network fetch.

---

## 2. P1.1 — Avatar stages and dimension mapping

### 2.1 Fivefold Garden mockups

The direction concept is **The Fivefold Garden**: the same seated monkey in simple monk robes
grows through five seasons. The garden, light, coat, posture, and halo all progress together.
The production assets are [assets/avatars/stage_1.svg](../assets/avatars/stage_1.svg) through
[stage_5.svg](../assets/avatars/stage_5.svg); the combined gallery is
[avatar_stage_sheet.png](design/avatar_stage_sheet.png).

| Stage | Working name | Mockup | Intent |
|---:|---|---|---|
| 1 | Still Seed | [stage_1.svg](../assets/avatars/stage_1.svg) | Blue-green dusk; closed eyes, a single seedling, no halo, curled tail |
| 2 | First Breath | [stage_2.svg](../assets/avatars/stage_2.svg) | A crescent finds the garden; half-open eyes, first halo ring, first blossom |
| 3 | Rooted Balance | [stage_3.svg](../assets/avatars/stage_3.svg) | Green morning; open eyes, leafy arch, turning mandala, seeded lotus |
| 4 | Clear Radiance | [stage_4.svg](../assets/avatars/stage_4.svg) | Warm amber light; sun disc, flowering branches, luminous coat |
| 5 | Zen Bloom | [stage_5.svg](../assets/avatars/stage_5.svg) | Starfield and full mandala; serene gold eyes, full-bloom lotus |

These are direction mockups, not final production art. The interactive review build
(`lib/main_review.dart`) presents these same assets as a stage carousel, a journey list, and a
system-palette page. P2.4 builds the layered runtime avatar from the approved stage mapping;
Coder must not invent new stages independently.

### 2.2 Dimension-to-visual mapping

The five visual dimensions from the product spec map to explicit, separable channels. The stage
thresholds and composite formula are confirmed in D-06 and [SCORING.md](SCORING.md); this mapping
defines what changes visually, not when a stage triggers.

| Dimension | Visual channel | 1 → 5 progression |
|---|---|---|
| **Muscle Definition** | Subtle shoulder/arm/chest/leg contour lines | More line clarity and definition; never exaggerated anatomy or body-shaming |
| **Posture Lightness** | Head/torso uprightness, seat and shoulder alignment | Slouch eases into a straight, relaxed spine |
| **Coat Luster** | Fur saturation, sheen highlight, warm undertone | From muted gray-brown to warm, luminous coat |
| **Mental Vitality** | Eyes, brow, mouth, small head lift | Closed/half-open → open → bright → serene |
| **Zen Aura** | Halo rings, petals/mandala, sparkles, ground glow | No halo at stage 1 up to a full mandala at stage 5 |

Rules:

- No dimension visual may use a number, score, or diagnostic label on the avatar itself.
- Stage changes should be discoverable through normal app use; no locked/pay-to-progress visual.
- If data is missing, keep the last confirmed visual state and show a neutral "not enough data"
  label in the relevant detail view; never infer a stage from a missing log.
- Reduced-motion mode: stage transitions are a simple cross-fade, not a looping animation.
- The avatar is decorative; every meaningful status must also be available as text.

### 2.3 Final asset requirements (for P2.4)

- Layered SVG/vector parts: body, robe, head, ears/face, fur/coat sheen, contour lines, halo, petals.
- Stable layer IDs documented in the design handoff; no baked-in text.
- Palette values come from the design tokens below; Coder must not hardcode alternate hues.
- Light theme v1.0; dark-theme assets are deferred unless separately approved.

---

## 3. P1.2 — Muscle map layering plan

### 3.1 Decision

Use **`flutter_body_atlas` 0.2.3** (and its pure-Dart `body_atlas` 0.1.0 data package) for the
interactive body map. It provides stable SVG element IDs, front/back views, hit testing, and
semantic labels. This is a **visual rendering dependency**, not the analytics taxonomy.

Canonical 24-group/63-region identifiers come from the Exercise Science contract and are published
in [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). The visual IDs from the atlas will be mapped to
canonical analytical IDs in a generated mapping table during P1.11/P1.12; the package's 10 broad
groups must **not** be used as the 24-group analytics taxonomy. Entity references that are not
already in a typed column must use `region:<id>` or `group:<id>`; `obliques` exists in both
namespaces.

### 3.2 Canonical group IDs (24)

These are the 24 group IDs present in the approved 897-exercise reference dataset (`muscle-map`);
their display names, the 63→24 memberships, and aliases are finalized in
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md) (P1.11). Localized anatomical descriptions/summaries
remain P1.12 content.

`chest`, `deltoids`, `trapezius`, `upper-back`, `rotator-cuff`, `neck`, `lower-back`, `core`,
`biceps`, `triceps`, `forearms`, `abs`, `obliques`, `serratus`, `ribs`, `glutes`, `abductors`,
`hip-flexors`, `quadriceps`, `adductors`, `hamstrings`, `calves`, `shins`, `tendons`.

D-33 is confirmed: all **63 group-bearing source regions** are canonical (61 muscle regions + 2
tendon regions), and the source README's 50 count is superseded. Canonical names/aliases and the
63→24 membership table are published in [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md) (P1.11) before
P1.12 locks the dataset. A proposed visual-ID mapping from these 63 entities to
`flutter_body_atlas` is now in [`assets/data/body_region_visual_map.json`](../assets/data/body_region_visual_map.json):
28 regions map to exact IDs and 35 are explicitly unresolved (deep muscles, whole-muscle-only
artwork, or absent canonical splits). It is design-review pending and not yet wired into runtime
region highlighting.

### 3.3 Layer order

For both front and back views:

1. body base/silhouette;
2. muscle base fill;
3. heat/value fill (7-day rolling or approved metric);
4. selected/hover/focus outline;
5. semantic tap targets (transparent hit areas);
6. optional text/label overlay for the selected region;
7. legend/labels outside the art.

Left/right semantics come from the package's body-relative sides. Do not mirror analytics
left/right values by hand; store side and map it at render time.

### 3.4 Visual ID contract

- Use the package's stable element IDs (examples: `latissimus_dorsi_l`, `latissimus_dorsi_r`,
  `rectus_abdominis_2_l`). Aggregate elements such as the external oblique expose both part IDs and
  an aggregate ID; both are valid visual IDs.
- A canonical muscle/group may map to one or many visual IDs. Keep the mapping in data, not widget
  conditionals.
- Never use the package's display names as source-of-truth evidence content; wiki names/citations
  come from the Exercise Science dataset.
- Any aggregate visual ID must highlight all of its parts and remain keyboard/screen-reader
  navigable.
- Tapping a visual ID opens the canonical entity sheet; a tap must never depend on color alone.

### 3.5 Attribution and license

Required credit where the app keeps credits:

> Muscle artwork: Ryan Graves, CC BY 4.0, via `flutter_body_atlas`
> (https://www.figma.com/community/file/1320468164820924031);
> `flutter_body_atlas` code: BSD 3-Clause.

D-31 excludes muscle-map artwork; do not copy the Humanome body SVGs into the app. If that
decision changes, add the Humanome/Z-Anatomy/BodyParts3D attribution instead.

**Implemented in P5.4:** Profile → Sources & licenses shows the required credits and bundled
source notices; Flutter's license page lists package licenses. Add any remaining exact legal
code texts to the credits/assets license inventory before release; the consolidated ledger is
[ATTRIBUTIONS.md](ATTRIBUTIONS.md). The package code is BSD-3-Clause; its included SVG assets
are CC BY 4.0 by Ryan Graves. Legal review remains open.

---

## 4. P1.3 — Color system and visual language

### 4.1 Theme scope

v1.0 uses a **light theme** built from the tokens below. Dark theme is not specified for v1.0; if
later approved, it must be derived from semantic tokens, not hand-picked colors in widgets.

### 4.2 Core tokens

| Token | Hex | Use |
|---|---|---|
| `paper` | `#F7F3EA` | app background |
| `surface` | `#FFFFFF` | cards, sheets |
| `surfaceWarm` | `#EFE3CF` | selected/quiet highlight surfaces |
| `ink` | `#293832` | primary text; 11.1:1 on paper |
| `muted` | `#5F6F66` | secondary text; 4.8:1 on paper |
| `line` | `#D8D2C6` | dividers, card outlines |
| `brand` | `#4E6E5D` | primary actions/selected state; white text 5.66:1 |
| `brandDeep` | `#34503F` | pressed/dark brand surfaces |
| `gold` | `#C89B44` | accent only (halo, quiet highlights); not body text |
| `clay` | `#B86E52` | warm accent, chart series; not small body text |
| `success` | `#2F7D5B` | semantic success fill/text at 4.5:1+ |
| `warning` | `#9A6A1B` | semantic warning fill/text; use `ink` for small text |
| `error` | `#B23A3A` | semantic error fill/text; 5.3:1 on paper |
| `info` | `#3F6F9E` | semantic information; 4.8:1 on paper |

Gold, clay, and pastel fills are **not** used for small text on paper/white. Text on a colored chip
is `ink` unless a measured pairing meets WCAG AA.

### 4.3 Food-color lanes

Food colors remain the five established tiers from SPEC §4; the UI pairs each swatch with its
name and a distinct icon/shape so color is never the only signal.

| Tier | Hex | Display label |
|---|---|---|
| Red | `#C94E4E` | “Red foods” |
| Orange/Yellow | `#D68A3C` | “Orange / yellow foods” |
| Green | `#5E9A65` | “Green foods” |
| Blue/Purple | `#6C63A6` | “Blue / purple foods” |
| White/Brown | `#A98B6A` | “White / brown foods” |

Use these as swatches/stripes/chart fills with `ink` labels; do not rely on the hue alone. These
tokens are reserved for nutrition semantics and must be checked for contrast against any future
exercise-family palette in P1.13.

### 4.4 Avatar dimension accents

For radar/chart legends and subtle avatar layers:

- Muscle Definition: sage `#7F9F8A`
- Posture Lightness: warm gold `#C89B44`
- Coat Luster: warm brown `#B0835C`
- Mental Vitality: cool blue `#5E7898`
- Zen Aura: gold `#D8B45A`

Always pair with dimension names and a distinct shape/line pattern in charts.

### 4.5 Typography and geometry

- **UI:** system sans-serif (Android Roboto/Noto Sans); no runtime font download.
- **Quote cards:** system serif for the quote, sans for attribution/commentary.
- **Scale:** 12/14/16/20/24/32 logical pixels; body text 16 sp minimum, 1.3–1.5 line height.
- **Radius:** cards 20, sheets 28, buttons 16, chips fully rounded.
- **Spacing scale:** 4, 8, 12, 16, 20, 24, 32, 40; 16–20 page gutters.
- **Touch targets:** at least 48 × 48 dp; icon-only buttons require semantic labels.
- **Elevation:** flat paper cards with a 1 dp line; avoid heavy shadows.
- **Motion:** calm 150–220 ms fades/slides; respect reduced-motion settings.

### 4.6 Accessibility

- Text contrast target: WCAG AA 4.5:1 for normal text, 3:1 for large text/graphics.
- Every color-coded category gets a text label + icon/shape/pattern.
- Charts use `fl_chart` plus textual summaries; don't encode a single data series by color alone.
- Screen-reader labels for avatar, heatmap, charts, and buttons; selected state is announced.
- Support text scaling up to 200% without clipping critical controls.
- Focus order follows visual order; all tap targets are focusable.

### 4.7 Display rules (hard constraints)

- **Never** show calorie counts, calorie-burn numbers, or macro gram prescriptions.
- **Never** show decimal body weight. Body weight appears only as trend arrow (↑ / ↓ / →) and
  range-band color/label; the exact band labels are D-08.
  **Phase 6 owner-directed exception (D-54):** the Progress > Body self-tracking tab may display
  the local weight and derived lean mass values it records (one decimal). No other surface,
  analytics output, insight, goal, avatar, or economy path may show exact body weight; weight
  still never influences avatar/rewards/goals.
- Missing data is shown as "not logged" / "not enough data", never zero or failure.
- No diagnoses, treatment instructions, or guaranteed outcomes.
- No shaming/“bad food” language; food colors describe composition, not moral quality.
- No causal language in insight cards ("because", "caused", "will improve").
- No color-only meaning; see §4.6.
- Unit labels are explicit: cups for water, minutes for duration, kg/lb for training load, RPE for
  effort. Body weight trend is exempt from decimal display but training load can show its unit/value.
- Exercise taxonomy colors/labels are defined in §5; do not introduce them ad hoc.

### 4.8 Insight-card anatomy (Design collaboration with Data Analyst)

Cards are read-only summaries, not judgments. Every card contains:

1. **Metric label** (and descriptor, e.g. "Strength volume · 7-day");
2. **Current value** + **comparison baseline** (prior equal-length window and/or personal target)
   with window/date range;
3. **Direction** using an arrow plus text ("up", "down", "steady") — not color alone;
4. **Coverage** chip (observed/expected) and an `insufficient_data` state;
5. **Contributing actions** as tappable source chips that open the relevant source record
   (explicit user actions; approved local UI-event context labeled separately if present);
6. **Copy key** for localization and empty/no-baseline state;
7. **Affordance** to the weekly recap or detail; no dedicated Insights tab.

Card language must be neutral: observations and comparisons, never cause or medical advice. Use a
visible "How this was calculated" or source-provenance link rather than hiding the method. The card
must remain readable without color and with screen readers.


### 4.9 Navigation shell and tabs (2027-01-01, D-76; shipped in v1.5.0)

- **Primary navigation:** four labelled destinations (Home, Training, Nutrition,
  Wellbeing) in a floating dock anchored above the ambient garden. The active
  destination uses a gliding brand-tinted pill; selected icons and labels use
  brandDeep. Every item has a ≥48dp target and button/selected semantics.
- **Account:** Profile is the top-right custom avatar (initial or person glyph)
  in a compact brand bar, not a primary dock destination. The Profile surface
  remains the fifth state-preserving screen and records the existing local
  screen-view context.
- **Capture:** Quick log is a separate circular brand action beside the dock,
  never a tab and never selected. It opens a bottom sheet with Start workout,
  Log meal, and Add water. The shell owns the resulting actions.
- **Section tabs:** Training’s Plans/Library/Log uses a compact raised tray
  with a gliding pill (`ZenSegmentedTabs`); two-to-four short labels per tray.
- **Canvas:** the paper, ambient backdrop, and top bar sit behind the tab
  content; the Scaffold is transparent so the ambient garden remains visible
  around the floating dock. No blur/glass layers were added.
- **Motion:** 280ms ease-out dock pill, 260ms segment pill, 220ms avatar state
  transition, 90ms quick-log press scale; all become zero under reduced motion.
  The existing 300ms tab crossfade/mist wipe and tab-swap sound remain.
- See [NAVIGATION_REWORK.md](NAVIGATION_REWORK.md) for research links and the
  implementation/evidence record.

### 4.10 Home timeline and lazy surfaces (2027-01-01, D-78; unreleased)

- **Recent hub:** one compact Home section replaces the embedded full economy
  module. A segmented Ledger/Logs switch shows the latest five items per family
  with a `LAST 5` badge. Ledger is live; Logs loads on first selection. Footer
  actions open the complete ledger and the 30-day Recent logs page.
- **Timeline language:** vertical decorative rail, icon node per entry, compact
  row, a friendly relative label for today/yesterday or a concrete date otherwise, an accessible sentence per row,
  and a single reveal per section. Empty, loading, error, and retry states are
  first-class.
- **Progressive disclosure:** previews never truncate data. Full views default
  to latest five with a clear “Show all N” boundary; the Recent logs page shows
  the full window.
- **Lazy loading:** top-level and Training section tabs build on first access
  and preserve state; Home sections build near the viewport with retained
  state; the 3D accessory images load only when worn. The outgoing page remains
  visible during the tab crossfade instead of locking to a one-sided fade.
- **Shared room entry (D-80):** Home gives the two-phone shared exercise room
  its own full-width **Shared exercise room** button in the Today quick
  actions; Training > Log keeps its existing Shared workout entry. Both open
  the same local-only Bluetooth room page.
- **Evidence:** [HOME_TIMELINE_REVISION.md](HOME_TIMELINE_REVISION.md).

---

## 5. P1.13 — Exercise visual system (final tokens)

**Status:** accepted by the Approver on 2026-12-29 (review build `5e51197`) and merged to
`develop` as `5fe0063`. It does not change P1.1–P1.3 art/tokens; it adds the exercise channels
and records the final family/evidence tokens.
**Inputs:** D-26/D-30, [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §4–§7, and the accepted 24-group/
63-region taxonomy. P1.12 supplies names, classes, body areas, claims, citations, and review dates;
this section supplies display semantics only.

### 5.1 Channel hierarchy

The exercise system uses one primary categorical color channel, then shape/icon/label channels:

1. **Equipment family** — base color + soft surface + unique icon + localized label. The family
   color is the primary color code; subtypes are labels/filters and inherit the family color.
2. **Exercise class** — geometric shape/glyph + localized word. Class uses neutral ink on paper;
   class is never encoded by an equipment color or by a workout block type.
3. **Body area** — icon + localized word on a quiet warm chip. The heatmap may use intensity
   shading, but a body area never carries success/failure or medical meaning.
4. **Block format** — explicit connector/bracket + localized label. Supersets and circuits are
   also described in text (“Superset”, “Circuit ×3”); color is secondary.
5. **Evidence grade** — grade code + glyph + localized label + citations, at claim level only.
   There is no exercise-wide grade and no numeric score.
6. **Hotlink** — same-state text treatment (dotted underline + link icon) plus a 48 dp tap target;
   never color alone.

Coder must load these tokens/constraints from the theme rather than inventing category hues.
Every chip includes a text label; icons/shapes are decorative when the text already names the
category, and have semantic labels when used standalone.

### 5.2 Equipment family palette

Base colors are the family identity (icons, accent bars, small dots, large white-on-base chips).
Soft surfaces back chips whose text is `ink`. None of the base or soft values is a food-lane or
avatar accent token.

| Family ID | Base | Soft | Icon | EN label | ES label |
|---|---|---|---|---|---|
| `machine` | `#3F5468` | `#E4EAF0` | `precision_manufacturing_outlined` | Machine | Máquina |
| `free_weights` | `#5A4A72` | `#ECE7F2` | `fitness_center` | Free weights | Peso libre |
| `weighted_calisthenics` | `#6D5A2F` | `#F0E8D8` | `sports_gymnastics_outlined` | Weighted calisthenics | Calistenia con peso |
| `bodyweight_calisthenics` | `#3E6358` | `#E1EBE5` | `accessibility_new_rounded` | Bodyweight / calisthenics | Peso corporal / calistenia |
| `bands_suspension` | `#4F6C8A` | `#E3EAF1` | `waves` | Bands / suspension | Bandas / suspensión |
| `cardio_equipment` | `#7A4F5D` | `#F3E5E8` | `directions_run` | Cardio equipment | Equipo de cardio |
| `conditioning_functional` | `#6A5F2B` | `#F0ECD8` | `flash_on` | Conditioning / functional | Acondicionamiento / funcional |

Rules:

- Family order is fixed for legends/filters: machine → free weights → weighted calisthenics →
  bodyweight/calisthenics → bands/suspension → cardio equipment → conditioning/functional.
- Equipment icons are paired with the family label in legends, chips, and filter rows. When space
  is constrained (for example a single badge), the icon is accompanied by the label on the card;
  the color dot alone is not an identifier.
- Display subtype IDs as secondary labels, never as new colors. The 7-family/40+-subtype mapping
  and source `equipment` mapping are owned by [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §4.
- “Machine” means the broad family in charts and filters; an exercise's card also names the
  subtype (for example “Machine · cable”) when known.
- The base color may fill a large badge with white text only where the measured white/base contrast
  is at least 4.5:1; all seven pass (minimum 5.46:1, bands/suspension). Default chips use
  `ink` on soft, never white on soft.

### 5.3 Class, body area, and block channels

**Exercise class** — neutral badge, shape icon + word. The shape vocabulary is fixed; the icon
names below are the Material icon equivalents, and the geometric shape remains the lasting cue.

| Class ID | Shape | Material icon | EN label | ES label |
|---|---|---|---|---|
| `compound` | hexagon | `hexagon_outlined` | Compound | Compuesto |
| `isolation` | circle | `circle_outlined` | Isolation | Aislamiento |
| `cardio` | diamond | `diamond_outlined` | Cardio | Cardio |
| `mobility` | square | `square_outlined` | Mobility | Movilidad |
| `balance` | triangle | `change_history_rounded` | Balance | Equilibrio |

**Body areas** — warm neutral chip, directional/focus icon + word; no equipment-family hue or
semantic success/error hue. The tag set is exactly `upper_body`, `lower_body`, `core`, plus the
derived `full_body` from [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §6.4.

| Body area | Icon | EN label | ES label |
|---|---|---|---|
| `upper_body` | `north_rounded` | Upper body | Tren superior |
| `lower_body` | `south_rounded` | Lower body | Tren inferior |
| `core` | `center_focus_strong_outlined` | Core | Core |
| `full_body` | `all_inclusive_rounded` | Full body | Cuerpo completo |

**Workout structures** — connectors/brackets are mandatory; the color accent is decorative.
Straight sets show order and set count; supersets enclose the grouped exercises in a bracket with
the label “Superset”; circuits enclose a round group with “Circuit ×N”.

| Block format | Connector cue | Accent | EN label | ES label |
|---|---|---|---|---|
| straight sets | ordered rows; no group bracket | `ink` | Straight sets | Series rectas |
| superset | linked bracket joining 2+ exercises | `brand` | Superset | Superserie |
| circuit | rounded loop/bracket with round count | `gold` (decorative only) | Circuit ×N | Circuito ×N |

No connector or accent may be the only difference between formats. Exercise class is a property
of the exercise, never of the block.

### 5.4 Evidence-grade badges

**Not a score.** These four tokens label a claim's evidence grade, never an exercise's worth,
safety, or medical appropriateness. The grade code and label always appear in the same chip.
E1–E3 require ≥1 journal and ≥1 institutional educational citation; E4 may omit them under D-32.
The citation links, caveats, and last-reviewed date sit with the claim.

| Grade | Base | Soft | Glyph icon | EN label | ES label |
|---|---|---|---|---|---|
| E1 — Strong | `#2F513F` | `#E4EDE6` | `verified_rounded` | E1 · Strong | E1 · Fuerte |
| E2 — Moderate | `#3C5962` | `#E2EBEE` | `check_circle_outline_rounded` | E2 · Moderate | E2 · Moderada |
| E3 — Limited | `#6F5C31` | `#F1EADB` | `help_outline_rounded` | E3 · Limited | E3 · Limitada |
| E4 — Insufficient | `#625F58` | `#ECE9E2` | `radio_button_unchecked_rounded` | E4 · Insufficient | E4 · Insuficiente |

- Use `ink` for the badge text; use the base for the glyph and border tint. Do not use the
  `success`, `warning`, or `error` semantic tokens for evidence grades: the grade is not an
  outcome or a safety judgement.
- A grade never appears without its code and label, and never as a color-only dot. Do not add a
  numeric truth score, percentage, or an exercise-wide “evidence rating”.
- E4 means “no adequate direct evidence; provisional or omitted”; it is not “bad exercise”.
- The evidence colors are deliberately darker/more muted than the food/avatar lanes and are
  outside food/status semantics; they are used only in the evidence badge/citation context.

### 5.5 Wiki card and hotlink anatomy

**Wiki card**

1. **Accent**: 4 dp equipment-family bar at the top (base color) + equipment chip (icon + label,
   optionally subtype). The family remains identifiable without the bar via the label.
2. **Title block**: localized canonical name (20–24 sp) plus anatomical/common aliases in
   `muted`; no all-caps title. The source ID stays available in the provenance row.
3. **Classification row**: class shape+word chip, body-area icon+word chips. These are neutral
   chips, not equipment-colored.
4. **Summary**: 16 sp minimum body text, plain language, 1.4 line height; no diagnosis, treatment,
   cure, or guaranteed outcome. Claim text comes from localized keys.
5. **Claims**: each substantive claim renders as a claim row with an evidence-grade badge, its
   citation count/link area, optional caveats, and `last_reviewed`. E1–E3 links must meet D-23;
   E4 stays visibly labelled “E4 · Insufficient”.
6. **Provenance**: source record/ID, taxonomy IDs, review state, and current locale; do not show
   the raw imported profile or private account data on the card.
7. **Actions**: only local navigation/tap-through (for example open citations in the system
   browser); no in-app network fetch.

Use a 20 dp card radius, 1 dp `line` border, `surface` fill, 16–20 dp gutters, and a 48 dp minimum
tap target for every action. Cards must reflow at 200% text scale without hiding the label, badge,
or citation access.

**Hotlinks**

- Inline wiki terms use `brandDeep` text with a dotted underline (1.5 dp) and a trailing link icon
  (14 dp). The icon is decorative when the link text already names the term.
- On a `surface`/`paper` background the brand text contrast is 5.11:1 or better; do not use gold,
  clay, or pale family tints for link text.
- A tapped term opens the local entry, preserving back navigation and scroll position. Aliases only
  open terms flagged `hotlink_enabled` for the current locale (EXERCISE_WIKI §8.1).
- Do not auto-link arbitrary words, headings, citations, or the raw imported journal.

### 5.6 Accessibility and conflict checks

Measured WCAG contrast for the tokens above (normal text target 4.5:1; graphics 3:1):

| Token set | `ink` on soft (minimum) | base on soft (minimum) | white on base (minimum) |
|---|---:|---:|---:|
| Equipment families | 10.07:1 (`cardio_equipment`) | 4.50:1 (`bands_suspension`) | 5.46:1 (`bands_suspension`) |
| Evidence grades | 10.15:1 (`E4`) | 5.25:1 (`E4`) | 6.37:1 (`E4`) |

Checks and rules:

- **No exact palette overlap** with the 5 food tiers, 5 avatar accents, or core action/status
  tokens; tests assert the token sets against each other. Semantic use is also separate (equipment
  family vs food composition vs avatar dimensions).
- **Color-blind simulation:** a protanopia/deuteranopia simulation shows some family base hues
  converge (for example machine/bands/cardio and weighted/conditioning). Therefore family color is
  never the sole identifier: each family has a unique icon and text label, and legends/filters
  repeat both. The same redundancy applies to class, body area, block, and evidence badges
  (shape/glyph/icon + label). The palette is checked for contrast and semantic separation, not
  claimed to be a color-only identification system.
- **Shape/icon redundancy:** class shapes (hexagon/circle/diamond/square/triangle), body-area
  icons, block brackets/loops, and evidence glyphs are distinguishable without hue.
- **Food and avatar lanes stay intact:** no food swatch is reused for equipment; no avatar accent
  becomes a category color; no equipment color is used as a success/warning/error state.
- **Text-only fallback:** if color rendering is unavailable, labels, shapes, bracket connectors,
  and grade codes still carry the meaning. This is required for screen readers and monochrome
  output.
- **Contrast measurement method:** WCAG 2.x relative-luminance calculation against the paired
  surface; re-check any later token change and record the result here before adoption.
- **Touch and text scale:** 48 dp minimum tap targets; test at 200% text scaling for chip overflow
  and for the grade code/label remaining visible.

### 5.7 P1.13 review surface

The review gate (`review/p1.13-visual-system`) adds a **Visual system** entry on the Contract tab
that opens a read-only preview. The preview shows the seven equipment family chips, five class
shapes, body-area chips, three block formats, four evidence-grade badges, a sample wiki-card
layout, a hotlink sample, and the conflict/contrast summary. It uses synthetic layout content only;
P1.12 remains the owner of all exercise content and citations.

**Approval asks:** accept the equipment palette/icons, class shapes, body-area/block semantics,
evidence badges, card/hotlink anatomy, and accessibility checks in this section. No P1.12 content
or citation is implied by this review.


### 5.8 Exercise-detail extension (accepted, 2026-12-29)

The Approver approved the P1.13 visual tokens, requested the exercise-detail extension, then
accepted the review prototype and merged it to `develop` as `725938e`. It uses reference mapping
data only, not P1.12 wiki/evidence content. Production F-ID scope is still pending (D-40). A later
review request added how-to diagrams, the monkey avatar, and points; that follow-up is outside this
accepted scope.

- **Affected-area map:** every reference exercise has a front/back body map made from the approved
  `flutter_body_atlas` group art, with a warm paper base (`body_front.svg` / `body_back.svg`) and
  per-group highlight layers. Groups are tinted by relative source contribution: **100% target**,
  **60% supporting**, **30% light supporting**. The map is group-level; the list beneath names the
  contributing canonical sub-regions. Three groups still have no direct body layer
  (`lower-back`, `serratus`, `ribs`) and are labelled in the detail.
- **Target and supporting taxonomy:** each exercise shows *Targeted muscles* (100%) and
  *Supporting muscles* (60%/30%), including the member regions and their levels. This is the
  taxonomy-accuracy requirement from D-40; a group is not silently promoted to a target.
- **Growth (training-load progress):** each group row carries a growth chip. Per D-41, "growth"
  compares the latest and previous comparable group exposures by parsed `sets × reps × load`. It
  is not muscle size or medical status. Missing/unparseable history is shown as "no comparable
  load" or "first comparable exposure", never zero or failure.
- **Saved effort tiers:** an exercise can be saved under Light, Steady, or Hard (user tags, not
  automatic difficulty), using the existing leaf/steady/bolt icon set and Zen accents. The saved
  list filters by tier. Tiers are device-local and survive restarts in the review prototype.
- **Hot swap:** saved and detail views offer deterministic alternatives. Exercises that keep all
  current target groups rank first (exact target sets before supersets); if none exist, the closest
  target overlap is labelled. A saved exercise keeps its tier when swapped. This is a review
  interaction for "when an exercise can't be done", not a production exercise-prescription rule.
- **Zen Monkey integration:** warm paper body-map art, serif headings, the brand sprout/leaf, the
  program's sage/gold/clay accents, calm "Garden map"/"Saved practice" wording, and no new
  category hues outside the accepted token set. The "Garden map" tag is a Fivefold Garden cue, not
  a separate data category.

Data provenance: `assets/data/exercise_muscles.json` carries the 897 reference maps and the
front/back layer metadata. Body base/layer assets are derived from the approved atlas group art;
attribution and change notes are in [ATTRIBUTIONS.md](ATTRIBUTIONS.md) and
[licenses/FLUTTER_BODY_ATLAS.md](licenses/FLUTTER_BODY_ATLAS.md).

Remaining boundary: the proposed 63-region visual-ID mapping (28 mapped / 35 unresolved) awaits Design review and runtime wiring, and
the current map is group-level. The exact map percentages are reference contribution levels
(100/60/30), not measured activation; P1.12 claims/citations are not included.


### 5.9 Exercise follow-up — how-to, monkey, and Zen Coins (accepted, 2026-12-30)

The accepted §5.8 screen was extended with three product-defining elements that had been missing
from the exercise feature pass. The Approver accepted and merged this follow-up on 2026-12-30
(`cc1ae30`). Production F-ID scope remains pending.

- **How-to card:** a paper card headed *How to complete*. It carries a **Start / Peak** pair of
  RepDB flat illustrations when a licensed match exists, or a **written step flow** for every
  exercise. The flow diagram is a numbered vertical rail: brand-green step nodes, a warm line,
  and step text. Base-movement illustrations are marked with a warm **Base movement** chip and
  explicitly say to follow this exercise's own steps. Sources are credited in-place
  ("Illustration: Exercise data by RepDB (repdb.co)"; steps: free-exercise-db under Unlicense).
- **Monkey restoration:** the **Garden HUD** shows the current Fivefold Garden stage as a rounded
  preview tile with the stage name and tagline. "Preview all five" opens a sheet listing all five
  stages (Still Seed, First Breath, Rooted Balance, Clear Radiance, Zen Bloom) with their stage
  numbers and cues. The sheet and HUD label the stage as a preview; it is not yet derived from
  history and does not claim a D-06 outcome. The HUD sits in the library header and, compact, in
  each exercise detail.
- **Zen Coins (points):** the HUD carries a gold coin pill whose value is the append-only local
  ledger sum. The coin pill opens the **Zen Coin ledger** sheet: balance, lifetime earned, completed
  practices, day streak, recent entries, and the no-retroactive-history/recorded-rules footnote.
  The exercise detail keeps the accepted Light/Steady/Hard effort chips and adds **Complete
  practice**, which records a new workout event and the Light 10 / Steady 20 / Hard 30 reward. The
  Complete button uses the same tier choice as Save; after completion it shows a green check and
  the earned amount. Gold is reserved for the coin currency; brand green remains the action/rail
  color; no new category hue is introduced.
- **Emotional tone:** the HUD uses "garden companion" language and calm serif headings; the
  stage sheet carries no ranking or "better stage" language. The card keeps the established warm
  paper, sage, gold, serif, leaf, and quiet-geometry vocabulary.

**Boundary:** the how-to content is a review aid, English-only, with 304 licensed illustrations
and written step flows for all 897 exercises (two source gaps are paraphrased and labelled
review-authored). All five monkey stages are previews; the D-06
avatar derivation remains pending. Zen Coin rules are final in [ECONOMY.md](ECONOMY.md), but only
exercise/workout completion is wired; the other earning triggers and spending remain for their
feature passes. No unlicensed free-exercise-db images are used.


### 5.10 P1.10 analytics contract preview (accepted, 2026-12-30)

The review gate exposes a synthetic **P1.10 analytics contract** page from the Contract tab. It is
a contract preview, not an analytics engine. The Approver accepted P1.10/D-47 on 2026-12-30 and
merged it as `ed980e7`.

- A summary card shows the scope: 18 metric IDs across 15 confirmed families, four window grains,
  four coverage modes, and the 30-day local usage-event retention proposal.
- The metric dictionary groups the IDs by Workout, Sleep, Nutrition, Hydration, Economy/streak/
  goals, and Avatar/meta. Each row pairs the metric ID/name with unit, default grain, coverage
  mode, and improvement sign; the rows are text, not color-only.
- A synthetic insight sample uses the existing Zen card tokens: `M-WRK-01`, value 3, baseline 2,
  “up vs 2 last week”, coverage `3 of 3 complete`, action refs, a separate local-context ref, and
  the copy key. A dark code card shows the JSON shape for the same sample. It uses paper, ink,
  sage, and gold only; no new category hue is introduced.
- Windows/baseline, coverage gates, display states, local usage context, and the P1.4 schema delta
  are shown as contract cards. The preview states that D-06/D-08 domain outputs are consumed, not
  recomputed, and that P1.12 content/citations are accepted separately (2026-12-30; merged as
  `9d3a18d`) and not seeded.
- D-47 is confirmed and the contract is accepted. The overview copy, next-step list, and review
  note point to the accepted contract; the accepted exercise library, monkey/coin HUD, and how-to
  guide remain available in the same review build.

### 5.11 P1.4 local schema (accepted, 2026-12-30)

The Contract tab exposes a **P1.4 local schema** page. It is an Infra review surface using the
existing Zen card tokens, not a new product chart or analytics feature. P1.4 was accepted on
2026-12-30 and merged as `cd47a5d`; D-48 is confirmed.

- Summary card: 34 tables, 27 indexes, two append-only triggers, schema v2 current (v1 frozen).
- Grouped table inventory for profile/safety/daily logs, workout planning/logging, economy/
  milestones/avatar, exercise taxonomy/equipment, and exercise reference/wiki.
- Guarantee cards: local day + UTC timestamp, normalized blocks/sets with required canonical
  exercise FK, append-only Zen ledger (including REPLACE protection), foreign keys on, conditional
  review metadata, required citation dates, and privacy/display rules (no calories, no decimal
  body weight, minimal usage events).
- Migration/test card: schema v1 is the frozen initial install; the accepted P1.9 `v1 -> v2`
  migration adds `sleep_logs.recovery_feeling` and goal metric/lifecycle fields with snapshots and
  tests; the page names the build/test commands and the snapshots.
- Accepted state: P1.4/D-48 and the P1.9 `v1 -> v2` migration (merged as `3f3fce4`) are accepted;
  production data is not migrated, P1.10's contract preview is synthetic, and P1.12 content is
  accepted but not seeded.

### 5.12 P1.8 quote library (accepted, 2026-12-30)

The Contract tab also exposes a **P1.8 quote library** page on the P1.8 review branch. It uses the
existing Zen card typography and paper/ink tokens; it does not add a new palette.

- Header/summary: 62 candidate quotes, four traditions, English + Spanish renderings/comments,
  original-language provenance, and a clear "not wired into F-006/P2.6 yet" boundary.
- A lazy scrollable list shows each quote's ID, tradition, author/work/locator, selected-language
  quote and commentary, original-language text, tone note, themes, source edition, license, and
  provenance URL.
- An EN/ES toggle switches quote and commentary language. The toggle sits in the scrolling header;
  deep in the list the reviewer scrolls back to switch.
- Review note: SuttaCentral, Chinese Wikisource, Perseus, and The Latin Library attribution plus
  commercial-use legal review remain open. The catalogue in [QUOTES.md](QUOTES.md) carries the
  per-quote source/license evidence and the omitted/misattributed list.
- P1.8/D-49 was accepted on 2026-12-30 and merged as `70959af`. The library is not wired into
  F-006/P2.6; legal/credit and Spanish review remain release gates.

### 5.13 P1.5/P1.7/P1.9 next-review pages (accepted, 2026-12-30)

The combined Phase 1 review branch exposes three further Contract-tab pages using the existing
paper/ink/sage/gold tokens; no new palette or product feature is introduced.

- **P1.5 repository interfaces:** 18 interfaces across 23 Dart libraries grouped by aggregate
  domain, the local-day service, consent ownership, imported-history exclusion, no decimal weight
  API, no formulas in repositories, and the no-production-SQL boundary. The page states the
  interface-only scope and that schema v1 remains the frozen baseline while the accepted P1.9
  migration is applied at schema v2 (merged as `3f3fce4`).
- **P1.7 baseline report:** aggregate-only public-starter metrics (85 dated sessions, 18 inferred
  early sessions held apart, 19/24 groups, cardio composition, parsed-load caveat, weight
  direction only), with privacy/method limits and no runtime seed/import.
- **P1.9 scoring decisions:** D-06/D-08 formulas, stage bands/hysteresis, unknown handling, recovery
  normalization, goal periods/rollover, weight-display rules, the five questions resolved by the
  approval, and the two accepted schema migrations now applied at schema v2 (merged as `3f3fce4`);
  D-07 is untouched. The acceptance labels are merged into `develop`; `review-0104c92` remains the
  latest signed review build and the next signed review build is pending publication.

### 5.14 P1.12 wiki dataset page (accepted, 2026-12-30)

The mixed Phase 1 review line exposes a **P1.12 wiki dataset** page from the Contract tab. It
uses the existing paper/ink/sage/gold tokens and static review copy; it does not load the 15 MB of
dataset JSON in the UI. The dataset was accepted and merged as `9d3a18d`; acceptance states were
merged as `f6f2c89`.

- Summary: 897 exercises, 24 groups, 63 regions, 120 terms; 2,691 exercise claims, 174 muscle
  claims, 120 term claims, 106 citations; 7/7 equipment families and 66/66 subtypes; 359
  hotlink-enabled aliases of 938.
- Coverage/honesty: 897/897 EN/ES names and prose; 137/137 null-equipment rows resolved with
  provenance; 3 unassociated regions and 2 groups preserved without fabricated mappings; 28
  `other` movement patterns and 37 medium-confidence calls flagged. Muscle claims are 96 E2,
  54 E3, 24 E4; exercise claims are 2,691 approved E4 claims with 64 journal + 40 institutional +
  2 reference-work citations; term claims are 120 approved E4 claims with no citations. Review
  states are approved (174 muscle, 2,691 exercise, 120 term claims); citations remain `reviewed`;
  evidence grades and caveats are unchanged. P2.12 UI/search/hotlink runtime and production
  seeding remain pending; Spanish prose/aliases remain a machine-assisted localization caveat.
- Generators/reports: `tool/build_exercise_wiki.py`, `tool/build_wiki_terms.py`, validation tests,
  and the four P1.12 completeness reports are named on the page.

---

## 6. Open items

- **D-06:** confirmed 2026-12-30 (P1.9); exact stage thresholds/combination formula are in
  [SCORING.md](SCORING.md); mockups show the target visual progression.
- **P1.11/P1.12:** D-33 confirmed all 63 source regions (61 muscle + 2 tendon); canonical
  names/aliases and the 63→24 roll-up are published in
  [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). Review group thumbnails now use 24 derived
  `assets/taxonomy/group_*.svg` assets: 21 groups have direct atlas layers; `lower-back`, `serratus`,
  and `ribs` are explicitly `Atlas pending`. The proposed 63-region visual-ID mapping is in
  `assets/data/body_region_visual_map.json` (28 mapped / 35 unresolved; Design review pending)
  before region-level body-map implementation. Attribution and changes: [ATTRIBUTIONS.md](ATTRIBUTIONS.md),
  [docs/licenses/FLUTTER_BODY_ATLAS.md](licenses/FLUTTER_BODY_ATLAS.md).
- **P1.13:** final tokens and badges are defined in §5 and accepted. The 2026-12-29
  exercise-detail extension is defined in §5.8 and accepted; its follow-up how-to/monkey/economy
  review is §5.9. P1.12 dataset content is accepted (merged as `9d3a18d`); the proposed 63-region
  visual-ID mapping awaits Design review and runtime wiring.
- **Exercise-detail production:** D-40–D-43 must be converted into production F-IDs and merged with
  the P1.10/P1.12/P2.12 work before shipping; the review does not activate saved tiers/hot swap or
  the economy in the production app. D-44–D-46 add how-to, preview-monkey, and review-economy scope;
  D-06 now owns the confirmed production avatar derivation in [SCORING.md](SCORING.md).
- **How-to/licensing:** RepDB illustrations are used under the free-tier license and require the
  visible RepDB credit; free-exercise-db image files remain unused because their copyright is
  unresolved. The review how-to guide is English-only; P1.12 is accepted separately and production
  how-to localization/F-ID scope remains pending.
- **P1.10 analytics:** the contract is accepted (D-47 confirmed), but its review preview is
  synthetic. The production analytics engine (P2.10) and insight cards (P2.11) are not part of this
  build. P1.12 is accepted but not seeded; D-06/D-08 are confirmed in [SCORING.md](SCORING.md).
- **P1.12 wiki:** the full 897-exercise dataset is accepted (merged as `9d3a18d`; acceptance
  states `f6f2c89`). Exercise/term claims are approved at E4, terms have no external citations, and
  the 28 movement-pattern classifications/37 equipment-or-classification judgments remain flagged
  caveats. No production seeding or P2.12 UI/search/hotlink runtime is included. P1.8
  legal/credit gates also remain.
- **P1.8 quotes:** the 62-quote library and page are accepted (D-49 confirmed) and merged as
  `70959af`. The library is not wired into F-006/P2.6 and the quotes table is not seeded.
  Perseus/Wikisource/Latin Library legal and credit review and Spanish localization review remain
  release gates before commercial/F-006 use. The SPEC §9 Hippocrates copy is aligned.
- **P1.5+:** app theme tokens come from this file; Coder must not hardcode alternate hues. P1.5
  repository interfaces and P1.7 baseline report are accepted; P1.9's accepted
  `sleep_logs.recovery_feeling` and goal lifecycle migrations are implemented at schema v2 and
  accepted/merged as `3f3fce4` (schema v2 is current). The latest signed review build is
  `review-0104c92`; the next signed review build is pending publication.

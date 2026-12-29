# Design System — Zen Monkey Wellness Simulator

**Version:** 0.2 (Phase 1 draft for Approver review; Fivefold Garden art)  
**Date:** 2026-12-29 (America/Mexico_City)  
**Scope:** P1.1 avatar mockups, P1.2 muscle-map layering plan, P1.3 color/Zen visual language,
display rules, and insight-card anatomy. P1.13 will extend the exercise taxonomy/wiki visual system.

**Owners:** Design (owner); Exercise Scientist (taxonomy/content review); Planner (gate).
**Status:** Draft for review; D-06 thresholds are still pending P1.9.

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

The five visual dimensions from the product spec map to explicit, separable channels. The actual
stage thresholds and composite formula remain D-06 (P1.9); this mapping defines what changes
visually, not when a stage triggers.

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
P1.12 locks the dataset. The visual-ID mapping from these 63 entities to `flutter_body_atlas`
remains required; it is not yet generated.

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

Add the exact license texts to the app's credits/assets license inventory before release; the
consolidated ledger is [ATTRIBUTIONS.md](ATTRIBUTIONS.md). The
package code is BSD-3-Clause; its included SVG assets are CC BY 4.0 by Ryan Graves.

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
- Missing data is shown as "not logged" / "not enough data", never zero or failure.
- No diagnoses, treatment instructions, or guaranteed outcomes.
- No shaming/“bad food” language; food colors describe composition, not moral quality.
- No causal language in insight cards ("because", "caused", "will improve").
- No color-only meaning; see §4.6.
- Unit labels are explicit: cups for water, minutes for duration, kg/lb for training load, RPE for
  effort. Body weight trend is exempt from decimal display but training load can show its unit/value.
- Exercise taxonomy colors/labels are P1.13 scope; do not introduce them ad hoc.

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

---

## 5. Open items

- **D-06:** exact stage thresholds/combination formula remain for P1.9; mockups show the target
  visual progression only.
- **P1.11/P1.12:** D-33 confirmed all 63 source regions (61 muscle + 2 tendon); canonical
  names/aliases and the 63→24 roll-up are published in
  [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md). Review group thumbnails now use 24 derived
  `assets/taxonomy/group_*.svg` assets: 21 groups have direct atlas layers; `lower-back`, `serratus`,
  and `ribs` are explicitly `Atlas pending`. The exact 63-region visual-ID mapping remains required
  before body-map implementation. Attribution and changes: [ATTRIBUTIONS.md](ATTRIBUTIONS.md),
  [docs/licenses/FLUTTER_BODY_ATLAS.md](licenses/FLUTTER_BODY_ATLAS.md).
- **P1.13:** exercise equipment/class/block/evidence palette and badges; verify distinctness from
  food/avatar colors and add contrast/color-blind checks.
- **P1.5+:** app theme tokens come from this file; Coder must not hardcode alternate hues.

# 3D Visual Passes — Handoff to the Facelift Agent

**Branch:** `feature/3d-visual-passes` (worktree `chakra-3d-visual-passes`)
**Status:** draft renders produced; **not** wired into `assets/` or `pubspec.yaml`.
Per P-004 and the Approver's asset-approval rule, these assets are a proposal:
they need an `F-###`/`PF-###` allocation and Approver sign-off before replacing
the accepted SVG/photo assets.
**Toolchain:** Blender 4.5.18 LTS (user-space, `~/tools/blender/`), Cycles,
fully procedural Python sources in `art/scripts/` — every render is
regenerable from the branch.

---

## 1. What exists and where

| Package | Renderer | Output | Maps to |
|---|---|---|---|
| Fivefold Garden avatar (5 stages × scene/figure/front) | `art/scripts/render_avatar.py` | `art/renders/stage_N/{scene,figure,front}.png` | `assets/avatars/stage_N{,_scene,_figure,_front}.svg` |
| Idle flipbook (24 frames + manifest, per stage) | `art/scripts/render_flipbook.py` | `art/renders/stage_N/figure_idle/` | new: feeds the facelift motion system |
| Body atlas bases + 22 group masks | `art/scripts/render_body_atlas.py` | `art/renders/atlas/{body_front,body_back}.png`, `art/renders/atlas/masks/<group>.png` | `assets/taxonomy/body_{front,back}.svg`, `assets/taxonomy/layer_<group>.svg` |
| Exercise start/peak imagery (212 slugs) | `art/scripts/render_exercises.py` | `art/renders/exercises/<slug>-{start,peak,main}.webp` | `assets/exercises/repdb/*.webp` |
| Review sheet | `art/scripts/compose_sheet.py` | `art/renders/review/stage_sheet_3d.png` | `docs/design/avatar_stage_sheet.png` analogue |

## 2. Drop-in semantics

### Avatar — same compositor, raster source
- The runtime stack is unchanged: `scene` (opaque) → `figure` (RGBA) → `front`
  (RGBA) on the **600×760** card; masters rendered at 1200×1520.
- Seeded appearance survives: `ColorFilter.matrix` hue-rotation and the
  width/height `Transform` operate identically on raster children. The figure
  pass uses the same base fur hue (`#7B6D64` family) so hue shifts track the
  current SVG behavior.
- The 5 dimension overlays (`zenAura`, `muscleDefinition`, `postureLightness`,
  `coatLuster`, `mentalVitality`) stay procedural CustomPaint layers — no
  change required.
- Export WebP quality 92 (`--formats WEBP`): scene ~40–90 KB, figure ~50–120 KB,
  front ~10–30 KB per stage.

### Idle flipbook — motion contract
- `figure_idle/f0000.png … f0023.png` (RGBA, 600×760), one breath cycle
  (24 frames), tail sway phase-offset π/3, blink on frames 17–18 for
  open/half-eyed stages.
- `manifest.json`: suggested 12 fps, loop, semantics block, and the reduced-
  motion rule ("show `f0000` statically") matching
  `MediaQuery.disableAnimations` usage elsewhere.
- Integration options: frame-by-frame via `AnimatedSwitcher` crossfade pairs,
  or a single ticker-driven `Image` swap. Keep 160–320 ms transitions per the
  facelift motion spec.

### Body atlas — mask protocol preserved
- `body_front.png` 587×1137, `body_back.png` 596×1133 (exact accepted canvas
  sizes; 2× masters available with `--scale 2`).
- `masks/<group>.png` are **white alpha silhouettes**: the existing
  `ColorFilter.mode(BlendMode.srcIn)` tinting in `muscle_coverage_image.dart`
  consumes them unchanged. Group ids match `muscle_group_visuals.dart`
  (`abs`, `chest`, `obliques`, `core`, `deltoids`, `biceps`, `forearms`,
  `quadriceps`, `adductors`, `hip-flexors`, `shins`, `tendons`, `neck` /
  `trapezius`, `upper-back`, `rotator-cuff`, `triceps`, `glutes`,
  `hamstrings`, `calves`, `abductors`).
- `lower-back`, `ribs`, `serratus` have no layer today (`hasBodyLayer: false`);
  geometry exists in `body.py` if that changes.

### Exercise imagery
- 199 `start`/`peak` pairs + 13 `main` singles, 512×512 WebP q90, matching
  the current `repdb/` naming exactly (1:1 with the 411 source files).
- `family_map.json` records slug → pose family (22 families: curl, squat,
  hinge, press, row, pull-up, fly, lunge, leg-machine, calf, crunch, bridge,
  push-up, swing, carry, rollout, childs-pose, seated-twist, standing-stretch,
  cardio, triceps, lateral-raise) with equipment props (barbell, dumbbells,
  kettlebell, ab wheel, bench, pull-up frame, cable column).
- Stylized warm mannequin on warm-paper backdrop — intentionally iconic, not
  photographic. If the Approver prefers the real photos to stay, this package
  can instead serve the wiki/how-to detail pages.
- Mapping caveats (spot-check before integration): `pistol-squat` uses the
  generic two-leg squat pose; `donkey-calf-raise` rides the leg-machine
  family; bodyweight squat variants carry no bar via `PROP_OVERRIDE`;
  `barbell-ab-rollout`/`ab-wheel-rollout` use the kneeling rollout pose.

## 3. Integration checklist for the implementing agent

1. Copy chosen assets into `assets/avatars/`, `assets/taxonomy/`,
   `assets/exercises/repdb/` (naming preserved; decide WebP vs PNG).
2. `pubspec.yaml` already covers those dirs — no manifest change unless new
   subdirs are added (`figure_idle/` **is** new → add `assets/avatars/idle/`).
3. `SvgPicture.asset` → `Image.asset` swaps in `monkey_avatar_view.dart`,
   `muscle_coverage_image.dart`, `exercise_library_page.dart` (and any
   golden-test capture paths — raster changes golden hashes).
4. Keep semantics keys/labels (`avatar-layer-*`, coverage container) — tests
   and accessibility depend on them.
5. Golden tests: re-baseline avatar/body goldens after swap
   (`flutter test --update-goldens`).

## 4. Regeneration

```bash
# avatar (stage 1..5)
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_avatar.py -- --stage N --passes all --scale 2 \
  --formats PNG WEBP --save-blend
# flipbook
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_flipbook.py -- --stage N
# atlas
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_body_atlas.py -- --scale 2
# exercises (all 212; --only a,b for subsets)
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_exercises.py -- --samples 24
```

Palette is sourced from the approved SVGs + `lib/theme/zen_tokens.dart`
(`art/scripts/zen_render/palette.py`). Stage art parameters live in
`stages.py`; mannequin proportions/muscle map in `body.py`; pose tables in
`poses.py`.

## 5. Known limitations / open polish

- Procedural sculpt, not a hand-sculpted character: proportions and forms
  read as a stylized "designer-toy" render. Iterate in `monkey.py`/`body.py`.
- `core` bulge slightly overlaps `abs` region (like the current layer_core.svg).
- Exercise poses are stylized approximations; family assignments in
  `family_map.json` should be spot-checked against the catalog's
  `movement_pattern` during integration.
- No `INTERNET`/network involvement anywhere in the pipeline (P-001/P-002).

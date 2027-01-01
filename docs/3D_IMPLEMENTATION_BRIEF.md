# Task: Integrate the 3D-rendered visual passes (avatar, flipbook, atlas, exercises)

**From:** 3D render pipeline (branch `feature/3d-visual-passes`, worktree `../chakra-3d-visual-passes`)
**To:** facelift/implementation agent (Zen Monkey, `develop`)
**Prerequisite:** P-004 — every shipped change references an approved `F-###`/`B-###`.
These are **proposal assets**; the Approver must allocate a feature ID and sign
off before they replace the accepted SVG/photo assets. Until then, implement on
a review branch and leave the current assets in place (e.g., behind a const
toggle or staged copy step) so sign-off can compare both.

---

## 1. What you are receiving

All assets are rendered and committed on `feature/3d-visual-passes`.
Pipeline sources (Blender 4.5.18 LTS at `~/tools/blender/`, fully procedural,
regenerable) live in `art/scripts/`; renders in `art/renders/`; the full
technical handoff in `docs/3D_VISUAL_PASSES_HANDOFF.md`.

| Package | Files | Replaces |
|---|---|---|
| Avatar, 5 stages × 3 passes | `art/renders/stage_{1..5}/{scene,figure,front}.{png,webp}` (1200×1520 masters) + `art/blend/stage_{1..5}.blend` | `assets/avatars/stage_{1..5}{,_scene,_figure,_front}.svg` |
| Idle flipbook | `art/renders/stage_{1..5}/figure_idle/f0000..f0023.png` + `manifest.json` (RGBA, 600×760) | new (facelift motion system) |
| Body atlas | `art/renders/atlas/body_front.png` (587×1137), `body_back.png` (596×1133), `masks/<group>.png` ×21 | `assets/taxonomy/body_{front,back}.svg`, `assets/taxonomy/layer_<group>.svg` |
| Exercise imagery | `art/renders/exercises/<slug>-{start,peak,main}.webp` ×411 (512×512) + `family_map.json` | `assets/exercises/repdb/*.webp` (1:1 names) |
| Review sheet | `art/renders/review/stage_sheet_3d.png` | comparison vs `docs/design/avatar_stage_sheet.png` |

## 2. Implementation tasks (in order)

### T1 — Avatar swap (raster drop-in)
- Copy WebP (or downscaled PNG) into `assets/avatars/` using the existing names
  with new extension: `stage_N_scene.webp`, `stage_N_figure.webp`,
  `stage_N_front.webp`.
- In `lib/features/avatar/monkey_avatar_view.dart`: swap `SvgPicture.asset` →
  `Image.asset` for the three stack layers. Keep the `Stack` order, `BoxFit`,
  the `AnimatedSwitcher` (280 ms, keyed `avatar-stage-N`), and the
  `ClipRRect(borderRadius: 20)`.
- **Do not touch** the hue-rotation `ColorFilter.matrix`, the width/height
  `Transform` seeded-appearance chain, or the five dimension overlay painters
  (`avatar-layer-*` keys). Verified: the matrix tints the raster figure
  correctly and alpha edges stay clean (0°/45°/90°/150° simulation done).
- Keep `Semantics(image: true, label: …)` exactly as-is.

### T2 — Idle flipbook (motion contract)
- New asset dir: add `assets/avatars/idle/` to `pubspec.yaml`; copy
  `figure_idle/` frames per stage (flatten to
  `idle/stage_N/f0000.png …` or your convention).
- Play the 24-frame loop at ~12 fps crossfaded through the existing
  `AnimatedSwitcher`/ticker system; keep 160–320 ms transitions per the
  facelift motion spec. Blink lives on frames 17–18 (open/half-eyed stages);
  breath is a full 24-frame cycle; tail sway is phase-offset π/3.
- **Reduced motion:** `MediaQuery.disableAnimations` ⇒ show `f0000.png`
  statically (manifest.json `respects_reduced_motion` field says the same).

### T3 — Body atlas swap
- Copy `body_front.png`/`body_back.png` into `assets/taxonomy/` and
  `masks/<group>.png` as the 21 `layer_<group>.png` files (ids identical:
  `abs chest obliques core deltoids biceps forearms quadriceps adductors
  hip-flexors shins tendons neck trapezius upper-back rotator-cuff triceps
  glutes hamstrings calves abductors`).
- In `lib/features/avatar/muscle_coverage_image.dart`: swap
  `SvgPicture.asset` → `Image.asset` for base + layers. The
  `ColorFilter.mode(color, BlendMode.srcIn)` + `AnimatedOpacity` chain
  consumes the white alpha masks unchanged — verified.
- `lower-back`, `ribs`, `serratus` have no layer by design
  (`hasBodyLayer: false`); geometry exists in `body.py` if approved later.
- Aspect ratios already match `muscleBodyAspectRatio()` (587/1137, 596/1133).

### T4 — Exercise imagery swap
- 411 WebP files are byte-name-identical to `assets/exercises/repdb/`
  (199 `start`/`peak` + 13 `main`). Copy over or stage side-by-side for
  Approver A/B.
- No code change expected — same names, format, and 512×512 size.
- Spot-check against `family_map.json` first (caveats in §4).
- The batch renders with full muscle definition (`--definition 1.0`). For a
  subtler neutral mannequin re-render with `--definition 0.6`
  (one flag, ~40 min; see MOTION_SPEC §3 for the atlas polish passes that
  produced the current proportions).

### T5 — Interaction animation packages (see docs/MOTION_SPEC.md)
Six RGBA frame packages + manifests in `art/renders/anim/`: `loading/`
(48f loop), `gestures/tap` + `gestures/swipe` (16f loops), `burst/` (18f
one-shot), `chakra/ignite` (20f one-shot), `chakra/idle_glow` (12f loop).
Wire per MOTION_SPEC: loading loop replaces the spinner; gestures on
coach-marks; burst on workout/meal/water/sleep adds; ignite on D-07 reward
grants; idle_glow on the scoreboard coin; procedural button press at
100 ms easeIn / 150 ms easeOut with a 200 ms ripple. All honor
`MediaQuery.disableAnimations` per their manifests.

**Integration status (shipped in v1.3.0):** the six packages are
packaged under `assets/anim/`, played by `ZenFrameAnimation`, and wired into the
F-032 root loading view, tutorial coach-marks, the F-021 confirmation overlay
(burst/ignite), and the embedded/standalone scoreboard coin. The shared button
wrappers implement the press/release scale contract while retaining the Material
ripple. The final polished atlas/masks and all 411 exercise renders were
synchronized to the app assets and byte-checked against the render masters. T5
passed independent Tester review and was merged to `develop` at `56d6978` as
the owner-approved F-036 interactive-motion extension (D-71). See
[PHASE11_T5_INTERACTION_ANIMATIONS.md](PHASE11_T5_INTERACTION_ANIMATIONS.md)
for evidence and adaptations.

**Post-v1.3.0 body-map follow-up (D-72):** the shared muscle body map uses the
accepted 2D SVG baseline across the app. The 3D body-atlas app assets were
removed from packaging (render masters stay under `art/renders/atlas/`); the 3D
avatar and exercise-technique passes are unchanged. See
[PHASE13_BODY_MAP_2D_REVERT.md](PHASE13_BODY_MAP_2D_REVERT.md).

### T6 — Ambient layer + sound library (see docs/MOTION_SPEC.md)
- App-open: `anim/launch/` (36f garden reveal, once per app open; static
  final frame under reduced motion, no autoplay sound).
- Scroll backgrounds: `anim/ambient/{far,mid,near}` loops with parallax
  factors 0.15/0.4/0.75 and capped opacities; hide under reduced motion.
- Loading cards: `anim/card_shimmer/` skeleton loop (or `f0000` static).
- Tab switch: `anim/tab_wipe/` mist overlay during the 300 ms crossfade.
- Sound: `art/renders/sound/` — 9 generated WAVs (268 KB, offline,
  license-clean) + `manifest.json` event map/gains/rate limits. Wire to the
  shared button widget, tab controller, log-save paths, and D-07 reward
  grants. Respect silent mode; never autoplay on launch.

**Integration status (T6, shipped in v1.4.0):** assets are packaged under
`assets/anim/` and `assets/sound/`; launch reveal is opt-in through production
`main.dart`; ambient layers sit behind the shell; shimmer covers card-level
loading states; the 300 ms tab crossfade is paired with the mist wipe and
`tab_swipe.wav`; and the native local SoundPool channel implements the
manifest's events, gains, rate limits, silent-mode/media-volume rules,
reduced-motion cap, and never-autoplay gate. Published in the v1.4.0
production release on 2027-01-01 (workflow run `53187277329`). See
[PHASE14_T6_MOTION_SOUND.md](PHASE14_T6_MOTION_SOUND.md) and
[PHASE15_V1_4_0_RELEASE_EVIDENCE.md](PHASE15_V1_4_0_RELEASE_EVIDENCE.md).

## 3. Hard constraints (don't regress)

- **Offline/local-only:** no `INTERNET` permission, no network paths (P-001/2).
- **Semantics/tests:** preserve all keys (`avatar-layer-*`, coverage container,
  exercise tiles) and accessibility labels.
- **Golden tests:** raster changes hashes — re-baseline after the swap:
  `flutter test --update-goldens`, then full `flutter test` and
  `flutter analyze`.
- **Privacy:** renders contain synthetic geometry only; no user data involved.
- Keep current SVG/photo assets recoverable until Approver sign-off (branch or
  toggle, per the prerequisite above).

## 4. Caveats to spot-check during integration

- `pistol-squat` uses the generic two-leg squat pose.
- `donkey-calf-raise` rides the `leg_machine` family.
- Bodyweight squat variants correctly carry **no bar** (`PROP_OVERRIDE`);
  `goblet-squat`/`db-squat`/`kettlebell-pistol-squat` carry props.
- `ab-wheel-rollout`/`barbell-ab-rollout` use the kneeling rollout pose.
- `core` bulge intentionally overlaps `abs` (mirrors `layer_core.svg`).
- Exercise look is a stylized warm mannequin on warm paper — if the Approver
  prefers photos for the library, retarget these to wiki/how-to detail pages.

## 5. Verification before requesting review

```bash
flutter analyze && flutter test
# Manual: avatar module shows all 5 stages; tint changes with seeded
# appearance; idle loop breathes/blinks; reduced-motion shows static frame;
# coverage map tints per group on tap; exercise library shows new imagery.
```
Then the standard gate: review build on the running emulator (P-017) +
unstable GitHub pre-release from the review branch (P-018/P-019), stating
branch/commit/build/screen to inspect.

## 6. Regeneration (only if art changes are requested)

```bash
cd ../chakra-3d-visual-passes
~/tools/blender/blender -b --factory-startup -P art/scripts/render_avatar.py -- --stage N --scale 2 --formats PNG WEBP --save-blend
~/tools/blender/blender -b --factory-startup -P art/scripts/render_flipbook.py -- --stage N
~/tools/blender/blender -b --factory-startup -P art/scripts/render_body_atlas.py -- --scale 2
~/tools/blender/blender -b --factory-startup -P art/scripts/render_exercises.py -- --samples 24   # or --only slug1,slug2
```

Stage art params: `art/scripts/zen_render/stages.py`. Mannequin/muscle map:
`body.py`. Pose tables: `poses.py`. Palette: `palette.py` (sourced from the
approved SVGs + `lib/theme/zen_tokens.dart`).

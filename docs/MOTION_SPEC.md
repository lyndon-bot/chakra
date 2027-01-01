# Zen Monkey Motion Spec — interaction animation contract

**Branch:** `feature/t5-interaction-animations` (integrated from `feature/3d-visual-passes`) · companion to `3D_IMPLEMENTATION_BRIEF.md`
**Status:** implemented, Tester PASS, merged to develop at `56d6978`, and shipped in the v1.3.0 production release as the owner-approved F-036 interactive-motion extension (D-71). See [PHASE11_T5_INTERACTION_ANIMATIONS.md](PHASE11_T5_INTERACTION_ANIMATIONS.md).
**Research basis:** Material motion duration scale — micro-interactions
50–200 ms, standard transitions 200–300 ms, important transitions 400–500 ms,
celebrations ~600 ms, loading cycles 1000–4000 ms; entrances `easeOut`, exits
`easeIn`, celebrations `elasticOut`; reduced motion ⇒ zero duration.
([reference](https://pub.dev/documentation/consts/latest/app_durations/),
[Material motion](https://m3.material.io/styles/motion))

---

## 1. Rendered packages (frames + manifest.json each)

All packages are RGBA PNG sequences in `art/renders/anim/`; every one ships a
`manifest.json` with fps, loop flag, semantics, and the reduced-motion rule.

| Package | Path | Frames | Loop | Use |
|---|---|---|---|---|
| Loading loop | `anim/loading/` | 48 @ 512² | yes (4 s) | replaces the root loading spinner (currently the F-032 `BootQuoteLoadingView`) |
| App launch reveal | `anim/launch/` | 36 @ 600×760 | once | every app open, over the loading canvas; static final frame under reduced motion |
| Tap indicator | `anim/gestures/tap/` | 16 @ 256² | yes | tutorial coach-marks |
| Swipe indicator | `anim/gestures/swipe/` | 16 @ 256² | yes | tutorial coach-marks |
| Data-add burst | `anim/burst/` | 18 @ 512² | once | workout/meal/water/sleep log celebration |
| Chakra ignite | `anim/chakra/ignite/` | 20 @ 256² | once | Zen Coin (chakra point) generation event |
| Chakra idle glow | `anim/chakra/idle_glow/` | 12 @ 256² | yes | scoreboard coin display |
| Ambient far stars | `anim/ambient/far/` | 48 @ 512² | yes | scroll background, parallax 0.15, opacity 0.5 |
| Ambient mid petals | `anim/ambient/mid/` | 72 @ 512² | yes | scroll background, parallax 0.4, opacity 0.35 |
| Ambient near leaves | `anim/ambient/near/` | 72 @ 512² | yes | scroll background, parallax 0.75, opacity 0.22 |
| Card shimmer | `anim/card_shimmer/` | 24 @ 512×320 | yes | skeleton state for loading cards (`f0000` static fallback) |
| Tab mist wipe | `anim/tab_wipe/` | 12 @ 512² | once | overlay during the 300 ms tab crossfade (pairs with `tab_swipe.wav`) |

Ambient layer rules:
- The three ambient layers form the app's living background for scrolling
  surfaces: translate each by `scrollOffset × parallax_factor`, wrap at loop
  boundaries, and keep the listed opacities so content always wins.
- All ambient loops stop entirely under `disableAnimations` (backgrounds go
  static); no perpetual motion elsewhere in the app.
- Sound library (`art/renders/sound/`, 9 WAV, 268 KB, generated in-repo —
  license-clean and offline): event map, gains, rate limits, and
  silent-mode/volume rules are in its `manifest.json`. Never autoplay on app
  open; the loading pad loops only while the loading loop is visible.

Playback notes:
- Loading loop: monkey breath (full cycle), lotus bloom phase-offset −π/2,
  halo light breath. Show statically (`f0000`) under reduced motion.
- Burst plays **once** over the source control at 24 fps; skip entirely under
  reduced motion and show the static confirmation.
- Chakra ignite: bead scales in with `easeOutBack`, ring flash decays
  exponentially, assembly rises slightly. Under reduced motion show the bead
  statically (no flash).

## 2. Procedural button/interaction contract (no assets needed)

The facelift agent implements these in code; durations/curves are the
contract, a reference preview lives at `art/renders/review/button_press.gif`.

| Interaction | Timing | Curve | Effect |
|---|---|---|---|
| Button press-down | 100 ms | `Curves.easeIn` | scale → 0.97, elevation ↓ |
| Button release | 150 ms | `Curves.easeOut` | scale → 1.0, elevation ↑ |
| Ripple/highlight | 200 ms | standard material ripple | — |
| Card/page transitions | 300 ms | `easeInOut` | existing facelift spec |
| Data-add burst overlay | ~750 ms | played as frames (24 fps) | §1 |
| Chakra ignite | ~830 ms | played as frames (24 fps) | §1 |
| Loading loop cycle | 4000 ms | played as frames (12 fps) | §1 |

**Implementation adaptation:** the Zen button theme is flat (resting elevation
0), so the shared `Zen*` wrappers implement the 100/150 ms 0.97 press/release
scale and retain the standard Material ripple without inventing a mismatched
shadow; elevation is unchanged. The same measured scale/timing is covered by
`test/zen_buttons_test.dart`, and the wrapper keys are forwarded to the inner
Material buttons to preserve semantics/finders.

Global rules:
- **Reduced motion:** `MediaQuery.disableAnimations` ⇒ all of the above
  collapse to instant state changes or static frames (per manifests). This
  matches the existing facelift motion system (`ZenReveal`, avatar
  `AnimatedSwitcher`).
- Nothing animates decoratively forever except the loading loop (a transient
  state by definition) and the scoreboard coin idle glow (12-frame, 0.5 s
  at the manifest's 24 fps, subtle ±4.5% scale — hold `f0000` under reduced
  motion).
- Motion communicates state: press feedback, add confirmation, reward
  generation, loading. No perpetual ambient motion elsewhere.

## 3. Muscle diagram polish — improvement passes (completed)

Ground truth: the accepted static `layer_*.svg` silhouettes on the identical
canvas (587×1137 front, 596×1133 back). Tool: `art/scripts/analyze_muscle_layers.py`
(centroid + bbox per group, rendered vs static).

- **Pass 1 (analysis):** measured systematic offset — the rendered body sat
  ~5–8% low/compressed (chest +109 px, trapezius +116 px). Fix: vertical
  stretch `ZS = 1.05` in `body.py`. Evidence: `art/renders/atlas/improvement_pass1.json`.
- **Pass 2 (targets + refine):** generated per-group placement/size targets
  (`zen_render/muscle_targets.py`) from the static bboxes; fixed a sign bug
  collapsing left-side bulges to center; then deflated volumes ~0.8× with
  surface-hugging depth (static layers are thin overlays — equal-volume 3D
  read as balloons). Final metrics: centroid x error 0 px (all groups),
  z error ≤ ±42 px, extents within ~10–20% of static — appropriate for a
  stylized diagram that must also read as a body.

The exercise mannequin shares `body.py`, so the 411 exercise renders were
re-rendered with the polished proportions (see `art/renders/exercises/`).

## 4. Integration additions to the main brief

1. Add `assets/anim/` (or `assets/avatars/anim/`) to `pubspec.yaml`; copy the
   six packages preserving `manifest.json`.
2. Loading screen: swap the `CircularProgressIndicator` branch for the loop
   (respecting the reduced-motion static rule).
3. Tutorials/coach-marks: attach `tap`/`swipe` loops to overlay hints.
4. Data adds: hook the burst to the save/confirm path of workout, meal,
   water, and sleep entry points (one-shot, over the confirming control).
5. Chakra point: fire `ignite` when `zen_economy_service` grants a D-07
   reward; use `idle_glow` on the scoreboard coin (subtle).
6. Button feedback: implement §2 timing table in the shared button widget
   (single place, inherits everywhere).

### Integration note (T5 review branch)

The packages are packaged under `assets/anim/` and played by
`ZenFrameAnimation`; the boot spinner replacement lives in the F-032
`BootQuoteLoadingView`. Add-burst and chakra-ignite play inside the existing
F-021 confirmation card rather than anchored to each source control, and the
button contract is centralised in shared `Zen*` button wrappers used across
the app. The idle-glow cadence follows the packaged manifest (24 fps, 0.5 s);
the earlier "2 s" prose was corrected here. No motion is added outside
loading, scoreboard idle, the listed interaction surfaces, and their
reduced-motion static alternatives.

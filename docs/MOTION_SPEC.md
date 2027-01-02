# Zen Monkey Motion Spec — interaction animation contract

**Branch:** `feature/t5-interaction-animations` (integrated from `feature/3d-visual-passes`) · companion to `3D_IMPLEMENTATION_BRIEF.md`
**Status:** implemented, Tester PASS, merged to develop at `56d6978`, and shipped in the v1.3.0 production release as the owner-approved F-036 interactive-motion extension (D-71). See [PHASE11_T5_INTERACTION_ANIMATIONS.md](PHASE11_T5_INTERACTION_ANIMATIONS.md).
**Loading v2 (D-79/D-81):** loading loop v2 from companion commit `ca5183b` is packaged as `assets/anim/loading_v2/` and is the default in v1.6.0 under the F-036 interactive-motion extension. The owner approved activation for v1.6.0; v1 remains packaged and is selected with `--dart-define=ZEN_LOADING_V2=false`. See [PHASE18_LOADING_V2_REVIEW.md](PHASE18_LOADING_V2_REVIEW.md).
**T6 status:** the app-open launch reveal, ambient parallax backdrop, card shimmer, tab mist wipe, and 9-file offline sound library shipped in the v1.4.0 production release (tag `v1.4.0`, workflow run `53187277329`); the animation-flicker playback hotfix shipped in v1.4.1 (tag `v1.4.1`, run `53212701794`). See [PHASE14_T6_MOTION_SOUND.md](PHASE14_T6_MOTION_SOUND.md) and [PHASE15_V1_4_0_RELEASE_EVIDENCE.md](PHASE15_V1_4_0_RELEASE_EVIDENCE.md).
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
Both loading variants are packaged; v2 is the v1.6.0 default and v1 is
selected with `ZEN_LOADING_V2=false` for A/B.

| Package | Path | Frames | Loop | Use |
|---|---|---|---|---|
| Loading loop | `anim/loading/` | 48 @ 512² | yes (4 s) | accepted v1 baseline; selectable with `ZEN_LOADING_V2=false` (F-032 `BootQuoteLoadingView`) |
| Loading loop v2 (D-79, default in v1.6.0) | `anim/loading_v2/` | 48 @ 512² | yes (4 s) | breath-synced halo; v2 is default, v1 selectable with `ZEN_LOADING_V2=false` |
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
- All ambient loops stop entirely under `disableAnimations` (backgrounds are
  omitted); no perpetual motion elsewhere in the app.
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
  state by definition), the scoreboard coin idle glow (12-frame, 0.5 s at the
  manifest's 24 fps, subtle ±4.5% scale — hold `f0000` under reduced motion),
  and the T6 ambient scroll layers (far/mid/near) while a top-level scrolling
  surface is visible. Ambient layers are omitted entirely under reduced motion
  and pause with `TickerMode` when covered/offstage.
- Motion communicates state: press feedback, add confirmation, reward
  generation, loading, and the T6 launch/ambient identity.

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


### Integration note (T6 review branch)

T6 packages are packaged under `assets/anim/` (36 launch frames, 48 far
frames, 72 mid frames, 72 near frames, 24 shimmer frames, 12 wipe frames) and
the 9 WAV files plus `manifest.json` under `assets/sound/`. Wiring:

- `AppLaunchReveal` is enabled by production `main.dart`
  (`showLaunchReveal: true`) as a full-screen, non-dismissible overlay above
  the boot canvas. It plays the 36-frame/3 s reveal once, holds the final frame
  under reduced motion, fades out under normal motion, ignores pointer input,
  and is silent. Sound playback is launch-gated so the loading pad cannot
  autoplay during it.
- `ZenAmbientBackdrop` sits behind the full `AppShell` (including the compact top bar and floating dock). A depth-0
  **vertical** `ScrollNotification` listener supplies the active offset; each
  layer translates by `offset × parallax_factor`, wraps modulo the 512 px tile,
  and applies the manifest opacity cap. Reduced motion removes the entire
  backdrop; offstage/covered surfaces pause its tickers. Frames decode at
  256 px with scale 0.5 (preserving the logical 512 px tile), use
  `gaplessPlayback`, and apply alpha through `Image.opacity` to avoid
  full-screen save-layers; the opaque launch overlay pauses underlying tickers
  until its fade completes. The T5 global rule was updated to allow these
  three ambient loops.
- Playback stability (v1.4.1): frame sequences keep a stable `Image` element
  across frame swaps so `gaplessPlayback` retains the outgoing frame while the
  next one decodes, prefetch four upcoming frames (except under reduced motion),
  and skip ambient decoding while `TickerMode` is muted by a launch/covered-route
  subtree. The per-frame `zen-animation-*` keys remain on test/tooling markers.
- `ZenCardShimmer` replaces card-level loading spinners on Home's quote card,
  economy, workout, nutrition, sleep/water, progress, and milestone loading
  states. It preserves a semantics loading label and uses `f0000` under reduced
  motion.
- The tab stack now crossfades over 300 ms and overlays the 12-frame
  `ZenTabMistWipe` (driven over 300 ms rather than the manifest's suggested
  24 fps / 500 ms), paired with `tab_swipe.wav` on tab selection.
- Interaction sounds use a local Android `SoundPool` channel
  (`zen_monkey/interaction_sound`) with no new third-party dependency and no
  `INTERNET` permission. The service mirrors the manifest's files, gains,
  per-second limits, loop flag, sounds-enabled preference, reduced-motion gain
  cap (0.5) / loading-pad disable, and launch gate. Native `canPlay` suppresses
  playback in `RINGER_MODE_SILENT` and when media volume is zero; playback uses
  the media stream. Events are wired to shared buttons, tabs, save
  confirmations (data-add instead of the legacy OS click when the handler is
  attached), chakra reward reveals, settings/reminder toggles, card/sheet
  opens, profile-form validation errors, and the boot loading pad.
- Metadata corrections made while packaging: `card_shimmer/manifest.json` now
  records its actual 512×320 size and static `f0000` reduced-motion rule; the
  ambient and tab-wipe reduced-motion strings were clarified; the ambient
  generator script now emits the corrected dimensions/rules. Frame bytes are
  unchanged.

### Integration note (navigation rework, D-76, shipped in v1.5.0)

- `ZenDock` (four destinations) slides a single brand-tinted selection pill over
  280ms with `Curves.easeOutCubic`; the selected icon scales to 1.06. When
  Profile is active the pill fades and holds its last slot; returning to a
  destination glides it back. Reduced motion uses zero duration.
- The top-bar Profile avatar animates its filled/gold-ring selected state over
  220ms and exposes button/selected semantics.
- The quick-log bubble is a separate stateful action with a 90ms press-in scale
  and no selected state. Its bottom sheet uses progressive disclosure; under
  reduced motion it opens without animation.
- Training’s section tray (`ZenSegmentedTabs`) glides its pill over 260ms and
  jumps directly under reduced motion.
- Existing T6 tab crossfade, tab mist wipe, and `tab_swipe.wav` are unchanged.

---

## Integration note (Home timeline/lazy revision, D-78; unreleased)

- `ZenTabStack` now performs a real outgoing+incoming 300 ms crossfade
  (`220 ms` for Training's inner tabs) with a small translation; the outgoing
  page stays onstage until its exit completes. T6 mist wipe/sound behavior is
  retained. Reduced motion uses zero duration and immediate swap.
- Home section entrances use one `ZenReveal` per section after the section is
  built near the viewport; rows inside the timeline use a short bounded
  stagger. There is no per-scroll replay.
- 3D accessory layers fade in on first image decode and crossfade when the
  outfit changes (260 ms); all durations collapse under reduced motion, and
  accessories stay static at the rest pose like the previous overlays.

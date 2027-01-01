# Phase 9 — 3D Visual-Pass Integration (F-036)

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** integrate the 3D render proposal from `feature/3d-visual-passes`
(`bbb8e90`) and fix the duplicate exercise-detail UI (`B-017`).
**Status:** **Owner-approved 2027-01-01**; merged into `develop` (merge commit `cc903a6`).
Tester PASS on F-036 engineering and B-017. The accepted SVG/photo baselines remain packaged;
the 3D passes are the default rendering. Idle-frame packaging is optimized to WebP, the
production technique-illustrations card is implemented, the final copy/localization fixes are
in, and the latest review candidate is `review-9d4bb2a` (CI run `53116536392` succeeded). F-036
was bundled with F-034/F-027/F-032/F-031 and the owner-approved T5 interaction-animation
extension and shipped in the v1.3.0 production release (tag `v1.3.0`, main merge `cda8555`,
workflow run `53168022136`, 2027-01-01). See
[PHASE12_V1_3_0_RELEASE_EVIDENCE.md](PHASE12_V1_3_0_RELEASE_EVIDENCE.md).

**Post-v1.3.0 owner follow-up (D-72):** the shared muscle body maps were reverted
to the accepted 2D SVG baseline across the application, and the 3D body-atlas
app assets were removed from packaging (render masters remain under
`art/renders/atlas/`). The 3D avatar and exercise-technique passes remain. See
[PHASE13_BODY_MAP_2D_REVERT.md](PHASE13_BODY_MAP_2D_REVERT.md).

## Scope (F-036)

1. **Avatar raster passes:** `stage_N_scene/figure/front.webp` replace the SVG stack layers in
   `MonkeyAvatarView`; the hue filter, seeded width/height transforms, five `avatar-layer-*`
   painters, stage `AnimatedSwitcher`, clip radius, and semantics are preserved.
2. **Idle flipbook:** 24 transparent frames per stage at ~12 fps; blink/breath/tail phase from the
   renderer; reduced motion holds `f0000`; the loop pauses offstage through `TickerMode` and
   never uses network or new permissions.
3. **Body atlas:** body front/back PNGs (587×1137 / 596×1133) and 21 white-alpha
   `layer_<group>.png` masks drive coverage, exercise-detail body maps, muscle-search visuals,
   and review previews; `lower-back`, `ribs`, and `serratus` remain `hasBodyLayer: false`.
4. **Exercise imagery:** 411 512×512 WebP renders replace the review/gate diagram paths under the
   toggle. The production `ExerciseDetailPage` now has a localized "How to complete" card with
   the 3D technique illustrations, labeled/base-movement notes, credits, and the English
   step-flow context (implemented in `73da7f8`).
5. **Stage art surfaces:** share card, shared room, and review previews use the same staged
   scene/figure/front art through `AvatarStageArt`.

## Implementation

- Branch `review/3d-visual-passes` was based on `develop` `25adadb` (B-017 fix) and merged
  `feature/3d-visual-passes` (`bbb8e90`) for the procedural pipeline, render masters, handoff,
  and brief. Owner approval merged it into `develop`; no F-036 production release yet.
- Assets (accepted baselines remain in place):
  - `assets/avatars/3d/stage_{1..5}_{scene,figure,front}.webp` — 15 files.
  - `assets/avatars/idle/stage_{1..5}/f0000..f0023.webp` + `manifest.json` — 120 frames,
    600×760 RGBA. Packaging optimization: PNG masters (~28.3 MB total) were packed to WebP
    quality 92 (~1.67 MB total) with `art/scripts/pack_idle_webp.py`; the lossless PNG
    masters remain in `art/renders/stage_N/figure_idle/`.
  - `assets/taxonomy/3d/body_{front,back}.png` + `layer_<group>.png` — 23 files (2 bases + 21
    masks), matching `hasBodyLayer: true`; the three no-layer groups are intentionally absent.
  - `assets/exercises/repdb_3d/*.webp` — 411 files with exact filename parity to `repdb/`.
- Toggle: `kUse3dVisualPasses` in `lib/features/visuals/visual_pass_assets.dart` reads
  `ZEN_3D_VISUAL_PASSES` and defaults to `true`; build with
  `--dart-define=ZEN_3D_VISUAL_PASSES=false` for an accepted-baseline A/B build.
- Key code:
  - `monkey_avatar_view.dart`: 3D scene/figure/front layers, 24-frame idle loop (83 ms frames,
    220 ms crossfades), reduced-motion f0000, hue/clothing/transform preservation, and
    TickerMode-aware timer disposal.
  - `visual_pass_assets.dart`: path selectors, `VisualAsset` SVG/raster wrapper, and
    `AvatarStageArt` full-stage stack for share/shared-room/review.
  - `muscle_coverage_image.dart`, `muscle_visuals.dart`, and exercise review/body maps consume
    the staged atlas through the existing `ColorFiltered`/`AnimatedOpacity` chain.
  - `exercise_how_to_repository.dart` + `exercise_how_to_card.dart`: local production how-to data
    loader and the new production detail card (illustrations, base-movement labels, credits,
    numbered step flow, English-source note).
  - Credits and attribution: production `Sources & licenses` includes a project-generated 3D
    visual-passes entry; review copy/footers continue to name the accepted baseline credits
    (Ryan Graves, CC BY 4.0, via flutter_body_atlas; Exercise data by RepDB (repdb.co)).
- Tests: `visual_pass_assets_test.dart` (staged counts/name parity/WebP frame checks/diagram
  mapping), `visual_pass_widget_test.dart` (idle cadence, reduced motion, TickerMode pause,
  AvatarStageArt raster layers), `exercise_how_to_repository_test.dart`, production detail
  how-to widget test, B-017 single-AppBar regression, and reduced-motion wrappers for full-shell
  tests. No checked-in golden files exist; `flutter test --update-goldens` had no F-036
  baselines to change.

## Review and release evidence

- **Tester (engineering): PASS** on review commits `36ae4c7`/`32560f1`: 907 tests and targeted
  A/B checks; B-017 independently verified. Tester did not (and could not) approve asset
  replacement; the owner supplied that approval on 2027-01-01.
- **Unstable review pre-releases:** [review-36ae4c7](https://github.com/lyndon-bot/chakra/releases/tag/review-36ae4c7)
  (126,239,524 bytes, SHA-256 `53f9eab8…`) and
  [review-32560f1](https://github.com/lyndon-bot/chakra/releases/tag/review-32560f1)
  (126,239,524 bytes, SHA-256 `5cf10e7c3a6ad4651c0efd81acea6562d180aec0fb412dd1e890101dd9d83a75`,
  run `53107502907`); checksum and review-cert verification passed. These pre-release assets
  were built before the post-approval production-card/WebP follow-ups; a fresh review release
  will be produced for the next production candidate.
- **Live review build:** full-app profile build installed on a fresh
  `Pixel_8_API_36_Review` emulator (separate from owner-data API 34); verified avatar idle
  animation (pixel changes between frames), B-017 single detail header, and review-gate exercise
  imagery. Screenshots are local under `private/review/phase9/`.
- **B-017 fix:** develop commits `25adadb`/`5940436`; Tester done; v1.2.1 production release
  `efc2473` published separately as a bugfix (83,948,550 bytes, SHA-256
  `fa50b22b4fef40e9432b83b53a3c39238011f38ca063379ac19fccf36924ddd6`, run `53109029739`) and
  installed over the owner API 34 app with data preserved.
- **Final verification (2027-01-01):** CI workflow `53116536392` succeeded for `9d4bb2a`; test
  declarations 912, analyzer clean, targeted A/B 20/20 (including the new Spanish position/credits
  tests). Final unstable pre-release:
  https://github.com/lyndon-bot/chakra/releases/tag/review-9d4bb2a —
  `zen-monkey-review-profile-9d4bb2a.apk` 99,650,520 bytes, SHA-256
  `62a6d0ce1e2243df6cf18f72692fe4dcb30341e60edf3d55b25538f43b200eb8`. Clean full-app review
  build at `9d4bb2a`: 118,841,468 bytes, SHA-256
  `bce5dc1cd4248880359183ab8c9feb6ab92521bc86a148b0cb0907baabe88e63`, installed on
  emulator-5558 (matches pulled APK hash; cold launch 4,285 ms); idle WebP animation verified
  (pixel changes between captures). Tester PASS stands after the Spanish credit/position-label
  fixes. The owner deferred the F-036 production release to bundle it with F-034/F-027/F-032/F-031.
  A new review build/pre-release will be produced for that bundled release commit; final legal/
  credit wording and deciding whether to remove/retain packaged baseline art remain follow-ups.

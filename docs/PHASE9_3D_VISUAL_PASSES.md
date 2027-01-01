# Phase 9 — 3D Visual-Pass Integration (F-036)

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** integrate the 3D render proposal from `feature/3d-visual-passes`
(`bbb8e90`) and fix the duplicate exercise-detail UI (`B-017`).
**Status:** F-036 proposal assets are **not** approved to replace the accepted SVG/photo
assets. Integration is on `review/3d-visual-passes` behind a staged toggle; the accepted
assets stay in place for side-by-side comparison. Review build/pre-release and Approver/Design
sign-off must happen before any merge that flips the default.

## Scope (F-036)

1. **Avatar raster passes:** staged `stage_N_scene.webp`, `stage_N_figure.webp`,
   `stage_N_front.webp` replace the SVG stack layers in `MonkeyAvatarView` under the staged
   toggle; preserve the hue filter, seeded width/height transforms, five `avatar-layer-*`
   painters, stage `AnimatedSwitcher`, clip radius, and semantics.
2. **Idle flipbook:** 24 transparent frames per stage at ~12 fps; blink on frames 17–18 where
   present, breath cycle and tail phase from the renderer; reduced motion shows static
   `f0000`; code never uses network or new permissions.
3. **Body atlas:** staged body front/back PNGs (587×1137 / 596×1133) and the 21 white-alpha
   `layer_<group>.png` masks replace base/highlight SVG consumption in production coverage,
   exercise detail body maps, muscle-search visuals, and review previews; `lower-back`, `ribs`,
   and `serratus` remain `hasBodyLayer: false` until approved.
4. **Exercise imagery:** stage the 411 512×512 WebP renders separately and map review/gate
   diagram paths to them. Production exercise detail does not currently render RepDB diagrams;
   that (and other accepted SVG-only surfaces such as workout share/room) is a follow-up
   decision, not silently changed here.
5. **Visual QA:** compare staged 3D renders with accepted SVG/photo baselines, preserve keys,
   labels, semantics, reduced-motion behavior, no `INTERNET`, no schema changes.

## Boundaries and gates

- F-036 asset replacement requires Approver + Design sign-off after inspecting the review build
  and unstable pre-release (P-017/P-018/P-019); current accepted assets remain the default on
  `develop`/`main`.
- B-017 is an owner-reported bug; its nested-Scaffold fix and regression test belong to the
  shipped code and are separately verified.
- No production tag/release without explicit owner approval. No new schema, dependencies, or
  permissions for F-036.
- Exercise render caveats from the 3D handoff (pistol-squat generic pose, donkey-calf-raise
  family, squat prop overrides, rollout family, core/abs overlap) are noted for visual review.

## Implementation on `review/3d-visual-passes` (2027-01-01)

- Branch based on `develop` `25adadb` (B-017 fix); merged `feature/3d-visual-passes`
  (`bbb8e90`) to retain the procedural pipeline, render masters, handoff, and brief.
- Staged assets (accepted SVG/photo assets remain in place):
  - `assets/avatars/3d/stage_{1..5}_{scene,figure,front}.webp` — 15 files.
  - `assets/avatars/idle/stage_{1..5}/f0000..f0023.png` + `manifest.json` — 120 frames,
    600×760 RGBA; pubspec declares each stage directory.
  - `assets/taxonomy/3d/body_{front,back}.png` + `layer_<group>.png` — 23 files; 21 masks,
    matching `hasBodyLayer: true`; `lower-back`, `ribs`, `serratus` intentionally absent.
  - `assets/exercises/repdb_3d/*.webp` — 411 files, exact filename parity with
    `assets/exercises/repdb/`.
- Toggle: `kUse3dVisualPasses` in `lib/features/visuals/visual_pass_assets.dart` reads
  `ZEN_3D_VISUAL_PASSES` and defaults to `true` on this review branch. A baseline A/B build uses
  `--dart-define=ZEN_3D_VISUAL_PASSES=false`.
- Code:
  - `monkey_avatar_view.dart`: staged scene/figure/front raster layers; 24-frame idle loop at
    83 ms with 220 ms crossfades; f0000 static under reduced motion; hue fader, seeded
    width/height transforms, clothing painter, five `avatar-layer-*` painters, stage switcher,
    clip radius, and semantics preserved. Timer respects `TickerMode`/offstage and disposes.
  - `visual_pass_assets.dart`: path selectors, `VisualAsset` SVG/raster wrapper, and
    `AvatarStageArt` full-stage stack for share, shared-room, and review previews.
  - Body bases/layers use the staged atlas in avatar coverage, muscle search body map, exercise
    detail affected-muscle map, and review body map, while keeping the `ColorFiltered`/
    `AnimatedOpacity` chain.
  - Review/gate exercise diagrams map to `repdb_3d`; label/credit copy and footer mark the
    renders as staged F-036 proposals while retaining accepted baseline credits. Production
    exercise detail does not currently render RepDB diagrams, so the 3D exercise imagery is
    visible in the review/gate exercise library; wiring diagrams into production detail remains
    a follow-up (not silently added).
  - `workout_share`, `shared_workout_page`, and review stage previews use `AvatarStageArt` so
    accepted stage surfaces show the same staged passes behind the toggle.
- Tests added: `visual_pass_assets_test.dart` (asset inventory, 411-name parity, 21-mask
  contract, PNG sizes, diagram path mapping), `visual_pass_widget_test.dart` (idle cadence and
  reduced-motion f0000), B-017 single-AppBar regression, and reduced-motion test wrappers for
  full-shell tests. No checked-in golden files were found in `test/`; `flutter test
  --update-goldens` therefore had no F-036 baselines to change. Existing tests that counted SVG
  widgets were updated to count the cross-set visual layer.
- Tester independent verification 2027-01-01: **F-036 engineering PASS** and **B-017 PASS**;
  907 full tests passed after the follow-up review-credit/regression-test commit, analyzer clean,
  and targeted A/B tests pass with `ZEN_3D_VISUAL_PASSES=false`. The Tester verified staged
  asset counts/names, no baseline deletions, toggle propagation, idle animation/reduced-motion
  behavior, TickerMode pause/resume, body-map and stage-art wiring, and one Scaffold per detail
  state. Tester did not sign off asset replacement (Approver/Design gate).
- Tester follow-up findings addressed in the final review commit: the production credits page
  now shows a review-only F-036 project-generated-asset disclosure; the review library footer
  retains the full accepted baseline credits (Ryan Graves CC BY 4.0; RepDB credit); gate copy no
  longer calls movement diagrams licensed; tests now explicitly cover TickerMode/offstage pause
  and `AvatarStageArt` raster layers; the stale avatar-view comment was corrected.
- Review build/pre-release (first published pass):
  https://github.com/lyndon-bot/chakra/releases/tag/review-36ae4c7 — unstable pre-release from
  run `53105042250`, asset `zen-monkey-review-profile-36ae4c7.apk` 126,239,524 bytes, SHA-256
  `53f9eab8a91412f5f13050f16d74bfa91942b85f4ce814c4311c6fec10f9dac5`, review signing cert
  `1bdd8891…`. The follow-up docs/copy commit has its own unstable pre-release from the same
  review branch; P-018/P-019 are satisfied by the review workflow run.
- Live review build (P-017): production full-app profile build from this branch installed on a
  fresh `Pixel_8_API_36_Review` emulator (separate from the owner-data API 34 and existing API 36
  AVDs); cold launch ~10 s on the loaded emulator. On-device observations: Home → Monkey avatar
  shows the staged 3D scene/figure/front, seeded scarf, and animating idle frames (two captures
  0.45 s apart differ inside the avatar art); the production exercise detail has one header
  (B-017 verified) after loading; review gate exercise library and detail show staged 3D stage,
  body-map masks, and RepDB_3d exercise diagrams. Screenshots are preserved locally under
  `private/review/phase9/` (local evidence, not committed).
- Still open before merge/production: Approver + Design asset sign-off; final legal/credit wording
  for the 3D renders and any production-surface disclosure; decide whether/when to render RepDB
  technique diagrams on the production ExerciseDetailPage (currently review/gate only); weigh the
  review APK footprint (full profile 171,871,560 bytes; staged assets add ~35 MB; idle PNGs are
  ~28 MB). `develop`/`main` remain unchanged except the separately verified B-017 fix on
  `develop`; the review branch is not merged, and no production release is authorized.

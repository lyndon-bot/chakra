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

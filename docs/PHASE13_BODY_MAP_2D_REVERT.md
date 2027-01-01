# Phase 13 — Shared Body Map 2D Revert

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** "revert the 3d body to a 2d image across the application."
**Status:** implemented on `fix/body-2d-map` and **shipped in the v1.4.0 production release**
on 2027-01-01 (workflow run `53187277329`); see
[PHASE15_V1_4_0_RELEASE_EVIDENCE.md](PHASE15_V1_4_0_RELEASE_EVIDENCE.md).

## Scope

The shared muscle-body map—used by the workout library and body-image search, the exercise
detail affected-muscle map, muscle-progress/coverage views, and review maps—now renders the
accepted **2D SVG body diagram**:

- base bodies: `assets/taxonomy/body_front.svg` and `assets/taxonomy/body_back.svg`;
- group layers: `assets/taxonomy/layer_<group>.svg`.

The rendered 3D body-atlas files were removed from app packaging
(`assets/taxonomy/3d/` and its `pubspec.yaml` entry). Their render masters remain archived under
`art/renders/atlas/` for provenance. The 3D avatar and exercise-technique illustrations are
unchanged, as are the F-036 compile-time toggle behavior for those passes.

Copy in Profile → Sources & licenses and the review-gate exercise library was updated so the
shared body map is described as the accepted 2D SVG baseline while the avatar and technique
illustrations remain 3D. The body-map semantics, keys, color+label rules, 200% text-scale checks,
and highlight behavior are preserved.

## Verification

- `$HOME/fvm/bin/fvm flutter analyze` — no issues.
- Full suite — **995 tests passed**.
- Targeted body/asset/credits tests — **18 passed**: `visual_pass_assets_test`,
  `polished_visual_assets_test`, `body_image_search_widget_test`, `credits_page_test`.
- Updated tests assert that body base/layer display paths are `.svg` regardless of
  `kUse3dVisualPasses`, the app no longer contains `assets/taxonomy/3d`, the 2D layer files exist
  for every `hasBodyLayer` group, the body-map widget renders only SVG layers, and the body atlas
  masters remain under `art/renders/atlas/`.

## Remaining gates

This branch is a post-v1.3.0 candidate only. It has not been merged to `develop`/`main`, versioned,
tagged, or released; any patch release requires explicit owner approval and the normal Tester /
release workflow. The existing v1.3.0 production release remains unchanged. No owner API 34 data
was touched.

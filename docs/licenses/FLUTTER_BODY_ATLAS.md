# flutter_body_atlas artwork — review-build notice

The SVG group thumbnails in `assets/taxonomy/group_*.svg`, the exercise-detail body-map bases
(`assets/taxonomy/body_front.svg`, `body_back.svg`), and the group highlight layers
(`assets/taxonomy/layer_*.svg`) are derived from the anatomical SVG assets shipped with
[`flutter_body_atlas`](https://pub.dev/packages/flutter_body_atlas) `0.2.3`.

## Attribution

- **Artwork:** Ryan Graves
- **Source:** <https://www.figma.com/community/file/1320468164820924031>
- **License:** Creative Commons Attribution 4.0 International (CC BY 4.0)
  <https://creativecommons.org/licenses/by/4.0/>
- **Package:** `flutter_body_atlas` and its `body_atlas` data package
- **Package code:** BSD 3-Clause, Copyright 2026 Kit G.

## Changes for this review build

- Recolored existing SVG muscle paths to highlight canonical group members.
- Left non-highlighted anatomy in the source neutral artwork.
- Added `Atlas pending` labels outside the SVG for groups with no direct layer: `lower-back`,
  `serratus`, and `ribs`.
- Added warm map-only base/highlight layers for the exercise-detail prototype: underlayer and
  muscle fills were recolored to warm neutrals, and each group's highlighted paths were extracted
  as a standalone transparent layer. No anatomical path geometry was added, removed, or edited.
- The group thumbnail and exercise-map layers show group-level anatomy only. A proposed
  63-region visual-ID mapping is in `assets/data/body_region_visual_map.json` (28 mapped /
  35 unresolved, Design review pending); runtime region highlighting remains pending.

## Coverage note

`flutter_body_atlas` 0.2.3 does not expose direct layers for three of the 24 Zen Monkey groups.
Those three taxonomy items show a neutral source body with an explicit pending label. A proposed
63-region visual-ID mapping (28 mapped / 35 unresolved) awaits Design review and runtime wiring.

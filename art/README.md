# Zen Monkey 3D Visual Passes

Industry-standard pre-rendered 3D pipeline for the Zen Monkey avatar and body
visuals. Source scenes are authored procedurally in Blender 4.5 LTS (Python),
rendered with Cycles, and exported as layered WebP/PNG passes that drop into the
existing Flutter compositor (`scene` / `figure` / `front` stack, 600×760).

- No runtime dependencies added to the app; renders are static assets.
- The app stays offline and zero-`INTERNET` (P-001/P-002).
- Work product of `feature/3d-visual-passes`; handoff target is the facelift
  working tree. Not yet Approver-signed — staged for review.

## Layout

```text
art/
├── scripts/
│   ├── zen_render/          # framework package (palette, geometry, monkey, garden, 3D accessories)
│   ├── render_avatar.py     # CLI: stage + pass renderer
│   ├── render_accessories.py# CLI: 3D accessory base/accent layers
│   ├── render_anim_loading2.py # CLI: loading-loop v2 proposal frames
│   └── pack_accessory_webp.py # convert accessory PNG masters to app WebP
├── blend/                   # saved .blend sources per stage (regenerable)
└── renders/                 # PNG masters + WebP deliverables
```

## Usage

```bash
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_avatar.py -- --stage 1 --pass all
```

Outputs land in `art/renders/stage_<N>/`.

For the 3D accessory layers used above the avatar (headband, glasses, blossom
crown, scarf, beads, sash, wristbands):

```bash
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_accessories.py -- --samples 32
python3 art/scripts/pack_accessory_webp.py 92
```

PNG masters land in `art/renders/accessories/`; grayscale WebP app layers land
in `assets/avatars/3d/accessories/`. The original 2D accessory painter remains
as the `kUse3dVisualPasses = false` fallback.

Loading-loop v2 proposal (review branch `review/loading-v2`, companion commit
`ca5183b`):

```bash
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_anim_loading2.py
```

The 48 frames + manifest land in `art/renders/anim/loading_v2/`; the packaged
copy lives at `assets/anim/loading_v2/`. Loading v2 is the default in v1.6.0;
the accepted v1 remains under `art/renders/anim/loading/` and is selected with
`--dart-define=ZEN_LOADING_V2=false` for A/B.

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
│   ├── zen_render/          # framework package (palette, geometry, monkey, garden)
│   └── render_avatar.py     # CLI: stage + pass renderer
├── blend/                   # saved .blend sources per stage (regenerable)
└── renders/                 # PNG masters + WebP deliverables
```

## Usage

```bash
~/tools/blender/blender -b --factory-startup \
  -P art/scripts/render_avatar.py -- --stage 1 --pass all
```

Outputs land in `art/renders/stage_<N>/`.

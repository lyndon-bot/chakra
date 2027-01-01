#!/usr/bin/env python3
"""Render Fivefold Garden avatar passes.

Usage:
  blender -b --factory-startup -P art/scripts/render_avatar.py -- \
      --stage 1 --passes all --scale 1 --formats PNG WEBP

Outputs: art/renders/stage_<N>/<pass>.<ext> plus art/blend/stage_<N>.blend.
"""

from __future__ import annotations

import argparse
import os
import sys

# Make the zen_render package importable when run inside Blender.
_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import build  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--stage", type=int, required=True, choices=sorted(STAGES))
    p.add_argument("--passes", default="all", help="comma list or 'all'")
    p.add_argument("--scale", type=int, default=1, choices=[1, 2], help="2 = 1200x1520 master")
    p.add_argument("--samples", type=int, default=48)
    p.add_argument("--formats", nargs="+", default=["PNG"], choices=["PNG", "WEBP"])
    p.add_argument("--outroot", default=os.path.join(_HERE, "..", "renders"))
    p.add_argument("--blendroot", default=os.path.join(_HERE, "..", "blend"))
    p.add_argument("--save-blend", action="store_true")
    return p.parse_args(argv)


def main() -> None:
    args = parse_args()
    cfg = STAGES[args.stage]
    colls = build.build_scene(cfg)
    scene = bpy.context.scene
    scene.cycles.samples = args.samples
    if args.scale == 2:
        scene.render.resolution_x = 1200
        scene.render.resolution_y = 1520

    outdir = os.path.abspath(os.path.join(args.outroot, f"stage_{args.stage}"))
    os.makedirs(outdir, exist_ok=True)

    passes = build.PASS_NAMES if args.passes == "all" else args.passes.split(",")
    for pass_name in passes:
        for fmt in args.formats:
            ext = "png" if fmt == "PNG" else "webp"
            out_path = os.path.join(outdir, f"{pass_name}.{ext}")
            build.render_pass(colls, pass_name, out_path, fmt=fmt)
            print(f"WROTE {out_path}")

    if args.save_blend:
        blend_path = os.path.abspath(
            os.path.join(args.blendroot, f"stage_{args.stage}.blend")
        )
        build.save_blend(blend_path)
        print(f"WROTE {blend_path}")


main()

#!/usr/bin/env python3
"""Render the idle-animation flipbook for a stage (figure pass only).

Loop: 24 frames — a slow breath (torso swell + head bob), a tail sway, and a
blink on open-eyed stages near the end of the cycle. Frames drop into the
facelift agent's motion system as a crossfade/sequence source.

Usage:
  blender -b --factory-startup -P art/scripts/render_flipbook.py -- --stage 3
"""

from __future__ import annotations

import argparse
import json
import math
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import build  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402

FRAMES = 24
BLINK_FRAMES = {17, 18}  # 2-frame blink near the cycle end


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--stage", type=int, required=True, choices=sorted(STAGES))
    p.add_argument("--frames", type=int, default=FRAMES)
    p.add_argument("--samples", type=int, default=24)
    p.add_argument("--outroot", default=os.path.join(_HERE, "..", "renders"))
    return p.parse_args(argv)


def pose_frame(parts: dict[str, bpy.types.Object], f: int, total: int, blink: bool) -> None:
    t = 2.0 * math.pi * f / total
    breath = math.sin(t)  # -1..1
    swell = 1.0 + 0.018 * breath
    body = parts["CTRL_BODY"]
    body.scale = (1.0 + 0.012 * breath, 1.0 + 0.010 * breath, swell)
    head = parts["CTRL_HEAD"]
    head.location = (0.0, 0.0, 0.022 * breath)
    tail = parts["CTRL_TAIL"]
    tail.rotation_euler = (0.0, 0.0, math.radians(2.5) * math.sin(t + math.pi / 3))

    # Blink: squash the open eye spheres (and highlights) vertically,
    # relative to each sphere's base scale.
    base_scales: dict[str, tuple[float, float, float]] = {}
    for key in ("eye_-1.0", "eye_1.0", "eye_hl_-1.0", "eye_hl_1.0"):
        obj = parts.get(key)
        if obj is None:
            continue
        if key not in base_scales:
            base_scales[key] = tuple(obj.scale)
        s0 = base_scales[key]
        obj.scale = (s0[0], s0[1], s0[2] * 0.12 if blink else s0[2])


def main() -> None:
    args = parse_args()
    cfg = STAGES[args.stage]
    colls = build.build_scene(cfg)
    scene = bpy.context.scene
    scene.cycles.samples = args.samples

    parts = {o.name: o for o in colls["MONKEY"].objects}
    # build_scene parents controls; fetch the empties directly.
    for name in ("CTRL_BODY", "CTRL_HEAD", "CTRL_TAIL"):
        if name not in parts:
            parts[name] = bpy.data.objects[name]

    outdir = os.path.abspath(
        os.path.join(args.outroot, f"stage_{args.stage}", "figure_idle")
    )
    os.makedirs(outdir, exist_ok=True)

    blink_capable = cfg.eyes in ("open", "half")
    for f in range(args.frames):
        blink = blink_capable and f in BLINK_FRAMES
        pose_frame(parts, f, args.frames, blink)
        out = os.path.join(outdir, f"f{f:04d}.png")
        build.render_pass(colls, "figure", out, fmt="PNG")
    manifest = {
        "stage": args.stage,
        "frames": args.frames,
        "size": [600, 760],
        "suggested_fps": 12,
        "loop": True,
        "semantics": {
            "breath_cycle_frames": [0, args.frames - 1],
            "blink_frames": sorted(BLINK_FRAMES) if blink_capable else [],
            "tail_sway_phase_offset": "pi/3",
        },
        "respects_reduced_motion": "show frame f0000 statically",
    }
    with open(os.path.join(outdir, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"WROTE {outdir} ({args.frames} frames + manifest)")


main()

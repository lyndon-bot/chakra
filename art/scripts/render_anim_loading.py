#!/usr/bin/env python3
"""Loading-screen loop: the Still Seed monkey breathes while a lotus blooms
and a halo ring breathes light. Seamless 48-frame loop, RGBA, 512×512.

Usage: blender -b --factory-startup -P art/scripts/render_anim_loading.py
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

from zen_render import anim_common as A  # noqa: E402
from zen_render import garden, monkey  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402

FRAMES = 48


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--frames", type=int, default=FRAMES)
    p.add_argument("--samples", type=int, default=28)
    p.add_argument("--size", type=int, default=512)
    p.add_argument("--outroot", default=os.path.join(_HERE, "..", "renders", "anim"))
    return p.parse_args(argv)


def main() -> None:
    args = parse_args()
    scene = A.reset_scene()
    scene.cycles.samples = args.samples
    scene.render.resolution_x = args.size
    scene.render.resolution_y = args.size

    coll = A.new_collection("LOADING")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=(0.0, 0.0, 2.9), energy=340.0)
    A.ortho_camera(lights, scale=6.2, loc=(0.0, -12.0, 3.0), target=(0.0, 0.0, 2.9))
    A.glow_compositor(scene, threshold=0.8, size=7)

    cfg = STAGES[1]
    spec = monkey.MonkeySpec(
        robe=cfg.robe, robe_deep=cfg.robe_deep, sash=cfg.sash, eyes="closed"
    )
    parts = monkey.build_monkey(coll, spec)

    lotus_objs = garden.build_lotus(
        coll, scale=1.15, petal_color="#E8C9A0", center_color="#F6DFA1",
        center=(0.0, -0.35, 0.30),
    )
    rings = garden.build_halo_rings(coll, 1, center_z=4.6)
    ring_mat = bpy.data.materials["halo_0"]
    ring_em = ring_mat.node_tree.nodes.get("Emission")

    body = parts["CTRL_BODY"]
    head = parts["CTRL_HEAD"]

    petals = [o for o in lotus_objs if o.name.startswith(("lotus_petal", "lotus_proto"))]
    base_tilts = {o.name: o.rotation_euler.x for o in petals}

    outdir = os.path.join(args.outroot, "loading")
    os.makedirs(outdir, exist_ok=True)

    for f in range(args.frames):
        t = 2.0 * math.pi * f / args.frames
        breath = math.sin(t)
        body.scale = (1.0 + 0.010 * breath, 1.0 + 0.008 * breath, 1.0 + 0.016 * breath)
        head.location = (0.0, 0.0, 0.018 * breath)
        # Lotus opens and closes once per loop (slow, eased).
        bloom = A.smooth(0.5 + 0.5 * math.sin(t - math.pi / 2.0))
        for o in petals:
            o.rotation_euler.x = base_tilts[o.name] + (0.5 - bloom) * 0.55
        if ring_em is not None:
            ring_em.inputs["Strength"].default_value = 1.1 + 0.7 * breath
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)

    manifest = {
        "name": "loading_loop",
        "frames": args.frames,
        "size": [args.size, args.size],
        "suggested_fps": 12,
        "loop": True,
        "transparent": True,
        "semantics": {
            "use": "loading screen replacing CircularProgressIndicator",
            "breath_cycle_frames": [0, args.frames - 1],
            "bloom_phase_offset": "-pi/2",
        },
        "respects_reduced_motion": "show f0000 statically",
        "motion_research": "loading cycles 1000-4000ms; this loop is 4000ms at 12fps",
    }
    with open(os.path.join(outdir, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"WROTE {outdir} ({args.frames} frames)")


main()

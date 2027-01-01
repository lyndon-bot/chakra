#!/usr/bin/env python3
"""App-open launch sequence: the Still Seed garden reveals from darkness.

36 frames one-shot @ 12fps (~3s), opaque 600×760 — plays over the loading
screen canvas on every app open (static first frame under reduced motion).

Usage: blender -b --factory-startup -P art/scripts/render_anim_launch.py
"""

from __future__ import annotations

import json
import math
import os
import random
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import anim_common as A  # noqa: E402
from zen_render import garden, materials, monkey, palette  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402

FRAMES = 36


def main() -> None:
    scene = A.reset_scene()
    scene.cycles.samples = 28
    scene.render.resolution_x = 600
    scene.render.resolution_y = 760
    scene.render.film_transparent = False
    scene.render.image_settings.color_mode = "RGB"

    coll = A.new_collection("LAUNCH")
    lights = A.new_collection("LIGHTS")
    key = A.area("key", (-4.5, -6.0, 9.5), (0.0, 0.0, 3.2), 0.0, 5.0, "#FFF3E2", lights)
    fill = A.area("fill", (5.0, -2.5, 4.5), (0.0, 0.0, 3.4), 0.0, 4.0, "#E4ECE6", lights)
    rim = A.area("rim", (2.0, 3.5, 8.0), (0.0, 0.0, 4.2), 0.0, 3.0, "#FFE9C8", lights)
    cam = A.ortho_camera(lights, scale=7.6, loc=(0.0, -12.0, 3.8), target=(0.0, 0.0, 3.8))
    A.glow_compositor(scene, threshold=0.8, size=7)

    cfg = STAGES[1]
    garden.build_backdrop(coll, cfg.bg_bottom, cfg.bg_top, cfg.glow, 0.45)
    garden.build_ground_shadow(coll)
    stars = garden.scatter_stars(coll, 30)
    garden.build_arch(coll, 5, [palette.LEAF_GOLD, "#A08E62"])
    spec = monkey.MonkeySpec(robe=cfg.robe, robe_deep=cfg.robe_deep, sash=cfg.sash, eyes="closed")
    monkey.build_monkey(coll, spec)
    lotus_objs = garden.build_lotus(
        coll, scale=0.9, petal_color="#D8DCC8", center_color="#F6DFA1",
        center=(0.0, -0.35, 0.46),
    )
    rings = garden.build_halo_rings(coll, 1)
    ring_em = bpy.data.materials["halo_0"].node_tree.nodes.get("Emission")
    garden.build_front_frame(coll)

    petals = [o for o in lotus_objs if o.name.startswith(("lotus_petal", "lotus_proto"))]
    base_tilts = {o.name: o.rotation_euler.x for o in petals}

    # Stars stagger their ignition across the first two-thirds.
    rng = random.Random(5)
    star_mats = []
    for st in stars:
        mat = st.data.materials[0]
        star_mats.append((mat.node_tree.nodes.get("Emission"), rng.uniform(0.0, 0.6)))

    outdir = os.path.join(_HERE, "..", "renders", "anim", "launch")
    os.makedirs(outdir, exist_ok=True)

    for f in range(FRAMES):
        t = f / (FRAMES - 1)
        # Global light reveal (ease-out), lights ramp from black.
        k = A.ease_out_cubic(min(t * 1.6, 1.0))
        key.data.energy = 330.0 * k
        fill.data.energy = 150.0 * k
        rim.data.energy = 230.0 * k
        # Lotus opens with a back-eased bloom after the light arrives.
        bloom = A.ease_out_back(max(0.0, (t - 0.22) / 0.6)) if t > 0.22 else 0.0
        for o in petals:
            o.rotation_euler.x = base_tilts[o.name] + (0.5 - min(bloom, 1.0)) * 0.55
        if ring_em is not None:
            ring_em.inputs["Strength"].default_value = 1.6 * A.smooth(min(t * 1.4, 1.0))
        for em, onset in star_mats:
            if em is not None:
                em.inputs["Strength"].default_value = 2.6 * A.smooth(
                    min(max((t - onset) / 0.35, 0.0), 1.0)
                )
        # Gentle push-in.
        cam.data.ortho_scale = 7.6 - 0.35 * A.smooth(t)
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)

    manifest = {
        "name": "app_launch_reveal",
        "frames": FRAMES,
        "size": [600, 760],
        "suggested_fps": 12,
        "loop": False,
        "transparent": False,
        "semantics": {
            "use": "plays on every app open over the loading canvas",
            "lotus_bloom_window": [8, 29],
            "light_ramp": "easeOutCubic over first 60%",
        },
        "respects_reduced_motion": "show the final frame statically",
        "sound_pair": "none (never autoplay on launch per sound manifest)",
    }
    with open(os.path.join(outdir, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"WROTE {outdir} ({FRAMES} frames)")


main()

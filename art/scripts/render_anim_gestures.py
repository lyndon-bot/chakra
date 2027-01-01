#!/usr/bin/env python3
"""Tutorial gesture indicators: tap ripple + swipe trail.

Two seamless loops (16 frames each), RGBA 256×256, gold emission on
transparent — meant for coach-mark overlays in the tutorial flow.

Usage: blender -b --factory-startup -P art/scripts/render_anim_gestures.py
"""

from __future__ import annotations

import json
import math
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import anim_common as A  # noqa: E402
from zen_render import geo, materials, palette  # noqa: E402

FRAMES = 16
SIZE = 256


def setup() -> tuple:
    scene = A.reset_scene()
    scene.cycles.samples = 24
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    coll = A.new_collection("GESTURES")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=(0.0, 0.0, 0.0), energy=160.0)
    A.ortho_camera(lights, scale=2.6, loc=(0.0, -10.0, 0.0), target=(0.0, 0.0, 0.0))
    A.glow_compositor(scene, threshold=0.6, size=6)
    return scene, coll


def render_tap(coll: bpy.types.Collection, outdir: str) -> None:
    gold = materials.emission("tap_gold", palette.HALO_GOLD, strength=2.2)
    ring_mat = materials.emission("tap_ring_mat", palette.HALO_GOLD, strength=2.2)
    ring_em = ring_mat.node_tree.nodes.get("Emission")
    dot = geo.sphere("tap_dot", (0, -0.2, 0), 0.16, gold, coll=coll)
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.62, minor_radius=0.045, major_segments=48, minor_segments=12,
        location=(0, -0.2, 0), rotation=(math.radians(90), 0, 0),
    )
    ring = bpy.context.active_object
    ring.name = "tap_ring"
    ring.data.materials.append(ring_mat)
    geo.move_to_collection(ring, coll)

    os.makedirs(outdir, exist_ok=True)
    for f in range(FRAMES):
        t = f / FRAMES
        # Ring contracts and fades; dot pulses after contact.
        k = A.smooth(t)
        ring.scale = (1.0 + 0.55 * (1.0 - k),) * 3
        # Fade ring in at loop start and out before the seam.
        fade = 0.5 + 0.5 * min(1.0, t * 6.0, max(0.0, (1.0 - t) * 4.0))
        if ring_em is not None:
            ring_em.inputs["Strength"].default_value = 3.4 * fade
        pulse = max(0.0, math.sin(t * 2.0 * math.pi - math.pi / 2.0))
        dot.scale = (0.16 + 0.05 * pulse,) * 3
        bpy.context.scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def render_swipe(coll: bpy.types.Collection, outdir: str) -> None:
    gold = materials.emission("swipe_gold", palette.HALO_GOLD, strength=2.4)
    trails = []
    strengths = [1.0, 0.62, 0.38]
    for i, s in enumerate(strengths):
        mat = materials.emission(f"swipe_{i}", palette.HALO_GOLD, strength=3.2 * s)
        trails.append(geo.sphere(f"swipe_dot_{i}", (0, -0.2, 0), 0.14 - i * 0.03, mat, coll=coll))
    os.makedirs(outdir, exist_ok=True)
    for f in range(FRAMES):
        t = f / FRAMES
        x = -0.95 + 1.9 * A.smooth(t)
        for i, obj in enumerate(trails):
            lag = i * 0.10
            xt = -0.95 + 1.9 * A.smooth(max(0.0, t - lag))
            obj.location = (xt, -0.2, 0.0)
        bpy.context.scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def main() -> None:
    scene, coll = setup()
    outroot = os.path.join(_HERE, "..", "renders", "anim", "gestures")

    # Tap uses its own collection state; rebuild per sequence for isolation.
    tap_dir = os.path.join(outroot, "tap")
    render_tap(coll, tap_dir)
    for o in list(coll.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    swipe_dir = os.path.join(outroot, "swipe")
    render_swipe(coll, swipe_dir)

    for name, frames in (("tap", FRAMES), ("swipe", FRAMES)):
        manifest = {
            "name": f"gesture_{name}",
            "frames": frames,
            "size": [SIZE, SIZE],
            "suggested_fps": 16,
            "loop": True,
            "transparent": True,
            "semantics": {"use": f"tutorial coach-mark '{name}' indicator"},
            "respects_reduced_motion": "show f0000 statically",
        }
        with open(os.path.join(outroot, name, "manifest.json"), "w") as fh:
            json.dump(manifest, fh, indent=2)
    print(f"WROTE {outroot}")


main()

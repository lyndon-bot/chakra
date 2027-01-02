#!/usr/bin/env python3
"""Loading screen loop v2 — research-redesigned.

Design principles applied (see docs/MOTION_SPEC.md §Research):
- Breath is the mechanic: one centered breathing subject (Headspace signature),
  halo ring expands/contracts in sync — the visual metronome.
- Calm over clever: generous negative space, no star clutter, no petals.
- Pure easeInOut breath (never spring — springs feel digital): shaped
  42% inhale / 8% hold / 42% exhale / 8% hold cycle.
- Transparent RGBA so it composites over the app's paper canvas.
- 48 frames @ 12fps = 4s seamless loop; reduced motion shows f0000.

Usage: blender -b --factory-startup -P art/scripts/render_anim_loading2.py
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
from zen_render import geo, materials, monkey, palette  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402

FRAMES = 48


def breath_phase(t: float) -> float:
    """Shaped breath: 42% inhale / 8% hold / 42% exhale / 8% hold → 0..1..0."""
    if t < 0.42:
        return A.smooth(t / 0.42)
    if t < 0.50:
        return 1.0
    if t < 0.92:
        return 1.0 - A.smooth((t - 0.50) / 0.42)
    return 0.0


def main() -> None:
    scene = A.reset_scene()
    scene.cycles.samples = 28
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512

    coll = A.new_collection("LOADING2")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=(0.0, 0.0, 2.9), energy=320.0)
    A.ortho_camera(lights, scale=5.6, loc=(0.0, -12.0, 3.0), target=(0.0, 0.0, 2.9))
    A.glow_compositor(scene, threshold=0.75, size=7)

    cfg = STAGES[1]
    spec = monkey.MonkeySpec(
        robe=cfg.robe, robe_deep=cfg.robe_deep, sash=cfg.sash, eyes="closed"
    )
    parts = monkey.build_monkey(coll, spec)

    # Breathing ring behind the head (single, quiet) + soft center glow.
    rings = []
    bpy.ops.mesh.primitive_torus_add(
        major_radius=1.72, minor_radius=0.04, major_segments=64, minor_segments=12,
        location=(0.0, 0.9, 4.5),
    )
    ring = bpy.context.active_object
    ring.name = "breath_ring"
    ring.rotation_euler = (math.radians(90), 0.0, 0.0)  # face the camera (XZ plane)
    ring_mat = materials.emission("breath_ring", palette.HALO_GOLD, strength=1.4)
    ring.data.materials.append(ring_mat)
    geo.move_to_collection(ring, coll)
    rings.append(ring)
    ring_em = ring_mat.node_tree.nodes.get("Emission")

    # Soft radial glow plate behind everything (reads on light paper canvas).
    # Radial falloff glow (no hard rectangle edge).
    glow_em = materials.radial_shadow("load_glow_em", color_hex="#E2D3A8", max_alpha=0.30)
    mesh = bpy.data.meshes.new("load_glow_mesh")
    r = 2.6
    verts = [(-r, 1.1, 2.9 - r), (r, 1.1, 2.9 - r), (r, 1.1, 2.9 + r), (-r, 1.1, 2.9 + r)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    glow = bpy.data.objects.new("load_glow", mesh)
    coll.objects.link(glow)
    glow.data.materials.append(glow_em)

    # Quiet ground shadow to seat the figure.
    shadow_mat = materials.radial_shadow("load_shadow", "#3A332A", max_alpha=0.22)
    mesh = bpy.data.meshes.new("load_shadow_mesh")
    sx, sz = 1.9, 0.8
    verts = [(-sx, -0.02, 0.55), (sx, -0.02, 0.55), (sx, -0.02, 0.55 + sz), (-sx, -0.02, 0.55 + sz)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    shadow = bpy.data.objects.new("load_shadow", mesh)
    coll.objects.link(shadow)
    shadow.data.materials.append(shadow_mat)

    body = parts["CTRL_BODY"]
    head = parts["CTRL_HEAD"]

    outdir = os.path.join(_HERE, "..", "renders", "anim", "loading_v2")
    os.makedirs(outdir, exist_ok=True)

    for f in range(FRAMES):
        t = f / FRAMES
        b = breath_phase(t)
        # Torso swells with the inhale; head rises a whisper.
        body.scale = (1.0 + 0.014 * b, 1.0 + 0.010 * b, 1.0 + 0.022 * b)
        head.location = (0.0, 0.0, 0.020 * b)
        # The ring breathes wider and brighter on the inhale.
        ring.scale = (1.0 + 0.065 * b,) * 3
        if ring_em is not None:
            ring_em.inputs["Strength"].default_value = 1.1 + 0.8 * b
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)

    manifest = {
        "name": "loading_loop_v2",
        "frames": FRAMES,
        "size": [512, 512],
        "suggested_fps": 12,
        "loop": True,
        "transparent": True,
        "design_principles": {
            "breath_is_the_indicator": "one breathing subject; halo ring in sync",
            "curve": "shaped easeInOut 42/8/42/8; never spring",
            "cycle_seconds": 4.0,
            "calm": "no clutter; generous negative space",
        },
        "semantics": {
            "use": "app-level loads (cold start, profile load) on the paper canvas",
            "pair_with": "skeleton shimmer for in-content card loads",
        },
        "respects_reduced_motion": "show f0000 statically",
        "research": "docs/MOTION_SPEC.md §Research (Headspace breath sphere, NN/G skeleton screens)",
    }
    with open(os.path.join(outdir, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"WROTE {outdir} ({FRAMES} frames)")


main()

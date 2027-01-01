#!/usr/bin/env python3
"""Celebration effects: data-add petal burst + chakra-point ignite.

- burst: 18 frames @ 24fps (~750ms, one-shot) — petals + sparks eject on a
  logged workout/meal/water entry.
- chakra_ignite: 20 frames one-shot (bead ignites with easeOutBack + flash)
  plus a 12-frame idle_glow loop for the scoreboard coin.

Usage: blender -b --factory-startup -P art/scripts/render_anim_burst.py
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
from zen_render import geo, materials, palette  # noqa: E402


def setup(size: int, cam_scale: float, target=(0.0, 0.0, 0.0)) -> tuple:
    scene = A.reset_scene()
    scene.cycles.samples = 24
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    coll = A.new_collection("FX")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=target, energy=180.0)
    A.ortho_camera(lights, scale=cam_scale, loc=(0.0, -10.0, target[2]), target=target)
    A.glow_compositor(scene, threshold=0.6, size=6)
    return scene, coll


# --- Data-add burst ------------------------------------------------------------
def render_burst(outdir: str) -> None:
    size, frames = 512, 18
    scene, coll = setup(size, 2.6, target=(0.0, 0.0, 0.0))
    rng = random.Random(11)
    gold = materials.clay("burst_gold", palette.HALO_GOLD, roughness=0.7,
                          emission_hex=palette.HALO_GOLD, emission_strength=0.6)
    pink = materials.clay("burst_pink", palette.LOTUS_PINK, roughness=0.8,
                          emission_hex=palette.LOTUS_PINK, emission_strength=0.4)
    spark = materials.emission("burst_spark", palette.STAR_WARM, strength=3.0)

    petals = []
    for i in range(10):
        a = 2 * math.pi * i / 10 + rng.uniform(-0.2, 0.2)
        speed = rng.uniform(0.55, 0.95)
        p = geo.leaf(f"burst_petal_{i}", 0.52, 0.22, gold if i % 3 else pink, coll=coll)
        petals.append({
            "obj": p, "dir": (math.sin(a), math.cos(a)),
            "speed": speed, "spin": rng.uniform(-2.5, 2.5),
            "drop": rng.uniform(0.15, 0.35),
        })
    sparks = []
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8 + rng.uniform(-0.25, 0.25)
        radius = rng.uniform(0.06, 0.10)
        sparks.append({
            "obj": geo.sphere(f"burst_spark_{i}", (0, -0.2, 0), radius, spark, coll=coll),
            "dir": (math.sin(a), math.cos(a)),
            "speed": rng.uniform(0.9, 1.5),
            "radius": radius,
        })

    os.makedirs(outdir, exist_ok=True)
    for f in range(frames):
        t = f / (frames - 1)
        out_k = A.ease_out_cubic(min(t * 1.25, 1.0))
        end_k = A.ease_in_cubic(max(0.0, (t - 0.62) / 0.38))
        scale = 1.0 - end_k
        for pet in petals:
            d = pet["speed"] * out_k
            pet["obj"].location = (
                pet["dir"][0] * d,
                -0.25,
                pet["dir"][1] * d - pet["drop"] * t * t,
            )
            pet["obj"].rotation_euler = (0.0, pet["spin"] * t, math.atan2(pet["dir"][0], pet["dir"][1]))
            s = max(0.15, 0.25 + 0.75 * out_k) * max(0.15, scale)
            pet["obj"].scale = (s, s, s)
        for sp in sparks:
            d = sp["speed"] * out_k
            sp["obj"].location = (sp["dir"][0] * d, -0.3, sp["dir"][1] * d - 0.6 * t * t)
            s = max(0.01, sp["radius"] * (1.0 - end_k))
            sp["obj"].scale = (s, s, s)
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)
    return frames, size


# --- Chakra-point ignite --------------------------------------------------------
def render_chakra(outroot: str) -> None:
    size = 256
    scene, coll = setup(size, 2.4, target=(0.0, 0.0, 0.1))
    gold = materials.clay("chakra_bead", "#D8A24E", roughness=0.35, specular=0.6,
                          emission_hex="#C8893A", emission_strength=0.8)
    bead = geo.sphere("chakra_bead", (0, -0.2, 0.1), 0.34, gold, segments=48, rings=32, coll=coll)
    ring_mat = materials.emission("chakra_ring", palette.HALO_GOLD, strength=2.2)
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.52, minor_radius=0.035, major_segments=48, minor_segments=12,
        location=(0, -0.2, 0.1), rotation=(math.radians(90), 0, 0),
    )
    ring = bpy.context.active_object
    ring.name = "chakra_ring"
    ring.data.materials.append(ring_mat)
    geo.move_to_collection(ring, coll)
    flash_mat = bpy.data.materials["chakra_ring"]
    flash_em = flash_mat.node_tree.nodes.get("Emission")

    ignite_dir = os.path.join(outroot, "ignite")
    os.makedirs(ignite_dir, exist_ok=True)
    frames = 20
    for f in range(frames):
        t = f / (frames - 1)
        k = A.ease_out_back(min(t * 1.35, 1.0))
        s = max(0.01, k)
        bead.scale = (0.34 * s,) * 3
        ring.scale = (max(0.01, k * 1.06),) * 3
        flash = 3.2 * math.exp(-t * 4.0) + 1.6
        if flash_em is not None:
            flash_em.inputs["Strength"].default_value = flash
        rise = 0.12 * A.smooth(t)
        bead.location = (0, -0.2, 0.1 + rise)
        ring.location = (0, -0.2, 0.1 + rise)
        scene.render.filepath = os.path.join(ignite_dir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)

    idle_dir = os.path.join(outroot, "idle_glow")
    os.makedirs(idle_dir, exist_ok=True)
    frames = 12
    for f in range(frames):
        t = 2.0 * math.pi * f / frames
        pulse = math.sin(t)
        bead.scale = (0.34 * (1.0 + 0.045 * pulse),) * 3
        if flash_em is not None:
            flash_em.inputs["Strength"].default_value = 1.8 + 0.5 * pulse
        scene.render.filepath = os.path.join(idle_dir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def main() -> None:
    outroot = os.path.join(_HERE, "..", "renders", "anim")
    burst_dir = os.path.join(outroot, "burst")
    frames, size = render_burst(burst_dir)
    with open(os.path.join(burst_dir, "manifest.json"), "w") as fh:
        json.dump({
            "name": "data_add_burst", "frames": frames, "size": [size, size],
            "suggested_fps": 24, "loop": False, "transparent": True,
            "semantics": {
                "use": "celebration overlay when a workout/meal/water/sleep entry is logged",
                "trigger": "on data add; play once over the source control",
            },
            "respects_reduced_motion": "skip; show static confirmation instead",
            "poster_frame": "f0004.png",
            "motion_research": "celebration ~600ms per motion duration scale",
        }, fh, indent=2)

    render_chakra(os.path.join(outroot, "chakra"))
    for name, frames, loop in (("ignite", 20, False), ("idle_glow", 12, True)):
        with open(os.path.join(outroot, "chakra", name, "manifest.json"), "w") as fh:
            json.dump({
                "name": f"chakra_{name}", "frames": frames, "size": [256, 256],
                "suggested_fps": 24, "loop": loop, "transparent": True,
                "semantics": {
                    "use": "chakra point (Zen Coin) generation event"
                    if name == "ignite" else "scoreboard coin idle",
                },
                "respects_reduced_motion": "show f0000 statically" if loop else "skip flash",
            }, fh, indent=2)
    print(f"WROTE {outroot}/burst and {outroot}/chakra")


main()

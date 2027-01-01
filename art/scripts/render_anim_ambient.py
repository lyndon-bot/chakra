#!/usr/bin/env python3
"""Ambient background loops + card shimmer + tab mist wipe.

- far: 48f star-twinkle loop (parallax 0.15)
- mid: 72f drifting petals loop (parallax 0.4)
- near: 72f soft bokeh leaves loop (parallax 0.75)
- shimmer: 24f skeleton-card sweep loop
- wipe: 12f gold mist sweep (one-shot, tab transitions)

Usage: blender -b --factory-startup -P art/scripts/render_anim_ambient.py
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


def setup(size, cam_scale, samples=24):
    scene = A.reset_scene()
    scene.cycles.samples = samples
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    coll = A.new_collection("AMBIENT")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=(0.0, 0.0, 0.0), energy=140.0)
    A.ortho_camera(lights, scale=cam_scale, loc=(0.0, -10.0, 0.0), target=(0.0, 0.0, 0.0))
    A.glow_compositor(scene, threshold=0.6, size=6)
    return scene, coll


def write_manifest(outdir, name, frames, size, loop, parallax, semantics,
                   reduced_motion_rule="hide ambient layers"):
    dimensions = [size, size] if isinstance(size, int) else list(size)
    manifest = {
        "name": name, "frames": frames, "size": dimensions,
        "suggested_fps": 24 if not loop else 12, "loop": loop, "transparent": True,
        "parallax_factor": parallax,
        "semantics": semantics,
        "respects_reduced_motion": reduced_motion_rule,
    }
    with open(os.path.join(outdir, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)


def render_far(outdir) -> None:
    scene, coll = setup(512, 3.0)
    rng = random.Random(21)
    stars = []
    for i in range(26):
        mat = materials.emission(f"far_star_{i}", palette.STAR_WARM if i % 3 else palette.STAR_COOL, strength=2.0)
        o = geo.sphere(f"far_star_{i}", (rng.uniform(-1.4, 1.4), rng.uniform(0.6, 1.6), rng.uniform(-1.4, 1.4)),
                       rng.uniform(0.012, 0.04), mat, segments=12, rings=8, coll=coll)
        em = mat.node_tree.nodes.get("Emission")
        stars.append((em, rng.uniform(0, 2 * math.pi), rng.uniform(0.6, 1.6)))
    os.makedirs(outdir, exist_ok=True)
    for f in range(48):
        t = 2 * math.pi * f / 48
        for em, phase, rate in stars:
            if em is not None:
                em.inputs["Strength"].default_value = 1.4 + 1.3 * math.sin(t * rate + phase)
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def render_mid(outdir) -> None:
    scene, coll = setup(512, 3.2)
    rng = random.Random(33)
    gold = materials.clay("mid_gold", palette.HALO_GOLD, roughness=0.85,
                          emission_hex=palette.HALO_GOLD, emission_strength=0.25)
    pink = materials.clay("mid_pink", palette.LOTUS_PINK, roughness=0.85)
    petals = []
    for i in range(8):
        p = geo.leaf(f"mid_petal_{i}", 0.22, 0.10, gold if i % 3 else pink, coll=coll)
        petals.append({
            "obj": p,
            "x0": rng.uniform(-1.3, 1.3),
            "z0": rng.uniform(-1.5, 1.5),
            "sway": rng.uniform(0.08, 0.2),
            "rate": rng.uniform(0.8, 1.3),
            "fall": rng.uniform(0.35, 0.6),
            "spin": rng.uniform(-1.5, 1.5),
            "y": rng.uniform(0.2, 1.0),
        })
    os.makedirs(outdir, exist_ok=True)
    for f in range(72):
        t = f / 72
        for pet in petals:
            z = ((pet["z0"] - pet["fall"] * t * 2 * math.pi / 2 + 1.6) % 3.2) - 1.6
            x = pet["x0"] + pet["sway"] * math.sin(2 * math.pi * t * pet["rate"] * 2 + pet["z0"] * 7)
            pet["obj"].location = (x, pet["y"], z)
            pet["obj"].rotation_euler = (0.3 * math.sin(2 * math.pi * t + pet["x0"]), 0.2, pet["spin"] * 2 * math.pi * t)
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def render_near(outdir) -> None:
    scene, coll = setup(512, 3.4)
    scene.render.image_settings.color_mode = "RGBA"
    rng = random.Random(44)
    gold = materials.clay("near_gold", palette.HALO_GOLD, roughness=0.9,
                          emission_hex=palette.HALO_GOLD, emission_strength=0.18)
    green = materials.clay("near_green", palette.LEAF_GREEN, roughness=0.9)
    leaves = []
    for i in range(4):
        side = -1 if i % 2 == 0 else 1
        lf = geo.leaf(f"near_leaf_{i}", 0.85, 0.38, gold if i % 2 else green, curl=0.4, coll=coll)
        leaves.append({
            "obj": lf,
            "x0": side * rng.uniform(0.9, 1.35),
            "z0": rng.uniform(-1.0, 1.2),
            "sway": rng.uniform(0.12, 0.25),
            "rate": rng.uniform(0.5, 0.9),
            "phase": rng.uniform(0, 2 * math.pi),
            "y": rng.uniform(-0.6, 0.0),
        })
    os.makedirs(outdir, exist_ok=True)
    for f in range(72):
        t = 2 * math.pi * f / 72
        for leaf in leaves:
            x = leaf["x0"] + leaf["sway"] * math.sin(t * leaf["rate"] + leaf["phase"])
            z = leaf["z0"] + 0.3 * math.sin(t * leaf["rate"] * 0.7 + leaf["phase"] * 2)
            leaf["obj"].location = (x, leaf["y"], z)
            leaf["obj"].rotation_euler = (0.4 * math.sin(t * leaf["rate"] + 1), 0.0,
                                          leaf["x0"] * 0.4 + 0.3 * math.sin(t * 0.5 + leaf["phase"]))
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def render_shimmer(outdir) -> None:
    size = (512, 320)
    scene = A.reset_scene()
    scene.cycles.samples = 20
    scene.render.resolution_x, scene.render.resolution_y = size
    coll = A.new_collection("SHIMMER")
    lights = A.new_collection("LIGHTS")
    A.studio(lights, target=(0.0, 0.0, 0.0), energy=120.0)
    A.ortho_camera(lights, scale=3.6, loc=(0.0, -10.0, 0.0), target=(0.0, 0.0, 0.0))

    card_mat = materials.clay("skeleton_card", "#EDE5D4", roughness=0.95, specular=0.08)
    line_mat = materials.clay("skeleton_line", "#D8CDB6", roughness=0.95, specular=0.05)
    # Card body.
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.35, 0))
    card = bpy.context.active_object
    card.name = "skeleton_card"
    card.scale = (1.45, 0.06, 0.9)
    card.data.materials.append(card_mat)
    geo.move_to_collection(card, coll)
    # Placeholder blocks: image square + two text lines.
    placeholders = [
        ((-0.85, 0.22, 0.28), (0.42, 0.10, 0.42)),
        ((0.35, 0.22, 0.52), (0.75, 0.09, 0.10)),
        ((0.15, 0.22, 0.20), (0.95, 0.09, 0.10)),
    ]
    for i, (loc, sc) in enumerate(placeholders):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
        b = bpy.context.active_object
        b.name = f"skeleton_block_{i}"
        b.scale = sc
        b.data.materials.append(line_mat)
        geo.move_to_collection(b, coll)
    # Sweep band: emissive soft slab moving left→right.
    band_mat = materials.emission("shimmer_band", "#FFF8E8", strength=1.6, alpha=0.35)
    band = geo.sphere("shimmer_band", (0, 0.1, 0), (0.35, 0.02, 1.1), band_mat, segments=32, rings=24, coll=coll)
    os.makedirs(outdir, exist_ok=True)
    for f in range(24):
        t = f / 24
        band.location = (-1.9 + 3.8 * A.smooth(t), 0.1, 0)
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def render_wipe(outdir) -> None:
    scene, coll = setup(512, 3.0)
    mist = materials.emission("wipe_mist", palette.HALO_GOLD, strength=1.2, alpha=0.28)
    puffs = []
    for i, (dx, dz, s) in enumerate(((0.0, 0.0, 1.0), (0.3, 0.5, 0.7), (-0.2, -0.45, 0.8), (0.1, -0.1, 0.55))):
        o = geo.sphere(f"wipe_puff_{i}", (dx, -0.3, dz), (0.55 * s, 0.35, 0.5 * s), mist, coll=coll)
        puffs.append((o, dx))
    os.makedirs(outdir, exist_ok=True)
    for f in range(12):
        t = f / 11
        k = A.smooth(t)
        alpha_env = math.sin(math.pi * t) ** 0.6
        for obj, dx in puffs:
            obj.location = (-2.6 + 5.4 * k + dx * (1 - 0.3 * k), -0.3, obj.location.z)
        mist.node_tree.nodes.get("Emission").inputs["Strength"].default_value = 1.4 * alpha_env
        scene.render.filepath = os.path.join(outdir, f"f{f:04d}.png")
        bpy.ops.render.render(write_still=True)


def main() -> None:
    root = os.path.join(_HERE, "..", "renders", "anim")
    render_far(os.path.join(root, "ambient", "far"))
    write_manifest(os.path.join(root, "ambient", "far"), "ambient_far_stars", 48, 512, True, 0.15,
                   {"use": "deepest scroll layer; star twinkle", "opacity": 0.5})
    render_mid(os.path.join(root, "ambient", "mid"))
    write_manifest(os.path.join(root, "ambient", "mid"), "ambient_mid_petals", 72, 512, True, 0.4,
                   {"use": "mid scroll layer; drifting petals", "opacity": 0.35})
    render_near(os.path.join(root, "ambient", "near"))
    write_manifest(os.path.join(root, "ambient", "near"), "ambient_near_leaves", 72, 512, True, 0.75,
                   {"use": "nearest scroll layer; soft leaf silhouettes", "opacity": 0.22})
    render_shimmer(os.path.join(root, "card_shimmer"))
    write_manifest(os.path.join(root, "card_shimmer"), "card_skeleton_shimmer", 24, (512, 320), True, None,
                   {"use": "skeleton state for loading cards", "static_fallback": "f0000.png"},
                   reduced_motion_rule="show f0000 statically")
    render_wipe(os.path.join(root, "tab_wipe"))
    write_manifest(os.path.join(root, "tab_wipe"), "tab_mist_wipe", 12, 512, False, None,
                   {"use": "overlay during the 300ms tab crossfade", "sound_pair": "tab_swipe.wav"},
                   reduced_motion_rule="skip the wipe; use the instant reduced-motion crossfade")
    print(f"WROTE ambient set")


main()

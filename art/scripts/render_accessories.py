#!/usr/bin/env python3
"""Render the 3D monkey accessory layers.

Usage:
  blender -b --factory-startup -P art/scripts/render_accessories.py -- \
      --samples 32 [--only headband,glasses]

Outputs transparent 600x760 PNG masters under art/renders/accessories/.
The Flutter app tints these neutral shaded layers per seed, so the same
accessory geometry is reused across all five stages. The approved 2D overlays
remain recoverable in app history; this script only adds 3D pass assets.
"""

from __future__ import annotations

import argparse
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import accessories, build  # noqa: E402
from zen_render.stages import STAGES  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument(
        "--only",
        default="",
        help="comma list of accessory kinds; default renders all",
    )
    p.add_argument("--samples", type=int, default=32)
    p.add_argument(
        "--outroot", default=os.path.join(_HERE, "..", "renders", "accessories")
    )
    return p.parse_args(argv)


def _new_collection(name: str) -> bpy.types.Collection:
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


def _remove_collection(coll: bpy.types.Collection) -> None:
    for obj in list(coll.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(coll)


def _render_layer(
    scene: bpy.types.Scene,
    visible: bpy.types.Collection,
    hidden: bpy.types.Collection,
    out_path: str,
) -> None:
    visible.hide_render = False
    hidden.hide_render = True
    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print(f"WROTE {out_path}")


def main() -> None:
    args = parse_args()
    requested = (
        [part.strip() for part in args.only.split(",") if part.strip()]
        if args.only
        else list(accessories.ACCESSORY_KINDS)
    )
    unknown = sorted(set(requested) - set(accessories.ACCESSORY_KINDS))
    if unknown:
        raise SystemExit(f"Unknown accessory kinds: {unknown}")

    colls = build.build_scene(STAGES[3])
    scene = bpy.context.scene
    scene.cycles.samples = args.samples
    scene.render.resolution_x = 600
    scene.render.resolution_y = 760
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.use_compositing = False
    scene.render.use_file_extension = True
    scene.view_settings.exposure = 0.0

    # Neutralize the stage lighting so the master layers are value-only and
    # can be tinted reliably by Flutter's color filters.
    for light in bpy.data.lights:
        light.color = (1.0, 1.0, 1.0)
    world = scene.world
    if world is not None and world.use_nodes:
        bg = world.node_tree.nodes.get("Background")
        if bg is not None:
            bg.inputs[0].default_value = (0.18, 0.18, 0.18, 1.0)
            bg.inputs[1].default_value = 0.5

    # Hide the stage pass collections; lights/camera stay live.
    for coll in colls.values():
        coll.hide_render = True

    mats = accessories.accessory_materials()
    outdir = os.path.abspath(args.outroot)
    os.makedirs(outdir, exist_ok=True)

    for kind in requested:
        base = _new_collection(f"ACCESSORY_BASE_{kind}")
        accent = _new_collection(f"ACCESSORY_ACCENT_{kind}")
        accessories.build_accessory(kind, base, accent, mats)
        if base.objects:
            _render_layer(scene, base, accent, os.path.join(outdir, f"{kind}.png"))
        if accent.objects:
            _render_layer(
                scene, accent, base, os.path.join(outdir, f"{kind}_accent.png")
            )
        _remove_collection(base)
        _remove_collection(accent)


main()

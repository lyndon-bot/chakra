#!/usr/bin/env python3
"""Render the 3D body atlas: warm mannequin bases + per-group mask passes.

Outputs (art/renders/atlas/):
  body_front.png / body_back.png          — shaded base bodies
  masks/<group>.png                       — white alpha masks for srcIn tinting

Matches the app's accepted canvas sizes (587×1137 front, 596×1133 back).

Usage:
  blender -b --factory-startup -P art/scripts/render_body_atlas.py
"""

from __future__ import annotations

import argparse
import math
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import body, materials, palette  # noqa: E402

VIEWS = {
    "front": {"size": (587, 1137), "cam_y": -16.0, "rot": (90.0, 0.0), "groups": body.FRONT_GROUPS},
    "back": {"size": (596, 1133), "cam_y": 16.0, "rot": (90.0, 180.0), "groups": body.BACK_GROUPS},
}


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--samples", type=int, default=32)
    p.add_argument("--scale", type=int, default=1, choices=[1, 2])
    p.add_argument("--outroot", default=os.path.join(_HERE, "..", "renders", "atlas"))
    p.add_argument("--only", default="", help="comma list of groups; empty = all")
    return p.parse_args(argv)


def _point(obj: bpy.types.Object, target) -> None:
    from mathutils import Vector

    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def _area(name, loc, target, energy, size, color, coll):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.size = size
    data.color = palette.srgb(color)
    obj = bpy.data.objects.new(name, data)
    coll.objects.link(obj)
    obj.location = loc
    _point(obj, target)
    return obj


def main() -> None:
    args = parse_args()
    scene = bpy.context.scene
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    coll = bpy.data.collections.new("BODY")
    scene.collection.children.link(coll)
    light_coll = bpy.data.collections.new("LIGHTS")
    scene.collection.children.link(light_coll)

    objs = body.build_mannequin(coll)

    # Studio lighting.
    _area("key", (-5, -7, 12), (0, 0, 5), 500, 5.0, "#FFF3E2", light_coll)
    _area("fill", (5, -4, 6), (0, 0, 5.5), 220, 4.0, "#E4ECE6", light_coll)
    _area("rim", (2, 5, 10), (0, 0, 6), 380, 3.0, "#FFE8C8", light_coll)

    world = bpy.data.worlds.new("atlas_world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = palette.linear("#EFEAE0")
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.5
    scene.world = world

    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.use_nodes = False

    cam_data = bpy.data.cameras.new("atlas_cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 11.37
    cam = bpy.data.objects.new("atlas_cam", cam_data)
    light_coll.objects.link(cam)
    scene.camera = cam

    outroot = os.path.abspath(args.outroot)
    mask_dir = os.path.join(outroot, "masks")
    os.makedirs(mask_dir, exist_ok=True)

    only = set(args.only.split(",")) if args.only else None
    mask_mat = materials.emission("mask_white", body.MASK_WHITE, strength=1.0)

    for view_name, view in VIEWS.items():
        w, h = view["size"]
        scene.render.resolution_x = w * args.scale
        scene.render.resolution_y = h * args.scale
        cam.location = (0.0, view["cam_y"], 5.68)
        cam.rotation_euler = (
            math.radians(view["rot"][0]),
            0.0,
            math.radians(view["rot"][1]),
        )

        # Base render.
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA"
        scene.render.filepath = os.path.join(outroot, f"body_{view_name}.png")
        for obj in coll.objects:
            obj.hide_render = False
        bpy.ops.render.render(write_still=True)
        print(f"WROTE body_{view_name}.png")

        # Mask passes: only the target group's bulges, re-materialized white.
        for group in view["groups"]:
            if only and group not in only:
                continue
            targets = set(body.group_objects(objs, group))
            if not targets:
                continue
            swapped = []
            for obj in coll.objects:
                if obj.type != "MESH":
                    continue
                if obj in targets:
                    obj.hide_render = False
                    swapped.append((obj, list(obj.data.materials)))
                    obj.data.materials.clear()
                    obj.data.materials.append(mask_mat)
                else:
                    obj.hide_render = True
            scene.render.filepath = os.path.join(mask_dir, f"{group}.png")
            bpy.ops.render.render(write_still=True)
            print(f"WROTE masks/{group}.png")
            for obj, mats in swapped:
                obj.data.materials.clear()
                for m in mats:
                    obj.data.materials.append(m)


main()

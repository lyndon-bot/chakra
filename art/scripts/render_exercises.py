#!/usr/bin/env python3
"""Render exercise start/peak imagery: posed mannequin + props per family.

Maps every imaged exercise slug in assets/exercises/repdb/ to a pose family
and renders 512×512 start and peak frames.

Usage:
  blender -b --factory-startup -P art/scripts/render_exercises.py -- \
      --samples 24 --only ab-wheel-rollout,barbell-curl
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, _HERE)

import bpy  # noqa: E402

from zen_render import body, materials, palette, poses, props  # noqa: E402

# --- Slug → family mapping ----------------------------------------------------
FAM_PATTERNS: list[tuple[str, str]] = [
    ("bench_press", r"bench-press|incline-bench|decline|chest-press|floor-press|incline-db-press|svend-press"),
    ("squat", r"squat|hack-|leg-press|thruster"),
    ("deadlift_hinge", r"deadlift|good-morning|romanian|rdl|rack-pull"),
    ("overhead_press", r"shoulder-press|military|arnold|push-press|overhead-press|\bohp\b|split-jerk"),
    ("row", r"row|pullover|face-pull|bench-pull"),
    ("pull_up", r"pull-up|chin-up|lat-pull|pulldown|muscle-up|rope-climb"),
    ("curl", r"curl"),
    ("triceps", r"tricep|pushdown|skull-?crusher|dips"),
    ("lateral_raise", r"lateral|front-raise|upright-row|shrug"),
    ("fly", r"fly|crossover|pec-deck|band-pull-apart"),
    ("lunge", r"lunge|step-up|split-squat|box-jump"),
    ("leg_machine", r"leg-curl|leg-extension|calf-raise|hip-adduction"),
    ("calf_raise", r"seated-calf|standing-calf"),
    ("rollout", r"ab-wheel-rollout|ab-rollout"),
    ("crunch", r"crunch|sit-up|ab-wheel|plank|leg-raise|russian-twist|mountain-climber|dead-bug|heel-touches|flutter-kicks|scissor-kicks|cocoon|bench-leg-pull-in|hanging-knee-raise|hanging-pike|inchworm"),
    ("hip_thrust", r"glute-bridge|hip-thrust|donkey|kickback"),
    ("push_up", r"push-up|pushup|burpee"),
    ("swing", r"swing|snatch|clean|kettlebell|medicine-ball-slam"),
    ("wrist_grip", r"wrist|grip|farmer|plate-pinch"),
    ("childs_pose", r"childs-pose|cat-stretch|superman|cobra|worlds-greatest-stretch"),
    ("seated_twist", r"seated-spinal-twist"),
    ("standing_stretch", r"neck-side-stretch|dumbbell-side-bend|jumping-jacks|high-knees|sled-push"),
    ("cardio", r"air-bike|cycling|elliptical|treadmill"),
]


def slug_family(slug: str) -> str:
    for fam, pat in FAM_PATTERNS:
        if re.search(pat, slug):
            return fam
    return "standing_stretch"


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--samples", type=int, default=24)
    p.add_argument("--only", default="", help="comma list of slugs; empty = all")
    p.add_argument("--outroot", default=os.path.join(_HERE, "..", "renders", "exercises"))
    p.add_argument("--repdb", default=os.path.join(_HERE, "..", "..", "assets", "exercises", "repdb"))
    p.add_argument("--definition", type=float, default=1.0,
                   help="muscle bulge scale: 1.0 full, ~0.6 subtle, 0 hides")
    return p.parse_args(argv)


def _point(obj, target) -> None:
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


def apply_pose(objs, pose: dict) -> None:
    # Reset every joint empty.
    for e in objs.values():
        if isinstance(e, bpy.types.Object) and e.type == "EMPTY":
            e.rotation_euler = (0.0, 0.0, 0.0)
    if "__pelvis_loc__" in pose:
        objs["pelvis"].location = pose["__pelvis_loc__"]
    else:
        objs["pelvis"].location = (0.0, 0.0, 5.5)
    for joint, (rx, ry, rz) in pose.items():
        if joint.startswith("__"):
            continue
        e = objs.get(joint)
        if e is None or e.type != "EMPTY":
            continue
        e.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))


def build_props(coll, kind: str | None, bench: bool, objs) -> list:
    made = []
    if bench or kind == "bench_seat":
        made.append(props.bench(coll))
    if kind == "barbell":
        bar = props.barbell(coll)
        props.place_between_wrists(bar, objs["wrist_L"], objs["wrist_R"])
        made.append(bar)
    elif kind == "barbell_back":
        bar = props.barbell(coll)
        # Rest the bar on the upper back, tracking the chest joint's height.
        bpy.context.view_layer.update()
        c = objs["chest"].matrix_world.translation
        bar.location = (c.x, c.y + 0.30, c.z + 0.95)
        made.append(bar)
    elif kind == "dumbbells":
        for side in ("wrist_L", "wrist_R"):
            db = props.dumbbell(coll)
            props.place_at_wrist(db, objs[side])
            made.append(db)
    elif kind == "kettlebell":
        kb = props.kettlebell(coll)
        bpy.context.view_layer.update()
        mid = (objs["wrist_L"].matrix_world.translation + objs["wrist_R"].matrix_world.translation) / 2.0
        kb.location = (mid.x, mid.y, mid.z - 0.3)
        made.append(kb)
    elif kind == "ab_wheel":
        wheel = props.ab_wheel(coll)
        bpy.context.view_layer.update()
        mid = (objs["wrist_L"].matrix_world.translation + objs["wrist_R"].matrix_world.translation) / 2.0
        wheel.location = (mid.x, mid.y, 0.16)
        made.append(wheel)
    elif kind == "pullup_frame":
        made.append(props.pullup_frame(coll))
    elif kind == "cable":
        made.append(props.cable_column(coll))
    return made


def main() -> None:
    args = parse_args()
    repdb = os.path.abspath(args.repdb)
    files = [f for f in os.listdir(repdb) if f.endswith(".webp")]
    suffix: dict[str, str] = {}
    for f in files:
        stem = f[: -len(".webp")]
        slug, _, phase = stem.rpartition("-")
        suffix.setdefault(slug, phase if phase in ("start", "peak", "main") else "start")
        if phase == "peak":
            suffix[slug] = "peak"
    slugs = sorted(suffix)
    if args.only:
        wanted = set(args.only.split(","))
        slugs = [s for s in slugs if s in wanted]

    scene = bpy.context.scene
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    coll = bpy.data.collections.new("BODY")
    scene.collection.children.link(coll)
    prop_coll = bpy.data.collections.new("PROPS")
    scene.collection.children.link(prop_coll)
    light_coll = bpy.data.collections.new("LIGHTS")
    scene.collection.children.link(light_coll)

    objs = body.build_mannequin(coll, definition=args.definition)

    _area("key", (-5, -7, 12), (0, 0, 5), 500, 5.0, "#FFF3E2", light_coll)
    _area("fill", (5, -4, 6), (0, 0, 5.5), 220, 4.0, "#E4ECE6", light_coll)
    _area("rim", (2, 5, 10), (0, 0, 6), 380, 3.0, "#FFE8C8", light_coll)

    # Warm paper backdrop (vertical) + horizontal floor for contact grounding.
    back_mat = materials.gradient_backdrop(
        "backdrop", "#DFD6C2", "#F2ECDD", "#FFFFFF", glow_strength=0.4,
        glow_center=(0.5, 0.42), glow_radius=0.65,
    )
    mesh = bpy.data.meshes.new("backdrop_mesh")
    verts = [(-9, 6, -0.5), (9, 6, -0.5), (9, 6, 14), (-9, 6, 14)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    backdrop = bpy.data.objects.new("backdrop", mesh)
    light_coll.objects.link(backdrop)
    backdrop.data.materials.append(back_mat)

    floor_mat = materials.clay("floor", "#D8CDB6", roughness=0.95, specular=0.1)
    mesh = bpy.data.meshes.new("floor_mesh")
    verts = [(-9, -4, 0), (9, -4, 0), (9, 6.2, 0), (-9, 6.2, 0)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    floor = bpy.data.objects.new("floor", mesh)
    light_coll.objects.link(floor)
    floor.data.materials.append(floor_mat)

    shadow_mat = materials.radial_shadow("contact_shadow", "#4A4034", max_alpha=0.3)
    mesh = bpy.data.meshes.new("shadow_mesh")
    sx, sy = 2.6, 2.0
    verts = [(-sx, -sy, 0.02), (sx, -sy, 0.02), (sx, sy, 0.02), (-sx, sy, 0.02)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    shadow = bpy.data.objects.new("contact_shadow", mesh)
    light_coll.objects.link(shadow)
    shadow.data.materials.append(shadow_mat)

    world = bpy.data.worlds.new("ex_world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = palette.linear("#EDE6D6")
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    scene.world = world

    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "WEBP"
    scene.render.image_settings.quality = 90
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.use_nodes = False

    cam_data = bpy.data.cameras.new("ex_cam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("ex_cam", cam_data)
    light_coll.objects.link(cam)
    scene.camera = cam

    outroot = os.path.abspath(args.outroot)
    os.makedirs(outroot, exist_ok=True)
    mapping: dict[str, str] = {}
    PROP_OVERRIDE = {
        "ab-wheel-rollout": "ab_wheel", "barbell-ab-rollout": "barbell",
        "bodyweight-squat": None, "jump-squat": None, "pistol-squat": None,
        "sissy-squat": None, "goblet-squat": "kettlebell", "db-squat": "dumbbells",
        "dumbbell-split-squat": "dumbbells", "kettlebell-pistol-squat": "kettlebell",
    }

    for slug in slugs:
        fam_name = slug_family(slug)
        fam = poses.FAMILIES[fam_name]
        mapping[slug] = fam_name
        cam_data.ortho_scale = fam["scale"]
        yaw = math.radians(fam["yaw"])
        dist = 16.0
        # Orbit the target and aim at it; slight downward pitch grounds the floor.
        pitch = math.radians(fam.get("pitch", 10.0))
        cam.location = (
            dist * math.sin(yaw) * math.cos(pitch),
            -dist * math.cos(yaw) * math.cos(pitch),
            fam["cam_z"] + dist * math.sin(pitch),
        )
        _point(cam, (0.0, 0.0, fam["cam_z"]))

        phases = ["main"] if suffix.get(slug) == "main" else ["start", "peak"]
        for phase in phases:
            pose_key = "peak" if phase == "main" else phase
            apply_pose(objs, fam[pose_key])
            # Rebuild props per phase (positions depend on pose).
            for o in list(prop_coll.objects):
                bpy.data.objects.remove(o, do_unlink=True)
            build_props(prop_coll, PROP_OVERRIDE.get(slug, fam.get("prop")), bool(fam.get("bench")), objs)
            bpy.context.view_layer.update()
            scene.render.filepath = os.path.join(outroot, f"{slug}-{phase}.webp")
            bpy.ops.render.render(write_still=True)
        print(f"WROTE {slug} [{fam_name}]")

    with open(os.path.join(outroot, "family_map.json"), "w") as fh:
        json.dump(mapping, fh, indent=1, sort_keys=True)
    print(f"DONE {len(slugs)} exercises → {outroot}")


main()

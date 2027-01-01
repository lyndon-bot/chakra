"""Equipment props: barbell, dumbbells, bench, pull-up bar, ball, wheel.

Props that are "held" auto-place from the mannequin's wrist world positions so
any pose table drives them without manual coordinates.
"""

from __future__ import annotations

import bpy
from mathutils import Vector

from . import geo, materials


def _steel(name: str = "steel") -> bpy.types.Material:
    return materials.clay(name, "#8A93A0", roughness=0.4, specular=0.7)


def _dark(name: str = "dark_grip") -> bpy.types.Material:
    return materials.clay(name, "#3E4450", roughness=0.8, specular=0.3)


def _wood(name: str = "warm_pad") -> bpy.types.Material:
    return materials.clay(name, "#B08D64", roughness=0.85, specular=0.25)


def _plate_mat() -> bpy.types.Material:
    return materials.clay("plate", "#5A6472", roughness=0.6, specular=0.4)


def barbell(coll: bpy.types.Collection, length: float = 3.4) -> bpy.types.Object:
    """Bar along local X with plate discs near each end; origin at center."""
    root = bpy.data.objects.new("PROP_barbell", None)
    coll.objects.link(root)
    bar = geo.sphere("bar_bar", (0, 0, 0), (length / 2, 0.045, 0.045), _steel(), coll=coll)
    bar.parent = root
    for sx in (-1.0, 1.0):
        for i, r in enumerate((0.34, 0.28)):
            plate = geo.sphere(
                f"bar_plate_{sx}_{i}", (sx * (length / 2 - 0.12 - i * 0.13), 0, 0),
                (0.09, r, r), _plate_mat(), coll=coll,
            )
            plate.rotation_euler = (0.0, 1.5708, 0.0)
            plate.parent = root
            plate.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def dumbbell(coll: bpy.types.Collection) -> bpy.types.Object:
    root = bpy.data.objects.new("PROP_dumbbell", None)
    coll.objects.link(root)
    bar = geo.sphere("db_bar", (0, 0, 0), (0.28, 0.05, 0.05), _steel(), coll=coll)
    bar.parent = root
    for sx in (-1.0, 1.0):
        head = geo.sphere(f"db_head_{sx}", (sx * 0.26, 0, 0), (0.13, 0.13, 0.13), _plate_mat(), coll=coll)
        head.parent = root
        head.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def kettlebell(coll: bpy.types.Collection) -> bpy.types.Object:
    root = bpy.data.objects.new("PROP_kettlebell", None)
    coll.objects.link(root)
    body_ = geo.sphere("kb_body", (0, 0, 0), (0.22, 0.2, 0.24), _dark(), coll=coll)
    body_.parent = root
    handle = geo.arc("kb_handle", (0, 0, 0.16), 0.16, 0.0, 3.1416, 0.045, _dark(), plane="XZ", coll=coll)
    handle.parent = root
    handle.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def bench(coll: bpy.types.Collection, incline: bool = False) -> bpy.types.Object:
    """Flat/incline bench at sitting height 0.85, pad along Y."""
    root = bpy.data.objects.new("PROP_bench", None)
    coll.objects.link(root)
    pad = geo.sphere("bench_pad", (0, 0, 0.82), (0.42, 1.15, 0.10), _wood(), coll=coll)
    pad.parent = root
    leg1 = geo.sphere("bench_leg_a", (0, 0.75, 0.4), (0.07, 0.07, 0.42), _dark(), coll=coll)
    leg2 = geo.sphere("bench_leg_b", (0, -0.75, 0.4), (0.07, 0.07, 0.42), _dark(), coll=coll)
    for o in (pad, leg1, leg2):
        o.parent = root
        o.matrix_parent_inverse = root.matrix_world.inverted()
    if incline:
        back = geo.sphere("bench_back", (0, 1.15, 1.35), (0.40, 0.75, 0.09), _wood(), coll=coll)
        back.rotation_euler = (0.9, 0, 0)
        back.parent = root
        back.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def pullup_frame(coll: bpy.types.Collection, height: float = 9.4) -> bpy.types.Object:
    root = bpy.data.objects.new("PROP_pullup", None)
    coll.objects.link(root)
    bar = geo.sphere("pu_bar", (0, 0, height), (1.3, 0.075, 0.075), _steel(), coll=coll)
    post_l = geo.sphere("pu_post_l", (-1.25, 0, height / 2), (0.09, 0.09, height / 2), _dark(), coll=coll)
    post_r = geo.sphere("pu_post_r", (1.25, 0, height / 2), (0.09, 0.09, height / 2), _dark(), coll=coll)
    for o in (bar, post_l, post_r):
        o.parent = root
        o.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def exercise_ball(coll: bpy.types.Collection, loc=(0, 0, 0.85)) -> bpy.types.Object:
    return geo.sphere("PROP_ball", loc, 0.85, materials.clay("ball", "#A8BCC0", roughness=0.6, specular=0.4), coll=coll)


def ab_wheel(coll: bpy.types.Collection, loc=(0, 0, 0.16)) -> bpy.types.Object:
    root = bpy.data.objects.new("PROP_abwheel", None)
    root.location = loc
    coll.objects.link(root)
    wheel = geo.sphere("aw_wheel", (0, 0, 0), (0.05, 0.16, 0.16), _dark(), coll=coll)
    axle = geo.sphere("aw_axle", (0, 0, 0), (0.30, 0.03, 0.03), _steel(), coll=coll)
    for o in (wheel, axle):
        o.parent = root
        o.matrix_parent_inverse = root.matrix_world.inverted()
    return root


def cable_column(coll: bpy.types.Collection, height: float = 9.0) -> bpy.types.Object:
    col = geo.sphere("PROP_cable", (0, 1.1, height / 2), (0.12, 0.12, height / 2), _dark(), coll=coll)
    return col


def place_between_wrists(
    prop: bpy.types.Object,
    wrist_l: bpy.types.Object,
    wrist_r: bpy.types.Object,
    grip_offset: float = 0.0,
) -> None:
    """Position/orient a bar prop along the line between both wrists."""
    bpy.context.view_layer.update()
    a = wrist_l.matrix_world.translation
    b = wrist_r.matrix_world.translation
    mid = (a + b) / 2.0
    direction = b - a
    prop.location = mid + Vector((0.0, 0.0, grip_offset))
    prop.rotation_mode = "QUATERNION"
    prop.rotation_quaternion = direction.to_track_quat("X", "Z")


def place_at_wrist(prop: bpy.types.Object, wrist: bpy.types.Object, drop: float = 0.16) -> None:
    bpy.context.view_layer.update()
    prop.location = wrist.matrix_world.translation + Vector((0.0, 0.0, -drop))
    prop.rotation_euler = (0.0, 1.5708, 0.0)

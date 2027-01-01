"""Fivefold Garden environment: backdrop, stars, arch, halo, lotus, moon."""

from __future__ import annotations

import math
import random

import bpy

from . import geo, materials, palette


def build_backdrop(
    coll: bpy.types.Collection,
    bottom_hex: str,
    top_hex: str,
    glow_hex: str,
    glow_strength: float,
) -> bpy.types.Object:
    mat = materials.gradient_backdrop(
        "backdrop", bottom_hex, top_hex, glow_hex, glow_strength=glow_strength
    )
    mesh = bpy.data.meshes.new("backdrop_mesh")
    # Large vertical plane behind everything (camera ortho covers x ±3, z 0..7.6).
    verts = [(-5.0, 2.6, -1.5), (5.0, 2.6, -1.5), (5.0, 2.6, 9.1), (-5.0, 2.6, 9.1)]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    obj = bpy.data.objects.new("backdrop", mesh)
    coll.objects.link(obj)
    geo.assign(obj, mat)
    return obj


def build_ground_shadow(coll: bpy.types.Collection) -> bpy.types.Object:
    mat = materials.radial_shadow("ground_shadow")
    mesh = bpy.data.meshes.new("shadow_mesh")
    sx, sz = 2.3, 1.15
    verts = [
        (-sx, -0.05, 0.72),
        (sx, -0.05, 0.72),
        (sx, -0.05, 0.72 + sz),
        (-sx, -0.05, 0.72 + sz),
    ]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    obj = bpy.data.objects.new("ground_shadow", mesh)
    coll.objects.link(obj)
    geo.assign(obj, mat)
    obj.scale = (1.0, 1.0, 0.55)
    bpy.context.view_layer.update()
    return obj


def scatter_stars(
    coll: bpy.types.Collection,
    count: int,
    seed: int = 7,
    z_min: float = 3.6,
    z_max: float = 7.3,
) -> list[bpy.types.Object]:
    rng = random.Random(seed)
    mats = [
        materials.emission("star_warm", palette.STAR_WARM, strength=3.0),
        materials.emission("star_cool", palette.STAR_COOL, strength=2.2),
    ]
    stars = []
    for i in range(count):
        for _ in range(20):
            x = rng.uniform(-2.75, 2.75)
            z = rng.uniform(z_min, z_max)
            if not (abs(x) < 1.2 and z < 5.6):
                break
        r = rng.uniform(0.012, 0.034)
        star = geo.sphere(
            f"star_{i}", (x, rng.uniform(1.2, 2.0), z), r, rng.choice(mats),
            segments=16, rings=12, coll=coll,
        )
        stars.append(star)
    return stars


def build_arch(
    coll: bpy.types.Collection,
    leaf_density: int,
    leaf_colors: list[str],
    arch_color: str = palette.HALO_GOLD,
    seed: int = 11,
) -> list[bpy.types.Object]:
    rng = random.Random(seed)
    objs: list[bpy.types.Object] = []
    arch = geo.arc(
        "garden_arch", (0.0, 1.15, 0.4), 3.05, math.radians(24), math.radians(156),
        0.022, materials.emission("arch_line", arch_color, strength=1.2, alpha=0.55),
        y_squash=1.28, samples=48, coll=coll,
    )
    objs.append(arch)
    leaf_proto = None
    for i in range(leaf_density):
        t = math.radians(30 + 120 * (i + 0.5) / leaf_density + rng.uniform(-2.0, 2.0))
        x = 3.05 * math.cos(t)
        z = 0.4 + 3.05 * math.sin(t) * 1.28
        if leaf_proto is None:
            leaf_proto = geo.leaf(
                "arch_leaf_proto", 0.5, 0.16,
                materials.clay(
                    f"arch_leaf_{i}", rng.choice(leaf_colors), roughness=0.9, specular=0.2
                ),
                coll=coll,
            )
            proto_leaf_obj = leaf_proto
            proto_leaf_obj.location = (x, 1.1 + rng.uniform(-0.08, 0.08), z)
            proto_leaf_obj.rotation_euler = (
                rng.uniform(-0.3, 0.3), 0.0, t - math.pi / 2 + rng.uniform(-0.4, 0.4))
            objs.append(proto_leaf_obj)
        else:
            dup = geo.copy_obj(
                leaf_proto, f"arch_leaf_{i}", loc=(x, 1.1 + rng.uniform(-0.08, 0.08), z),
                rot=(rng.uniform(-0.3, 0.3), 0.0, t - math.pi / 2 + rng.uniform(-0.4, 0.4)),
                coll=coll,
            )
            dup.data.materials.clear()
            dup.data.materials.append(
                materials.clay(f"arch_leaf_{i}", rng.choice(leaf_colors), roughness=0.9, specular=0.2)
            )
            objs.append(dup)
    return objs


def build_halo_rings(
    coll: bpy.types.Collection, count: int, center_z: float = 4.6
) -> list[bpy.types.Object]:
    rings = []
    for i in range(count):
        radius = 1.30 + i * 0.30
        ring = geo.arc(
            f"halo_ring_{i}", (0.0, 1.35, center_z), radius, 0.0, 2 * math.pi,
            0.018, materials.emission(f"halo_{i}", palette.HALO_GOLD, strength=1.6, alpha=0.5),
            plane="XZ", y_squash=1.0, samples=64, coll=coll,
        )
        ring.rotation_euler[1] = math.radians(4 * (i - (count - 1) / 2))
        rings.append(ring)
    return rings


def build_mandala_fan(
    coll: bpy.types.Collection,
    petals: int = 15,
    center_z: float = 4.05,
    radius: float = 1.42,
) -> list[bpy.types.Object]:
    mat = materials.clay("mandala_leaf", palette.HALO_GOLD, roughness=0.75, specular=0.3,
                         emission_hex=palette.HALO_GOLD, emission_strength=0.25)
    proto = geo.leaf("mandala_proto", 1.32, 0.28, mat, curl=0.10, coll=coll)
    fan = [proto]
    for i in range(petals):
        a = math.radians(-72 + 144 * i / max(petals - 1, 1))
        x = radius * math.sin(a)
        z = center_z + radius * math.cos(a) * 0.92
        # Rotate about Y so each leaf radiates outward in the XZ plane.
        if i == 0:
            proto.location = (x, 1.55, z)
            proto.rotation_euler = (0.0, a, 0.0)
            continue
        dup = geo.copy_obj(proto, f"mandala_petal_{i}", loc=(x, 1.55, z), rot=(0.0, a, 0.0), coll=coll)
        fan.append(dup)
    return fan


def build_moon(coll: bpy.types.Collection) -> bpy.types.Object:
    """Crescent via boolean difference of two squashed spheres."""
    base = geo.sphere(
        "moon_base", (1.95, 1.9, 6.55), (0.42, 0.14, 0.42),
        materials.emission("moon", palette.STAR_COOL, strength=2.4), segments=48, rings=32, coll=coll,
    )
    cutter = geo.sphere("moon_cutter", (1.78, 1.9, 6.66), (0.38, 0.2, 0.38), None, segments=48, rings=32)
    mod = base.modifiers.new("crescent", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = cutter
    mod.solver = "EXACT"
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.modifier_apply(modifier="crescent")
    bpy.data.objects.remove(cutter, do_unlink=True)
    geo.smooth(base)
    return base


def build_lotus(
    coll: bpy.types.Collection,
    scale: float,
    petal_color: str,
    center_color: str,
    center: tuple[float, float, float] = (0.0, -0.35, 0.46),
) -> list[bpy.types.Object]:
    objs: list[bpy.types.Object] = []
    petal_mat = materials.clay(
        f"lotus_petal_{petal_color}", petal_color, roughness=0.8, specular=0.25,
        emission_hex=petal_color, emission_strength=0.12,
    )
    rings = [(7, 0.52, math.radians(58)), (5, 0.36, math.radians(30))]
    for ring_idx, (count, size, tilt) in enumerate(rings):
        proto = geo.leaf(
            f"lotus_proto_{ring_idx}", size, size * 0.46, petal_mat, curl=0.3, coll=coll
        )
        for i in range(count):
            a = 2 * math.pi * i / count + ring_idx * 0.32
            x = center[0] + math.sin(a) * (0.20 if ring_idx == 1 else 0.08) * scale
            y = center[1] + 0.06 * ring_idx
            z = center[2] + (0.02 if ring_idx == 0 else 0.06) * scale
            rot = (tilt, 0.0, -a)
            if i == 0:
                proto.location = (x, y, z)
                proto.rotation_euler = rot
                proto.scale = (scale,) * 3
                objs.append(proto)
            else:
                dup = geo.copy_obj(
                    proto, f"lotus_petal_{ring_idx}_{i}", loc=(x, y, z), rot=rot,
                    scale=(scale,) * 3, coll=coll,
                )
                objs.append(dup)
    center_sphere = geo.sphere(
        "lotus_center", (center[0], center[1] - 0.02, center[2] + 0.10 * scale),
        0.09 * scale,
        materials.emission("lotus_center", center_color, strength=1.4),
        segments=24, rings=16, coll=coll,
    )
    objs.append(center_sphere)
    return objs


def build_seedling(coll: bpy.types.Collection) -> list[bpy.types.Object]:
    stem_mat = materials.clay("seedling_stem", palette.STEM_DARK, roughness=0.9)
    leaf_mat = materials.clay("seedling_leaf", palette.LEAF_GREEN, roughness=0.9)
    stem = geo.tube(
        "seedling_stem", [(-1.95, -0.1, 0.72), (-1.93, -0.1, 0.98), (-1.90, -0.1, 1.16)],
        0.025, stem_mat, coll=coll,
    )
    leaf_l = geo.leaf("seedling_leaf_l", 0.30, 0.11, leaf_mat, coll=coll)
    leaf_l.location = (-1.92, -0.1, 1.12)
    leaf_l.rotation_euler = (0.2, 0.0, 0.9)
    leaf_r = geo.copy_obj(leaf_l, "seedling_leaf_r", loc=(-1.90, -0.1, 1.14), rot=(-0.2, 0.0, -0.5), coll=coll)
    return [stem, leaf_l, leaf_r]


def build_blossoms(
    coll: bpy.types.Collection, count: int, seed: int = 23
) -> list[bpy.types.Object]:
    rng = random.Random(seed)
    petal_mat = materials.clay("blossom_petal", palette.LOTUS_PINK, roughness=0.85,
                               emission_hex=palette.LOTUS_PINK, emission_strength=0.15)
    center_mat = materials.emission("blossom_center", palette.LOTUS_CREAM, strength=1.2)
    objs: list[bpy.types.Object] = []
    proto = geo.leaf("blossom_proto", 0.16, 0.09, petal_mat, curl=0.18, coll=coll)
    for b in range(count):
        # Blossoms drift around the arch edges.
        side = -1 if b % 2 == 0 else 1
        x = side * rng.uniform(1.5, 2.55)
        z = rng.uniform(1.4, 5.6)
        y = rng.uniform(0.4, 1.2)
        for p in range(5):
            a = 2 * math.pi * p / 5
            loc = (x + 0.05 * math.sin(a), y, z + 0.05 * math.cos(a))
            rot = (math.radians(70), 0.0, -a + rng.uniform(-0.2, 0.2))
            if b == 0 and p == 0:
                proto.location = loc
                proto.rotation_euler = rot
                objs.append(proto)
            else:
                objs.append(geo.copy_obj(proto, f"blossom_{b}_{p}", loc=loc, rot=rot, coll=coll))
        objs.append(geo.sphere(f"blossom_c_{b}", (x, y - 0.02, z), 0.045, center_mat, segments=16, rings=12, coll=coll))
    return objs


def build_front_frame(coll: bpy.types.Collection) -> bpy.types.Object:
    """Rounded-rect gold stroke matching the SVG rx=44 inner border."""
    return geo.rounded_rect_frame(
        "front_frame", 0.0, 3.8, 5.56, 7.16, 0.34, 0.011,
        materials.emission("frame", palette.HALO_GOLD, strength=0.9, alpha=0.26),
        y=-0.9, coll=coll,
    )


def build_drifting_petals(
    coll: bpy.types.Collection, count: int, seed: int = 31
) -> list[bpy.types.Object]:
    rng = random.Random(seed)
    mats = [
        materials.clay("drift_gold", palette.HALO_GOLD, roughness=0.85,
                       emission_hex=palette.HALO_GOLD, emission_strength=0.2),
        materials.clay("drift_pink", palette.LOTUS_PINK, roughness=0.85),
    ]
    proto = geo.leaf("drift_proto", 0.34, 0.15, mats[0], curl=0.3, coll=coll)
    objs = [proto]
    for i in range(count):
        side = -1 if i % 2 == 0 else 1
        loc = (side * rng.uniform(1.7, 2.7), rng.uniform(-0.6, 0.3), rng.uniform(0.9, 6.6))
        rot = (rng.uniform(-1.2, 1.2), rng.uniform(-0.6, 0.6), rng.uniform(0, math.pi))
        if i == 0:
            proto.location = loc
            proto.rotation_euler = rot
        else:
            dup = geo.copy_obj(proto, f"drift_{i}", loc=loc, rot=rot, coll=coll)
            if i % 3 == 2:
                dup.data.materials.clear()
                dup.data.materials.append(mats[1])
            objs.append(dup)
    return objs

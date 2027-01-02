"""3D-rendered monkey accessories layered over the approved 3D avatar.

The original avatar accessories were 2D vector overlays. These procedural
objects use the same 600x760 camera, lights, and scene coordinates as the
3D monkey so each accessory can be rendered as a transparent, shaded layer
and tinted per profile seed in Flutter.
"""

from __future__ import annotations

import math

import bpy
from mathutils import Vector

from . import geo, materials

ACCESSORY_KINDS = (
    "headband",
    "glasses",
    "blossom-crown",
    "scarf",
    "beads",
    "sash",
    "wristbands",
)

ACCENT_KINDS = {"blossom-crown", "beads"}

_WHITE = "#F6F4EF"


def accessory_materials() -> dict[str, bpy.types.Material]:
    """Shared neutral materials for every accessory layer."""
    base = materials.clay(
        "accessory_base", _WHITE, roughness=0.58, specular=0.35
    )
    accent = materials.clay(
        "accessory_accent", _WHITE, roughness=0.45, specular=0.45
    )
    lens = materials.clay(
        "accessory_lens", _WHITE, roughness=0.12, specular=0.55
    )
    bsdf = lens.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Alpha"].default_value = 0.30
    return {"base": base, "accent": accent, "lens": lens}


def _torus(
    name: str,
    center: tuple[float, float, float],
    normal: tuple[float, float, float],
    major_x: float,
    major_y: float,
    tube: float,
    mat: bpy.types.Material,
    coll: bpy.types.Collection,
    major_segments: int = 48,
    minor_segments: int = 12,
) -> bpy.types.Object:
    n = Vector(normal).normalized()
    if abs(n.z) > 0.95:
        u = Vector((1.0, 0.0, 0.0))
        v = Vector((0.0, 1.0, 0.0))
    else:
        u = Vector((1.0, 0.0, 0.0)) - n * n.x
        if u.length < 1e-5:
            u = Vector((0.0, 1.0, 0.0)) - n * n.y
        u.normalize()
        v = n.cross(u).normalized()
    c = Vector(center)
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for i in range(major_segments):
        a = 2.0 * math.pi * i / major_segments
        ring = u * (major_x * math.cos(a)) + v * (major_y * math.sin(a))
        radial = (u * math.cos(a) + v * math.sin(a)).normalized()
        for j in range(minor_segments):
            b = 2.0 * math.pi * j / minor_segments
            p = c + ring + radial * (tube * math.cos(b)) + n * (
                tube * math.sin(b)
            )
            verts.append(tuple(p))
    for i in range(major_segments):
        ni = (i + 1) % major_segments
        for j in range(minor_segments):
            nj = (j + 1) % minor_segments
            a = i * minor_segments + j
            b = ni * minor_segments + j
            c2 = ni * minor_segments + nj
            d = i * minor_segments + nj
            faces.append((a, b, c2, d))
    mesh = bpy.data.meshes.new(name + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    geo.smooth(obj)
    geo.assign(obj, mat)
    return obj


def _head_section(z: float) -> tuple[float, float]:
    """Return the head ellipsoid X/Y half-axes at world height [z]."""
    dz = (z - 4.52) / 0.94
    remaining = max(0.0, 1.0 - dz * dz)
    scale = math.sqrt(remaining)
    return (1.0 * scale, 0.93 * scale)


def _build_headband(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    del accent
    z = 5.06
    rx, ry = _head_section(z)
    _torus(
        "headband_band",
        (0.0, 0.04, z),
        (0.0, 0.0, 1.0),
        rx * 1.015,
        ry * 1.015,
        0.095,
        mats["base"],
        base,
    )
    # Cloth knot at the front-right.
    angle = -math.pi / 2 + 0.65
    kx = rx * math.cos(angle) * 1.035
    ky = 0.04 + ry * math.sin(angle) * 1.035
    geo.sphere(
        "headband_knot_a",
        (kx, ky, z),
        (0.125, 0.10, 0.14),
        mats["base"],
        coll=base,
    )
    geo.sphere(
        "headband_knot_b",
        (kx + 0.08, ky - 0.03, z - 0.06),
        (0.085, 0.075, 0.11),
        mats["base"],
        coll=base,
    )
    geo.tube(
        "headband_tail_a",
        [
            (kx + 0.10, ky - 0.03, z - 0.12),
            (kx + 0.20, ky - 0.04, z - 0.36),
            (kx + 0.10, ky - 0.02, z - 0.56),
        ],
        [0.065, 0.055, 0.035],
        mats["base"],
        coll=base,
    )
    geo.tube(
        "headband_tail_b",
        [
            (kx + 0.02, ky - 0.06, z - 0.12),
            (kx + 0.06, ky - 0.08, z - 0.34),
            (kx - 0.02, ky - 0.08, z - 0.50),
        ],
        [0.055, 0.045, 0.028],
        mats["base"],
        coll=base,
    )


def _build_glasses(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    del accent
    y = -1.02
    z = 4.46
    for side, x in (("L", -0.34), ("R", 0.34)):
        _torus(
            f"glasses_rim_{side}",
            (x, y, z),
            (0.0, 1.0, 0.0),
            0.245,
            0.205,
            0.036,
            mats["base"],
            base,
        )
        geo.sphere(
            f"glasses_lens_{side}",
            (x, y + 0.01, z),
            (0.205, 0.024, 0.17),
            mats["lens"],
            coll=base,
        )
    geo.tube(
        "glasses_bridge",
        [
            (-0.13, y, z + 0.01),
            (-0.05, y - 0.02, z + 0.045),
            (0.05, y - 0.02, z + 0.045),
            (0.13, y, z + 0.01),
        ],
        0.032,
        mats["base"],
        coll=base,
    )
    for side, sign in (("L", -1.0), ("R", 1.0)):
        geo.tube(
            f"glasses_arm_{side}",
            [
                (sign * 0.57, y, z + 0.01),
                (sign * 0.78, -0.72, z + 0.025),
                (sign * 0.88, -0.42, z + 0.035),
                (sign * 0.86, -0.26, z + 0.03),
            ],
            [0.034, 0.032, 0.03, 0.022],
            mats["base"],
            coll=base,
        )


def _add_flower(
    prefix: str,
    center: tuple[float, float, float],
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
    scale: float = 1.0,
) -> None:
    cx, cy, cz = center
    for petal_index in range(5):
        angle = 2.0 * math.pi * petal_index / 5.0
        radius = 0.11 * scale
        px = cx + math.sin(angle) * radius
        pz = cz + math.cos(angle) * radius
        petal = geo.sphere(
            f"{prefix}_petal_{petal_index}",
            (px, cy, pz),
            (0.047 * scale, 0.022, 0.115 * scale),
            mats["base"],
            coll=base,
        )
        petal.rotation_euler[1] = angle
    geo.sphere(
        f"{prefix}_core",
        (cx, cy - 0.045, cz),
        0.046 * scale,
        mats["accent"],
        coll=accent,
    )


def _build_blossom_crown(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    _add_flower(
        "blossom_center", (0.0, -0.37, 5.36), base, accent, mats, scale=1.05
    )
    _add_flower(
        "blossom_left", (-0.44, -0.36, 5.25), base, accent, mats, scale=0.9
    )
    _add_flower(
        "blossom_right", (0.44, -0.36, 5.25), base, accent, mats, scale=0.9
    )


def _build_scarf(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    del accent
    _torus(
        "scarf_wrap",
        (0.0, 0.0, 3.49),
        (0.0, 0.12, 1.0),
        0.57,
        0.47,
        0.115,
        mats["base"],
        base,
        major_segments=48,
        minor_segments=14,
    )
    geo.sphere(
        "scarf_knot",
        (0.30, -0.57, 3.43),
        (0.17, 0.13, 0.15),
        mats["base"],
        coll=base,
    )
    geo.tube(
        "scarf_tail_a",
        [
            (0.34, -0.62, 3.35),
            (0.42, -0.69, 3.06),
            (0.36, -0.72, 2.78),
            (0.24, -0.70, 2.55),
        ],
        [0.15, 0.145, 0.12, 0.075],
        mats["base"],
        coll=base,
    )
    geo.tube(
        "scarf_tail_b",
        [
            (0.28, -0.60, 3.34),
            (0.22, -0.67, 3.10),
            (0.10, -0.68, 2.86),
            (0.02, -0.62, 2.66),
        ],
        [0.12, 0.115, 0.095, 0.055],
        mats["base"],
        coll=base,
    )


def _build_beads(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    count = 12
    points: list[tuple[float, float, float]] = []
    for i in range(count + 1):
        t = i / count
        theta = math.pi * (1.0 - t)
        x = 0.49 * math.cos(theta)
        z = 3.53 - 0.31 * math.sin(theta)
        y = -0.59 - 0.055 * math.sin(theta)
        points.append((x, y, z))
    for i, (x, y, z) in enumerate(points):
        geo.sphere(
            f"bead_{i}",
            (x, y, z),
            0.066 if i not in (0, count) else 0.058,
            mats["base"],
            coll=base,
            segments=32,
            rings=20,
        )
        if i % 2 == 0:
            geo.sphere(
                f"bead_accent_{i}",
                (x, y - 0.058, z),
                0.026,
                mats["accent"],
                coll=accent,
                segments=24,
                rings=16,
            )


def _build_sash(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    del accent
    points = [
        (-0.44, -0.72, 3.40),
        (-0.10, -0.90, 2.76),
        (0.30, -0.92, 2.12),
        (0.72, -0.76, 1.50),
    ]
    geo.ribbon(
        "sash_3d",
        points,
        width=0.46,
        thickness=0.085,
        mat=mats["base"],
        coll=base,
    )


def _build_wristbands(
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    del accent
    for side, sign in (("L", -1.0), ("R", 1.0)):
        center = (sign * 0.69, -0.53, 1.93)
        normal = Vector((sign * 0.26, 0.26, 0.79)).normalized()
        _torus(
            f"wristband_{side}",
            center,
            tuple(normal),
            0.23,
            0.23,
            0.05,
            mats["base"],
            base,
            major_segments=48,
            minor_segments=10,
        )
        _torus(
            f"wristband_{side}_thin",
            (sign * 0.66, -0.567, 1.83),
            tuple(normal),
            0.225,
            0.225,
            0.025,
            mats["base"],
            base,
            major_segments=40,
            minor_segments=8,
        )


_BUILDERS = {
    "headband": _build_headband,
    "glasses": _build_glasses,
    "blossom-crown": _build_blossom_crown,
    "scarf": _build_scarf,
    "beads": _build_beads,
    "sash": _build_sash,
    "wristbands": _build_wristbands,
}


def build_accessory(
    kind: str,
    base: bpy.types.Collection,
    accent: bpy.types.Collection,
    mats: dict[str, bpy.types.Material],
) -> None:
    """Build one accessory into its base/accent collections."""
    if kind not in _BUILDERS:
        raise ValueError(f"Unknown accessory kind: {kind}")
    _BUILDERS[kind](base, accent, mats)

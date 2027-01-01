"""Geometry helpers: smooth primitives, lathes, tube curves, ribbons, leaves.

Everything is built in scene units where 1 unit = 100 px of the 600×760 card;
the monkey sits on z=0 and the camera looks along +Y (rotation 90° about X).
"""

from __future__ import annotations

import math

import bpy
from mathutils import Vector


def move_to_collection(obj: bpy.types.Object, coll: bpy.types.Collection) -> None:
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    coll.objects.link(obj)


def smooth(obj: bpy.types.Object) -> None:
    if obj.type == "MESH":
        for poly in obj.data.polygons:
            poly.use_smooth = True


def assign(obj: bpy.types.Object, mat: bpy.types.Material | None) -> None:
    if mat is None:
        return
    if obj.data and hasattr(obj.data, "materials"):
        obj.data.materials.clear()
        obj.data.materials.append(mat)


def sphere(
    name: str,
    loc: tuple[float, float, float],
    scale: tuple[float, float, float] | float,
    mat: bpy.types.Material | None = None,
    segments: int = 48,
    rings: int = 32,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segments, ring_count=rings, location=loc
    )
    obj = bpy.context.active_object
    obj.name = name
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    # Keep loc/scale on the object (no transform_apply): parenting math and
    # animation pivots depend on a meaningful basis.
    obj.scale = scale
    smooth(obj)
    assign(obj, mat)
    if coll is not None:
        move_to_collection(obj, coll)
    return obj


def lathe(
    name: str,
    profile: list[tuple[float, float]],
    mat: bpy.types.Material | None = None,
    sides: int = 64,
    y_squash: float = 1.0,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    """Spin a (radius, z) profile around the Z axis into a closed solid."""
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    n = len(profile)
    for i in range(sides):
        a = 2.0 * math.pi * i / sides
        ca, sa = math.cos(a), math.sin(a)
        for r, z in profile:
            verts.append((r * ca, r * sa * y_squash, z))
    for i in range(sides):
        ni = (i + 1) % sides
        for j in range(n - 1):
            a = i * n + j
            b = ni * n + j
            faces.append((a, b, b + 1, a + 1))
    # caps (fan against first/last ring centroid poles)
    mesh = bpy.data.meshes.new(name + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    (coll or bpy.context.scene.collection).objects.link(obj)
    smooth(obj)
    assign(obj, mat)
    return obj


def tube(
    name: str,
    points: list[tuple[float, float, float]],
    radii: list[float] | float,
    mat: bpy.types.Material | None = None,
    cyclic: bool = False,
    coll: bpy.types.Collection | None = None,
    resolution: int = 3,
) -> bpy.types.Object:
    """Bezier tube through points with per-point radius."""
    data = bpy.data.curves.new(name + "_curve", "CURVE")
    data.dimensions = "3D"
    data.resolution_u = 12
    data.bevel_depth = 1.0
    data.bevel_resolution = resolution
    data.resolution_u = 2
    spline = data.splines.new("BEZIER")
    spline.bezier_points.add(len(points) - 1)
    if isinstance(radii, (int, float)):
        radii = [float(radii)] * len(points)
    for bp, co, r in zip(spline.bezier_points, points, radii):
        bp.co = co
        bp.radius = r
        bp.handle_left_type = "AUTO"
        bp.handle_right_type = "AUTO"
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, data)
    (coll or bpy.context.scene.collection).objects.link(obj)
    assign(obj, mat)
    return obj


def arc(
    name: str,
    center: tuple[float, float, float],
    radius: float,
    angle0: float,
    angle1: float,
    bevel: float,
    mat: bpy.types.Material | None = None,
    plane: str = "XZ",
    samples: int = 24,
    y_squash: float = 1.0,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    pts = []
    for i in range(samples):
        t = angle0 + (angle1 - angle0) * i / (samples - 1)
        if plane == "XZ":
            pts.append(
                (
                    center[0] + radius * math.cos(t),
                    center[1],
                    center[2] + radius * math.sin(t) * y_squash,
                )
            )
        else:
            pts.append(
                (
                    center[0] + radius * math.cos(t),
                    center[1] + radius * math.sin(t),
                    center[2],
                )
            )
    return tube(name, pts, bevel, mat, coll=coll)


def ribbon(
    name: str,
    points: list[tuple[float, float, float]],
    width: float,
    thickness: float,
    mat: bpy.types.Material | None = None,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    """Flat ribbon following a polyline (roughly in the XZ plane, facing -Y)."""
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    n = len(points)
    half_t = thickness / 2.0
    for i, p in enumerate(points):
        if i == 0:
            d = Vector(points[1]) - Vector(points[0])
        elif i == n - 1:
            d = Vector(points[-1]) - Vector(points[-2])
        else:
            d = Vector(points[i + 1]) - Vector(points[i - 1])
        side = Vector((-d.z, 0.0, d.x)).normalized() * (width / 2.0)
        v = Vector(p)
        for s in (-1.0, 1.0):
            for t in (-half_t, half_t):
                verts.append(tuple(v + side * s + Vector((0.0, t, 0.0))))
    for i in range(n - 1):
        a = i * 4
        b = (i + 1) * 4
        faces += [
            (a + 0, b + 0, b + 1, a + 1),
            (a + 2, a + 3, b + 3, b + 2),
            (a + 0, a + 2, b + 2, b + 0),
            (a + 1, b + 1, b + 3, a + 3),
        ]
    faces.append((0, 1, 3, 2))
    m = (n - 1) * 4
    faces.append((m + 0, m + 2, m + 3, m + 1))
    mesh = bpy.data.meshes.new(name + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    (coll or bpy.context.scene.collection).objects.link(obj)
    assign(obj, mat)
    return obj


def leaf(
    name: str,
    length: float,
    width: float,
    mat: bpy.types.Material | None = None,
    curl: float = 0.12,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    """Pointed-oval leaf in XZ with a slight Y curl, origin at stem end."""
    rings = 6
    segs = 10
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    verts.append((0.0, 0.0, 0.0))  # stem point
    for i in range(1, rings):
        t = i / rings
        z = t * length
        w = width * math.sin(math.pi * t) ** 0.8
        y = curl * math.sin(math.pi * t)
        for j in range(segs):
            a = 2.0 * math.pi * j / segs
            verts.append((w * math.cos(a), y + 0.25 * w * math.sin(a), z))
    verts.append((0.0, curl * 0.0, length))  # tip
    tip_idx = len(verts) - 1
    for j in range(segs):
        nj = (j + 1) % segs
        faces.append((0, 1 + nj, 1 + j))
    for i in range(rings - 2):
        a0 = 1 + i * segs
        b0 = a0 + segs
        for j in range(segs):
            nj = (j + 1) % segs
            faces.append((a0 + j, a0 + nj, b0 + nj, b0 + j))
    a0 = 1 + (rings - 2) * segs
    for j in range(segs):
        nj = (j + 1) % segs
        faces.append((a0 + j, a0 + nj, tip_idx))
    mesh = bpy.data.meshes.new(name + "_mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    (coll or bpy.context.scene.collection).objects.link(obj)
    sol = obj.modifiers.new("solidify", "SOLIDIFY")
    sol.thickness = 0.015
    smooth(obj)
    assign(obj, mat)
    return obj


def rounded_rect_frame(
    name: str,
    cx: float,
    cz: float,
    w: float,
    h: float,
    corner: float,
    bevel: float,
    mat: bpy.types.Material | None = None,
    y: float = -1.0,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    """Gold rounded-rectangle frame in the XZ plane (matches SVG rx=44 border)."""
    pts: list[tuple[float, float, float]] = []
    r = corner
    corners = [
        (cx + w / 2 - r, cz + h / 2 - r, 0.0),
        (cx + w / 2 - r, cz - h / 2 + r, 90.0),
        (cx - w / 2 + r, cz - h / 2 + r, 180.0),
        (cx - w / 2 + r, cz + h / 2 - r, 270.0),
    ]
    for ccx, ccz, start in corners:
        for i in range(9):
            a = math.radians(start + i * 90.0 / 8.0)
            pts.append((ccx + r * math.cos(a), y, ccz + r * math.sin(a)))
    return tube(name, pts, bevel, mat, cyclic=True, coll=coll, resolution=2)


def copy_obj(
    obj: bpy.types.Object,
    name: str,
    loc: tuple[float, float, float] = (0, 0, 0),
    rot: tuple[float, float, float] = (0, 0, 0),
    scale: tuple[float, float, float] | float = 1.0,
    coll: bpy.types.Collection | None = None,
) -> bpy.types.Object:
    dup = obj.copy()
    dup.data = obj.data.copy() if obj.data else None
    dup.name = name
    dup.location = loc
    dup.rotation_euler = rot
    if isinstance(scale, (int, float)):
        scale = (scale, scale, scale)
    dup.scale = scale
    (coll or bpy.context.scene.collection).objects.link(dup)
    return dup

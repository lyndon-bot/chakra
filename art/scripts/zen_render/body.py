"""Posable stylized mannequin for the muscle atlas and exercise poses.

Hierarchy (empties, direct-rotation posing — no armature needed):
    ROOT → pelvis → spine → chest → neck → head
    chest → shoulder_L/R → elbow_L/R → wrist_L/R
    pelvis → hip_L/R → knee_L/R → ankle_L/R

Segments overlap generously so forms read as one continuous body.
Muscle bulges hug the segment surfaces (shallow Y offsets).
Canvas unit: 1 = 100 px of the 587×1137 front card.
"""

from __future__ import annotations

import math

import bpy

from . import geo, materials

WARM_BODY = "#C9B49C"      # warm neutral mannequin tone
WARM_SHADE = "#BBA78F"
MASK_WHITE = "#FFFFFF"

# Vertical stretch so the mannequin matches the static body_*.svg silhouette
# (analysis: render sat ~5% low/compressed vs the accepted canvas).
ZS = 1.05
ZS_SIZE = 1.03


# Joint bind table in WORLD space; local offsets derive from the parent chain.
# Empties' matrix_world is stale during construction — never read it at build
# time; bind transforms are computed analytically in _bind_world().
_JOINTS: dict[str, tuple[str | None, tuple[float, float, float]]] = {
    "ROOT": (None, (0.0, 0.0, 0.0)),
    "pelvis": ("ROOT", (0.0, 0.0, 5.5)),
    "spine": ("pelvis", (0.0, 0.0, 6.3)),
    "chest": ("spine", (0.0, 0.0, 7.5)),
    "neck": ("chest", (0.0, 0.0, 8.65)),
    "head": ("neck", (0.0, 0.0, 9.05)),
    "shoulder_L": ("chest", (-0.84, 0.0, 8.30)),
    "shoulder_R": ("chest", (0.84, 0.0, 8.30)),
    "elbow_L": ("shoulder_L", (-0.94, 0.0, 7.18)),
    "elbow_R": ("shoulder_R", (0.94, 0.0, 7.18)),
    "wrist_L": ("elbow_L", (-1.00, 0.0, 6.10)),
    "wrist_R": ("elbow_R", (1.00, 0.0, 6.10)),
    "hip_L": ("pelvis", (-0.44, 0.0, 5.45)),
    "hip_R": ("pelvis", (0.44, 0.0, 5.45)),
    "knee_L": ("hip_L", (-0.48, 0.0, 3.15)),
    "knee_R": ("hip_R", (0.48, 0.0, 3.15)),
    "ankle_L": ("knee_L", (-0.50, 0.0, 0.72)),
    "ankle_R": ("knee_R", (0.50, 0.0, 0.72)),
}


def _bind_world() -> dict[str, tuple[float, float, float]]:
    """The table is already world space; expose it with the atlas stretch."""
    return {
        name: (loc[0], loc[1], loc[2] * ZS)
        for name, (_parent, loc) in _JOINTS.items()
    }

# Muscle bulges: key → (joint, location, scale, rot_y_deg, view)
# Shallow Y offsets keep each bulge seated on its segment surface.
MUSCLES: dict[str, tuple[str, tuple[float, float, float], tuple[float, float, float], float, str]] = {
    "neck": ("neck", (0.0, -0.14, 8.88), (0.14, 0.12, 0.24), 0.0, "front"),
    "chest": ("chest", (-0.36, -0.42, 7.82), (0.40, 0.16, 0.26), 0.0, "front"),
    "chest_R": ("chest", (0.36, -0.42, 7.82), (0.40, 0.16, 0.26), 0.0, "front"),
    "abs": ("spine", (0.0, -0.48, 6.72), (0.42, 0.14, 0.50), 0.0, "front"),
    "obliques": ("spine", (-0.58, -0.24, 6.85), (0.18, 0.12, 0.38), 22.0, "front"),
    "obliques_R": ("spine", (0.58, -0.24, 6.85), (0.18, 0.12, 0.38), -22.0, "front"),
    "core": ("spine", (0.0, -0.10, 6.85), (0.70, 0.40, 0.60), 0.0, "front"),
    "deltoids": ("shoulder_L", (-0.85, -0.01, 8.32), (0.31, 0.28, 0.32), 0.0, "front"),
    "deltoids_R": ("shoulder_R", (0.85, -0.01, 8.32), (0.31, 0.28, 0.32), 0.0, "front"),
    "biceps": ("shoulder_L", (-0.92, -0.09, 7.74), (0.19, 0.14, 0.44), 0.0, "front"),
    "biceps_R": ("shoulder_R", (0.92, -0.09, 7.74), (0.19, 0.14, 0.44), 0.0, "front"),
    "forearms": ("elbow_L", (-0.98, -0.06, 6.66), (0.16, 0.13, 0.42), 0.0, "front"),
    "forearms_R": ("elbow_R", (0.98, -0.06, 6.66), (0.16, 0.13, 0.42), 0.0, "front"),
    "quadriceps": ("hip_L", (-0.45, -0.10, 4.35), (0.30, 0.18, 0.82), 0.0, "front"),
    "quadriceps_R": ("hip_R", (0.45, -0.10, 4.35), (0.30, 0.18, 0.82), 0.0, "front"),
    "adductors": ("hip_L", (-0.20, 0.0, 4.55), (0.14, 0.15, 0.55), 0.0, "front"),
    "adductors_R": ("hip_R", (0.20, 0.0, 4.55), (0.14, 0.15, 0.55), 0.0, "front"),
    "hip-flexors": ("hip_L", (-0.38, -0.38, 5.62), (0.20, 0.12, 0.18), 20.0, "front"),
    "hip-flexors_R": ("hip_R", (0.38, -0.38, 5.62), (0.20, 0.12, 0.18), -20.0, "front"),
    "shins": ("knee_L", (-0.48, -0.08, 1.95), (0.14, 0.11, 0.66), 0.0, "front"),
    "shins_R": ("knee_R", (0.48, -0.08, 1.95), (0.14, 0.11, 0.66), 0.0, "front"),
    "tendons": ("ankle_L", (-0.50, -0.02, 0.80), (0.09, 0.07, 0.14), 0.0, "front"),
    "tendons_R": ("ankle_R", (0.50, -0.02, 0.80), (0.09, 0.07, 0.14), 0.0, "front"),
    # Back view.
    "trapezius": ("chest", (0.0, 0.30, 8.30), (0.48, 0.20, 0.55), 0.0, "back"),
    "upper-back": ("chest", (-0.50, 0.24, 7.30), (0.40, 0.15, 0.68), 16.0, "back"),
    "upper-back_R": ("chest", (0.50, 0.24, 7.30), (0.40, 0.15, 0.68), -16.0, "back"),
    "rotator-cuff": ("shoulder_L", (-0.72, 0.24, 8.28), (0.16, 0.12, 0.18), 0.0, "back"),
    "rotator-cuff_R": ("shoulder_R", (0.72, 0.24, 8.28), (0.16, 0.12, 0.18), 0.0, "back"),
    "triceps": ("shoulder_L", (-0.90, 0.10, 7.70), (0.18, 0.13, 0.42), 0.0, "back"),
    "triceps_R": ("shoulder_R", (0.90, 0.10, 7.70), (0.18, 0.13, 0.42), 0.0, "back"),
    "glutes": ("pelvis", (-0.36, 0.24, 5.32), (0.36, 0.22, 0.33), 0.0, "back"),
    "glutes_R": ("pelvis", (0.36, 0.24, 5.32), (0.36, 0.22, 0.33), 0.0, "back"),
    "hamstrings": ("hip_L", (-0.45, 0.11, 4.25), (0.27, 0.16, 0.80), 0.0, "back"),
    "hamstrings_R": ("hip_R", (0.45, 0.11, 4.25), (0.27, 0.16, 0.80), 0.0, "back"),
    "calves": ("knee_L", (-0.47, 0.10, 2.05), (0.20, 0.13, 0.52), 0.0, "back"),
    "calves_R": ("knee_R", (0.47, 0.10, 2.05), (0.20, 0.13, 0.52), 0.0, "back"),
    "abductors": ("hip_L", (-0.66, 0.02, 5.50), (0.16, 0.17, 0.30), 0.0, "back"),
    "abductors_R": ("hip_R", (0.66, 0.02, 5.50), (0.16, 0.17, 0.30), 0.0, "back"),
}

# App-facing group ids (pairs collapse to one id).
GROUPS: dict[str, list[str]] = {
    "abs": ["abs"], "chest": ["chest", "chest_R"],
    "obliques": ["obliques", "obliques_R"], "core": ["core"],
    "deltoids": ["deltoids", "deltoids_R"], "biceps": ["biceps", "biceps_R"],
    "forearms": ["forearms", "forearms_R"],
    "quadriceps": ["quadriceps", "quadriceps_R"],
    "adductors": ["adductors", "adductors_R"],
    "hip-flexors": ["hip-flexors", "hip-flexors_R"],
    "shins": ["shins", "shins_R"], "tendons": ["tendons", "tendons_R"],
    "neck": ["neck"],
    "trapezius": ["trapezius"], "upper-back": ["upper-back", "upper-back_R"],
    "rotator-cuff": ["rotator-cuff", "rotator-cuff_R"],
    "triceps": ["triceps", "triceps_R"], "glutes": ["glutes", "glutes_R"],
    "hamstrings": ["hamstrings", "hamstrings_R"],
    "calves": ["calves", "calves_R"], "abductors": ["abductors", "abductors_R"],
}

FRONT_GROUPS = [g for g, keys in GROUPS.items() if MUSCLES[keys[0]][4] == "front"]
BACK_GROUPS = [g for g, keys in GROUPS.items() if MUSCLES[keys[0]][4] == "back"]


def build_mannequin(
    coll: bpy.types.Collection,
    body_mat: bpy.types.Material | None = None,
    definition: float = 1.0,
) -> dict[str, bpy.types.Object]:
    """Create joints, body forms, and muscle bulges. Returns objects by name.

    All parenting uses analytic bind transforms: the joint table is in world
    space, local offsets are derived, and matrix_parent_inverse is the inverse
    of the parent's analytic bind translation (never a stale matrix_world).
    """
    from mathutils import Matrix, Vector

    body_mat = body_mat or materials.clay("mannequin", WARM_BODY, roughness=0.75, specular=0.35)
    shade_mat = materials.clay("mannequin_shade", WARM_SHADE, roughness=0.8, specular=0.3)
    objs: dict[str, bpy.types.Object] = {}
    world = _bind_world()

    for name, (parent, loc) in _JOINTS.items():
        e = bpy.data.objects.new(f"J_{name}", None)
        e.empty_display_size = 0.15
        # Basis = bind WORLD position; parent_inverse compensates the parent's
        # bind transform so the joint lands at world[name] and rotates about
        # its own origin when posed.
        e.location = world[name]
        coll.objects.link(e)
        if parent:
            e.parent = objs[parent]
            e.matrix_parent_inverse = Matrix.Translation(-Vector(world[parent]))
        objs[name] = e

    def part(name, parent, loc, scale, mat=None, rot=(0.0, 0.0, 0.0)):
        loc = (loc[0], loc[1], loc[2] * ZS)
        scale = (scale[0], scale[1], scale[2] * ZS_SIZE)
        o = geo.sphere(name, loc, scale, mat or body_mat, coll=coll)
        o.rotation_euler = rot
        o.parent = objs[parent]
        o.matrix_parent_inverse = Matrix.Translation(-Vector(world[parent]))
        objs[name] = o
        return o

    # --- Core body forms (generous overlaps → continuous silhouette) ----------
    part("form_pelvis", "pelvis", (0.0, 0.02, 5.5), (0.85, 0.52, 0.62), shade_mat)
    part("form_waist", "spine", (0.0, 0.0, 6.45), (0.68, 0.46, 0.72))
    part("form_chest", "chest", (0.0, -0.02, 7.80), (1.02, 0.56, 0.95))
    part("form_neck", "neck", (0.0, 0.0, 8.85), (0.23, 0.21, 0.40))
    part("form_head", "head", (0.0, -0.02, 9.48), (0.52, 0.50, 0.60))
    part("form_uparm_L", "shoulder_L", (-0.90, 0.0, 7.76), (0.24, 0.22, 0.72))
    part("form_uparm_R", "shoulder_R", (0.90, 0.0, 7.76), (0.24, 0.22, 0.72))
    part("form_fore_L", "elbow_L", (-0.97, 0.0, 6.64), (0.19, 0.17, 0.66))
    part("form_fore_R", "elbow_R", (0.97, 0.0, 6.64), (0.19, 0.17, 0.66))
    part("form_hand_L", "wrist_L", (-1.01, 0.0, 5.90), (0.15, 0.13, 0.28))
    part("form_hand_R", "wrist_R", (1.01, 0.0, 5.90), (0.15, 0.13, 0.28))
    part("form_thigh_L", "hip_L", (-0.46, 0.0, 4.32), (0.34, 0.30, 1.35))
    part("form_thigh_R", "hip_R", (0.46, 0.0, 4.32), (0.34, 0.30, 1.35))
    part("form_shin_L", "knee_L", (-0.48, 0.0, 1.92), (0.22, 0.19, 1.35))
    part("form_shin_R", "knee_R", (0.48, 0.0, 1.92), (0.22, 0.19, 1.35))
    part("form_foot_L", "ankle_L", (-0.50, -0.16, 0.44), (0.20, 0.40, 0.14))
    part("form_foot_R", "ankle_R", (0.50, -0.16, 0.44), (0.20, 0.40, 0.14))

    # --- Muscle bulges (same body material → unified mannequin) --------------
    # Placement: SVG-derived targets (pass 2) override x/z and size; the
    # surface-seating Y offset and rotation come from MUSCLES.
    try:
        from .muscle_targets import MUSCLE_TARGETS
    except ImportError:
        MUSCLE_TARGETS = {}
    PAIR_SUFFIX = "_R"
    for key, (joint, loc, scale, rot_y, _view) in MUSCLES.items():
        base = key[:-2] if key.endswith(PAIR_SUFFIX) else key
        tgt = MUSCLE_TARGETS.get(base)
        if tgt is not None:
            (tx, _ty, tz), (tsx, tsy, tsz) = tgt
            sign = -1.0 if loc[0] < 0 else (1.0 if loc[0] > 0 else 0.0)
            loc = (sign * tx if tx else loc[0], loc[1], tz / ZS)
            # Deflate vs the static bbox targets: static layers are thin
            # overlays; equal-volume 3D bulges read as balloons (pass 2
            # visual refine). Keep extent ~0.8x and hug the surface.
            scale = (
                tsx * 0.8 * definition,
                min(tsy, tsx * 0.35) * definition,
                tsz * 0.8 * definition / ZS_SIZE,
            )
        part(f"m_{key}", joint, loc, scale, body_mat, rot=(0.0, math.radians(rot_y), 0.0))

    # Neutral pose: arms slightly abducted.
    objs["shoulder_L"].rotation_euler[1] = math.radians(8.0)
    objs["shoulder_R"].rotation_euler[1] = math.radians(-8.0)
    return objs


def group_objects(objs: dict[str, bpy.types.Object], group: str) -> list[bpy.types.Object]:
    return [objs[f"m_{key}"] for key in GROUPS[group] if f"m_{key}" in objs]

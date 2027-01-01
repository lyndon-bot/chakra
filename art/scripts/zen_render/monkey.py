"""The seated Zen Monkey: robe, sash, cream face mask, ears, tail curl.

Proportions match the approved Fivefold Garden sheet: big rounded head,
bell-shaped monk robe hiding crossed legs, diagonal sash, hands folded in
the lap, thin tail curling up on the viewer's right.
"""

from __future__ import annotations

import math

import bpy

from . import geo, materials, palette


class MonkeySpec:
    def __init__(
        self,
        robe: str = palette.ROBE,
        robe_deep: str = palette.ROBE_DEEP,
        sash: str = "#8A9A90",
        eyes: str = "closed",  # closed | half | open
        fur: str = palette.FUR,
        fur_deep: str = palette.FUR_DEEP,
        cream: str = palette.FACE_CREAM,
    ) -> None:
        self.robe = robe
        self.robe_deep = robe_deep
        self.sash = sash
        self.eyes = eyes
        self.fur = fur
        self.fur_deep = fur_deep
        self.cream = cream


def build_monkey(coll: bpy.types.Collection, spec: MonkeySpec) -> dict[str, bpy.types.Object]:
    M = {
        "fur": materials.clay("fur", spec.fur, roughness=0.8, specular=0.3),
        "fur_deep": materials.clay("fur_deep", spec.fur_deep, roughness=0.85, specular=0.25),
        "cream": materials.clay("cream", spec.cream, roughness=0.9, specular=0.3),
        "muzzle": materials.clay("muzzle", "#E2D4BC", roughness=0.9, specular=0.3),
        "robe": materials.clay("robe", spec.robe, roughness=0.95, specular=0.2),
        "robe_deep": materials.clay("robe_deep", spec.robe_deep, roughness=0.95, specular=0.2),
        "sash": materials.clay("sash", spec.sash, roughness=0.9, specular=0.25),
        "ink": materials.clay("ink", palette.INK_DARK, roughness=0.45, specular=0.5),
        "white": materials.clay("eye_white", "#FFFFFF", roughness=0.3, specular=0.6),
    }

    parts: dict[str, bpy.types.Object] = {}

    # --- Robe: lathed bell shape hiding crossed legs -------------------------
    profile = [
        (0.02, 0.76),
        (0.95, 0.78),
        (1.30, 0.95),
        (1.44, 1.25),
        (1.32, 1.62),
        (1.06, 2.10),
        (0.94, 2.60),
        (0.92, 2.95),
        (0.80, 3.28),
        (0.52, 3.52),
        (0.34, 3.60),
        (0.02, 3.64),
    ]
    parts["robe"] = geo.lathe("robe", profile, M["robe"], y_squash=0.8, coll=coll)

    # Knee bumps under the cloth (subtle).
    for sx in (-1.0, 1.0):
        parts[f"knee_{'L' if sx < 0 else 'R'}"] = geo.sphere(
            f"knee_{sx}", (0.90 * sx, -0.36, 1.26), (0.58, 0.48, 0.50), M["robe"], coll=coll
        )

    # --- Sash: diagonal ribbon over the torso --------------------------------
    sash_pts = [
        (-0.44, -0.68, 3.40),
        (-0.10, -0.86, 2.76),
        (0.30, -0.88, 2.12),
        (0.72, -0.72, 1.50),
    ]
    parts["sash"] = geo.ribbon("sash", sash_pts, width=0.42, thickness=0.06, mat=M["sash"], coll=coll)

    # --- Head -----------------------------------------------------------------
    parts["head"] = geo.sphere("head", (0.0, 0.04, 4.52), (1.0, 0.93, 0.94), M["fur"], coll=coll)
    # Fur cap dips over the brow so the cream mask reads like the reference.
    parts["cap"] = geo.sphere("cap", (0.0, 0.02, 4.66), (1.01, 0.95, 0.84), M["fur"], coll=coll)
    # Cream face mask + muzzle (smaller, lower than the skull).
    parts["face"] = geo.sphere("face", (0.0, -0.42, 4.34), (0.74, 0.52, 0.60), M["cream"], coll=coll)
    parts["muzzle"] = geo.sphere("muzzle", (0.0, -0.78, 4.12), (0.42, 0.30, 0.26), M["muzzle"], coll=coll)
    # Small top tuft.
    parts["tuft"] = geo.sphere("tuft", (0.0, 0.02, 5.36), (0.14, 0.12, 0.11), M["fur_deep"], coll=coll)

    # --- Ears: big and rounded, at mid-head -----------------------------------
    for sx in (-1.0, 1.0):
        tag = "L" if sx < 0 else "R"
        parts[f"ear_{tag}"] = geo.sphere(
            f"ear_{tag}", (0.97 * sx, 0.06, 4.52), (0.42, 0.24, 0.43), M["fur"], coll=coll
        )
        parts[f"ear_in_{tag}"] = geo.sphere(
            f"ear_in_{tag}", (0.99 * sx, -0.10, 4.52), (0.26, 0.13, 0.27), M["cream"], coll=coll
        )

    # --- Eyes: gentle closed curves on the mask --------------------------------
    eye_y, eye_z = -0.90, 4.46
    if spec.eyes == "closed":
        for sx in (-1.0, 1.0):
            pts = [
                (sx * 0.33 - 0.20, eye_y + 0.02, eye_z + 0.05),
                (sx * 0.33, eye_y - 0.02, eye_z - 0.10),
                (sx * 0.33 + 0.20, eye_y + 0.02, eye_z + 0.05),
            ]
            parts[f"eye_{sx}"] = geo.tube(f"eye_{sx}", pts, 0.030, M["ink"], coll=coll)
    else:
        r = 0.105 if spec.eyes == "open" else 0.075
        for sx in (-1.0, 1.0):
            parts[f"eye_{sx}"] = geo.sphere(
                f"eye_{sx}", (sx * 0.34, eye_y - 0.02, eye_z), r, M["ink"], segments=32, rings=24, coll=coll
            )
            parts[f"eye_hl_{sx}"] = geo.sphere(
                f"eye_hl_{sx}", (sx * 0.34 - 0.035, eye_y - 0.10, eye_z + 0.045),
                0.028, M["white"], segments=24, rings=16, coll=coll,
            )
        if spec.eyes == "half":
            for sx in (-1.0, 1.0):
                pts = [
                    (sx * 0.34 - 0.16, eye_y - 0.01, eye_z + 0.09),
                    (sx * 0.34, eye_y - 0.04, eye_z + 0.12),
                    (sx * 0.34 + 0.16, eye_y - 0.01, eye_z + 0.09),
                ]
                parts[f"lid_{sx}"] = geo.tube(f"lid_{sx}", pts, 0.028, M["cream"], coll=coll)

    # --- Nose + smile -------------------------------------------------------------
    parts["nose"] = geo.sphere("nose", (0.0, -1.045, 4.235), (0.048, 0.038, 0.038), M["ink"], segments=24, rings=16, coll=coll)
    smile_pts = [
        (-0.16, -1.055, 4.07),
        (0.0, -1.075, 4.02),
        (0.16, -1.055, 4.07),
    ]
    parts["smile"] = geo.tube("smile", smile_pts, 0.022, M["ink"], coll=coll)

    # --- Sleeves + folded hands -----------------------------------------------------
    for sx in (-1.0, 1.0):
        arm_pts = [
            (0.68 * sx, -0.14, 3.18),
            (0.86 * sx, -0.36, 2.45),
            (0.60 * sx, -0.62, 1.66),
            (0.26 * sx, -0.94, 1.54),
        ]
        parts[f"arm_{sx}"] = geo.tube(
            f"arm_{sx}", arm_pts, [0.28, 0.25, 0.20, 0.14], M["robe_deep"], coll=coll
        )
    # Folded hands resting on the lap.
    parts["hand_l"] = geo.sphere("hand_l", (-0.14, -1.02, 1.56), (0.18, 0.13, 0.12), M["cream"], coll=coll)
    parts["hand_r"] = geo.sphere("hand_r", (0.13, -1.04, 1.60), (0.18, 0.13, 0.12), M["cream"], coll=coll)

    # --- Tail curl on the viewer's right ---------------------------------------------
    tail_pts = [
        (0.62, 0.34, 0.98),
        (1.22, 0.34, 1.02),
        (1.60, 0.30, 1.38),
        (1.70, 0.24, 1.90),
        (1.54, 0.18, 2.32),
        (1.24, 0.14, 2.46),
        (1.02, 0.12, 2.32),
    ]
    parts["tail"] = geo.tube(
        "tail", tail_pts, [0.10, 0.095, 0.085, 0.07, 0.055, 0.042, 0.026], M["fur"], coll=coll
    )

    add_control_empties(coll, parts)
    return parts


_HEAD_KEYS = {
    "head", "cap", "face", "muzzle", "tuft",
    "ear_L", "ear_R", "ear_in_L", "ear_in_R",
    "eye_-1.0", "eye_1.0", "eye_hl_-1.0", "eye_hl_1.0",
    "lid_-1.0", "lid_1.0", "nose", "smile",
}
_BODY_KEYS = {
    "robe", "knee_L", "knee_R", "sash",
    "arm_-1.0", "arm_1.0", "hand_l", "hand_r",
}


def _empty(coll: bpy.types.Collection, name: str, loc: tuple[float, float, float]) -> bpy.types.Object:
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.3
    e.location = loc
    coll.objects.link(e)
    return e


def add_control_empties(
    coll: bpy.types.Collection, parts: dict[str, bpy.types.Object]
) -> dict[str, bpy.types.Object]:
    """Parent parts into BODY / HEAD / TAIL control empties for animation.

    Pivots: BODY scales about the seat (breathing), HEAD translates for the
    bob, TAIL rotates about its base point. All visual transforms preserved.
    """
    body = _empty(coll, "CTRL_BODY", (0.0, 0.0, 0.76))
    head = _empty(coll, "CTRL_HEAD", (0.0, 0.0, 0.0))
    tail = _empty(coll, "CTRL_TAIL", (0.62, 0.34, 0.98))
    for key, obj in parts.items():
        if key in _HEAD_KEYS:
            obj.parent = head  # head empty sits at the origin; no offset
        elif key in _BODY_KEYS:
            obj.parent = body
            obj.matrix_parent_inverse = body.matrix_world.inverted()
        elif key == "tail":
            obj.parent = tail
            obj.matrix_parent_inverse = tail.matrix_world.inverted()
    parts["CTRL_BODY"] = body
    parts["CTRL_HEAD"] = head
    parts["CTRL_TAIL"] = tail
    return parts

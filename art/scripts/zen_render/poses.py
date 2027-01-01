"""Exercise pose tables: joint rotations (degrees) + props + camera per family.

Rotations apply to joint empties from body.py. Limbs point down (-Z) in the
bind pose, so negative X rotation raises a limb forward (+X = backward),
Y abducts/adducts, Z twists. Poses are stylized approximations: they must
read clearly at 512×512, not satisfy biomechanics.
"""

from __future__ import annotations

# Pose primitive: {joint: (rx, ry, rz)} degrees; plus optional pelvis_loc.
NEUTRAL = {
    "shoulder_L": (0.0, 8.0, 0.0),
    "shoulder_R": (0.0, -8.0, 0.0),
}


def _merge(*poses: dict) -> dict:
    out: dict = {}
    for p in poses:
        out.update(p)
    return out


# --- Standing barbell/dumbbell families --------------------------------------

PRESS_START = _merge(
    NEUTRAL,
    {
        "shoulder_L": (-58.0, 6.0, 0.0),
        "shoulder_R": (-58.0, -6.0, 0.0),
        "elbow_L": (-62.0, 0.0, 0.0),
        "elbow_R": (-62.0, 0.0, 0.0),
    },
)
PRESS_PEAK = _merge(
    NEUTRAL,
    {
        "shoulder_L": (-165.0, 10.0, 0.0),
        "shoulder_R": (-165.0, -10.0, 0.0),
        "elbow_L": (-8.0, 0.0, 0.0),
        "elbow_R": (-8.0, 0.0, 0.0),
    },
)

SQUAT_START = dict(NEUTRAL)
SQUAT_PEAK = _merge(
    {
        "__pelvis_loc__": (0.0, 0.0, 4.35),
        "spine": (18.0, 0.0, 0.0),
        "hip_L": (-72.0, 0.0, 0.0),
        "hip_R": (-72.0, 0.0, 0.0),
        "knee_L": (82.0, 0.0, 0.0),
        "knee_R": (82.0, 0.0, 0.0),
        "ankle_L": (-12.0, 0.0, 0.0),
        "ankle_R": (-12.0, 0.0, 0.0),
    },
    {
        "shoulder_L": (-35.0, 6.0, 0.0),
        "shoulder_R": (-35.0, -6.0, 0.0),
        "elbow_L": (-95.0, 0.0, 0.0),
        "elbow_R": (-95.0, 0.0, 0.0),
    },
)

HINGE_START = _merge(
    {
        "__pelvis_loc__": (0.0, 0.6, 4.9),
        "spine": (58.0, 0.0, 0.0),
        "chest": (10.0, 0.0, 0.0),
        "hip_L": (-52.0, 0.0, 0.0),
        "hip_R": (-52.0, 0.0, 0.0),
        "knee_L": (28.0, 0.0, 0.0),
        "knee_R": (28.0, 0.0, 0.0),
    },
    {
        "shoulder_L": (-40.0, 6.0, 0.0),
        "shoulder_R": (-40.0, -6.0, 0.0),
        "elbow_L": (-8.0, 0.0, 0.0),
        "elbow_R": (-8.0, 0.0, 0.0),
    },
)
HINGE_PEAK = _merge(
    NEUTRAL,
    {
        "spine": (6.0, 0.0, 0.0),
        "shoulder_L": (12.0, 6.0, 0.0),
        "shoulder_R": (12.0, -6.0, 0.0),
    },
)

ROW_START = dict(HINGE_START)
ROW_PEAK = _merge(
    HINGE_START,
    {
        "shoulder_L": (-18.0, 6.0, 0.0),
        "shoulder_R": (-18.0, -6.0, 0.0),
        "elbow_L": (-95.0, 0.0, 0.0),
        "elbow_R": (-95.0, 0.0, 0.0),
    },
)

# --- Lying families -----------------------------------------------------------
LYING_BASE = {
    "__pelvis_loc__": (0.0, 0.3, 1.18),
    "pelvis": (-90.0, 0.0, 0.0),
    "hip_L": (10.0, 0.0, 0.0),
    "hip_R": (10.0, 0.0, 0.0),
    "knee_L": (15.0, 0.0, 0.0),
    "knee_R": (15.0, 0.0, 0.0),
}
BENCH_PRESS_START = _merge(
    LYING_BASE,
    {
        "shoulder_L": (-80.0, 25.0, 0.0),
        "shoulder_R": (-80.0, -25.0, 0.0),
        "elbow_L": (-75.0, 0.0, 0.0),
        "elbow_R": (-75.0, 0.0, 0.0),
    },
)
BENCH_PRESS_PEAK = _merge(
    LYING_BASE,
    {
        "shoulder_L": (-80.0, 25.0, 0.0),
        "shoulder_R": (-80.0, -25.0, 0.0),
        "elbow_L": (-5.0, 0.0, 0.0),
        "elbow_R": (-5.0, 0.0, 0.0),
    },
)

FLY_START = _merge(
    LYING_BASE,
    {
        "shoulder_L": (-90.0, 55.0, 0.0),
        "shoulder_R": (-90.0, -55.0, 0.0),
        "elbow_L": (-20.0, 0.0, 0.0),
        "elbow_R": (-20.0, 0.0, 0.0),
    },
)
FLY_PEAK = _merge(
    LYING_BASE,
    {
        "shoulder_L": (-90.0, 8.0, 0.0),
        "shoulder_R": (-90.0, -8.0, 0.0),
        "elbow_L": (-12.0, 0.0, 0.0),
        "elbow_R": (-12.0, 0.0, 0.0),
    },
)

CRUNCH_START = _merge(
    LYING_BASE,
    {
        "hip_L": (-50.0, 0.0, 0.0),
        "hip_R": (-50.0, 0.0, 0.0),
        "knee_L": (85.0, 0.0, 0.0),
        "knee_R": (85.0, 0.0, 0.0),
        "shoulder_L": (-150.0, 15.0, 0.0),
        "shoulder_R": (-150.0, -15.0, 0.0),
        "elbow_L": (-115.0, 0.0, 0.0),
        "elbow_R": (-115.0, 0.0, 0.0),
    },
)
CRUNCH_PEAK = _merge(
    CRUNCH_START,
    {
        "spine": (-42.0, 0.0, 0.0),
        "chest": (-8.0, 0.0, 0.0),
    },
)

GLUTE_BRIDGE_START = _merge(
    LYING_BASE,
    {
        "__pelvis_loc__": (0.0, 0.1, 0.85),
        "hip_L": (-55.0, 0.0, 0.0),
        "hip_R": (-55.0, 0.0, 0.0),
        "knee_L": (90.0, 0.0, 0.0),
        "knee_R": (90.0, 0.0, 0.0),
    },
)
GLUTE_BRIDGE_PEAK = _merge(
    GLUTE_BRIDGE_START,
    {
        "__pelvis_loc__": (0.0, 0.25, 1.75),
        "spine": (-18.0, 0.0, 0.0),
        "hip_L": (-30.0, 0.0, 0.0),
        "hip_R": (-30.0, 0.0, 0.0),
    },
)

# --- Hanging / floor ----------------------------------------------------------
PULLUP_START = {
    "__pelvis_loc__": (0.0, 0.0, 5.9),
    "shoulder_L": (-172.0, 12.0, 0.0),
    "shoulder_R": (-172.0, -12.0, 0.0),
    "elbow_L": (-12.0, 0.0, 0.0),
    "elbow_R": (-12.0, 0.0, 0.0),
    "hip_L": (15.0, 0.0, 0.0),
    "hip_R": (15.0, 0.0, 0.0),
    "knee_L": (30.0, 0.0, 0.0),
    "knee_R": (30.0, 0.0, 0.0),
}
PULLUP_PEAK = _merge(
    PULLUP_START,
    {
        "__pelvis_loc__": (0.0, 0.0, 7.0),
        "elbow_L": (-105.0, 0.0, 0.0),
        "elbow_R": (-105.0, 0.0, 0.0),
    },
)

PUSHUP_START = {
    "__pelvis_loc__": (0.0, 0.0, 1.55),
    "pelvis": (90.0, 0.0, 0.0),
    "shoulder_L": (-85.0, 10.0, 0.0),
    "shoulder_R": (-85.0, -10.0, 0.0),
    "elbow_L": (-8.0, 0.0, 0.0),
    "elbow_R": (-8.0, 0.0, 0.0),
    "hip_L": (8.0, 0.0, 0.0),
    "hip_R": (8.0, 0.0, 0.0),
    "knee_L": (8.0, 0.0, 0.0),
    "knee_R": (8.0, 0.0, 0.0),
}
PUSHUP_PEAK = _merge(
    PUSHUP_START,
    {
        "__pelvis_loc__": (0.0, 0.0, 1.05),
        "elbow_L": (-80.0, 0.0, 0.0),
        "elbow_R": (-80.0, 0.0, 0.0),
    },
)

# --- Arms/shoulders -----------------------------------------------------------
CURL_START = dict(NEUTRAL)
CURL_PEAK = _merge(
    NEUTRAL,
    {
        "elbow_L": (-115.0, 0.0, 0.0),
        "elbow_R": (-115.0, 0.0, 0.0),
    },
)

TRICEP_START = _merge(
    NEUTRAL,
    {
        "shoulder_L": (-25.0, 5.0, 0.0),
        "shoulder_R": (-25.0, -5.0, 0.0),
        "elbow_L": (-95.0, 0.0, 0.0),
        "elbow_R": (-95.0, 0.0, 0.0),
    },
)
TRICEP_PEAK = _merge(
    NEUTRAL,
    {
        "shoulder_L": (-25.0, 5.0, 0.0),
        "shoulder_R": (-25.0, -5.0, 0.0),
        "elbow_L": (-5.0, 0.0, 0.0),
        "elbow_R": (-5.0, 0.0, 0.0),
    },
)

LATERAL_START = dict(NEUTRAL)
LATERAL_PEAK = {
    "shoulder_L": (0.0, 82.0, 0.0),
    "shoulder_R": (0.0, -82.0, 0.0),
    "elbow_L": (-8.0, 0.0, 0.0),
    "elbow_R": (-8.0, 0.0, 0.0),
}

SHRUG_START = dict(NEUTRAL)
SHRUG_PEAK = _merge(
    {
        "__pelvis_loc__": (0.0, 0.0, 5.35),
        "neck": (0.0, 0.0, 0.0),
    },
    {
        "shoulder_L": (0.0, 6.0, -12.0),
        "shoulder_R": (0.0, -6.0, 12.0),
    },
)

# --- Legs ---------------------------------------------------------------------
LUNGE_START = dict(NEUTRAL)
LUNGE_PEAK = _merge(
    NEUTRAL,
    {
        "__pelvis_loc__": (0.0, 0.0, 4.55),
        "hip_L": (-68.0, 0.0, 0.0),
        "knee_L": (78.0, 0.0, 0.0),
        "hip_R": (32.0, 0.0, 0.0),
        "knee_R": (45.0, 0.0, 0.0),
        "spine": (4.0, 0.0, 0.0),
    },
)

SEATED_BASE = {
    "__pelvis_loc__": (0.0, 0.0, 1.55),
    "hip_L": (-88.0, 0.0, 0.0),
    "hip_R": (-88.0, 0.0, 0.0),
}
LEG_EXT_START = _merge(
    SEATED_BASE,
    {
        "knee_L": (88.0, 0.0, 0.0),
        "knee_R": (88.0, 0.0, 0.0),
    },
)
LEG_EXT_PEAK = _merge(
    SEATED_BASE,
    {
        "knee_L": (8.0, 0.0, 0.0),
        "knee_R": (8.0, 0.0, 0.0),
    },
)

CALF_START = dict(NEUTRAL)
CALF_PEAK = _merge(
    NEUTRAL,
    {
        "__pelvis_loc__": (0.0, 0.0, 5.85),
        "ankle_L": (35.0, 0.0, 0.0),
        "ankle_R": (35.0, 0.0, 0.0),
    },
)

# --- Swings / carries ---------------------------------------------------------
SWING_START = dict(HINGE_START)
SWING_PEAK = _merge(
    NEUTRAL,
    {
        "shoulder_L": (-82.0, 4.0, 0.0),
        "shoulder_R": (-82.0, -4.0, 0.0),
        "elbow_L": (-8.0, 0.0, 0.0),
        "elbow_R": (-8.0, 0.0, 0.0),
    },
)

FARMER_START = dict(NEUTRAL)
FARMER_PEAK = _merge(
    NEUTRAL,
    {
        "hip_L": (-32.0, 0.0, 0.0),
        "knee_L": (12.0, 0.0, 0.0),
        "hip_R": (22.0, 0.0, 0.0),
        "knee_R": (38.0, 0.0, 0.0),
        "shoulder_L": (12.0, 6.0, 0.0),
        "shoulder_R": (-18.0, -6.0, 0.0),
    },
)

# --- Floor flexibility --------------------------------------------------------
CHILDS_POSE = {
    "__pelvis_loc__": (0.0, 0.9, 1.15),
    "pelvis": (-25.0, 0.0, 0.0),
    "spine": (65.0, 0.0, 0.0),
    "chest": (12.0, 0.0, 0.0),
    "hip_L": (-95.0, 0.0, 0.0),
    "hip_R": (-95.0, 0.0, 0.0),
    "knee_L": (115.0, 0.0, 0.0),
    "knee_R": (115.0, 0.0, 0.0),
    "shoulder_L": (-160.0, 10.0, 0.0),
    "shoulder_R": (-160.0, -10.0, 0.0),
    "elbow_L": (-10.0, 0.0, 0.0),
    "elbow_R": (-10.0, 0.0, 0.0),
}

SUPERMAN = {
    "__pelvis_loc__": (0.0, 0.0, 1.15),
    "pelvis": (90.0, 0.0, 0.0),
    "spine": (-22.0, 0.0, 0.0),
    "hip_L": (18.0, 0.0, 0.0),
    "hip_R": (18.0, 0.0, 0.0),
    "knee_L": (12.0, 0.0, 0.0),
    "knee_R": (12.0, 0.0, 0.0),
    "shoulder_L": (-165.0, 18.0, 0.0),
    "shoulder_R": (-165.0, -18.0, 0.0),
}

SEATED_TWIST = _merge(
    SEATED_BASE,
    {
        "knee_L": (8.0, 0.0, 0.0),
        "knee_R": (70.0, 0.0, 0.0),
        "spine": (0.0, 0.0, -28.0),
        "chest": (0.0, 0.0, -14.0),
        "shoulder_L": (-45.0, 8.0, 0.0),
        "shoulder_R": (20.0, -8.0, 0.0),
    },
)

STANDING_STRETCH = _merge(
    NEUTRAL,
    {
        "spine": (0.0, 22.0, 0.0),
        "shoulder_L": (-160.0, 10.0, 0.0),
        "shoulder_R": (30.0, -10.0, 0.0),
    },
)

NECK_STRETCH = _merge(
    NEUTRAL,
    {
        "neck": (0.0, 0.0, 18.0),
        "head": (0.0, 0.0, 14.0),
        "shoulder_L": (-30.0, 8.0, 0.0),
        "elbow_L": (-70.0, 0.0, 0.0),
    },
)

# --- Cardio stride ------------------------------------------------------------
STRIDE_A = _merge(
    NEUTRAL,
    {
        "hip_L": (-38.0, 0.0, 0.0),
        "knee_L": (18.0, 0.0, 0.0),
        "hip_R": (26.0, 0.0, 0.0),
        "knee_R": (55.0, 0.0, 0.0),
        "shoulder_L": (28.0, 6.0, 0.0),
        "elbow_L": (-70.0, 0.0, 0.0),
        "shoulder_R": (-30.0, -6.0, 0.0),
        "elbow_R": (-70.0, 0.0, 0.0),
    },
)
STRIDE_B = _merge(
    NEUTRAL,
    {
        "hip_L": (26.0, 0.0, 0.0),
        "knee_L": (55.0, 0.0, 0.0),
        "hip_R": (-38.0, 0.0, 0.0),
        "knee_R": (18.0, 0.0, 0.0),
        "shoulder_L": (-30.0, 6.0, 0.0),
        "elbow_L": (-70.0, 0.0, 0.0),
        "shoulder_R": (28.0, -6.0, 0.0),
        "elbow_R": (-70.0, 0.0, 0.0),
    },
)


# --- Ab rollout (kneeling, arms extend forward) -------------------------------
ROLLOUT_START = {
    "__pelvis_loc__": (0.0, 0.1, 2.55),
    "pelvis": (8.0, 0.0, 0.0),
    "spine": (20.0, 0.0, 0.0),
    "hip_L": (-12.0, 0.0, 0.0),
    "hip_R": (-12.0, 0.0, 0.0),
    "knee_L": (95.0, 0.0, 0.0),
    "knee_R": (95.0, 0.0, 0.0),
    "ankle_L": (35.0, 0.0, 0.0),
    "ankle_R": (35.0, 0.0, 0.0),
    "shoulder_L": (-75.0, 8.0, 0.0),
    "shoulder_R": (-75.0, -8.0, 0.0),
    "elbow_L": (-10.0, 0.0, 0.0),
    "elbow_R": (-10.0, 0.0, 0.0),
}
ROLLOUT_PEAK = _merge(
    ROLLOUT_START,
    {
        "__pelvis_loc__": (0.0, 0.3, 2.15),
        "spine": (32.0, 0.0, 0.0),
        "shoulder_L": (-112.0, 8.0, 0.0),
        "shoulder_R": (-112.0, -8.0, 0.0),
    },
)

# Family table: name → (start, peak, prop, camera_yaw_deg, camera_z, ortho_scale)

FAMILIES: dict[str, dict] = {
    "bench_press": {
        "start": BENCH_PRESS_START, "peak": BENCH_PRESS_PEAK,
        "prop": "barbell", "bench": True, "yaw": -18.0, "cam_z": 2.6, "scale": 8.5,
    },
    "squat": {
        "start": SQUAT_START, "peak": SQUAT_PEAK,
        "prop": "barbell_back", "yaw": -14.0, "cam_z": 5.4, "scale": 11.6,
    },
    "deadlift_hinge": {
        "start": HINGE_START, "peak": HINGE_PEAK,
        "prop": "barbell", "yaw": -14.0, "cam_z": 5.4, "scale": 11.6,
    },
    "overhead_press": {
        "start": PRESS_START, "peak": PRESS_PEAK,
        "prop": "barbell", "yaw": -10.0, "cam_z": 5.4, "scale": 11.6,
    },
    "row": {
        "start": ROW_START, "peak": ROW_PEAK,
        "prop": "barbell", "yaw": -14.0, "cam_z": 5.2, "scale": 11.6,
    },
    "pull_up": {
        "start": PULLUP_START, "peak": PULLUP_PEAK,
        "prop": "pullup_frame", "yaw": -8.0, "cam_z": 5.4, "scale": 11.6,
    },
    "curl": {
        "start": CURL_START, "peak": CURL_PEAK,
        "prop": "dumbbells", "yaw": -10.0, "cam_z": 5.4, "scale": 11.6,
    },
    "triceps": {
        "start": TRICEP_START, "peak": TRICEP_PEAK,
        "prop": "cable", "yaw": -12.0, "cam_z": 5.4, "scale": 11.6,
    },
    "lateral_raise": {
        "start": LATERAL_START, "peak": LATERAL_PEAK,
        "prop": "dumbbells", "yaw": -10.0, "cam_z": 5.4, "scale": 11.6,
    },
    "fly": {
        "start": FLY_START, "peak": FLY_PEAK,
        "prop": "dumbbells", "bench": True, "yaw": -18.0, "cam_z": 2.6, "scale": 8.5,
    },
    "lunge": {
        "start": LUNGE_START, "peak": LUNGE_PEAK,
        "prop": "dumbbells", "yaw": -16.0, "cam_z": 5.2, "scale": 11.6,
    },
    "leg_machine": {
        "start": LEG_EXT_START, "peak": LEG_EXT_PEAK,
        "prop": "bench_seat", "yaw": -20.0, "cam_z": 4.4, "scale": 10.0,
    },
    "calf_raise": {
        "start": CALF_START, "peak": CALF_PEAK,
        "prop": None, "yaw": -12.0, "cam_z": 5.4, "scale": 11.6,
    },
    "crunch": {
        "start": CRUNCH_START, "peak": CRUNCH_PEAK,
        "prop": None, "yaw": -16.0, "cam_z": 3.2, "scale": 9.0,
    },
    "hip_thrust": {
        "start": GLUTE_BRIDGE_START, "peak": GLUTE_BRIDGE_PEAK,
        "prop": None, "yaw": -16.0, "cam_z": 3.2, "scale": 9.0,
    },
    "push_up": {
        "start": PUSHUP_START, "peak": PUSHUP_PEAK,
        "prop": None, "yaw": -16.0, "cam_z": 2.8, "scale": 8.6,
    },
    "swing": {
        "start": SWING_START, "peak": SWING_PEAK,
        "prop": "kettlebell", "yaw": -12.0, "cam_z": 5.4, "scale": 11.6,
    },
    "rollout": {
        "start": ROLLOUT_START, "peak": ROLLOUT_PEAK,
        "prop": None, "yaw": -16.0, "cam_z": 3.0, "scale": 9.5,
    },
    "wrist_grip": {
        "start": FARMER_START, "peak": FARMER_PEAK,
        "prop": "dumbbells", "yaw": -14.0, "cam_z": 5.4, "scale": 11.6,
    },
    "childs_pose": {
        "start": CHILDS_POSE, "peak": SUPERMAN,
        "prop": None, "yaw": -18.0, "cam_z": 3.4, "scale": 9.2,
    },
    "seated_twist": {
        "start": SEATED_TWIST, "peak": SEATED_TWIST,
        "prop": None, "yaw": -16.0, "cam_z": 4.2, "scale": 9.8,
    },
    "standing_stretch": {
        "start": STANDING_STRETCH, "peak": NECK_STRETCH,
        "prop": None, "yaw": -10.0, "cam_z": 5.4, "scale": 11.6,
    },
    "cardio": {
        "start": STRIDE_A, "peak": STRIDE_B,
        "prop": None, "yaw": -14.0, "cam_z": 5.4, "scale": 11.6,
    },
}

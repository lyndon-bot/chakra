#!/usr/bin/env python3
"""Build the P1.12 accepted exercise wiki dataset.

Reads the pinned structural catalog, the public-domain exercise how-to steps,
and the read-only muscle/region citation library.  Writes
``assets/data/exercise_wiki.json``.

The generated summaries and technique paraphrases are template-based and
machine-assisted.  They are intentionally conservative: every substantive
statement maps to an E4 claim with a caveat, and the reference works are not
presented as D-23 journal/institutional evidence.

Reruns reproduce the accepted P1.12 dataset (approved on 2026-12-30 after the
Approver merge).  Evidence grades, caveats, citations, and medical wording are
unchanged by acceptance.
"""

from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path
from typing import Iterable

ROOT = Path(__file__).resolve().parents[1]
DATE = "2026-12-30"
CATALOG_PATH = ROOT / "assets/data/exercise_catalog.json"
HOWTO_PATH = ROOT / "assets/data/exercise_howto.json"
MUSCLE_WIKI_PATH = ROOT / "assets/data/muscle_wiki.json"
OUTPUT_PATH = ROOT / "assets/data/exercise_wiki.json"

REF_MUSCLE_MAP = "cite.reference_work.muscle_map_1_2_2"
REF_FREE_EXERCISE_DB = "cite.reference_work.free_exercise_db_a304abf"

# ---------------------------------------------------------------------------
# Label dictionaries (EN/ES).  These are prose labels, not taxonomy IDs.
# ---------------------------------------------------------------------------

CLASS_LABELS = {
    "compound": ("compound (multi-joint)", "compuesto (multarticular)"),
    "isolation": ("single-joint isolation", "de aislamiento (una articulación)"),
    "cardio": ("cardio", "cardio"),
    "mobility": ("mobility", "de movilidad"),
    "balance": ("balance", "de equilibrio"),
}

CATEGORY_LABELS = {
    "strength": ("strength", "fuerza"),
    "stretching": ("stretching", "estiramiento"),
    "plyometrics": ("plyometrics", "pliometría"),
    "cardio": ("cardio", "cardio"),
    "powerlifting": ("powerlifting", "levantamiento de potencia"),
    "strongman": ("strongman", "pruebas de fuerza (strongman)"),
    "olympic_weightlifting": ("Olympic weightlifting", "halterofilia"),
}

PATTERN_LABELS = {
    "squat": ("squat", "de sentadilla"),
    "lunge": ("lunge", "de zancada"),
    "hinge": ("hip-hinge", "de bisagra de cadera"),
    "horizontal_push": ("horizontal push", "de empuje horizontal"),
    "vertical_push": ("vertical push", "de empuje vertical"),
    "horizontal_pull": ("horizontal pull", "de tirón horizontal"),
    "vertical_pull": ("vertical pull", "de tirón vertical"),
    "carry": ("carry", "de acarreo"),
    "rotation": ("rotation", "de rotación"),
    "anti_rotation": ("anti-rotation", "de antirrotación"),
    "anti_extension": ("anti-extension", "de anti-extensión"),
    "anti_lateral_flexion": ("anti-lateral-flexion", "de antiflexión lateral"),
    "locomotion": ("locomotion", "de locomoción"),
    "jump": ("jump", "de salto"),
    "throw": ("throw", "de lanzamiento"),
    "stretch": ("stretch", "de estiramiento"),
    "balance": ("balance", "de equilibrio"),
    "joint_action": ("single-joint", "de una sola articulación"),
    "other": (
        "mixed/other (flagged for review)",
        "mixto/otro (marcado para revisión)",
    ),
}

JOINT_ACTION_LABELS = {
    "shoulder_flexion": ("shoulder flexion", "flexión del hombro"),
    "shoulder_extension": ("shoulder extension", "extensión del hombro"),
    "shoulder_abduction": ("shoulder abduction", "abducción del hombro"),
    "shoulder_adduction": ("shoulder adduction", "aducción del hombro"),
    "shoulder_horizontal_abduction": (
        "shoulder horizontal abduction",
        "abducción horizontal del hombro",
    ),
    "shoulder_horizontal_adduction": (
        "shoulder horizontal adduction",
        "aducción horizontal del hombro",
    ),
    "shoulder_external_rotation": (
        "shoulder external rotation",
        "rotación externa del hombro",
    ),
    "shoulder_internal_rotation": (
        "shoulder internal rotation",
        "rotación interna del hombro",
    ),
    "scapular_elevation": ("scapular elevation", "elevación escapular"),
    "scapular_depression": ("scapular depression", "depresión escapular"),
    "scapular_protraction": ("scapular protraction", "protracción escapular"),
    "scapular_retraction": ("scapular retraction", "retracción escapular"),
    "elbow_flexion": ("elbow flexion", "flexión del codo"),
    "elbow_extension": ("elbow extension", "extensión del codo"),
    "forearm_pronation": ("forearm pronation", "pronación del antebrazo"),
    "forearm_supination": ("forearm supination", "supinación del antebrazo"),
    "wrist_flexion": ("wrist flexion", "flexión de muñeca"),
    "wrist_extension": ("wrist extension", "extensión de muñeca"),
    "grip": ("grip", "agarre"),
    "neck_flexion": ("neck flexion", "flexión del cuello"),
    "neck_extension": ("neck extension", "extensión del cuello"),
    "neck_rotation": ("neck rotation", "rotación del cuello"),
    "neck_lateral_flexion": (
        "neck lateral flexion",
        "flexión lateral del cuello",
    ),
    "trunk_flexion": ("trunk flexion", "flexión del tronco"),
    "trunk_extension": ("trunk extension", "extensión del tronco"),
    "trunk_lateral_flexion": (
        "trunk lateral flexion",
        "flexión lateral del tronco",
    ),
    "trunk_rotation": ("trunk rotation", "rotación del tronco"),
    "hip_flexion": ("hip flexion", "flexión de cadera"),
    "hip_extension": ("hip extension", "extensión de cadera"),
    "hip_abduction": ("hip abduction", "abducción de cadera"),
    "hip_adduction": ("hip adduction", "aducción de cadera"),
    "hip_external_rotation": (
        "hip external rotation",
        "rotación externa de cadera",
    ),
    "hip_internal_rotation": (
        "hip internal rotation",
        "rotación interna de cadera",
    ),
    "knee_flexion": ("knee flexion", "flexión de rodilla"),
    "knee_extension": ("knee extension", "extensión de rodilla"),
    "ankle_dorsiflexion": (
        "ankle dorsiflexion",
        "dorsiflexión del tobillo",
    ),
    "ankle_plantarflexion": (
        "ankle plantarflexion",
        "flexión plantar del tobillo",
    ),
    "ankle_inversion": ("ankle inversion", "inversión del tobillo"),
    "ankle_eversion": ("ankle eversion", "eversión del tobillo"),
    "toe_flexion": ("toe flexion", "flexión de los dedos del pie"),
    "toe_extension": ("toe extension", "extensión de los dedos del pie"),
    "other": (
        "mixed joint action (flagged for review)",
        "acción articular mixta (marcada para revisión)",
    ),
}

FAMILY_LABELS = {
    "machine": ("machine", "máquina"),
    "free_weights": ("free weights", "peso libre"),
    "weighted_calisthenics": ("weighted calisthenics", "calistenia con peso"),
    "bodyweight_calisthenics": (
        "bodyweight / calisthenics",
        "peso corporal / calistenia",
    ),
    "bands_suspension": ("bands / suspension", "bandas / suspensión"),
    "cardio_equipment": ("cardio equipment", "equipo de cardio"),
    "conditioning_functional": (
        "conditioning / functional",
        "acondicionamiento / funcional",
    ),
}

# (EN label, ES label, EN phrase with article where needed, ES phrase)
SUBTYPE_LABELS = {
    "selectorized_machine": (
        "selectorized machine",
        "máquina de selección",
        "a selectorized machine",
        "una máquina de selección",
    ),
    "plate_loaded_machine": (
        "plate-loaded machine",
        "máquina de carga de discos",
        "a plate-loaded machine",
        "una máquina de carga de discos",
    ),
    "cable_machine": (
        "cable machine",
        "máquina de poleas",
        "a cable machine",
        "una máquina de poleas",
    ),
    "smith_machine": (
        "Smith machine",
        "máquina Smith",
        "a Smith machine",
        "una máquina Smith",
    ),
    "leg_press_machine": (
        "leg press machine",
        "prensa de piernas",
        "a leg press machine",
        "una prensa de piernas",
    ),
    "hack_squat_machine": (
        "hack squat machine",
        "máquina de sentadilla hack",
        "a hack squat machine",
        "una máquina de sentadilla hack",
    ),
    "leg_extension_machine": (
        "leg extension machine",
        "máquina de extensión de piernas",
        "a leg extension machine",
        "una máquina de extensión de piernas",
    ),
    "leg_curl_machine": (
        "leg curl machine",
        "máquina de curl femoral",
        "a leg curl machine",
        "una máquina de curl femoral",
    ),
    "abduction_adduction_machine": (
        "hip abduction/adduction machine",
        "máquina de abducción/aducción de cadera",
        "a hip abduction/adduction machine",
        "una máquina de abducción/aducción de cadera",
    ),
    "chest_press_machine": (
        "chest press machine",
        "máquina de press de pecho",
        "a chest press machine",
        "una máquina de press de pecho",
    ),
    "lat_pulldown_machine": (
        "lat pulldown machine",
        "máquina de jalón al pecho",
        "a lat pulldown machine",
        "una máquina de jalón al pecho",
    ),
    "seated_row_machine": (
        "seated row machine",
        "máquina de remo sentado",
        "a seated row machine",
        "una máquina de remo sentado",
    ),
    "pec_deck_machine": (
        "pec deck machine",
        "máquina de aperturas (pec deck)",
        "a pec deck machine",
        "una máquina de aperturas (pec deck)",
    ),
    "shoulder_press_machine": (
        "shoulder press machine",
        "máquina de press de hombros",
        "a shoulder press machine",
        "una máquina de press de hombros",
    ),
    "calf_raise_machine": (
        "calf raise machine",
        "máquina de elevación de pantorrillas",
        "a calf raise machine",
        "una máquina de elevación de pantorrillas",
    ),
    "glute_kickback_machine": (
        "glute kickback machine",
        "máquina de patada de glúteo",
        "a glute kickback machine",
        "una máquina de patada de glúteo",
    ),
    "assisted_machine": (
        "assisted machine",
        "máquina asistida",
        "an assisted machine",
        "una máquina asistida",
    ),
    "back_extension_machine": (
        "back extension machine",
        "máquina de extensión de espalda",
        "a back extension machine",
        "una máquina de extensión de espalda",
    ),
    "ab_crunch_machine": (
        "ab crunch machine",
        "máquina de abdominales",
        "an ab crunch machine",
        "una máquina de abdominales",
    ),
    "other_machine": (
        "other machine",
        "otra máquina",
        "another machine",
        "otra máquina",
    ),
    "barbell": ("barbell", "barra", "a barbell", "una barra"),
    "dumbbell": ("dumbbell", "mancuerna", "a dumbbell", "una mancuerna"),
    "kettlebell": (
        "kettlebell",
        "pesa rusa (kettlebell)",
        "a kettlebell",
        "una pesa rusa (kettlebell)",
    ),
    "ez_bar": ("EZ bar", "barra EZ", "an EZ bar", "una barra EZ"),
    "weight_plate": (
        "weight plate",
        "disco de peso",
        "a weight plate",
        "un disco de peso",
    ),
    "landmine": (
        "landmine",
        "soporte landmine",
        "a landmine",
        "un soporte landmine",
    ),
    "trap_bar": (
        "trap bar",
        "barra hexagonal (trap bar)",
        "a trap bar",
        "una barra hexagonal (trap bar)",
    ),
    "other_free_weights": (
        "other free weights",
        "otro peso libre",
        "other free weights",
        "otro peso libre",
    ),
    "weight_vest": (
        "weight vest",
        "chaleco con peso",
        "a weight vest",
        "un chaleco con peso",
    ),
    "dip_belt": (
        "dip belt",
        "cinturón de lastre",
        "a dip belt",
        "un cinturón de lastre",
    ),
    "chains": ("chains", "cadenas", "chains", "cadenas"),
    "weighted_bodyweight": (
        "weighted body weight",
        "peso corporal lastrado",
        "weighted body weight",
        "peso corporal lastrado",
    ),
    "other_weighted_calisthenics": (
        "other weighted calisthenics",
        "otra calistenia con peso",
        "other weighted calisthenics",
        "otra calistenia con peso",
    ),
    "bodyweight": (
        "bodyweight",
        "peso corporal",
        "body weight",
        "el peso corporal",
    ),
    "floor": ("floor", "suelo", "the floor", "el suelo"),
    "pull_up_bar": (
        "pull-up bar",
        "barra de dominadas",
        "a pull-up bar",
        "una barra de dominadas",
    ),
    "dip_bars": (
        "dip bars",
        "barras paralelas para fondos",
        "dip bars",
        "barras paralelas para fondos",
    ),
    "parallettes": (
        "parallettes",
        "barras paralelas bajas (parallettes)",
        "parallettes",
        "barras paralelas bajas",
    ),
    "rings": ("rings", "anillas", "rings", "anillas"),
    "bench": ("bench", "banco", "a bench", "un banco"),
    "box": ("box", "cajón", "a box", "un cajón"),
    "stability_ball": (
        "stability ball",
        "pelota de estabilidad",
        "a stability ball",
        "una pelota de estabilidad",
    ),
    "ab_wheel": (
        "ab wheel",
        "rueda abdominal",
        "an ab wheel",
        "una rueda abdominal",
    ),
    "foam_roller": (
        "foam roller",
        "rodillo de espuma",
        "a foam roller",
        "un rodillo de espuma",
    ),
    "wall": ("wall", "pared", "a wall", "una pared"),
    "other_bodyweight": (
        "other bodyweight equipment",
        "otro equipo de peso corporal",
        "other bodyweight equipment",
        "otro equipo de peso corporal",
    ),
    "resistance_band": (
        "resistance band",
        "banda de resistencia",
        "a resistance band",
        "una banda de resistencia",
    ),
    "resistance_tube": (
        "resistance tube",
        "tubo de resistencia",
        "a resistance tube",
        "un tubo de resistencia",
    ),
    "suspension_trainer": (
        "suspension trainer",
        "entrenador de suspensión",
        "a suspension trainer",
        "un entrenador de suspensión",
    ),
    "other_bands_suspension": (
        "other band or suspension equipment",
        "otro equipo de bandas o suspensión",
        "other band or suspension equipment",
        "otro equipo de bandas o suspensión",
    ),
    "treadmill": (
        "treadmill",
        "cinta de correr",
        "a treadmill",
        "una cinta de correr",
    ),
    "stationary_bike": (
        "stationary bike",
        "bicicleta estática",
        "a stationary bike",
        "una bicicleta estática",
    ),
    "elliptical": (
        "elliptical",
        "elíptica",
        "an elliptical",
        "una elíptica",
    ),
    "rower": ("rower", "remo ergómetro", "a rower", "un remo ergómetro"),
    "stair_climber": (
        "stair climber",
        "escaladora",
        "a stair climber",
        "una escaladora",
    ),
    "skierg": ("SkiErg", "SkiErg", "a SkiErg", "un SkiErg"),
    "arm_ergometer": (
        "arm ergometer",
        "ergómetro de brazos",
        "an arm ergometer",
        "un ergómetro de brazos",
    ),
    "other_cardio_equipment": (
        "other cardio equipment",
        "otro equipo de cardio",
        "other cardio equipment",
        "otro equipo de cardio",
    ),
    "sled": ("sled", "trineo", "a sled", "un trineo"),
    "battle_rope": (
        "battle rope",
        "cuerdas de batalla",
        "battle ropes",
        "cuerdas de batalla",
    ),
    "medicine_ball": (
        "medicine ball",
        "balón medicinal",
        "a medicine ball",
        "un balón medicinal",
    ),
    "farmer_handles": (
        "farmer handles",
        "asas de farmer",
        "farmer handles",
        "asas de farmer",
    ),
    "sandbag": (
        "sandbag",
        "saco de arena",
        "a sandbag",
        "un saco de arena",
    ),
    "tire": ("tire", "neumático", "a tire", "un neumático"),
    "plyo_box": (
        "plyo box",
        "cajón pliométrico",
        "a plyo box",
        "un cajón pliométrico",
    ),
    "other_conditioning_functional": (
        "other conditioning equipment",
        "otro equipo de acondicionamiento",
        "other conditioning equipment",
        "otro equipo de acondicionamiento",
    ),
}

START_POSITIONS = {
    "hanging": ("in a hanging position", "en suspensión"),
    "support": ("in a supported position", "en posición de apoyo"),
    "side_lying": ("in a side-lying position", "en decúbito lateral"),
    "prone": ("in a prone position", "en decúbito prono"),
    "plank": ("in a plank position", "en posición de plancha"),
    "all_fours": ("on hands and knees", "en cuadrupedia"),
    "supine": ("in a supine position", "en decúbito supino"),
    "seated": ("in a seated position", "en posición sedente"),
    "kneeling": ("in a kneeling position", "en posición de rodillas"),
    "split_stance": ("in a split stance", "en posición de zancada"),
    "bent_over": (
        "with the torso bent forward",
        "con el tronco inclinado hacia delante",
    ),
    "standing": ("in a standing position", "en bipedestación"),
    "cardio_setup": (
        "on the cardio equipment as described",
        "en el equipo de cardio según se describe",
    ),
    "default": (
        "in the starting position described by the source steps",
        "en la posición inicial que describen los pasos de origen",
    ),
}

SUPPORT_PHRASES = {
    "incline_bench": ("on an incline bench", "en un banco inclinado"),
    "decline_bench": ("on a decline bench", "en un banco declinado"),
    "bench": ("on a bench", "en un banco"),
    "stability_ball": (
        "on a stability ball",
        "sobre una pelota de estabilidad",
    ),
    "machine": ("on the machine", "en la máquina"),
    "cable": ("at the cable station", "en la estación de poleas"),
    "wall": ("at a wall", "junto a una pared"),
    "box_step": ("on a box or step", "sobre un cajón o escalón"),
    "rack": ("in a rack", "en un soporte"),
    "pullup_bar": ("at a pull-up bar", "en una barra de dominadas"),
    "dip_bars": ("on dip bars", "en barras paralelas"),
    "rings": ("on rings", "en anillas"),
    "suspension": (
        "with suspension straps",
        "con correas de suspensión",
    ),
    "chair": ("with a chair", "con una silla"),
    "floor": ("on the floor", "en el suelo"),
}

GRIP_TYPE_PHRASES = {
    "overhand": ("overhand (pronated)", "prono (palmas hacia abajo)"),
    "underhand": ("underhand (supinated)", "supino (palmas hacia arriba)"),
    "neutral": ("neutral", "neutro"),
    "mixed": ("mixed", "mixto"),
    "false": ("false", "falso"),
    "hook": ("hook", "en gancho"),
}

WIDTH_PHRASES = {
    "wide": ("wide", "amplio"),
    "close": ("close", "cerrado"),
    "shoulder_width": ("shoulder-width", "al ancho de los hombros"),
}

CUE_PHRASES = {
    "slow": (
        "a slow or controlled tempo",
        "un ritmo lento o controlado",
    ),
    "hold": (
        "a pause or hold at the end range where indicated",
        "una pausa o mantenimiento al final del recorrido cuando se indica",
    ),
    "breathe_both": (
        "breathing out during the effort and in on the return where indicated",
        "exhalar durante el esfuerzo e inhalar al regresar cuando se indica",
    ),
    "breathe_out": (
        "breathing out during the effort where indicated",
        "exhalar durante el esfuerzo cuando se indica",
    ),
    "breathe_in": (
        "breathing in as indicated",
        "inhalar según se indica",
    ),
    "full_range": (
        "the range of motion described in the steps",
        "el recorrido de movimiento descrito en los pasos",
    ),
    "other_side": (
        "repeating on the opposite side where indicated",
        "repetir en el lado opuesto cuando se indica",
    ),
    "squeeze": (
        "a squeeze at the end of the movement where described",
        "un apretón al final del movimiento cuando se describe",
    ),
    "back": (
        "keeping the trunk position described in the steps",
        "mantener la posición del tronco descrita en los pasos",
    ),
    "explosive": (
        "an explosive or powerful intent where described",
        "una intención explosiva o potente cuando se describe",
    ),
}

CAVEAT_CLASSIFICATION = {
    "en": (
        "Candidate project classification from the pinned reference catalog "
        "(muscle-map 1.2.2 and free-exercise-db a304abf2); classification, "
        "movement, and equipment rules are candidate judgments, not "
        "peer-reviewed biomechanical evidence. Reference works do not satisfy "
        "D-23. Educational description only; not diagnosis, treatment, or "
        "exercise prescription."
    ),
    "es": (
        "Clasificación candidata del proyecto tomada del catálogo de referencia "
        "fijado (muscle-map 1.2.2 y free-exercise-db a304abf2); las reglas de "
        "clasificación, movimiento y equipamiento son juicios candidatos, no "
        "evidencia biomecánica revisada por pares. Las obras de referencia no "
        "cumplen el estándar D-23. Descripción educativa; no constituye "
        "diagnóstico, tratamiento ni prescripción de ejercicio."
    ),
}

CAVEAT_TECHNIQUE = {
    "en": (
        "Paraphrase of the public-domain free-exercise-db instructions "
        "(commit a304abf2), generated with machine assistance; it is not a full "
        "translation, individualized coaching, safety screening, or medical "
        "advice. Not reviewed by an Exercise Scientist; source steps may omit "
        "setup or safety details."
    ),
    "es": (
        "Paráfrasis de las instrucciones de dominio público de free-exercise-db "
        "(commit a304abf2), generada con asistencia de máquina; no es una "
        "traducción completa, entrenamiento individualizado, evaluación de "
        "seguridad ni consejo médico. No revisada por un Exercise Scientist; "
        "los pasos de origen pueden omitir detalles de preparación o seguridad."
    ),
}

CAVEAT_TECHNIQUE_REVIEW_AUTHORED = {
    "en": (
        "The project's review-authored step flow in exercise_howto.json was "
        "paraphrased for this exercise because the pinned source lacks a usable "
        "flow; the free-exercise-db citation covers exercise identity and "
        "metadata only. Machine-assisted text; not a full translation, "
        "individualized coaching, or medical advice. Not reviewed by an "
        "Exercise Scientist."
    ),
    "es": (
        "Se parafraseó el flujo de pasos redactado por revisión del proyecto en "
        "exercise_howto.json porque la fuente fijada no tiene un flujo "
        "utilizable; la cita de free-exercise-db cubre solo la identidad y los "
        "metadatos del ejercicio. Texto asistido por máquina; no es una "
        "traducción completa, entrenamiento individualizado ni consejo médico. "
        "No revisado por un Exercise Scientist."
    ),
}

CAVEAT_MUSCLE = {
    "en": (
        "Reference muscle mapping from muscle-map 1.2.2; weights (1.0 primary, "
        "0.6 assisting, 0.3 light) are a teaching emphasis model, not measured "
        "activation percentages or a guarantee of results. Indirect citation "
        "links describe the named muscles generally and do not test this "
        "exercise. Not medical advice."
    ),
    "es": (
        "El mapeo muscular de referencia proviene de muscle-map 1.2.2; los pesos "
        "(1.0 principal, 0.6 asistente, 0.3 ligero) son un modelo de énfasis "
        "didáctico, no porcentajes de activación medidos ni una garantía de "
        "resultados. Las citas indirectas describen los músculos nombrados en "
        "general y no evalúan este ejercicio. No es consejo médico."
    ),
}

INDIRECT_NOTE = {
    "en": (
        "Indirect citations are optional general anatomy context for the named "
        "muscles; they do not test this exercise or its specific recruitment."
    ),
    "es": (
        "Las citas indirectas son contexto anatómico general opcional de los "
        "músculos nombrados; no evalúan este ejercicio ni su reclutamiento "
        "específico."
    ),
}


def load_json(path: Path):
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def join_en(items: Iterable[str]) -> str:
    values = list(items)
    if not values:
        return ""
    if len(values) == 1:
        return values[0]
    if len(values) == 2:
        return f"{values[0]} and {values[1]}"
    return f"{', '.join(values[:-1])}, and {values[-1]}"


def join_es(items: Iterable[str]) -> str:
    values = list(items)
    if not values:
        return ""
    if len(values) == 1:
        return values[0]
    if len(values) == 2:
        return f"{values[0]} y {values[1]}"
    return f"{', '.join(values[:-1])} y {values[-1]}"


def semicolon(items: Iterable[str]) -> str:
    return "; ".join(items)


def article_for_en(word: str) -> str:
    lowered = word.lower()
    if lowered.startswith(("overhand", "underhand", "assisted", "arm", "ab ", "ez ")):
        return "an"
    return "a"


def detect_start_position(steps: list[str], pattern: str, family: str) -> str:
    """Pick the earliest explicit position cue in the first three steps.

    Earliest-match avoids a later transition (for example "plank position" in
    a burpee description after "Start standing") overriding the actual start.
    Ties are resolved by the order of the checks, with specific body positions
    before the generic standing check.
    """
    text = " ".join(steps[:3]).lower()
    checks = [
        ("hanging", r"\bhang(ing)?\b"),
        (
            "side_lying",
            r"\blie\b[^.]*\bside\b|\blying\b[^.]*\bside\b|"
            r"\blay\b[^.]*\bside\b|\blying on (your )?side\b|"
            r"\bside-lying\b",
        ),
        (
            "prone",
            r"\blie\b[^.]*\b(face down|prone|stomach)\b|"
            r"\blying\b[^.]*\b(face down|prone|stomach)\b|"
            r"\blay\b[^.]*\b(chest down|face down|prone|stomach)\b|"
            r"\bchest down\b|\bchest supported\b|"
            r"\blean into an? (incline )?bench\b|"
            r"\bprone\b|\bface down\b|\bfacedown\b",
        ),
        (
            "plank",
            r"\bplank\b|\bpush-up position\b|\bpushup position\b|"
            r"\bon your toes and your hands\b|"
            r"\bas though you were doing a pushup\b",
        ),
        (
            "all_fours",
            r"\bon (your )?hands and knees\b|\ball fours\b",
        ),
        (
            "supine",
            r"\blie\b[^.]*\b(back|floor|mat|bench|ball)\b|"
            r"\blying\b[^.]*\b(back|floor|mat|bench|ball|down)\b|"
            r"\blay\b[^.]*\b(back|floor|mat|bench|ball)\b|"
            r"\bsupine\b|\bon your back\b|\blie back\b|\blay back\b|"
            r"\blie down\b|\blay down\b|\blay on\b|"
            r"\bflat bench\b|\bon the flat bench\b",
        ),
        (
            "seated",
            r"\bsit\b|\bseated\b|\bsitting\b|\badjust the seat\b|"
            r"\bseat yourself\b|\bseat\b|\badjust the knee pad\b",
        ),
        (
            "kneeling",
            r"\bkneel\b|\bkneeling\b|\bon your knees\b|"
            r"\bfrom your knees\b",
        ),
        (
            "split_stance",
            r"\bsplit stance\b|\blunge position\b|"
            r"\bone foot (forward|in front)\b",
        ),
        (
            "bent_over",
            r"\bbent over\b|\bbend over\b|"
            r"\bbend (forward )?at the (waist|hips)\b|"
            r"\bbend at the hip\b|"
            r"\bbend (your )?(torso|trunk)[^.]*\bat the (waist|hips)\b",
        ),
        (
            "standing",
            r"\bstand\b|\bstanding\b|\bstep under\b|"
            r"\bposition your legs\b|"
            r"\bapproach the (bar|barbell|weight|machine)\b|"
            r"\bfacing (a|the) [^.]*\b(pulley|cable|wall)\b|"
            r"\bposition yourself upright\b|\buse a sturdy object\b|"
            r"\bstep forward\b|\bstance\b|\bupright (posture|stance)\b|"
            r"\bathletic (position|stance)\b|\brelaxed position\b|"
            r"\bsprint\b|\brunning\b|\bwalking\b|\bjogging\b|"
            r"\bfacing your partner\b|\bclasp (your )?(hands|fingers)\b|"
            r"\bshoulders relaxed\b|\barms to your sides\b|"
            r"\bfeet flat on the floor\b|\bbetween your feet\b|"
            r"\blean back\b|\bbody erect\b|"
            r"\barms extended straight out in front\b|\bupright\b|"
            r"\bfacing the (attachment|weight stack|machine)\b|"
            r"\bface away from the (attachment|pulley)\b|"
            r"\bface the weight stack\b|\bhips and knees extended\b|"
            r"\bfeet should be wide\b",
        ),
        (
            "cardio_setup",
            r"\bstep onto\b|"
            r"\bon the (treadmill|elliptical|bike|rower|machine)\b",
        ),
        (
            "support",
            r"\bhold your body at arms length\b|\babove the bars\b|"
            r"\bhold yourself (up )?above the bars\b",
        ),
    ]
    best: str | None = None
    best_index: int | None = None
    for key, pattern_re in checks:
        match = re.search(pattern_re, text)
        if match is None:
            continue
        if best_index is None or match.start() < best_index:
            best = key
            best_index = match.start()
    if best is not None:
        return best
    if pattern == "vertical_pull" and re.search(
        r"\bpull-up bar\b|\bchin-up bar\b|\bpullup bar\b|"
        r"\bpull-up apparatus\b",
        text,
    ):
        return "hanging"
    if family == "cardio_equipment":
        return "cardio_setup"
    return "default"


def detect_support(steps: list[str]) -> str | None:
    text = " ".join(steps[:2]).lower()
    checks = [
        ("incline_bench", r"\bincline\b[^.]*\bbench\b"),
        ("decline_bench", r"\bdecline\b[^.]*\bbench\b"),
        ("bench", r"\bbench\b"),
        ("stability_ball", r"\b(stability|exercise|swiss)\s+ball\b"),
        (
            "pullup_bar",
            r"\b(pull-up|chin-up|pullup|chinup)\s+bar\b|"
            r"\bpull-up apparatus\b|\boverhead bar\b",
        ),
        ("dip_bars", r"\b(dip|parallel)\s+bars?\b"),
        ("suspension", r"\bsuspension\b"),
        ("rings", r"\brings?\b"),
        ("cable", r"\bcable\b|\bpulley\b"),
        ("machine", r"\bmachine\b|\bweight stack\b|\bselectorized\b"),
        ("rack", r"\brack\b"),
        ("wall", r"\bwall\b"),
        (
            "box_step",
            r"\b(box|platform)\b|\b(in front of|onto|on) (a |the )?step\b",
        ),
        ("chair", r"\bchair\b"),
        ("floor", r"\bon (the )?(floor|mat)\b|\bfloor or (exercise )?mat\b"),
    ]
    for key, pattern in checks:
        if re.search(pattern, text):
            return key
    return None


def detect_grips(steps: list[str]) -> tuple[str | None, str | None]:
    text = " ".join(steps[:2]).lower()
    grip_type = None
    for key, pattern in [
        ("overhand", r"\boverhand\b|\bpronated\b|palms? (facing )?down"),
        ("underhand", r"\bunderhand\b|\bsupinated\b|palms? (facing )?up"),
        (
            "neutral",
            r"\bneutral grip\b|\bhammer grip\b|"
            r"palms facing each other|palms face each other",
        ),
        ("mixed", r"\bmixed grip\b|\balternate grip\b"),
        ("false", r"\bfalse grip\b"),
        ("hook", r"\bhook grip\b"),
    ]:
        if re.search(pattern, text):
            grip_type = key
            break

    width_hits = []
    if re.search(r"\b(wide|wider)\b[^.]{0,24}\bgrip\b|\bwide-grip\b", text):
        width_hits.append("wide")
    if re.search(
        r"\b(close|narrow)\b[^.]{0,24}\bgrip\b|\bclose-grip\b",
        text,
    ):
        width_hits.append("close")
    if re.search(
        r"\bshoulder[- ]width\b[^.]{0,24}\bgrip\b|"
        r"\bgrip\b[^.]{0,24}\bshoulder[- ]width\b",
        text,
    ):
        width_hits.append("shoulder_width")
    width = width_hits[0] if len(width_hits) == 1 else None
    return grip_type, width


def detect_cues(steps: list[str]) -> list[str]:
    text = " ".join(steps).lower()
    cues: list[str] = []
    if re.search(r"\bslowly\b|\bcontrolled\b|\bunder control\b", text):
        cues.append("slow")
    if re.search(
        r"\bpause\b|\bhold (the )?(contraction|position|stretch|for)\b|"
        r"\bhold\b[^.]{0,40}\b(for )?(a|one|\d+)\s+seconds?\b|"
        r"\bfor (a|one|\d+)\s+seconds?\b",
        text,
    ):
        cues.append("hold")
    exhale = bool(re.search(r"\bexhale\b|\bbreath(e|ing)? out\b", text))
    inhale = bool(re.search(r"\binhale\b|\bbreath(e|ing)? in\b", text))
    if exhale and inhale:
        cues.append("breathe_both")
    elif exhale:
        cues.append("breathe_out")
    elif inhale:
        cues.append("breathe_in")
    if re.search(
        r"\bfull range\b|\bfull extension\b|\bfull stretch\b|\bas far as\b",
        text,
    ):
        cues.append("full_range")
    if re.search(
        r"\bopposite (arm|leg|side)\b|\bother (arm|leg|side)\b|"
        r"\bswitch (sides?|legs?|arms?)\b",
        text,
    ):
        cues.append("other_side")
    if re.search(r"\bsqueeze\b", text):
        cues.append("squeeze")
    if re.search(
        r"\bback straight\b|\bkeep your back\b|\bflat back\b",
        text,
    ):
        cues.append("back")
    if re.search(r"\bexplosive(ly)?\b|\bpowerfully\b", text):
        cues.append("explosive")
    return cues[:3]


def support_for(
    start: str,
    support: str | None,
) -> tuple[str, str] | None:
    if not support or start == "cardio_setup":
        return None
    if support == "floor":
        if start in {
            "supine",
            "prone",
            "side_lying",
            "plank",
            "all_fours",
            "kneeling",
            "default",
        }:
            return SUPPORT_PHRASES["floor"]
        return None
    if support in {"bench", "incline_bench", "decline_bench"}:
        if start == "standing":
            return {
                "bench": ("at a bench", "junto a un banco"),
                "incline_bench": (
                    "at an incline bench",
                    "junto a un banco inclinado",
                ),
                "decline_bench": (
                    "at a decline bench",
                    "junto a un banco declinado",
                ),
            }[support]
        return SUPPORT_PHRASES[support]
    if support == "box_step" and start == "standing":
        return ("in front of a box or step", "frente a un cajón o escalón")
    if support == "machine" and start == "standing":
        return ("at the machine", "en la máquina")
    if support == "machine" and start == "seated":
        return ("on the machine", "en la máquina")
    if support == "bench" and start == "seated":
        return ("on a bench", "en un banco")
    if support == "stability_ball" and start == "standing":
        return (
            "with a stability ball",
            "con una pelota de estabilidad",
        )
    if support == "pullup_bar" and start in {"hanging", "support"}:
        return ("at a pull-up bar", "en una barra de dominadas")
    if support == "dip_bars" and start in {"hanging", "support"}:
        return ("on dip bars", "en barras paralelas")
    if support == "rings" and start == "support":
        return ("on rings", "en anillas")
    if support == "rack" and start == "standing":
        return ("in a rack", "en un soporte")
    return SUPPORT_PHRASES.get(support)


def grip_phrase(
    grip_type: str | None,
    width: str | None,
) -> tuple[str | None, str | None]:
    if not grip_type and not width:
        return None, None
    if grip_type and width:
        type_en, type_es = GRIP_TYPE_PHRASES[grip_type]
        width_en, width_es = WIDTH_PHRASES[width]
        if width == "shoulder_width":
            return (
                f"{type_en} grip at shoulder width",
                f"agarre {type_es} al ancho de los hombros",
            )
        return (
            f"{type_en}, {width_en} grip",
            f"agarre {type_es} {width_es}",
        )
    if grip_type:
        type_en, type_es = GRIP_TYPE_PHRASES[grip_type]
        return f"{type_en} grip", f"agarre {type_es}"
    assert width is not None
    width_en, width_es = WIDTH_PHRASES[width]
    if width == "shoulder_width":
        return "shoulder-width grip", "agarre al ancho de los hombros"
    return f"{width_en} grip", f"agarre {width_es}"


def infer_start_position(
    start: str,
    name: str,
    record: dict,
    support: str | None,
) -> str:
    """Conservative name/support inference for starts left at default."""
    if start != "default":
        return start
    pattern = record["movement_pattern"]
    plain = re.sub(r"[_-]+", " ", name).strip()
    if support in {"pullup_bar", "rings"} and pattern == "vertical_pull":
        return "hanging"
    if re.search(r"\b(Dip|Dips|Parallel Bars)\b", plain):
        return "support"
    if support == "bench" and "Dip" in plain:
        return "support"
    if "Pyramid" in plain:
        return "prone"
    if "Split Squat" in plain:
        return "split_stance"
    if re.search(r"\b(Bench Press|Bench Fly|Floor Press|Board Press)\b", plain):
        return "supine"
    if support in {"bench", "incline_bench", "decline_bench"} and re.search(
        r"\bPress\b",
        plain,
    ):
        return "supine"
    if re.search(r"\b(Seated|Sitting)\b", plain):
        return "seated"
    if re.search(r"\bBent Over\b", plain):
        return "bent_over"
    if "Lying" in plain:
        # Lying variations are ambiguous (supine vs prone) without a source
        # position keyword; leave the honest default rather than guessing.
        pass
    elif re.search(
        r"\b(deadlift|deadlifts|clean|cleans|snatch|snatches|jerk|jerks|"
        r"press|presses|thruster|thrusters|squat|squats|lunge|lunge|"
        r"swing|swings|carry|carries|walk|walks|run|runs|sprint|sprints|"
        r"jog|jogs|skip|skips|march|marches|rucking|sled|drag|yoke|"
        r"rope climb|standing|wrist rotations|shoulder raise|calf raise|"
        r"calf raises|shrug|shrugs|upright|pushdown|pushdowns|"
        r"pull apart|front raise|front raises|lateral raise|rear delt fly|"
        r"rear lateral raise|overhead triceps extension|circus bell|"
        r"hiking|bound|bounds|stairs|wall drill|acceleration|rack pull|"
        r"rack pulls|windmill|windmills|suspended row|load|loads|"
        r"carioca|front[^.]{0,20}raise|lateral[^.]{0,20}raise)\b",
        plain,
        re.IGNORECASE,
    ):
        return "standing"
    if record["exercise_class"] == "mobility":
        return "standing"
    return "default"


def technique_text(
    name_en: str,
    name_es: str,
    steps: list[str],
    record: dict,
    howto: dict,
) -> tuple[str, str, str]:
    """Return (EN summary, ES summary, instruction origin)."""
    pattern = record["movement_pattern"]
    subtype = record["primary_equipment_subtype_id"]
    support = detect_support(steps)
    start = detect_start_position(
        steps,
        pattern,
        record["primary_equipment_family_id"],
    )
    start = infer_start_position(start, name_en, record, support)
    support_pair = support_for(start, support)
    grip_type, width = detect_grips(steps)
    grip_en, grip_es = grip_phrase(grip_type, width)
    cues = detect_cues(steps)
    origin = howto.get("steps_origin", "free-exercise-db")

    family = record["primary_equipment_family_id"]
    skip_support = family == "machine" and support in {"machine", "cable"}
    if skip_support:
        support_pair = None
    skip_equipment = False
    if support_pair and (
        (support, subtype)
        in {
            ("bench", "bench"),
            ("incline_bench", "bench"),
            ("decline_bench", "bench"),
            ("stability_ball", "stability_ball"),
            ("pullup_bar", "pull_up_bar"),
            ("dip_bars", "dip_bars"),
            ("rings", "rings"),
            ("box_step", "box"),
            ("wall", "wall"),
            ("floor", "floor"),
        }
    ):
        skip_equipment = True

    start_en, start_es = START_POSITIONS[start]
    if support_pair:
        start_en = f"{start_en} {support_pair[0]}"
        start_es = f"{start_es} {support_pair[1]}"

    equip_en = SUBTYPE_LABELS[subtype][2]
    equip_es = SUBTYPE_LABELS[subtype][3]

    setup_en = f"Starting position for {name_en}: {start_en}"
    setup_es = f"Posición inicial de {name_es}: {start_es}"
    if not skip_equipment:
        setup_en += f", using {equip_en}"
        setup_es += f", usando {equip_es}"
    if grip_en and grip_es:
        if skip_equipment:
            setup_en += f" with {article_for_en(grip_en)} {grip_en}"
            setup_es += f" con un {grip_es}"
        else:
            setup_en += f" and {article_for_en(grip_en)} {grip_en}"
            setup_es += f" y un {grip_es}"
    setup_en += "."
    setup_es += "."

    if origin == "review-authored":
        label_en = "The project's review-authored steps"
        label_es = "Los pasos redactados por revisión del proyecto"
    else:
        label_en = "The source steps"
        label_es = "Los pasos de origen"

    # The exercise name is the movement label; the catalog pattern is shown as
    # a classification, not as an instruction sequence.  This avoids inventing
    # exercise-specific execution details that the template cannot verify.
    action_en = (
        f"{name_en}; the catalog currently labels the movement pattern as "
        f"{PATTERN_LABELS[pattern][0]}"
    )
    action_es = (
        f"{name_es}; el catálogo etiqueta actualmente el patrón de movimiento "
        f"como {PATTERN_LABELS[pattern][1]}"
    )
    action_en = f"{label_en} describe how to perform {action_en}."
    action_es = f"{label_es} describen cómo realizar {action_es}."

    cue_en = ""
    cue_es = ""
    if cues:
        cue_en = (
            f"Cues in {label_en.lower()} mention "
            f"{join_en([CUE_PHRASES[c][0] for c in cues])}."
        )
        cue_es = (
            f"Las indicaciones de {label_es.lower()} mencionan "
            f"{join_es([CUE_PHRASES[c][1] for c in cues])}."
        )
    elif re.search(r"\brepeat\b", " ".join(steps).lower()):
        cue_en = f"{label_en} repeat the movement for the prescribed repetitions."
        cue_es = (
            f"{label_es} repiten el movimiento las repeticiones prescritas."
        )

    return (
        " ".join(part for part in [setup_en, action_en, cue_en] if part),
        " ".join(part for part in [setup_es, action_es, cue_es] if part),
        origin,
    )


def classification_text(
    record: dict,
    name_en: str,
    name_es: str,
) -> tuple[str, str]:
    exercise_class = record["exercise_class"]
    category = record["training_category"]
    pattern = record["movement_pattern"]
    joint_action = record["joint_action"]
    subtype = record["primary_equipment_subtype_id"]
    family = record["primary_equipment_family_id"]

    class_en, class_es = CLASS_LABELS[exercise_class]
    category_en, category_es = CATEGORY_LABELS[category]
    pattern_en, pattern_es = PATTERN_LABELS[pattern]

    en_parts = [
        f"{name_en} is classified as a {class_en} exercise in the "
        f"{category_en} category.",
    ]
    es_parts = [
        f"{name_es} se clasifica como un ejercicio {class_es} de la categoría "
        f"{category_es}.",
    ]
    if joint_action:
        joint_en, joint_es = JOINT_ACTION_LABELS[joint_action]
        en_parts.append(
            f"The catalog records a {pattern_en} movement pattern, with the "
            f"recorded joint action of {joint_en}."
        )
        es_parts.append(
            f"El catálogo registra un patrón de movimiento {pattern_es}, con la "
            f"acción articular registrada de {joint_es}."
        )
    else:
        en_parts.append(
            f"The catalog records a {pattern_en} movement pattern."
        )
        es_parts.append(
            f"El catálogo registra un patrón de movimiento {pattern_es}."
        )

    label_en = SUBTYPE_LABELS[subtype][0]
    label_es = SUBTYPE_LABELS[subtype][1]
    family_en, family_es = FAMILY_LABELS[family]
    en_parts.append(
        f"Its primary equipment variant is {label_en}, in the {family_en} "
        f"family."
    )
    es_parts.append(
        f"Su variante principal de equipo es {label_es}, de la familia "
        f"{family_es}."
    )

    variants = record["equipment_variants"]
    if len(variants) > 1:
        extra = [
            variant["equipment_subtype_id"]
            for variant in variants
            if not variant["is_primary"]
        ]
        extra_en = [SUBTYPE_LABELS[v][0] for v in extra]
        extra_es = [SUBTYPE_LABELS[v][1] for v in extra]
        if extra_en:
            en_parts.append(
                "Additional equipment variants listed in the catalog: "
                f"{join_en(extra_en)}."
            )
            es_parts.append(
                "Variantes adicionales registradas en el catálogo: "
                f"{join_es(extra_es)}."
            )

    return " ".join(en_parts), " ".join(es_parts)


def muscle_text(
    record: dict,
    name_en: str,
    name_es: str,
    region_name_en: dict[str, str],
    region_name_es: dict[str, str],
    region_order: dict[str, int],
) -> tuple[str, str]:
    primary = sorted(
        [
            c
            for c in record["muscle_contributions"]
            if c["contribution"] == 1.0
        ],
        key=lambda c: (region_order.get(c["region_id"], 9999), c["region_id"]),
    )
    secondary = sorted(
        [
            c
            for c in record["muscle_contributions"]
            if c["contribution"] < 1.0
        ],
        key=lambda c: (
            -c["contribution"],
            region_order.get(c["region_id"], 9999),
            c["region_id"],
        ),
    )
    primary_en = [region_name_en[c["region_id"]] for c in primary]
    primary_es = [region_name_es[c["region_id"]] for c in primary]
    secondary_en = [region_name_en[c["region_id"]] for c in secondary]
    secondary_es = [region_name_es[c["region_id"]] for c in secondary]

    if len(primary_en) > 6:
        p_en_phrase = f"{len(primary_en)} mapped regions, including: {semicolon(primary_en[:6])}"
        p_es_phrase = f"{len(primary_es)} regiones mapeadas, incluyendo: {semicolon(primary_es[:6])}"
    else:
        p_en_phrase = f"the following regions: {semicolon(primary_en)}"
        p_es_phrase = f"las siguientes regiones: {semicolon(primary_es)}"

    if secondary_en:
        if len(secondary_en) > 6:
            s_en_phrase = (
                f"{len(secondary_en)} mapped regions, including: "
                f"{semicolon(secondary_en[:6])}"
            )
            s_es_phrase = (
                f"{len(secondary_es)} regiones mapeadas, incluyendo: "
                f"{semicolon(secondary_es[:6])}"
            )
            en = (
                f"In the source muscle-mapping model, {name_en} places primary "
                f"emphasis on {p_en_phrase}. Secondary or light emphasis is "
                f"spread across {s_en_phrase}."
            )
            es = (
                f"En el modelo de mapeo muscular de origen, {name_es} pone el "
                f"énfasis principal en {p_es_phrase}. El énfasis secundario o "
                f"ligero se reparte entre {s_es_phrase}."
            )
        else:
            s_en_phrase = f"the following regions: {semicolon(secondary_en)}"
            s_es_phrase = f"las siguientes regiones: {semicolon(secondary_es)}"
            en = (
                f"In the source muscle-mapping model, {name_en} places primary "
                f"emphasis on {p_en_phrase}. Secondary or light emphasis is "
                f"placed on {s_en_phrase}."
            )
            es = (
                f"En el modelo de mapeo muscular de origen, {name_es} pone el "
                f"énfasis principal en {p_es_phrase}. El énfasis secundario o "
                f"ligero se asigna a {s_es_phrase}."
            )
    else:
        en = (
            f"In the source muscle-mapping model, {name_en} places primary "
            f"emphasis on {p_en_phrase}; no secondary or light contributions "
            f"are listed in the source mapping."
        )
        es = (
            f"En el modelo de mapeo muscular de origen, {name_es} pone el "
            f"énfasis principal en {p_es_phrase}; no se registran "
            f"contribuciones secundarias o ligeras en el mapeo de origen."
        )
    return en, es


def main() -> None:
    catalog = load_json(CATALOG_PATH)
    howto = load_json(HOWTO_PATH)
    muscle_wiki = load_json(MUSCLE_WIKI_PATH)

    records = catalog["records"]
    howto_exercises = howto["exercises"]
    if len(records) != 897 or len(howto_exercises) != 897:
        raise SystemExit("expected 897 catalog and how-to records")

    region_by_id = {r["id"]: r for r in muscle_wiki["regions"]}
    region_name_en = {
        rid: r["short_name"]["en"] for rid, r in region_by_id.items()
    }
    region_name_es = {
        rid: r["short_name"]["es"] for rid, r in region_by_id.items()
    }
    region_order = {rid: r["sort_order"] for rid, r in region_by_id.items()}

    # Muscle references for optional indirect context, keyed by subject.
    region_citations: dict[str, list[str]] = {}
    group_citations: dict[str, list[str]] = {}
    for claim in muscle_wiki["claims"]:
        if claim["claim_type"] == "classification":
            continue
        subject_kind = claim["subject_kind"]
        subject_id = claim["subject_id"]
        target = (
            region_citations
            if subject_kind == "muscle_region"
            else group_citations
            if subject_kind == "muscle_group"
            else None
        )
        if target is None:
            continue
        bucket = target.setdefault(subject_id, [])
        for citation_id in claim["citation_ids"]:
            if citation_id not in bucket:
                bucket.append(citation_id)

    def indirect_citations(record: dict, primary: list[str], secondary: list[str]) -> list[str]:
        ordered: list[str] = []

        def add(values: Iterable[str]) -> None:
            for value in values:
                if value not in ordered:
                    ordered.append(value)

        for region_id in primary:
            add(region_citations.get(region_id, []))
        add(group_citations.get(record["primary_group_id"], []))
        for group in record["derived_groups"]:
            add(group_citations.get(group["group_id"], []))
        for region_id in secondary:
            add(region_citations.get(region_id, []))
        return ordered[:10]

    exercises = []
    claims = []
    for record in records:
        exercise_id = record["exercise_id"]
        howto_record = howto_exercises[exercise_id]
        steps = howto_record["steps"]
        name_en = record["localized_names"]["en"]
        name_es = record["localized_names"]["es"]

        class_en, class_es = classification_text(record, name_en, name_es)
        muscle_en, muscle_es = muscle_text(
            record,
            name_en,
            name_es,
            region_name_en,
            region_name_es,
            region_order,
        )
        technique_en, technique_es, origin = technique_text(
            name_en,
            name_es,
            steps,
            record,
            howto_record,
        )

        primary_ids = [
            c["region_id"]
            for c in record["muscle_contributions"]
            if c["contribution"] == 1.0
        ]
        secondary_ids = [
            c["region_id"]
            for c in record["muscle_contributions"]
            if c["contribution"] < 1.0
        ]
        indirect = indirect_citations(record, primary_ids, secondary_ids)

        key_base = record["summary_key"].removesuffix(".summary")
        class_claim_id = f"claim.exercise.{exercise_id}.classification"
        technique_claim_id = f"claim.exercise.{exercise_id}.technique"
        muscle_claim_id = f"claim.exercise.{exercise_id}.muscle_target"

        claims.append(
            {
                "claim_id": class_claim_id,
                "subject_kind": "exercise",
                "subject_id": exercise_id,
                "claim_type": "classification",
                "claim_text": {"en": class_en, "es": class_es},
                "evidence_grade": "E4",
                "caveat": CAVEAT_CLASSIFICATION,
                "review_state": "approved",
                "last_reviewed": DATE,
                "citation_ids": [REF_MUSCLE_MAP, REF_FREE_EXERCISE_DB],
                "indirect_citation_ids": [],
                "claim_text_key": f"{key_base}.claim.classification",
                "caveat_key": "wiki.exercise.caveat.classification",
                "basis": (
                    "Project classification fields from exercise_catalog.json "
                    "and the pinned muscle-map/free-exercise-db reference rows."
                ),
            }
        )
        claims.append(
            {
                "claim_id": technique_claim_id,
                "subject_kind": "exercise",
                "subject_id": exercise_id,
                "claim_type": "technique",
                "claim_text": {"en": technique_en, "es": technique_es},
                "evidence_grade": "E4",
                "caveat": (
                    CAVEAT_TECHNIQUE_REVIEW_AUTHORED
                    if origin == "review-authored"
                    else CAVEAT_TECHNIQUE
                ),
                "review_state": "approved",
                "last_reviewed": DATE,
                "citation_ids": [REF_FREE_EXERCISE_DB],
                "indirect_citation_ids": [],
                "claim_text_key": f"{key_base}.claim.technique",
                "caveat_key": (
                    "wiki.exercise.caveat.technique_review_authored"
                    if origin == "review-authored"
                    else "wiki.exercise.caveat.technique"
                ),
                "basis": (
                    "Machine-assisted structured paraphrase of "
                    + (
                        "review-authored steps in exercise_howto.json"
                        if origin == "review-authored"
                        else "free-exercise-db steps in exercise_howto.json"
                    )
                    + "; movement/equipment labels from exercise_catalog.json."
                ),
            }
        )
        muscle_claim = {
            "claim_id": muscle_claim_id,
            "subject_kind": "exercise",
            "subject_id": exercise_id,
            "claim_type": "muscle_target",
            "claim_text": {"en": muscle_en, "es": muscle_es},
            "evidence_grade": "E4",
            "caveat": CAVEAT_MUSCLE,
            "review_state": "approved",
            "last_reviewed": DATE,
            "citation_ids": [REF_MUSCLE_MAP],
            "indirect_citation_ids": indirect,
            "claim_text_key": f"{key_base}.claim.muscle_target",
            "caveat_key": "wiki.exercise.caveat.muscle_target",
            "basis": (
                "muscle-map 1.2.2 source token expansion stored in "
                "exercise_catalog.json; optional indirect citation links from "
                "muscle_wiki.json."
            ),
        }
        if indirect:
            muscle_claim["indirect_citation_note"] = INDIRECT_NOTE
        claims.append(muscle_claim)

        exercises.append(
            {
                "exercise_id": exercise_id,
                "source_name": record["source"]["source_name"],
                "source_ref": record["source"]["source_ref"],
                "localized_names": record["localized_names"],
                "exercise_class": record["exercise_class"],
                "training_category": record["training_category"],
                "movement_pattern": record["movement_pattern"],
                "joint_action": record["joint_action"],
                "primary_equipment_subtype_id": record[
                    "primary_equipment_subtype_id"
                ],
                "primary_equipment_family_id": record[
                    "primary_equipment_family_id"
                ],
                "equipment_variant_subtype_ids": [
                    variant["equipment_subtype_id"]
                    for variant in record["equipment_variants"]
                ],
                "primary_group_id": record["primary_group_id"],
                "body_areas": record["body_areas"],
                "primary_muscle_region_ids": primary_ids,
                "secondary_muscle_region_ids": secondary_ids,
                "summary_key": record["summary_key"],
                "technique_summary_key": record["technique_summary_key"],
                "summary": {
                    "en": f"{class_en} {muscle_en}",
                    "es": f"{class_es} {muscle_es}",
                },
                "technique_summary": {"en": technique_en, "es": technique_es},
                "claim_ids": [
                    class_claim_id,
                    technique_claim_id,
                    muscle_claim_id,
                ],
                "summary_claim_ids": [class_claim_id, muscle_claim_id],
                "technique_claim_ids": [technique_claim_id],
                "claim_ids_by_type": {
                    "classification": class_claim_id,
                    "technique": technique_claim_id,
                    "muscle_target": muscle_claim_id,
                },
                "instruction_origin": origin,
                "instruction_step_count": len(steps),
                "review_state": "approved",
                "last_reviewed": DATE,
            }
        )

    if len(exercises) != 897 or len(claims) != 2691:
        raise SystemExit("unexpected generated record counts")

    direct_ids = {
        cid for claim in claims for cid in claim["citation_ids"]
    }
    indirect_ids = {
        cid for claim in claims for cid in claim["indirect_citation_ids"]
    }

    muscle_citations = []
    for citation in muscle_wiki["citations"]:
        copied = dict(citation)
        copied["origin"] = "muscle_wiki.json"
        muscle_citations.append(copied)

    new_citations = [
        {
            "citation_id": REF_MUSCLE_MAP,
            "title": (
                "muscle-map: exercise and muscle reference data, tag 1.2.2 "
                "(897 exercises, 24 groups, 63 group-bearing regions)"
            ),
            "authors_or_org": "Humanome / founden-bot/muscle-map contributors",
            "year": 2026,
            "venue": "GitHub repository, tag 1.2.2",
            "doi_or_pmid": (
                "Tag 1.2.2; commit "
                "e88b959104a10209901834404c7e6160af413a3b"
            ),
            "url": (
                "https://github.com/founden-bot/muscle-map/commit/"
                "e88b959104a10209901834404c7e6160af413a3b"
            ),
            "source_kind": "reference_work",
            "language": "en",
            "takeaway": {
                "en": (
                    "Pinned reference source for exercise IDs, source muscle "
                    "mappings, and the 24-group/63-region taxonomy. It is "
                    "reference data, not peer-reviewed evidence."
                ),
                "es": (
                    "Fuente de referencia fijada para los identificadores de "
                    "ejercicios, los mapeos musculares de origen y la taxonomía "
                    "de 24 grupos y 63 regiones. Son datos de referencia, no "
                    "evidencia revisada por pares."
                ),
            },
            "last_verified": DATE,
            "review_state": "reviewed",
            "verification": (
                "GitHub tag API returned refs/tags/1.2.2 -> commit "
                "e88b959104a10209901834404c7e6160af413a3b; README and MIT LICENSE "
                "checked on 2026-12-30; artwork exclusion documented."
            ),
            "origin": "exercise_wiki.json",
            "license": (
                "MIT for code and name/group data (© 2026 Humanome); artwork "
                "CC BY-SA 4.0 excluded"
            ),
        },
        {
            "citation_id": REF_FREE_EXERCISE_DB,
            "title": (
                "free-exercise-db: public-domain exercise JSON, instructions, "
                "and metadata (commit a304abf2)"
            ),
            "authors_or_org": (
                "yuhonas/free-exercise-db contributors (adapted from "
                "wrkout/exercises.json)"
            ),
            "year": 2026,
            "venue": "GitHub repository",
            "doi_or_pmid": (
                "Commit a304abf2afcf2d2e89db658431f2a1ae52b5ebf1"
            ),
            "url": (
                "https://github.com/yuhonas/free-exercise-db/commit/"
                "a304abf2afcf2d2e89db658431f2a1ae52b5ebf1"
            ),
            "source_kind": "reference_work",
            "language": "en",
            "takeaway": {
                "en": (
                    "Pinned source of exercise names, categories, equipment "
                    "labels, and English technique steps paraphrased here. "
                    "Public-domain reference data, not peer-reviewed evidence."
                ),
                "es": (
                    "Fuente fijada de nombres de ejercicios, categorías, "
                    "etiquetas de equipamiento y pasos técnicos en inglés "
                    "parafraseados aquí. Datos de referencia de dominio "
                    "público, no evidencia revisada por pares."
                ),
            },
            "last_verified": DATE,
            "review_state": "reviewed",
            "verification": (
                "GitHub commit API returned commit "
                "a304abf2afcf2d2e89db658431f2a1ae52b5ebf1 dated 2026-12-20; "
                "README and Unlicense LICENSE checked on 2026-12-30; image "
                "files are not used."
            ),
            "origin": "exercise_wiki.json",
            "license": "Unlicense (exercise data JSON); exercise images not used",
        },
    ]

    citations = muscle_citations + new_citations
    if len(citations) != 106:
        raise SystemExit("unexpected citation count")

    all_citation_ids = {c["citation_id"] for c in citations}
    if not (direct_ids | indirect_ids).issubset(all_citation_ids):
        raise SystemExit("claim references an unknown citation")
    muscle_wiki_only = sorted(all_citation_ids - direct_ids - indirect_ids)

    claim_type_counts = Counter(c["claim_type"] for c in claims)
    claim_grade_counts = Counter(c["evidence_grade"] for c in claims)
    claim_review_state_counts = Counter(c["review_state"] for c in claims)
    citation_source_kind_counts = Counter(c["source_kind"] for c in citations)
    citation_origin_counts = Counter(c["origin"] for c in citations)
    exercise_review_state_counts = Counter(
        e["review_state"] for e in exercises
    )
    instruction_origin_counts = Counter(
        e["instruction_origin"] for e in exercises
    )
    claims_with_indirect = sum(
        1 for c in claims if c["indirect_citation_ids"]
    )

    dataset = {
        "schema_version": "1.0",
        "dataset_id": "zen-monkey-exercise-wiki",
        "title": (
            "Zen Monkey Exercise Wiki — P1.12 accepted "
            "(897 exercises, EN/ES prose, claims, citations)"
        ),
        "feature": "F-017",
        "task": "P1.12",
        "status": "accepted",
        "review_state": "approved",
        "prepared": DATE,
        "last_reviewed": DATE,
        "scope": {
            "exercises": 897,
            "claims": 2691,
            "citations": 106,
            "includes": (
                "EN/ES exercise summaries and technique summaries, "
                "classification/technique/muscle_target claim records, a "
                "complete reused muscle/region citation table, two pinned "
                "reference_work citations, and review/translation metadata for "
                "all 897 pinned exercise IDs."
            ),
            "excludes": (
                "curated glossary terms and hotlinks (delivered separately in "
                "assets/data/wiki_terms.json), P2.12 UI/search/hotlink "
                "runtime, schema/migrations, production table seeding, visual "
                "assets, and medical advice."
            ),
        },
        "localization": {
            "required_locales": ["en", "es"],
            "fallback": "en",
            "translation_method": (
                "Machine-assisted bilingual template generation with "
                "deterministic EN/ES label dictionaries; Spanish is a "
                "machine-assisted translation, not a human-reviewed "
                "translation."
            ),
            "original_text": (
                "Exercise prose is original project text built from the pinned "
                "catalog fields and paraphrased free-exercise-db instructions; "
                "no long source passages are copied."
            ),
            "citation_language": (
                "Citation titles and bibliographic fields remain in their "
                "source language; claim text, caveats, and takeaways are EN/ES."
            ),
            "disclosure": (
                "Spanish wording was produced with machine assistance and has "
                "not completed native-speaker, Design, or Exercise Scientist "
                "language review. Two exercises (Iron_Cross, Side_Jackknife) "
                "use review-authored step flows in exercise_howto.json."
            ),
        },
        "sources": {
            "exercise_catalog": {
                "dataset_id": catalog["dataset_id"],
                "task": catalog["task"],
                "review_state": catalog["review_state"],
                "path": "assets/data/exercise_catalog.json",
                "note": (
                    "Pinned structural base used for IDs, names, class, "
                    "category, movement pattern, joint action, equipment, "
                    "region contributions, and prose keys; not modified."
                ),
            },
            "exercise_howto": {
                "step_source": howto["meta"]["step_source"],
                "exercise_count": howto["meta"]["exercise_count"],
                "exercises_with_steps": howto["meta"]["exercises_with_steps"],
                "review_authored_steps": howto["meta"][
                    "review_authored_steps"
                ],
                "path": "assets/data/exercise_howto.json",
                "note": (
                    "Public-domain free-exercise-db steps were paraphrased as "
                    "structured technique summaries; diagram/image metadata "
                    "was not included."
                ),
            },
            "muscle_wiki": {
                "dataset_id": muscle_wiki["dataset_id"],
                "path": "assets/data/muscle_wiki.json",
                "note": (
                    "Read-only muscle slice; its 104 citations are "
                    "copied into this complete citation table and reused as "
                    "optional indirect context."
                ),
            },
            "reference_status": (
                "muscle-map and free-exercise-db are reference works, not "
                "peer-reviewed journal or institutional educational evidence. "
                "They do not satisfy D-23 for E1-E3 claims."
            ),
        },
        "method": {
            "summary": (
                "Exercise summaries are the concatenation of the localized "
                "classification claim text and muscle_target claim text. They "
                "describe catalog class, category, movement pattern, equipment, "
                "and source muscle emphasis."
            ),
            "technique": (
                "Technique summaries are structured paraphrases generated from "
                "the free-exercise-db instruction steps plus catalog movement "
                "and equipment fields. Extraction covers start position/support, "
                "grip, and selected cues (tempo, pauses, breathing, range, side "
                "switching); the exercise name and catalog movement-pattern "
                "label are included for context. The summaries are high-level "
                "and are not a sentence-by-sentence translation of every "
                "instruction."
            ),
            "claims": (
                "Each exercise has three claims: classification (which also "
                "serves as the identity/definition claim), technique, and "
                "muscle_target. All are E4 because the exercise-specific "
                "mapping, technique, and classification rest on reference "
                "works and teaching rules rather than direct peer-reviewed or "
                "institutional exercise-specific evidence."
            ),
            "review": (
                "Claims, exercise records, and the dataset are approved for "
                "F-017/P1.12 (accepted 2026-12-30 after the Approver merge). "
                "Deterministic tests validate completeness, referential "
                "integrity, localization, presence of E4 caveats, and the "
                "absence of copied long source passages. Acceptance is a "
                "scope/evidence-standard decision; line-by-line Exercise "
                "Scientist/Design review and native-Spanish review remain "
                "quality caveats, and Spanish remains machine-assisted."
            ),
        },
        "review": {
            "status": "approved",
            "claim_review_states": dict(claim_review_state_counts),
            "exercise_review_states": dict(exercise_review_state_counts),
            "citation_review_states": dict(
                Counter(c["review_state"] for c in citations)
            ),
            "last_reviewed": DATE,
            "verification_level": (
                "Reference/citation metadata verified on 2026-12-30 (GitHub "
                "commit/tag API, repository README/LICENSE, and the reviewed "
                "muscle citation library); generated EN/ES text checked by "
                "deterministic tests. P1.12 was accepted on 2026-12-30 after "
                "the Approver merge; acceptance does not claim line-by-line "
                "human Exercise Scientist/Design review or native-Spanish "
                "review."
            ),
            "caveats": [
                "Approver acceptance on 2026-12-30 covers dataset scope and the E4 evidence standard; it is not a line-by-line human content review.",
                "Exercise Scientist: classification/equipment judgments, muscle-mapping language, and technique-paraphrase accuracy for all 897 exercises remain a quality-review caveat.",
                "Design: EN/ES readability, tone, and terminology consistency remain a quality-review caveat.",
                "Native Spanish reviewer: Spanish is machine-assisted; grammar, terminology, and translation quality remain unreviewed.",
                "Tester: dataset-level validation is present; runtime/UI data-layer checks wait for P2.12 runtime work and production seeding.",
            ],
        },
        "attribution": {
            "reference_data": [
                {
                    "source": "founden-bot/muscle-map",
                    "pin": "tag 1.2.2, commit e88b959104a10209901834404c7e6160af413a3b",
                    "license": "MIT code/name/group data (© 2026 Humanome); artwork CC BY-SA 4.0 excluded",
                    "use": "Exercise IDs, source muscle mappings, 24-group/63-region taxonomy, and reference work citation.",
                },
                {
                    "source": "yuhonas/free-exercise-db",
                    "pin": "commit a304abf2afcf2d2e89db658431f2a1ae52b5ebf1",
                    "license": "Unlicense exercise data JSON; images not used",
                    "use": "Exercise names/categories/equipment metadata and English technique steps paraphrased here.",
                },
                {
                    "source": "Zen Monkey exercise_howto.json",
                    "pin": "repository asset as read on 2026-12-30",
                    "license": "Project-authored for Iron_Cross and Side_Jackknife; otherwise public-domain free-exercise-db steps",
                    "use": "Step flows for technique summaries; diagram/image metadata is not included.",
                },
            ],
            "citation_reuse": (
                "The 104 muscle/region citations from assets/data/muscle_wiki.json "
                "are copied unchanged into this dataset's complete citation "
                "table and reused as optional indirect context where linked "
                "from exercise muscle_target claims."
            ),
            "images": (
                "No free-exercise-db images, muscle-map artwork, RepDB images, "
                "or other image files are included."
            ),
        },
        "counts": {
            "exercise_count": len(exercises),
            "claim_count": len(claims),
            "citation_count": len(citations),
            "claim_type_counts": dict(claim_type_counts),
            "claim_grade_counts": dict(claim_grade_counts),
            "claim_review_state_counts": dict(claim_review_state_counts),
            "citation_source_kind_counts": dict(citation_source_kind_counts),
            "citation_origin_counts": dict(citation_origin_counts),
            "exercise_review_state_counts": dict(
                exercise_review_state_counts
            ),
            "instruction_origin_counts": dict(instruction_origin_counts),
            "summaries_with_en_es": 897,
            "technique_summaries_with_en_es": 897,
            "exercises_with_all_three_claims": 897,
            "e1_e3_claim_count": 0,
            "e4_claims_with_caveat": sum(
                1
                for c in claims
                if c["evidence_grade"] == "E4" and bool(c["caveat"]["en"])
            ),
            "claims_with_direct_citation": sum(
                1 for c in claims if c["citation_ids"]
            ),
            "claims_with_indirect_citation": claims_with_indirect,
            "claims_without_citation": sum(
                1
                for c in claims
                if not c["citation_ids"] and not c["indirect_citation_ids"]
            ),
            "muscle_wiki_citations_reused": len(muscle_citations),
            "new_reference_work_citations": len(new_citations),
            "muscle_wiki_only_citation_count": len(muscle_wiki_only),
        },
        "citation_usage": {
            "direct_citation_ids": sorted(direct_ids),
            "indirect_citation_ids": sorted(indirect_ids),
            "muscle_wiki_only_citation_ids": muscle_wiki_only,
            "note": (
                "Indirect links are capped at 10 per muscle_target claim. "
                "Citations not linked to an exercise claim remain in the "
                "complete citation table for the muscle/region wiki; no "
                "exercise association was fabricated for the three regions "
                "without source exercise associations."
            ),
        },
        "unresolved_gaps": {
            "terms_and_hotlinks": (
                "Curated wiki_terms and aliases are delivered separately in "
                "assets/data/wiki_terms.json (accepted P1.12). Search/filter "
                "wiring and locale-specific hotlink runtime behavior remain "
                "P2.12 work."
            ),
            "ui_integration": (
                "No production P2.12 UI, citation-link hand-off, offline "
                "rendering, or accessibility implementation is changed by "
                "this dataset."
            ),
            "schema_and_seeding": (
                "No Drift schema/migration, pubspec change, or production "
                "table seeding is included. The dataset is accepted for "
                "F-017/P1.12; production seeding remains pending a separate "
                "approved task."
            ),
            "human_review": (
                "Approver accepted F-017/P1.12 on 2026-12-30 after merge. "
                "Exercise Scientist line-by-line review of generated prose "
                "and claims, Design readability review, and native-Spanish "
                "review remain quality caveats, not evidence upgrades."
            ),
            "technique_paraphrase": (
                "Technique summaries are high-level structured paraphrases "
                "from extracted setup/cue features, not full translations. "
                "Rare or complex exercises may need exercise-specific "
                "rewriting after Exercise Scientist review."
            ),
            "translation": (
                "Spanish is machine-assisted and unreviewed by a native "
                "speaker; terminology and grammar review is required."
            ),
            "evidence_grades": (
                "All 2,691 exercise claims are E4 reference/teaching claims. "
                "No E1-E3 claim was created; no journal + institutional "
                "exercise-specific evidence was fabricated."
            ),
            "citations": (
                "104 muscle/region citations are included and 2 pinned "
                "reference_work citations are added. Reference works do not "
                "satisfy D-23. Indirect citation links are optional context "
                "only and are capped per claim."
            ),
            "unassociated_regions": [
                "achilles-tendon",
                "iliotibial-band",
                "intercostals",
            ],
            "source_quality": (
                "Exercise classification, equipment subtype refinements, and "
                "muscle mappings inherit the classification judgments of "
                "assets/data/exercise_catalog.json; acceptance does not "
                "re-adjudicate them, and the 28 other-pattern and one "
                "other-joint-action rows remain flagged there."
            ),
        },
        "exercises": exercises,
        "claims": claims,
        "citations": citations,
    }

    OUTPUT_PATH.write_text(
        json.dumps(dataset, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"wrote {OUTPUT_PATH}")
    print(
        json.dumps(
            {
                "exercises": len(exercises),
                "claims": len(claims),
                "citations": len(citations),
                "claim_grades": dict(claim_grade_counts),
                "claim_types": dict(claim_type_counts),
                "citation_kinds": dict(citation_source_kind_counts),
                "muscle_wiki_only": muscle_wiki_only,
            },
            ensure_ascii=False,
            indent=2,
        )
    )


if __name__ == "__main__":
    main()

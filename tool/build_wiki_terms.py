#!/usr/bin/env python3
"""Build the P1.12 accepted wiki terms and hotlink registry dataset.

Reads the canonical equipment list from ``exercise_catalog.json`` and the
existing muscle alias candidates from ``muscle_wiki.json``.  The glossary,
equipment definitions, Spanish labels/aliases, and hotlink allowlist are
project-authored accepted content.  Writes ``assets/data/wiki_terms.json``.

Reruns reproduce the accepted P1.12 dataset (approved on 2026-12-30 after the
Approver merge).  Evidence grades, caveats, citations, and medical wording are
unchanged by acceptance.

No production tables, UI, schema, or other datasets are changed by this script.
"""

from __future__ import annotations

import json
import re
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATE = "2026-12-30"
CATALOG_PATH = ROOT / "assets/data/exercise_catalog.json"
MUSCLE_PATH = ROOT / "assets/data/muscle_wiki.json"
OUTPUT_PATH = ROOT / "assets/data/wiki_terms.json"

# ---------------------------------------------------------------------------
# Normalization and hotlink policy
# ---------------------------------------------------------------------------


def normalize_alias(text: str) -> str:
    """Case/accent-insensitive, punctuation-collapsed alias key."""
    text = text.lower()
    decomposed = unicodedata.normalize("NFD", text)
    text = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    text = re.sub(r"[^a-z0-9]+", " ", text)
    return " ".join(text.split())


# Curated, conservative hotlink allowlist.  Every entry is checked by the
# builder to exist, resolve to exactly one target, and not be denylisted.
# These are display surfaces; normalize_alias() produces the stored key.
# The allowlist deliberately keeps equipment aliases and plurals out unless
# they are high-value synonyms; all labels of distinctive equipment terms are
# included.  Generic equipment labels, body-location words, short words, brand
# labels, and multi-target surfaces are never allowlisted.
HOTLINK_EN: set[str] = {
    normalize_alias(surface)
    for surface in (
        # Glossary / workout structure / classification
        "Workout block",
        "Workout blocks",
        "Straight set",
        "Straight sets",
        "Superset",
        "Supersets",
        "Circuit",
        "Circuits",
        "Training load",
        "RPE",
        "Rating of perceived exertion",
        "Rate of perceived exertion",
        "Rest period",
        "Lifting tempo",
        "Movement tempo",
        "Range of motion",
        "Full range of motion",
        "Training category",
        "Movement pattern",
        "Joint action value",
        "Joint mobility",
        "Balance exercise",
        "Balance training",
        "Balance pattern",
        "Strength training",
        "Plyometrics",
        "Plyometric training",
        "Cardio exercise",
        "Cardio training",
        "Powerlifting",
        "Olympic weightlifting",
        "Olympic lifting",
        "Compound exercise",
        "Multi-joint",
        "Multi-joint exercise",
        "Isolation exercise",
        "Single-joint isolation",
        "Squat",
        "Squat pattern",
        "Lunge",
        "Lunge pattern",
        "Hip hinge",
        "Hinge pattern",
        "Horizontal push",
        "Vertical push",
        "Horizontal pull",
        "Vertical pull",
        "Loaded carry",
        "Rotation pattern",
        "Rotational movement",
        "Anti-rotation",
        "Anti-extension",
        "Anti-lateral flexion",
        "Locomotion",
        "Jump pattern",
        "Throw pattern",
        "Stretch pattern",
        "Single-joint",
        "Single-joint pattern",
        "Exercise classification",
        # Equipment labels (distinctive terms; generic labels stay search-only)
        "Ab crunch machine",
        "Ab wheel",
        "Arm ergometer",
        "Assisted machine",
        "Back extension machine",
        "Bands / suspension",
        "Barbell",
        "Battle rope",
        "Bodyweight / calisthenics",
        "Cable machine",
        "Calf raise machine",
        "Cardio equipment",
        "Chest press machine",
        "Conditioning / functional",
        "Dip bars",
        "Dip belt",
        "Dumbbell",
        "EZ bar",
        "Elliptical",
        "Farmer handles",
        "Foam roller",
        "Free weights",
        "Glute kickback machine",
        "Hack squat machine",
        "Hip abduction/adduction machine",
        "Kettlebell",
        "Lat pulldown machine",
        "Leg curl machine",
        "Leg extension machine",
        "Leg press machine",
        "Medicine ball",
        "Parallettes",
        "Pec deck machine",
        "Plate-loaded machine",
        "Plyo box",
        "Pull-up bar",
        "Resistance band",
        "Resistance tube",
        "Sandbag",
        "Seated row machine",
        "Selectorized machine",
        "Shoulder press machine",
        "Ski ergometer",
        "Smith machine",
        "Stability ball",
        "Stair climber",
        "Stationary bike",
        "Suspension trainer",
        "Trap bar",
        "Treadmill",
        "Weight plate",
        "Weight vest",
        "Weighted body weight",
        "Weighted calisthenics",
        # High-value equipment synonyms only (most aliases remain search-only)
        "Pullup bar",
        "Chin-up bar",
        "Dip station",
        "EZ curl bar",
        "E-Z curl bar",
        "Exercise ball",
        "Swiss ball",
        "Exercise bike",
        "Spin bike",
        "Stair stepper",
        "Rowing machine",
        "Hex bar",
        "Weight bench",
        "Weight chains",
        "Weight sled",
        "Push sled",
        "Gymnastic rings",
        "Tractor tire",
        "Truck tire",
        "Med ball",
        "Ab roller",
        "Abduction machine",
        "Adduction machine",
        "Pec deck",
        "Pulldown machine",
        "Weighted bodyweight",
        "Exercise band",
        "Landmine attachment",
        "Assisted pull-up machine",
        "Assisted dip machine",
        # Conservative single-target muscle anatomy terms
        "Anterior deltoid",
        "Posterior deltoid",
        "Lateral deltoid",
        "Bicep",
        "Tricep",
        "Triceps brachii",
        "Glute",
        "Hamstring",
        "Quadriceps femoris",
        "Forearm",
        "Hip abductors",
        "Hip adductors",
        "Hip flexor",
        "Inner thigh",
        "Rhomboid",
        "Serratus",
        "Psoas",
        "IT band",
        "Spinal erectors",
        "Wrist extensor",
        "Wrist flexor",
        "Grip muscles",
        "Middle chest",
        "Lower traps",
        "Upper traps",
        "Middle traps",
    )
}

HOTLINK_ES: set[str] = {
    normalize_alias(surface)
    for surface in (
        # Glosario / estructura / clasificación
        "Bloque de entrenamiento",
        "Bloques de entrenamiento",
        "Serie directa",
        "Series directas",
        "Superserie",
        "Superseries",
        "Circuito",
        "Circuitos",
        "Carga de entrenamiento",
        "RPE",
        "Esfuerzo percibido",
        "Escala de esfuerzo percibido",
        "Periodo de descanso",
        "Tempo de ejecución",
        "Ritmo de ejecución",
        "Rango de movimiento",
        "Rango completo de movimiento",
        "Categoría de entrenamiento",
        "Patrón de movimiento",
        "Valor de acción articular",
        "Movilidad articular",
        "Ejercicio de equilibrio",
        "Entrenamiento de equilibrio",
        "Patrón de equilibrio",
        "Entrenamiento de fuerza",
        "Pliometría",
        "Entrenamiento pliométrico",
        "Ejercicio de cardio",
        "Entrenamiento cardiovascular",
        "Levantamiento de potencia",
        "Halterofilia",
        "Levantamiento de pesas olímpico",
        "Levantamiento olímpico",
        "Ejercicio compuesto",
        "Multarticular",
        "Multiarticular",
        "Ejercicio de aislamiento",
        "Monoarticular",
        "Sentadilla",
        "Patrón de sentadilla",
        "Zancada",
        "Patrón de zancada",
        "Bisagra de cadera",
        "Patrón de bisagra",
        "Empuje horizontal",
        "Tirón horizontal",
        "Empuje vertical",
        "Tirón vertical",
        "Acarreo con carga",
        "Patrón de rotación",
        "Movimiento rotacional",
        "Antirrotación",
        "Anti-extensión",
        "Antiflexión lateral",
        "Locomoción",
        "Patrón de salto",
        "Patrón de lanzamiento",
        "Patrón de estiramiento",
        "Patrón de una sola articulación",
        "Una sola articulación",
        "Clasificación de ejercicio",
        # Etiquetas de equipo (términos distintivos; etiquetas genéricas quedan solo búsqueda)
        "Acondicionamiento / funcional",
        "Asas de farmer",
        "Balón medicinal",
        "Banda de resistencia",
        "Bandas / suspensión",
        "Barra EZ",
        "Barra de dominadas",
        "Barra hexagonal (trap bar)",
        "Barras paralelas bajas (parallettes)",
        "Barras paralelas para fondos",
        "Bicicleta estática",
        "Cajón pliométrico",
        "Calistenia con peso",
        "Chaleco con peso",
        "Cinta de correr",
        "Cinturón de lastre",
        "Cuerdas de batalla",
        "Disco de peso",
        "Elíptica",
        "Entrenador de suspensión",
        "Equipo de cardio",
        "Ergómetro de brazos",
        "Ergómetro de esquí",
        "Escaladora",
        "Mancuerna",
        "Máquina Smith",
        "Máquina asistida",
        "Máquina de abdominales",
        "Máquina de abducción/aducción de cadera",
        "Máquina de aperturas (pec deck)",
        "Máquina de carga de discos",
        "Máquina de curl femoral",
        "Máquina de elevación de pantorrillas",
        "Máquina de extensión de espalda",
        "Máquina de extensión de piernas",
        "Máquina de jalón al pecho",
        "Máquina de patada de glúteo",
        "Máquina de poleas",
        "Máquina de press de hombros",
        "Máquina de press de pecho",
        "Máquina de remo sentado",
        "Máquina de selección",
        "Máquina de sentadilla hack",
        "Pelota de estabilidad",
        "Pesa rusa (kettlebell)",
        "Peso corporal / calistenia",
        "Peso corporal lastrado",
        "Peso libre",
        "Prensa de piernas",
        "Remo ergómetro",
        "Rodillo de espuma",
        "Rueda abdominal",
        "Saco de arena",
        "Soporte landmine",
        "Tubo de resistencia",
        # Sinónimos de equipo de alto valor
        "Pesa rusa",
        "Pesas rusas",
        "Kettlebell",
        "Mancuernas",
        "Barra de pesas",
        "Barra Z",
        "Barra hexagonal",
        "Barra trampa",
        "Barras paralelas bajas",
        "Barras de fondos",
        "Barras para fondos",
        "Banco de pesas",
        "Banco plano",
        "Cajón de salto",
        "Caja pliométrica",
        "Balón suizo",
        "Pelota suiza",
        "Bicicleta fija",
        "Bicicleta de ejercicio",
        "Caminadora",
        "Trotadora",
        "Máquina elíptica",
        "Ergómetro de remo",
        "Máquina de escaleras",
        "Esquí ergómetro",
        "Bicicleta de brazos",
        "Trineo de peso",
        "Trineo de empuje",
        "Cuerda de batalla",
        "Balón de medicina",
        "Asas de granjero",
        "Asas de agricultor",
        "Bolsa de arena",
        "Barra fija",
        "Pec deck",
        "Máquina de aperturas",
        "Máquina de jalón",
        "Máquina de pantorrillas",
        "Cadenas de lastre",
        "Cadenas de peso",
        "Peso corporal con lastre",
        # Términos de anatomía muscular conservadores y de un solo destino
        "Deltoides anterior",
        "Deltoides posterior",
        "Deltoides lateral",
        "Bíceps",
        "Tríceps",
        "Tríceps braquial",
        "Glúteo",
        "Glúteos",
        "Isquiotibiales",
        "Cuádriceps",
        "Cuádriceps femoral",
        "Antebrazo",
        "Antebrazos",
        "Abductores de cadera",
        "Aductores de cadera",
        "Flexor de cadera",
        "Cara interna del muslo",
        "Romboides",
        "Serrato",
        "Serrato anterior",
        "Psoas",
        "Iliopsoas",
        "Banda iliotibial",
        "Tendón de aquiles",
        "Erectores de la columna",
        "Extensor de muñeca",
        "Flexor de muñeca",
        "Músculos de agarre",
        "Pecho medio",
        "Trapecio inferior",
        "Trapecio superior",
        "Trapecio medio",
    )
}

# Surfaces that stay search-only even when they resolve to one target:
# short/common words, body-location words that are not muscle names, generic
# equipment words, source labels, and Spanish overloaded surfaces.
HOTLINK_DENYLIST_EN = {
    "ab",
    "abs",
    "arms",
    "back",
    "band",
    "bands",
    "bar",
    "bench",
    "body weight",
    "bodyweight",
    "box",
    "butt",
    "cable",
    "calf",
    "chain",
    "chains",
    "chest",
    "core",
    "delts",
    "floor",
    "grip",
    "hams",
    "lat",
    "lats",
    "legs",
    "load",
    "machine",
    "other",
    "pecs",
    "quad",
    "quads",
    "rep",
    "reps",
    "rest",
    "ring",
    "rings",
    "round",
    "set",
    "sets",
    "shin",
    "shoulder",
    "shoulders",
    "sled",
    "spine",
    "stomach",
    "stretch",
    "stretching",
    "tempo",
    "thighs",
    "tire",
    "trap",
    "traps",
    "waist",
    "wall",
    "weight",
    "weights",
    "cardio",
    "balance",
}
HOTLINK_DENYLIST_ES = {
    "abdominal",
    "abdominales",
    "abdomen",
    "agarre",
    "anillas",
    "banco",
    "banda",
    "bandas",
    "barra",
    "brazos",
    "cable",
    "cadenas",
    "cajon",
    "carga",
    "cintura",
    "columna",
    "columna vertebral",
    "descanso",
    "dorsal",
    "dorsales",
    "equilibrio",
    "espalda",
    "espinilla",
    "estomago",
    "estiramiento",
    "gemelo",
    "gemelos",
    "hombro",
    "hombros",
    "lat",
    "lats",
    "llanta",
    "llantas",
    "maquina",
    "muslo",
    "muslos",
    "neumatico",
    "neumaticos",
    "otro",
    "pared",
    "paredes",
    "peso",
    "peso corporal",
    "piernas",
    "plato",
    "rep",
    "reps",
    "repeticion",
    "repeticiones",
    "ronda",
    "rondas",
    "serie",
    "series",
    "suelo",
    "tempo",
    "trapecio",
    "trapecios",
    "trasero",
    "trineo",
    "trineos",
    "cardio",
}

FAMILY_DATA = {
    "machine": {
        "label": {"en": "Machine", "es": "Máquina"},
        "summary": {
            "en": "Equipment family for exercises performed on a machine, with a fixed path or guided resistance.",
            "es": "Familia de equipo para ejercicios realizados en máquina, con trayectoria fija o resistencia guiada.",
        },
        "aliases": {
            "en": ["machines", "machine equipment"],
            "es": ["máquinas", "equipo de máquina"],
        },
    },
    "free_weights": {
        "label": {"en": "Free weights", "es": "Peso libre"},
        "summary": {
            "en": "Equipment family for free weights moved without a fixed machine path, including barbells, dumbbells, kettlebells, plates, and related implements.",
            "es": "Familia de equipo de peso libre que se mueve sin una trayectoria fija de máquina, incluidas barras, mancuernas, pesas rusas, discos y accesorios similares.",
        },
        "aliases": {
            "en": ["free weight", "weights"],
            "es": ["pesas libres", "peso libre"],
        },
    },
    "weighted_calisthenics": {
        "label": {"en": "Weighted calisthenics", "es": "Calistenia con peso"},
        "summary": {
            "en": "Equipment family for external load added to bodyweight or calisthenics movements.",
            "es": "Familia de equipo para añadir carga externa a movimientos con peso corporal o calistenia.",
        },
        "aliases": {
            "en": ["weighted bodyweight training equipment", "weighted calisthenics equipment"],
            "es": ["calistenia lastrada", "equipo de calistenia con peso"],
        },
    },
    "bodyweight_calisthenics": {
        "label": {"en": "Bodyweight / calisthenics", "es": "Peso corporal / calistenia"},
        "summary": {
            "en": "Equipment family for bodyweight and calisthenics training, including floor work and common supports such as bars, benches, rings, and balls.",
            "es": "Familia de equipo para entrenamiento con peso corporal y calistenia, incluido trabajo en el suelo y apoyos habituales como barras, bancos, anillas y pelotas.",
        },
        "aliases": {
            "en": ["bodyweight calisthenics", "calisthenics"],
            "es": ["calistenia", "peso corporal calistenia"],
        },
    },
    "bands_suspension": {
        "label": {"en": "Bands / suspension", "es": "Bandas / suspensión"},
        "summary": {
            "en": "Equipment family for elastic bands, tubes, and suspension trainers that provide variable or bodyweight-supported resistance.",
            "es": "Familia de equipo de bandas y tubos elásticos y entrenadores de suspensión que ofrecen resistencia variable o soporte de peso corporal.",
        },
        "aliases": {
            "en": ["bands and suspension", "band and suspension equipment"],
            "es": ["bandas y suspensión", "equipo de bandas y suspensión"],
        },
    },
    "cardio_equipment": {
        "label": {"en": "Cardio equipment", "es": "Equipo de cardio"},
        "summary": {
            "en": "Equipment family for cardiovascular machines and ergometers such as treadmills, bikes, ellipticals, rowers, and stair climbers.",
            "es": "Familia de equipo cardiovascular y ergómetros como cintas de correr, bicicletas, elípticas, máquinas de remo y escaladoras.",
        },
        "aliases": {
            "en": ["cardio machines", "cardiovascular equipment"],
            "es": ["máquinas de cardio", "equipo cardiovascular"],
        },
    },
    "conditioning_functional": {
        "label": {"en": "Conditioning / functional", "es": "Acondicionamiento / funcional"},
        "summary": {
            "en": "Equipment family for conditioning and functional tools such as sleds, battle ropes, medicine balls, sandbags, tires, and plyo boxes.",
            "es": "Familia de equipo de acondicionamiento y funcional como trineos, cuerdas de batalla, balones medicinales, sacos de arena, neumáticos y cajones pliométricos.",
        },
        "aliases": {
            "en": ["conditioning and functional", "functional conditioning equipment"],
            "es": ["acondicionamiento y funcional", "equipo de acondicionamiento funcional"],
        },
    },
}

# Labels for used subtypes follow the exercise-wiki review candidate so the two
# review slices describe the same equipment.  The SkiErg source label is kept
# as a search-only alias; the canonical label here is generic to avoid hotlinking
# a brand name.
SUBTYPE_DATA = {
    "selectorized_machine": {
        "label": {"en": "Selectorized machine", "es": "Máquina de selección"},
        "summary": {
            "en": "A machine that uses a stack of weights and a pin or selector to set the resistance, usually with a guided movement path.",
            "es": "Máquina que usa una pila de pesas y un pasador o selector para ajustar la resistencia, normalmente con una trayectoria de movimiento guiada.",
        },
        "aliases": {
            "en": ["selectorized", "selector machine"],
            "es": ["máquina selectorizada", "máquina de selector"],
        },
    },
    "plate_loaded_machine": {
        "label": {"en": "Plate-loaded machine", "es": "Máquina de carga de discos"},
        "summary": {
            "en": "A machine whose resistance comes from weight plates loaded onto the machine's horns or sled.",
            "es": "Máquina cuya resistencia proviene de discos de peso colocados en los soportes o el trineo de la máquina.",
        },
        "aliases": {
            "en": ["plate loaded machine", "plate loaded"],
            "es": ["máquina de placas", "máquina de carga de discos"],
        },
    },
    "cable_machine": {
        "label": {"en": "Cable machine", "es": "Máquina de poleas"},
        "summary": {
            "en": "A machine that provides resistance through a cable and pulley system, often with adjustable handles and attachment points.",
            "es": "Máquina que ofrece resistencia mediante un sistema de cable y poleas, a menudo con manerales y puntos de anclaje ajustables.",
        },
        "aliases": {
            "en": ["cable", "cables", "cable station"],
            "es": ["polea", "poleas", "cable"],
        },
    },
    "smith_machine": {
        "label": {"en": "Smith machine", "es": "Máquina Smith"},
        "summary": {
            "en": "A guided barbell machine in which the bar moves along a fixed track, sometimes with a counterbalanced bar.",
            "es": "Máquina de barra guiada en la que la barra se mueve por un carril fijo, a veces con barra contrapesada.",
        },
        "aliases": {
            "en": ["Smith machine bar", "guided barbell machine"],
            "es": ["máquina smith", "barra guiada smith"],
        },
    },
    "leg_press_machine": {
        "label": {"en": "Leg press machine", "es": "Prensa de piernas"},
        "summary": {
            "en": "A machine where the feet press a platform or sled to train lower-body pushing, usually with the back supported.",
            "es": "Máquina en la que los pies empujan una plataforma o trineo para entrenar el empuje del tren inferior, normalmente con la espalda apoyada.",
        },
        "aliases": {
            "en": ["leg press"],
            "es": ["prensa", "prensa de pierna"],
        },
    },
    "hack_squat_machine": {
        "label": {"en": "Hack squat machine", "es": "Máquina de sentadilla hack"},
        "summary": {
            "en": "A plate-loaded or selectorized machine that guides a squat-like leg-pressing movement with the back supported.",
            "es": "Máquina de placas o de selector que guía un movimiento de sentadilla o prensa de piernas con la espalda apoyada.",
        },
        "aliases": {
            "en": ["hack squat", "hack squat sled"],
            "es": ["sentadilla hack", "máquina hack"],
        },
    },
    "leg_extension_machine": {
        "label": {"en": "Leg extension machine", "es": "Máquina de extensión de piernas"},
        "summary": {
            "en": "A machine that isolates knee extension by moving a padded lever with the shins.",
            "es": "Máquina que aísla la extensión de rodilla moviendo una palanca acolchada con las espinillas.",
        },
        "aliases": {
            "en": ["leg extension"],
            "es": ["extensión de piernas", "extensión de rodilla en máquina"],
        },
    },
    "leg_curl_machine": {
        "label": {"en": "Leg curl machine", "es": "Máquina de curl femoral"},
        "summary": {
            "en": "A machine that isolates knee flexion by curling a padded lever with the lower legs.",
            "es": "Máquina que aísla la flexión de rodilla flexionando una palanca acolchada con las piernas.",
        },
        "aliases": {
            "en": ["leg curl", "hamstring curl machine"],
            "es": ["curl femoral", "flexión de piernas en máquina"],
        },
    },
    "abduction_adduction_machine": {
        "label": {
            "en": "Hip abduction/adduction machine",
            "es": "Máquina de abducción/aducción de cadera",
        },
        "summary": {
            "en": "A machine with padded levers for hip abduction or hip adduction, depending on the setup and direction.",
            "es": "Máquina con palancas acolchadas para la abducción o la aducción de cadera, según el ajuste y la dirección.",
        },
        "aliases": {
            "en": [
                "abduction adduction machine",
                "abduction machine",
                "adduction machine",
            ],
            "es": [
                "máquina de abducción y aducción",
                "máquina de abducción",
                "máquina de aducción",
            ],
        },
    },
    "chest_press_machine": {
        "label": {"en": "Chest press machine", "es": "Máquina de press de pecho"},
        "summary": {
            "en": "A machine that guides a horizontal pushing movement for the chest with handles moved forward from the torso.",
            "es": "Máquina que guía un empuje horizontal para el pecho con manerales que se mueven hacia delante desde el torso.",
        },
        "aliases": {
            "en": ["chest press"],
            "es": ["press de pecho", "press de pecho en máquina"],
        },
    },
    "lat_pulldown_machine": {
        "label": {"en": "Lat pulldown machine", "es": "Máquina de jalón al pecho"},
        "summary": {
            "en": "A cable machine set up for pulling a bar or handles down toward the upper body.",
            "es": "Máquina de poleas configurada para tirar de una barra o manerales hacia el tren superior.",
        },
        "aliases": {
            "en": ["lat pulldown", "pulldown machine", "pulldown"],
            "es": ["jalón al pecho", "polea al pecho", "máquina de jalón"],
        },
    },
    "seated_row_machine": {
        "label": {"en": "Seated row machine", "es": "Máquina de remo sentado"},
        "summary": {
            "en": "A machine that guides a horizontal pulling movement while the user is seated, usually with chest support or a fixed torso position.",
            "es": "Máquina que guía un tirón horizontal con el usuario sentado, normalmente con apoyo de pecho o posición fija del torso.",
        },
        "aliases": {
            "en": ["seated row", "row machine"],
            "es": ["remo sentado", "máquina de remo"],
        },
    },
    "pec_deck_machine": {
        "label": {"en": "Pec deck machine", "es": "Máquina de aperturas (pec deck)"},
        "summary": {
            "en": "A machine that guides horizontal shoulder adduction, often called a pec deck or chest-fly machine.",
            "es": "Máquina que guía la aducción horizontal de hombro, conocida a menudo como pec deck o máquina de aperturas de pecho.",
        },
        "aliases": {
            "en": ["pec deck", "pec fly machine", "chest fly machine"],
            "es": ["pec deck", "máquina de aperturas", "aperturas de pecho"],
        },
    },
    "shoulder_press_machine": {
        "label": {"en": "Shoulder press machine", "es": "Máquina de press de hombros"},
        "summary": {
            "en": "A machine that guides an upward pressing movement for the shoulders, often with a seat and back support.",
            "es": "Máquina que guía un empuje hacia arriba para los hombros, a menudo con asiento y apoyo de espalda.",
        },
        "aliases": {
            "en": ["shoulder press"],
            "es": ["press de hombros", "press de hombros en máquina"],
        },
    },
    "calf_raise_machine": {
        "label": {"en": "Calf raise machine", "es": "Máquina de elevación de pantorrillas"},
        "summary": {
            "en": "A machine that provides resistance for ankle plantarflexion, usually with a shoulder pad or sled and a foot platform.",
            "es": "Máquina que ofrece resistencia para la flexión plantar del tobillo, normalmente con almohadilla o trineo para los hombros y una plataforma para los pies.",
        },
        "aliases": {
            "en": ["calf machine", "standing calf machine"],
            "es": ["máquina de pantorrillas", "elevación de pantorrillas"],
        },
    },
    "glute_kickback_machine": {
        "label": {"en": "Glute kickback machine", "es": "Máquina de patada de glúteo"},
        "summary": {
            "en": "A machine that guides hip extension, usually by pressing a padded lever backward with one leg.",
            "es": "Máquina que guía la extensión de cadera, normalmente empujando hacia atrás una palanca acolchada con una pierna.",
        },
        "aliases": {
            "en": ["glute kickback", "kickback machine"],
            "es": ["patada de glúteo", "patada de glúteo en máquina"],
        },
    },
    "assisted_machine": {
        "label": {"en": "Assisted machine", "es": "Máquina asistida"},
        "summary": {
            "en": "A machine that provides assistance to reduce effective bodyweight during a movement such as a pull-up or dip.",
            "es": "Máquina que proporciona asistencia para reducir el peso corporal efectivo durante un movimiento como una dominada o un fondo.",
        },
        "aliases": {
            "en": ["assisted pull-up machine", "assisted dip machine", "assistance machine"],
            "es": ["máquina de asistencia", "máquina de dominadas asistidas"],
        },
    },
    "back_extension_machine": {
        "label": {"en": "Back extension machine", "es": "Máquina de extensión de espalda"},
        "summary": {
            "en": "A machine or bench setup that guides trunk extension, often with padding at the hips and a roller or pad for the upper body.",
            "es": "Máquina o banco que guía la extensión del tronco, a menudo con acolchado en las caderas y un rodillo o almohadilla para el tren superior.",
        },
        "aliases": {
            "en": ["back extension bench", "hyperextension machine"],
            "es": ["extensión de espalda", "banco de extensión de espalda"],
        },
    },
    "ab_crunch_machine": {
        "label": {"en": "Ab crunch machine", "es": "Máquina de abdominales"},
        "summary": {
            "en": "A machine that guides trunk flexion against resistance, usually with a seat and a moving pad or handles.",
            "es": "Máquina que guía la flexión del tronco contra resistencia, normalmente con asiento y una almohadilla o manerales móviles.",
        },
        "aliases": {
            "en": ["ab machine", "abdominal machine", "crunch machine"],
            "es": ["máquina de crunch", "máquina abdominal"],
        },
    },
    "other_machine": {
        "label": {"en": "Other machine", "es": "Otra máquina"},
        "summary": {
            "en": "Catch-all subtype for machines that do not match a more specific machine subtype.",
            "es": "Subtipo general para máquinas que no coinciden con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other machines"],
            "es": ["otras máquinas"],
        },
    },
    "barbell": {
        "label": {"en": "Barbell", "es": "Barra"},
        "summary": {
            "en": "A long bar used with plates on the ends, normally held with both hands for free-weight movements.",
            "es": "Barra larga que se usa con discos en los extremos, normalmente sujeta con ambas manos en movimientos de peso libre.",
        },
        "aliases": {
            "en": ["barbells", "weight bar"],
            "es": ["barras", "barra de pesas"],
        },
    },
    "dumbbell": {
        "label": {"en": "Dumbbell", "es": "Mancuerna"},
        "summary": {
            "en": "A short free-weight implement held in one hand, usually with fixed or adjustable weight at each end.",
            "es": "Implemento corto de peso libre que se sujeta con una mano, normalmente con peso fijo o ajustable en cada extremo.",
        },
        "aliases": {
            "en": ["dumbbells"],
            "es": ["mancuernas"],
        },
    },
    "kettlebell": {
        "label": {"en": "Kettlebell", "es": "Pesa rusa (kettlebell)"},
        "summary": {
            "en": "A compact free weight with a handle and a rounded ball-shaped body, often used for swings and carries.",
            "es": "Pesa libre compacta con asa y cuerpo redondeado en forma de bola, usada a menudo para balanceos y acarreos.",
        },
        "aliases": {
            "en": ["kettlebells"],
            "es": ["pesa rusa", "pesas rusas", "kettlebell"],
        },
    },
    "ez_bar": {
        "label": {"en": "EZ bar", "es": "Barra EZ"},
        "summary": {
            "en": "A curved bar with angled grip areas, often used for curls and triceps extensions.",
            "es": "Barra curva con zonas de agarre anguladas, usada a menudo para curl y extensiones de tríceps.",
        },
        "aliases": {
            "en": ["EZ curl bar", "E-Z curl bar", "curl bar"],
            "es": ["barra Z", "barra de curl EZ"],
        },
    },
    "weight_plate": {
        "label": {"en": "Weight plate", "es": "Disco de peso"},
        "summary": {
            "en": "A flat disc of weight that can be loaded onto bars or machines or held directly.",
            "es": "Disco plano de peso que se puede cargar en barras o máquinas o sujetar directamente.",
        },
        "aliases": {
            "en": ["weight plates", "plate", "plates"],
            "es": ["discos de peso", "disco", "discos"],
        },
    },
    "landmine": {
        "label": {"en": "Landmine", "es": "Soporte landmine"},
        "summary": {
            "en": "A barbell attachment anchored at one end so the free end can move through an arc, often used for presses, rows, and rotations.",
            "es": "Accesorio de barra anclado en un extremo para que el extremo libre se mueva en arco, usado a menudo para presses, remos y rotaciones.",
        },
        "aliases": {
            "en": ["landmine attachment", "landmine station"],
            "es": ["landmine", "soporte de barra landmine"],
        },
    },
    "trap_bar": {
        "label": {"en": "Trap bar", "es": "Barra hexagonal (trap bar)"},
        "summary": {
            "en": "A hexagonal bar that allows the lifter to stand inside the frame and grip handles on either side, often used for deadlifts and carries.",
            "es": "Barra hexagonal que permite al levantador colocarse dentro del marco y sujetar las asas a ambos lados, usada a menudo para peso muerto y acarreos.",
        },
        "aliases": {
            "en": ["trap bars", "hex bar"],
            "es": ["barra hexagonal", "barra trampa", "trap bar"],
        },
    },
    "other_free_weights": {
        "label": {"en": "Other free weights", "es": "Otro peso libre"},
        "summary": {
            "en": "Catch-all subtype for free-weight implements that do not match a more specific free-weight subtype.",
            "es": "Subtipo general para implementos de peso libre que no coinciden con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other free weight"],
            "es": ["otros pesos libres"],
        },
    },
    "weight_vest": {
        "label": {"en": "Weight vest", "es": "Chaleco con peso"},
        "summary": {
            "en": "A vest worn on the torso with pockets or slots for adding weight to bodyweight movements.",
            "es": "Chaleco que se lleva en el torso con bolsillos o ranuras para añadir peso a movimientos con peso corporal.",
        },
        "aliases": {
            "en": ["weighted vest", "weight vests"],
            "es": ["chalecos con peso", "chaleco lastrado"],
        },
    },
    "dip_belt": {
        "label": {"en": "Dip belt", "es": "Cinturón de lastre"},
        "summary": {
            "en": "A belt worn around the waist with a chain or strap for hanging weight plates during dips or pull-ups.",
            "es": "Cinturón que se lleva en la cintura con una cadena o correa para colgar discos durante fondos o dominadas.",
        },
        "aliases": {
            "en": ["dip belts", "weight belt", "weighted belt"],
            "es": ["cinturones de lastre", "cinturón con lastre"],
        },
    },
    "chains": {
        "label": {"en": "Chains", "es": "Cadenas"},
        "summary": {
            "en": "Heavy chains draped or attached to a bar so the load changes as the bar rises and falls.",
            "es": "Cadenas pesadas colocadas o sujetas a una barra para que la carga cambie al subir y bajar la barra.",
        },
        "aliases": {
            "en": ["weight chains", "lifting chains"],
            "es": ["cadenas de lastre", "cadenas de peso"],
        },
    },
    "weighted_bodyweight": {
        "label": {"en": "Weighted body weight", "es": "Peso corporal lastrado"},
        "summary": {
            "en": "General subtype for bodyweight or calisthenics movements performed with added external weight.",
            "es": "Subtipo general para movimientos con peso corporal o calistenia realizados con peso externo añadido.",
        },
        "aliases": {
            "en": ["weighted bodyweight", "added bodyweight"],
            "es": ["peso corporal con lastre", "calistenia con lastre"],
        },
    },
    "other_weighted_calisthenics": {
        "label": {"en": "Other weighted calisthenics", "es": "Otra calistenia con peso"},
        "summary": {
            "en": "Catch-all subtype for weighted calisthenics setups that do not match a more specific weighted-calisthenics subtype.",
            "es": "Subtipo general para configuraciones de calistenia con peso que no coinciden con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other weighted calisthenics exercises"],
            "es": ["otras calistenias con peso"],
        },
    },
    "bodyweight": {
        "label": {"en": "Bodyweight", "es": "Peso corporal"},
        "summary": {
            "en": "The body's own mass used as resistance, with no external load recorded for the equipment variant.",
            "es": "La propia masa corporal usada como resistencia, sin carga externa registrada para la variante de equipo.",
        },
        "aliases": {
            "en": ["body weight", "bodyweight exercise", "bodyweight exercises"],
            "es": ["ejercicio con peso corporal", "ejercicios con peso corporal"],
        },
    },
    "floor": {
        "label": {"en": "Floor", "es": "Suelo"},
        "summary": {
            "en": "The floor as the support surface for exercises done lying, seated, kneeling, or otherwise on the ground.",
            "es": "El suelo como superficie de apoyo para ejercicios realizados tumbado, sentado, arrodillado o sobre el terreno.",
        },
        "aliases": {
            "en": ["ground", "floor exercise"],
            "es": ["en el suelo", "ejercicio de suelo"],
        },
    },
    "pull_up_bar": {
        "label": {"en": "Pull-up bar", "es": "Barra de dominadas"},
        "summary": {
            "en": "A fixed horizontal bar used for pulling movements such as pull-ups and hanging exercises.",
            "es": "Barra horizontal fija usada para movimientos de tirón como dominadas y ejercicios colgados.",
        },
        "aliases": {
            "en": ["pullup bar", "pull-up bars", "chin-up bar"],
            "es": ["barra fija", "barra para dominadas"],
        },
    },
    "dip_bars": {
        "label": {"en": "Dip bars", "es": "Barras paralelas para fondos"},
        "summary": {
            "en": "Parallel bars or supports used for dipping and support-hold movements.",
            "es": "Barras o soportes paralelos usados para fondos y movimientos de mantenimiento.",
        },
        "aliases": {
            "en": ["dip bar", "dip station"],
            "es": ["barras de fondos", "barras para fondos"],
        },
    },
    "parallettes": {
        "label": {
            "en": "Parallettes",
            "es": "Barras paralelas bajas (parallettes)",
        },
        "summary": {
            "en": "Low parallel handles that raise the hands above the floor for pressing and support-hold movements.",
            "es": "Manerales paralelos bajos que elevan las manos sobre el suelo para movimientos de empuje y mantenimiento.",
        },
        "aliases": {
            "en": ["paralette", "parallel handles"],
            "es": ["barras paralelas bajas", "paralelas bajas"],
        },
    },
    "rings": {
        "label": {"en": "Rings", "es": "Anillas"},
        "summary": {
            "en": "Gymnastic rings suspended from straps or cables, used for unstable pulling, pushing, and support holds.",
            "es": "Anillas de gimnasia suspendidas de correas o cables, usadas para tirones, empujes y mantenimientos inestables.",
        },
        "aliases": {
            "en": ["gymnastic rings", "ring"],
            "es": ["anillas de gimnasia", "anilla"],
        },
    },
    "bench": {
        "label": {"en": "Bench", "es": "Banco"},
        "summary": {
            "en": "A padded flat or adjustable bench used as a support surface for seated, lying, or supported exercises.",
            "es": "Banco acolchado plano o ajustable usado como superficie de apoyo para ejercicios sentados, tumbados o con apoyo.",
        },
        "aliases": {
            "en": ["benches", "weight bench", "exercise bench", "flat bench"],
            "es": ["bancos", "banco de pesas", "banco plano"],
        },
    },
    "box": {
        "label": {"en": "Box", "es": "Cajón"},
        "summary": {
            "en": "A sturdy box or platform used for step-ups, jumps, dips, or other box-supported movements.",
            "es": "Caja o plataforma resistente usada para subidas, saltos, fondos u otros movimientos con apoyo en caja.",
        },
        "aliases": {
            "en": ["boxes", "step box"],
            "es": ["cajones", "caja", "cajas"],
        },
    },
    "stability_ball": {
        "label": {"en": "Stability ball", "es": "Pelota de estabilidad"},
        "summary": {
            "en": "A large inflatable exercise ball used for unstable support, balance, and core movements.",
            "es": "Balón grande inflable de ejercicio usado para apoyo inestable, equilibrio y movimientos de core.",
        },
        "aliases": {
            "en": ["exercise ball", "swiss ball", "stability balls", "gym ball"],
            "es": ["balón suizo", "pelota suiza", "balón de ejercicio", "pelota de ejercicio"],
        },
    },
    "ab_wheel": {
        "label": {"en": "Ab wheel", "es": "Rueda abdominal"},
        "summary": {
            "en": "A wheel with handles that rolls on the floor for abdominal or trunk-rolling exercises.",
            "es": "Rueda con manerales que rueda por el suelo para ejercicios abdominales o de rodamiento del tronco.",
        },
        "aliases": {
            "en": ["ab roller", "ab wheels"],
            "es": ["rueda abdominal"],
        },
    },
    "foam_roller": {
        "label": {"en": "Foam roller", "es": "Rodillo de espuma"},
        "summary": {
            "en": "A dense foam cylinder used as a support prop or rolled under the body in mobility work.",
            "es": "Cilindro de espuma densa usado como accesorio de apoyo o rodado bajo el cuerpo en trabajo de movilidad.",
        },
        "aliases": {
            "en": ["foam roll", "foam rollers", "foam rolling"],
            "es": ["rodillo foam", "foam roller"],
        },
    },
    "wall": {
        "label": {"en": "Wall", "es": "Pared"},
        "summary": {
            "en": "A wall used as a support surface for wall slides, handstands, or leans.",
            "es": "Pared usada como superficie de apoyo para deslizamientos, pino o inclinaciones.",
        },
        "aliases": {
            "en": ["walls", "wall exercise"],
            "es": ["paredes", "ejercicio en pared"],
        },
    },
    "other_bodyweight": {
        "label": {"en": "Other bodyweight equipment", "es": "Otro equipo de peso corporal"},
        "summary": {
            "en": "Catch-all subtype for bodyweight and calisthenics equipment that does not match a more specific subtype.",
            "es": "Subtipo general para equipo de peso corporal y calistenia que no coincide con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other calisthenics equipment"],
            "es": ["otro equipo de calistenia"],
        },
    },
    "resistance_band": {
        "label": {"en": "Resistance band", "es": "Banda de resistencia"},
        "summary": {
            "en": "A flat elastic band that provides variable resistance, often held in the hands or anchored to a fixed point.",
            "es": "Banda plana elástica que ofrece resistencia variable, a menudo sujeta con las manos o anclada a un punto fijo.",
        },
        "aliases": {
            "en": ["resistance bands", "band", "bands", "exercise band"],
            "es": ["bandas de resistencia", "banda elástica", "goma elástica"],
        },
    },
    "resistance_tube": {
        "label": {"en": "Resistance tube", "es": "Tubo de resistencia"},
        "summary": {
            "en": "An elastic tube, usually with handles, that provides variable resistance for pulling or pressing.",
            "es": "Tubo elástico, normalmente con manerales, que ofrece resistencia variable para tirar o empujar.",
        },
        "aliases": {
            "en": ["resistance tubes", "tube band", "tube"],
            "es": ["tubos de resistencia", "tubo elástico"],
        },
    },
    "suspension_trainer": {
        "label": {"en": "Suspension trainer", "es": "Entrenador de suspensión"},
        "summary": {
            "en": "A set of straps and handles anchored overhead so the user can perform bodyweight movements while suspended at an angle.",
            "es": "Conjunto de correas y manerales anclados arriba para realizar movimientos con peso corporal suspendido en ángulo.",
        },
        "aliases": {
            "en": ["suspension trainers", "suspension straps", "suspension system"],
            "es": ["entrenadores de suspensión", "correas de suspensión"],
        },
    },
    "other_bands_suspension": {
        "label": {
            "en": "Other band or suspension equipment",
            "es": "Otro equipo de bandas o suspensión",
        },
        "summary": {
            "en": "Catch-all subtype for bands and suspension equipment that does not match a more specific subtype.",
            "es": "Subtipo general para bandas y equipo de suspensión que no coincide con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other bands equipment"],
            "es": ["otras bandas o suspensión"],
        },
    },
    "treadmill": {
        "label": {"en": "Treadmill", "es": "Cinta de correr"},
        "summary": {
            "en": "A motorized or manual belt used for walking or running in place.",
            "es": "Cinta motorizada o manual usada para caminar o correr sin desplazarse.",
        },
        "aliases": {
            "en": ["treadmills", "running machine"],
            "es": ["cintas de correr", "caminadora", "trotadora"],
        },
    },
    "stationary_bike": {
        "label": {"en": "Stationary bike", "es": "Bicicleta estática"},
        "summary": {
            "en": "A fixed exercise bike used for cycling in place, with or without adjustable resistance.",
            "es": "Bicicleta fija estacionaria usada para pedalear sin desplazarse, con o sin resistencia ajustable.",
        },
        "aliases": {
            "en": ["exercise bike", "stationary bikes", "spin bike"],
            "es": ["bicicleta fija", "bicicleta de ejercicio"],
        },
    },
    "elliptical": {
        "label": {"en": "Elliptical", "es": "Elíptica"},
        "summary": {
            "en": "A machine with linked pedals and handles that guides a striding and arm-pulling motion while the feet stay on pedals.",
            "es": "Máquina con pedales y manerales enlazados que guía un movimiento de zancada y tirón de brazos con los pies en los pedales.",
        },
        "aliases": {
            "en": ["ellipticals", "elliptical trainer"],
            "es": ["elípticas", "máquina elíptica"],
        },
    },
    "rower": {
        "label": {"en": "Rower", "es": "Remo ergómetro"},
        "summary": {
            "en": "A machine that provides resistance while the user pulls a handle and drives with the legs, simulating a rowing stroke.",
            "es": "Máquina que ofrece resistencia mientras se tira de un maneral y se empuja con las piernas, simulando el gesto de remo.",
        },
        "aliases": {
            "en": ["rowing machine", "rowing machines", "row erg", "ergometer"],
            "es": ["máquina de remo", "ergómetro de remo", "remo"],
        },
    },
    "stair_climber": {
        "label": {"en": "Stair climber", "es": "Escaladora"},
        "summary": {
            "en": "A machine for stepping or climbing continuously on moving stairs or pedals.",
            "es": "Máquina para subir escalones o pedalear de forma continua en escalones o pedales móviles.",
        },
        "aliases": {
            "en": ["stair climbers", "stair stepper"],
            "es": ["escaladoras", "máquina de escaleras", "escalera"],
        },
    },
    "skierg": {
        "label": {"en": "Ski ergometer", "es": "Ergómetro de esquí"},
        "summary": {
            "en": "An ergometer that uses a double-pole pulling motion with both arms to simulate skiing.",
            "es": "Ergómetro que usa un movimiento de tirón con ambos brazos para simular el esquí.",
        },
        "aliases": {
            "en": ["ski erg", "SkiErg", "skierg"],
            "es": ["ergómetro de esquí", "esquí ergómetro", "SkiErg"],
        },
    },
    "arm_ergometer": {
        "label": {"en": "Arm ergometer", "es": "Ergómetro de brazos"},
        "summary": {
            "en": "A stationary ergometer powered by the arms, usually with hand cranks.",
            "es": "Ergómetro estacionario accionado con los brazos, normalmente con manivelas.",
        },
        "aliases": {
            "en": ["arm ergometers", "arm bike", "arm crank ergometer"],
            "es": ["ergómetros de brazos", "bicicleta de brazos"],
        },
    },
    "other_cardio_equipment": {
        "label": {"en": "Other cardio equipment", "es": "Otro equipo de cardio"},
        "summary": {
            "en": "Catch-all subtype for cardio equipment that does not match a more specific subtype.",
            "es": "Subtipo general para equipo de cardio que no coincide con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other cardio"],
            "es": ["otro cardio"],
        },
    },
    "sled": {
        "label": {"en": "Sled", "es": "Trineo"},
        "summary": {
            "en": "A weighted sled pushed or pulled across the floor for resistance conditioning.",
            "es": "Trineo con peso empujado o arrastrado por el suelo para acondicionamiento con resistencia.",
        },
        "aliases": {
            "en": ["sleds", "weight sled", "push sled"],
            "es": ["trineos", "trineo de peso", "trineo de empuje"],
        },
    },
    "battle_rope": {
        "label": {"en": "Battle rope", "es": "Cuerdas de batalla"},
        "summary": {
            "en": "A thick rope anchored at one end and moved in waves or patterns with the arms.",
            "es": "Cuerda gruesa anclada en un extremo y movida en ondas o patrones con los brazos.",
        },
        "aliases": {
            "en": ["battle ropes", "battle rope training"],
            "es": ["cuerda de batalla", "entrenamiento con cuerdas de batalla"],
        },
    },
    "medicine_ball": {
        "label": {"en": "Medicine ball", "es": "Balón medicinal"},
        "summary": {
            "en": "A weighted ball used for throws, slams, carries, and other conditioning movements.",
            "es": "Balón con peso usado para lanzamientos, impactos, acarreos y otros movimientos de acondicionamiento.",
        },
        "aliases": {
            "en": ["medicine balls", "med ball", "med balls"],
            "es": ["balones medicinales", "balón de medicina"],
        },
    },
    "farmer_handles": {
        "label": {"en": "Farmer handles", "es": "Asas de farmer"},
        "summary": {
            "en": "Two loaded handles or frames carried at the sides, one in each hand.",
            "es": "Dos asas o marcos con carga que se llevan a los costados, uno en cada mano.",
        },
        "aliases": {
            "en": ["farmer carry handles", "farmer walk handles", "farmers handles"],
            "es": ["asas de granjero", "asas de agricultor"],
        },
    },
    "sandbag": {
        "label": {"en": "Sandbag", "es": "Saco de arena"},
        "summary": {
            "en": "A bag filled with sand or similar material and used as an external weight.",
            "es": "Bolsa rellena de arena o material similar usada como peso externo.",
        },
        "aliases": {
            "en": ["sandbags", "sand bag"],
            "es": ["sacos de arena", "bolsa de arena"],
        },
    },
    "tire": {
        "label": {"en": "Tire", "es": "Neumático"},
        "summary": {
            "en": "A large tire pushed, flipped, or struck as a conditioning implement.",
            "es": "Neumático grande que se empuja, voltea o golpea como implemento de acondicionamiento.",
        },
        "aliases": {
            "en": ["tires", "tractor tire", "truck tire"],
            "es": ["neumáticos", "llanta", "llantas"],
        },
    },
    "plyo_box": {
        "label": {"en": "Plyo box", "es": "Cajón pliométrico"},
        "summary": {
            "en": "A sturdy box of fixed or adjustable height used for jumps and step-ups.",
            "es": "Caja resistente de altura fija o ajustable usada para saltos y subidas.",
        },
        "aliases": {
            "en": ["plyo boxes", "plyometric box", "jump box"],
            "es": ["cajones pliométricos", "caja pliométrica", "cajón de salto"],
        },
    },
    "other_conditioning_functional": {
        "label": {
            "en": "Other conditioning equipment",
            "es": "Otro equipo de acondicionamiento",
        },
        "summary": {
            "en": "Catch-all subtype for conditioning and functional equipment that does not match a more specific subtype.",
            "es": "Subtipo general para equipo de acondicionamiento y funcional que no coincide con un subtipo más específico.",
        },
        "aliases": {
            "en": ["other functional equipment"],
            "es": ["otro equipo funcional"],
        },
    },
}

# ---------------------------------------------------------------------------
# Glossary / workout-structure / classification terms
# ---------------------------------------------------------------------------

GLOSSARY_TERMS = [
    {
        "id": "term.workout_block",
        "term_type": "workout_structure",
        "label": {"en": "Workout block", "es": "Bloque de entrenamiento"},
        "summary": {
            "en": "A group of one or more exercise positions with a block type, order, optional rounds, and target settings such as sets, reps, load, RPE, rest, and notes.",
            "es": "Grupo de una o más posiciones de ejercicio con un tipo de bloque, orden, rondas opcionales y objetivos como series, repeticiones, carga, RPE, descanso y notas.",
        },
        "aliases": {
            "en": ["workout blocks", "training block"],
            "es": ["bloques de entrenamiento"],
        },
        "related": ["term.straight_set", "term.superset", "term.circuit", "term.round"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/SCHEMA.md §2.2 workout_blocks"],
    },
    {
        "id": "term.straight_set",
        "term_type": "workout_structure",
        "label": {"en": "Straight set", "es": "Serie directa"},
        "summary": {
            "en": "A workout structure in which all sets of one exercise are completed before moving to the next exercise. In v1.0 the straight block has exactly one exercise position and no rounds field.",
            "es": "Estructura de entrenamiento en la que se completan todas las series de un ejercicio antes de pasar al siguiente. En la versión 1.0, el bloque directo tiene exactamente una posición de ejercicio y no usa el campo de rondas.",
        },
        "aliases": {
            "en": ["straight sets"],
            "es": ["series directas", "series simples"],
        },
        "related": ["term.set", "term.reps", "term.load", "term.rpe", "term.rest", "term.superset", "term.circuit", "term.workout_block"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/EXERCISE_WIKI.md §12 workout_blocks"],
    },
    {
        "id": "term.superset",
        "term_type": "workout_structure",
        "label": {"en": "Superset", "es": "Superserie"},
        "summary": {
            "en": "A workout structure that pairs two or more exercises performed back-to-back within each round before resting; the exercises may target opposing or related areas.",
            "es": "Estructura de entrenamiento que combina dos o más ejercicios realizados seguidos dentro de cada ronda antes de descansar; los ejercicios pueden dirigirse a zonas opuestas o relacionadas.",
        },
        "aliases": {
            "en": ["supersets", "super set"],
            "es": ["superseries", "súper serie"],
        },
        "related": ["term.straight_set", "term.circuit", "term.round", "term.set", "term.rest", "term.workout_block"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/EXERCISE_WIKI.md §12 workout_blocks"],
    },
    {
        "id": "term.circuit",
        "term_type": "workout_structure",
        "label": {"en": "Circuit", "es": "Circuito"},
        "summary": {
            "en": "A workout structure with two or more exercise positions performed for rounds, generally with minimal rest between stations.",
            "es": "Estructura de entrenamiento con dos o más posiciones de ejercicio realizadas por rondas, generalmente con descanso mínimo entre estaciones.",
        },
        "aliases": {
            "en": ["circuits", "workout circuit"],
            "es": ["circuitos", "circuito de entrenamiento", "entrenamiento en circuito"],
        },
        "related": ["term.straight_set", "term.superset", "term.round", "term.set", "term.rest", "term.workout_block"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/EXERCISE_WIKI.md §12 workout_blocks"],
    },
    {
        "id": "term.round",
        "term_type": "workout_structure",
        "label": {"en": "Round", "es": "Ronda"},
        "summary": {
            "en": "One pass through every exercise position in a superset or circuit block. Straight blocks use target sets per position and do not use round grouping.",
            "es": "Una pasada por cada posición de ejercicio en un bloque de superserie o circuito. Los bloques directos usan series objetivo por posición y no agrupan por rondas.",
        },
        "aliases": {
            "en": ["rounds"],
            "es": ["rondas"],
        },
        "related": ["term.superset", "term.circuit", "term.workout_block"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model"],
    },
    {
        "id": "term.set",
        "term_type": "workout_variable",
        "label": {"en": "Set", "es": "Serie"},
        "summary": {
            "en": "A completed group of repetitions or a timed effort for one exercise. Target sets are planned per exercise position; completed sets are logged separately from targets.",
            "es": "Un grupo completado de repeticiones o un esfuerzo cronometrado de un ejercicio. Las series objetivo se planifican por posición de ejercicio; las series completadas se registran por separado de los objetivos.",
        },
        "aliases": {
            "en": ["sets"],
            "es": ["series"],
        },
        "related": ["term.reps", "term.load", "term.rpe", "term.rest", "term.straight_set", "term.workout_block"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/SCHEMA.md §2.2 workout_block_items"],
    },
    {
        "id": "term.reps",
        "term_type": "workout_variable",
        "label": {"en": "Reps", "es": "Repeticiones"},
        "summary": {
            "en": "Repetitions: the number of times a movement is performed in a set. A target is stored as an integer range with a minimum and maximum, and at least reps or duration is required per position.",
            "es": "Repeticiones: número de veces que se realiza un movimiento en una serie. El objetivo se guarda como un rango entero con mínimo y máximo, y por posición se requiere al menos repeticiones o duración.",
        },
        "aliases": {
            "en": ["rep", "repetition", "repetitions"],
            "es": ["rep", "reps", "repetición"],
        },
        "related": ["term.set", "term.load", "term.rpe", "term.tempo", "term.range_of_motion"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model"],
    },
    {
        "id": "term.load",
        "term_type": "workout_variable",
        "label": {"en": "Load", "es": "Carga"},
        "summary": {
            "en": "The external resistance or assistance recorded for a set, using a load mode such as external, added bodyweight, assisted, bodyweight, band, or none. Training load is distinct from body weight.",
            "es": "Resistencia externa o asistencia registrada para una serie, con un modo de carga como externa, peso corporal añadido, asistida, peso corporal, banda o ninguna. La carga de entrenamiento es distinta del peso corporal.",
        },
        "aliases": {
            "en": ["training load", "external load"],
            "es": ["carga de entrenamiento", "carga externa"],
        },
        "related": ["term.set", "term.reps", "term.rpe", "term.rest"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Load semantics", "docs/SCHEMA.md §2.2 workout_block_items"],
    },
    {
        "id": "term.rpe",
        "term_type": "workout_variable",
        "label": {"en": "RPE", "es": "RPE"},
        "summary": {
            "en": "Rating of perceived exertion: an optional effort estimate from 1 to 10 in 0.5 increments, recorded for a target or a completed set.",
            "es": "Esfuerzo percibido (RPE): estimación opcional del esfuerzo de 1 a 10 en incrementos de 0.5, registrada para un objetivo o una serie completada.",
        },
        "aliases": {
            "en": ["rating of perceived exertion", "rate of perceived exertion", "perceived exertion"],
            "es": ["esfuerzo percibido", "escala de esfuerzo percibido"],
        },
        "related": ["term.set", "term.reps", "term.load", "term.rest"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model"],
    },
    {
        "id": "term.rest",
        "term_type": "workout_variable",
        "label": {"en": "Rest", "es": "Descanso"},
        "summary": {
            "en": "The optional recovery time between sets or rounds, stored in seconds; it belongs to the target or log record and is not a separate exercise.",
            "es": "Tiempo opcional de recuperación entre series o rondas, almacenado en segundos; pertenece al objetivo o registro y no es un ejercicio independiente.",
        },
        "aliases": {
            "en": ["rest period", "rest time", "rest seconds"],
            "es": ["periodo de descanso", "tiempo de descanso", "descanso entre series"],
        },
        "related": ["term.set", "term.superset", "term.circuit", "term.rpe"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model"],
    },
    {
        "id": "term.tempo",
        "term_type": "workout_variable",
        "label": {"en": "Tempo", "es": "Tempo"},
        "summary": {
            "en": "The speed or rhythm of a repetition, often described as the time spent in each phase of a movement. Tempo is an optional coaching cue and is not part of the v1.0 target schema.",
            "es": "Velocidad o ritmo de una repetición, a menudo descrito como el tiempo dedicado a cada fase de un movimiento. El tempo es una indicación opcional de entrenamiento y no forma parte del esquema de objetivos de la versión 1.0.",
        },
        "aliases": {
            "en": ["lifting tempo", "movement tempo", "repetition tempo"],
            "es": ["tempo de ejecución", "ritmo de ejecución", "cadencia"],
        },
        "related": ["term.reps", "term.range_of_motion", "term.set"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model"],
    },
    {
        "id": "term.range_of_motion",
        "term_type": "workout_variable",
        "label": {"en": "Range of motion", "es": "Rango de movimiento"},
        "summary": {
            "en": "The arc or range through which a joint moves during an exercise. Guidance may describe a partial or full range, and the recorded movement pattern and joint action describe the action being performed.",
            "es": "Arco o rango por el que se mueve una articulación durante un ejercicio. La indicación puede describir un rango parcial o completo, y el patrón de movimiento y la acción articular registrados describen la acción realizada.",
        },
        "aliases": {
            "en": ["ROM", "full range of motion", "partial range of motion"],
            "es": ["ROM", "rango completo de movimiento", "rango parcial de movimiento", "amplitud de movimiento"],
        },
        "related": ["term.reps", "term.tempo", "term.joint_action", "term.pattern.joint_action"],
        "refs": ["docs/EXERCISE_WIKI.md §3.4 Workout structures and set/rep/load model", "docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.exercise_class",
        "term_type": "classification_concept",
        "label": {"en": "Exercise class", "es": "Clase de ejercicio"},
        "summary": {
            "en": "The classification field that assigns an exercise to compound, isolation, cardio, mobility, or balance. Exercise classes are separate from workout block types.",
            "es": "Campo de clasificación que asigna un ejercicio a compuesto, aislamiento, cardio, movilidad o equilibrio. Las clases de ejercicio son distintas de los tipos de bloque de entrenamiento.",
        },
        "aliases": {
            "en": ["exercise classes", "exercise classification"],
            "es": ["clases de ejercicio", "clasificación de ejercicio"],
        },
        "related": ["term.class.compound", "term.class.isolation", "term.class.cardio", "term.class.mobility", "term.class.balance"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class", "docs/SCHEMA.md §2.5 exercise_entries"],
    },
    {
        "id": "term.training_category",
        "term_type": "classification_concept",
        "label": {"en": "Training category", "es": "Categoría de entrenamiento"},
        "summary": {
            "en": "The source training category retained for provenance and filtering, such as strength, stretching, plyometrics, cardio, powerlifting, strongman, or Olympic weightlifting.",
            "es": "Categoría de entrenamiento de origen que se conserva para procedencia y filtrado, como fuerza, estiramiento, pliometría, cardio, levantamiento de potencia, pruebas de fuerza o halterofilia.",
        },
        "aliases": {
            "en": ["training categories", "source training category"],
            "es": ["categorías de entrenamiento", "categoría de entrenamiento de origen"],
        },
        "related": ["term.category.strength", "term.category.stretching", "term.category.plyometrics", "term.category.cardio", "term.category.powerlifting", "term.category.strongman", "term.category.olympic_weightlifting"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class", "docs/SCHEMA.md §2.5 exercise_entries"],
    },
    {
        "id": "term.movement_pattern",
        "term_type": "classification_concept",
        "label": {"en": "Movement pattern", "es": "Patrón de movimiento"},
        "summary": {
            "en": "The vocabulary field describing the main movement pattern of an exercise, such as squat, hinge, push, pull, carry, rotation, jump, throw, stretch, or balance.",
            "es": "Campo de vocabulario que describe el patrón de movimiento principal de un ejercicio, como sentadilla, bisagra, empuje, tirón, acarreo, rotación, salto, lanzamiento, estiramiento o equilibrio.",
        },
        "aliases": {
            "en": ["movement patterns"],
            "es": ["patrones de movimiento"],
        },
        "related": ["term.pattern.squat", "term.pattern.hinge", "term.pattern.horizontal_push", "term.pattern.vertical_push", "term.pattern.horizontal_pull", "term.pattern.vertical_pull", "term.pattern.carry", "term.pattern.rotation", "term.pattern.jump", "term.pattern.throw", "term.pattern.stretch", "term.pattern.balance"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary", "docs/SCHEMA.md §2.5 exercise_entries"],
    },
    {
        "id": "term.joint_action",
        "term_type": "classification_concept",
        "label": {"en": "Joint action", "es": "Acción articular"},
        "summary": {
            "en": "The specific single-joint action recorded when the movement pattern is joint_action, such as elbow flexion or knee extension.",
            "es": "Acción específica de una sola articulación registrada cuando el patrón de movimiento es joint_action, como flexión de codo o extensión de rodilla.",
        },
        "aliases": {
            "en": ["joint action value", "joint actions"],
            "es": ["acciones articulares", "valor de acción articular"],
        },
        "related": ["term.pattern.joint_action", "term.class.isolation"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary", "docs/EXERCISE_WIKI.md §12 movement_pattern"],
    },
    {
        "id": "term.class.compound",
        "term_type": "exercise_class",
        "label": {"en": "Compound", "es": "Compuesto"},
        "summary": {
            "en": "An exercise class for multi-joint movements that involve more than one joint. Compound is a class label, not a workout block type.",
            "es": "Clase de ejercicio para movimientos multarticulares que involucran más de una articulación. Compuesto es una etiqueta de clase, no un tipo de bloque de entrenamiento.",
        },
        "aliases": {
            "en": ["compound exercise", "compound exercises", "multi-joint", "multi-joint exercise", "multi-joint exercises"],
            "es": ["ejercicio compuesto", "ejercicios compuestos", "multarticular", "multiarticular"],
        },
        "related": ["term.class.isolation", "term.category.strength", "term.movement_pattern"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.class.isolation",
        "term_type": "exercise_class",
        "label": {"en": "Isolation", "es": "Aislamiento"},
        "summary": {
            "en": "An exercise class for single-joint movements that involve one joint, with a recorded joint action. Isolation is a class label, not a workout block type.",
            "es": "Clase de ejercicio para movimientos monoarticulares que involucran una articulación, con una acción articular registrada. Aislamiento es una etiqueta de clase, no un tipo de bloque de entrenamiento.",
        },
        "aliases": {
            "en": ["isolation exercise", "isolation exercises", "isolation movement", "single-joint isolation"],
            "es": ["ejercicio de aislamiento", "ejercicios de aislamiento", "aislamiento muscular", "monoarticular"],
        },
        "related": ["term.class.compound", "term.pattern.joint_action", "term.joint_action"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.class.cardio",
        "term_type": "exercise_class",
        "label": {"en": "Cardio", "es": "Cardio"},
        "summary": {
            "en": "An exercise class for cardiovascular or endurance work. The same word is also a training category value; the term is not a workout block type.",
            "es": "Clase de ejercicio para trabajo cardiovascular o de resistencia. La misma palabra también es un valor de categoría de entrenamiento; el término no es un tipo de bloque de entrenamiento.",
        },
        "aliases": {
            "en": ["cardio exercise", "cardio exercises", "cardiovascular exercise"],
            "es": ["ejercicio de cardio", "ejercicios de cardio", "cardiovascular"],
        },
        "related": ["term.category.cardio", "term.pattern.locomotion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.class.mobility",
        "term_type": "exercise_class",
        "label": {"en": "Mobility", "es": "Movilidad"},
        "summary": {
            "en": "An exercise class for movements whose main objective is joint mobility or range-of-motion work. The source category stretching maps to mobility.",
            "es": "Clase de ejercicio para movimientos cuyo objetivo principal es la movilidad articular o el trabajo de rango de movimiento. La categoría de origen estiramiento se asigna a movilidad.",
        },
        "aliases": {
            "en": ["mobility exercise", "mobility exercises", "joint mobility"],
            "es": ["ejercicio de movilidad", "ejercicios de movilidad", "movilidad articular"],
        },
        "related": ["term.category.stretching", "term.pattern.stretch", "term.class.balance"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.class.balance",
        "term_type": "exercise_class",
        "label": {"en": "Balance", "es": "Equilibrio"},
        "summary": {
            "en": "An exercise class used when balance is the primary objective of the movement, even if the source category is strength or plyometrics.",
            "es": "Clase de ejercicio usada cuando el equilibrio es el objetivo principal del movimiento, aunque la categoría de origen sea fuerza o pliometría.",
        },
        "aliases": {
            "en": ["balance exercise", "balance exercises", "balance training"],
            "es": ["ejercicio de equilibrio", "ejercicios de equilibrio", "entrenamiento de equilibrio"],
        },
        "related": ["term.pattern.balance", "term.class.mobility"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.strength",
        "term_type": "training_category",
        "label": {"en": "Strength", "es": "Fuerza"},
        "summary": {
            "en": "A source training category for resistance training exercises. It is retained for provenance and filtering and maps to the compound or isolation exercise class.",
            "es": "Categoría de entrenamiento de origen para ejercicios de resistencia. Se conserva para procedencia y filtrado y se asigna a la clase de ejercicio compuesto o aislamiento.",
        },
        "aliases": {
            "en": ["strength training"],
            "es": ["entrenamiento de fuerza"],
        },
        "related": ["term.class.compound", "term.class.isolation"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.stretching",
        "term_type": "training_category",
        "label": {"en": "Stretching", "es": "Estiramiento"},
        "summary": {
            "en": "A source training category for stretching exercises. In the exercise class field, source stretching maps to mobility.",
            "es": "Categoría de entrenamiento de origen para ejercicios de estiramiento. En el campo de clase de ejercicio, la categoría de origen estiramiento se asigna a movilidad.",
        },
        "aliases": {
            "en": ["stretching exercise", "stretching exercises"],
            "es": ["ejercicios de estiramiento", "estiramientos"],
        },
        "related": ["term.class.mobility", "term.pattern.stretch"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.plyometrics",
        "term_type": "training_category",
        "label": {"en": "Plyometrics", "es": "Pliometría"},
        "summary": {
            "en": "A source training category for plyometric exercises, which are classified as compound or isolation by joint involvement and may use jump or other movement patterns.",
            "es": "Categoría de entrenamiento de origen para ejercicios pliométricos, que se clasifican como compuestos o de aislamiento según la articulación involucrada y pueden usar patrones de salto u otros.",
        },
        "aliases": {
            "en": ["plyometric training", "plyos", "plyometric exercise"],
            "es": ["entrenamiento pliométrico", "pliométrico", "ejercicios pliométricos"],
        },
        "related": ["term.class.compound", "term.pattern.jump"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.cardio",
        "term_type": "training_category",
        "label": {"en": "Cardio", "es": "Cardio"},
        "summary": {
            "en": "A source training category for cardiovascular exercises. The same word is also an exercise class value; category and class are stored separately.",
            "es": "Categoría de entrenamiento de origen para ejercicios cardiovasculares. La misma palabra también es un valor de clase de ejercicio; categoría y clase se almacenan por separado.",
        },
        "aliases": {
            "en": ["cardio training", "cardiovascular training"],
            "es": ["entrenamiento cardiovascular", "entrenamiento de cardio"],
        },
        "related": ["term.class.cardio", "term.pattern.locomotion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.powerlifting",
        "term_type": "training_category",
        "label": {"en": "Powerlifting", "es": "Levantamiento de potencia"},
        "summary": {
            "en": "A source training category for powerlifting-style exercises, classified as compound or isolation by joint involvement.",
            "es": "Categoría de entrenamiento de origen para ejercicios de estilo levantamiento de potencia, clasificados como compuestos o de aislamiento según la articulación involucrada.",
        },
        "aliases": {
            "en": ["power lifting", "powerlifting training"],
            "es": ["powerlifting"],
        },
        "related": ["term.class.compound", "term.pattern.squat", "term.pattern.hinge"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.strongman",
        "term_type": "training_category",
        "label": {"en": "Strongman", "es": "Pruebas de fuerza (strongman)"},
        "summary": {
            "en": "A source training category for strongman-style exercises, such as carries, loaded pushes, and implements, classified as compound or isolation by joint involvement.",
            "es": "Categoría de entrenamiento de origen para ejercicios de estilo pruebas de fuerza, como acarreos, empujes con carga e implementos, clasificados como compuestos o de aislamiento según la articulación involucrada.",
        },
        "aliases": {
            "en": ["strongman training", "strongman exercises"],
            "es": ["entrenamiento strongman", "pruebas de fuerza", "strongman"],
        },
        "related": ["term.class.compound", "term.pattern.carry", "term.pattern.hinge"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.category.olympic_weightlifting",
        "term_type": "training_category",
        "label": {"en": "Olympic weightlifting", "es": "Halterofilia"},
        "summary": {
            "en": "A source training category for Olympic weightlifting movements, classified as compound or isolation by joint involvement.",
            "es": "Categoría de entrenamiento de origen para movimientos de halterofilia, clasificados como compuestos o de aislamiento según la articulación involucrada.",
        },
        "aliases": {
            "en": ["Olympic lifting", "weightlifting"],
            "es": ["levantamiento de pesas olímpico", "levantamiento olímpico", "pesas olímpicas"],
        },
        "related": ["term.class.compound", "term.pattern.squat", "term.pattern.hinge", "term.pattern.vertical_push"],
        "refs": ["docs/EXERCISE_WIKI.md §6.1 Exercise class"],
    },
    {
        "id": "term.pattern.squat",
        "term_type": "movement_pattern",
        "label": {"en": "Squat", "es": "Sentadilla"},
        "summary": {
            "en": "A lower-body movement pattern in which the hips and knees flex and then extend, with the torso and load position varying by exercise.",
            "es": "Patrón de movimiento del tren inferior en el que las caderas y las rodillas se flexionan y luego se extienden, con variaciones en la posición del torso y la carga según el ejercicio.",
        },
        "aliases": {
            "en": ["squats", "squat pattern"],
            "es": ["sentadillas", "patrón de sentadilla"],
        },
        "related": ["term.pattern.lunge", "term.pattern.hinge", "term.class.compound"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.lunge",
        "term_type": "movement_pattern",
        "label": {"en": "Lunge", "es": "Zancada"},
        "summary": {
            "en": "A split-stance lower-body movement pattern that shifts or lowers the body over one or both legs, with hip and knee flexion and extension.",
            "es": "Patrón de movimiento del tren inferior en posición de zancada que desplaza o baja el cuerpo sobre una o ambas piernas, con flexión y extensión de cadera y rodilla.",
        },
        "aliases": {
            "en": ["lunges", "lunge pattern"],
            "es": ["zancadas", "patrón de zancada"],
        },
        "related": ["term.pattern.squat", "term.pattern.hinge"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.hinge",
        "term_type": "movement_pattern",
        "label": {"en": "Hip hinge", "es": "Bisagra de cadera"},
        "summary": {
            "en": "A lower-body movement pattern that bends at the hips, often with a relatively fixed knee angle, and returns to standing or alignment.",
            "es": "Patrón de movimiento del tren inferior que se flexiona en las caderas, a menudo con un ángulo de rodilla relativamente fijo, y regresa a la posición erguida o alineada.",
        },
        "aliases": {
            "en": ["hinge", "hinge pattern"],
            "es": ["bisagra", "patrón de bisagra"],
        },
        "related": ["term.pattern.squat", "term.pattern.lunge", "term.pattern.carry"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.horizontal_push",
        "term_type": "movement_pattern",
        "label": {"en": "Horizontal push", "es": "Empuje horizontal"},
        "summary": {
            "en": "An upper-body movement pattern that pushes away from the torso in a roughly horizontal direction, such as a push-up or bench press.",
            "es": "Patrón de movimiento del tren superior que empuja alejándose del torso en dirección aproximadamente horizontal, como una flexión o un press de banca.",
        },
        "aliases": {
            "en": ["horizontal pressing", "horizontal push pattern"],
            "es": ["patrón de empuje horizontal"],
        },
        "related": ["term.pattern.vertical_push", "term.pattern.horizontal_pull"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.vertical_push",
        "term_type": "movement_pattern",
        "label": {"en": "Vertical push", "es": "Empuje vertical"},
        "summary": {
            "en": "An upper-body movement pattern that pushes upward from the torso in a roughly vertical direction, such as an overhead press.",
            "es": "Patrón de movimiento del tren superior que empuja hacia arriba desde el torso en dirección aproximadamente vertical, como un press por encima de la cabeza.",
        },
        "aliases": {
            "en": ["vertical pressing", "vertical push pattern"],
            "es": ["patrón de empuje vertical"],
        },
        "related": ["term.pattern.horizontal_push", "term.pattern.horizontal_pull"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.horizontal_pull",
        "term_type": "movement_pattern",
        "label": {"en": "Horizontal pull", "es": "Tirón horizontal"},
        "summary": {
            "en": "An upper-body movement pattern that pulls toward the torso in a roughly horizontal direction, such as a row.",
            "es": "Patrón de movimiento del tren superior que tira hacia el torso en dirección aproximadamente horizontal, como un remo.",
        },
        "aliases": {
            "en": ["horizontal pulling", "horizontal pull pattern"],
            "es": ["patrón de tirón horizontal"],
        },
        "related": ["term.pattern.vertical_pull", "term.pattern.horizontal_push"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.vertical_pull",
        "term_type": "movement_pattern",
        "label": {"en": "Vertical pull", "es": "Tirón vertical"},
        "summary": {
            "en": "An upper-body movement pattern that pulls downward from overhead toward the torso, such as a pull-up or pulldown.",
            "es": "Patrón de movimiento del tren superior que tira hacia abajo desde arriba hacia el torso, como una dominada o un jalón.",
        },
        "aliases": {
            "en": ["vertical pulling", "vertical pull pattern"],
            "es": ["patrón de tirón vertical"],
        },
        "related": ["term.pattern.horizontal_pull", "term.pattern.vertical_push"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.carry",
        "term_type": "movement_pattern",
        "label": {"en": "Carry", "es": "Acarreo"},
        "summary": {
            "en": "A movement pattern in which a load is held and moved while walking or bracing, such as a farmer carry.",
            "es": "Patrón de movimiento en el que se sostiene y desplaza una carga mientras se camina o se estabiliza, como un acarreo de agricultor.",
        },
        "aliases": {
            "en": ["loaded carry", "carry pattern", "carries"],
            "es": ["acarreo con carga", "acarreo cargado", "patrón de acarreo", "acarreos"],
        },
        "related": ["term.pattern.hinge", "term.pattern.locomotion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.rotation",
        "term_type": "movement_pattern",
        "label": {"en": "Rotation", "es": "Rotación"},
        "summary": {
            "en": "A movement pattern that turns the trunk or a limb around an axis, as in a twisting movement.",
            "es": "Patrón de movimiento que gira el tronco o un miembro alrededor de un eje, como en un movimiento de torsión.",
        },
        "aliases": {
            "en": ["rotation pattern", "rotational movement", "rotational pattern"],
            "es": ["patrón de rotación", "movimiento rotacional"],
        },
        "related": ["term.pattern.anti_rotation", "term.joint_action"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.anti_rotation",
        "term_type": "movement_pattern",
        "label": {"en": "Anti-rotation", "es": "Antirrotación"},
        "summary": {
            "en": "A movement pattern in which the body resists turning or twisting against a rotational force.",
            "es": "Patrón de movimiento en el que el cuerpo resiste un giro o torsión frente a una fuerza rotacional.",
        },
        "aliases": {
            "en": ["anti-rotation exercise", "anti-rotation pattern"],
            "es": ["ejercicio de antirrotación", "patrón de antirrotación"],
        },
        "related": ["term.pattern.rotation", "term.pattern.anti_extension", "term.pattern.anti_lateral_flexion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.anti_extension",
        "term_type": "movement_pattern",
        "label": {"en": "Anti-extension", "es": "Anti-extensión"},
        "summary": {
            "en": "A movement pattern in which the body resists extension, often at the trunk, while maintaining position or controlling movement.",
            "es": "Patrón de movimiento en el que el cuerpo resiste la extensión, a menudo en el tronco, mientras mantiene la posición o controla el movimiento.",
        },
        "aliases": {
            "en": ["anti-extension exercise", "anti-extension pattern"],
            "es": ["ejercicio de anti-extensión", "patrón de anti-extensión"],
        },
        "related": ["term.pattern.anti_rotation", "term.pattern.anti_lateral_flexion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.anti_lateral_flexion",
        "term_type": "movement_pattern",
        "label": {"en": "Anti-lateral flexion", "es": "Antiflexión lateral"},
        "summary": {
            "en": "A movement pattern in which the body resists sideways bending, often at the trunk.",
            "es": "Patrón de movimiento en el que el cuerpo resiste la flexión lateral, a menudo en el tronco.",
        },
        "aliases": {
            "en": ["anti-lateral flexion exercise", "anti-lateral flexion pattern"],
            "es": ["ejercicio de antiflexión lateral", "patrón de antiflexión lateral"],
        },
        "related": ["term.pattern.anti_rotation", "term.pattern.anti_extension"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.locomotion",
        "term_type": "movement_pattern",
        "label": {"en": "Locomotion", "es": "Locomoción"},
        "summary": {
            "en": "A movement pattern for walking, running, cycling, or other gait and travel actions, including many cardio exercises.",
            "es": "Patrón de movimiento para caminar, correr, pedalear u otras acciones de marcha y desplazamiento, incluidos muchos ejercicios cardiovasculares.",
        },
        "aliases": {
            "en": ["locomotion pattern", "gait pattern", "gait"],
            "es": ["patrón de locomoción", "patrón de marcha", "marcha"],
        },
        "related": ["term.pattern.carry", "term.class.cardio", "term.category.cardio"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.jump",
        "term_type": "movement_pattern",
        "label": {"en": "Jump", "es": "Salto"},
        "summary": {
            "en": "A movement pattern in which the body leaves the ground or a surface through leg extension and lands again.",
            "es": "Patrón de movimiento en el que el cuerpo se separa del suelo o de una superficie mediante la extensión de las piernas y vuelve a aterrizar.",
        },
        "aliases": {
            "en": ["jump pattern", "jumping", "jumps"],
            "es": ["patrón de salto", "saltos"],
        },
        "related": ["term.pattern.throw", "term.class.compound", "term.category.plyometrics"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.throw",
        "term_type": "movement_pattern",
        "label": {"en": "Throw", "es": "Lanzamiento"},
        "summary": {
            "en": "A movement pattern in which an object or ball is projected from the body using an arm or whole-body action.",
            "es": "Patrón de movimiento en el que un objeto o balón se proyecta desde el cuerpo mediante una acción del brazo o de todo el cuerpo.",
        },
        "aliases": {
            "en": ["throw pattern", "throwing", "throws"],
            "es": ["patrón de lanzamiento", "lanzamientos"],
        },
        "related": ["term.pattern.jump", "term.class.compound"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.stretch",
        "term_type": "movement_pattern",
        "label": {"en": "Stretch", "es": "Estiramiento"},
        "summary": {
            "en": "A movement pattern for mobility or stretching work that lengthens or moves a joint through a range; it uses no joint-action value.",
            "es": "Patrón de movimiento para trabajo de movilidad o estiramiento que alarga o mueve una articulación a través de un rango; no usa un valor de acción articular.",
        },
        "aliases": {
            "en": ["stretch pattern", "stretching movement", "stretch movement"],
            "es": ["patrón de estiramiento", "movimiento de estiramiento"],
        },
        "related": ["term.class.mobility", "term.category.stretching", "term.range_of_motion"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.balance",
        "term_type": "movement_pattern",
        "label": {"en": "Balance", "es": "Equilibrio"},
        "summary": {
            "en": "A movement pattern in which maintaining equilibrium is the main task, such as standing or moving on a narrow or unstable base.",
            "es": "Patrón de movimiento en el que mantener el equilibrio es la tarea principal, como mantenerse o moverse sobre una base estrecha o inestable.",
        },
        "aliases": {
            "en": ["balance pattern", "balance movement"],
            "es": ["patrón de equilibrio", "movimiento de equilibrio"],
        },
        "related": ["term.class.balance"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.joint_action",
        "term_type": "movement_pattern",
        "label": {"en": "Single-joint pattern", "es": "Patrón de una sola articulación"},
        "summary": {
            "en": "A movement-pattern value for single-joint isolation work; it requires a separate joint action such as elbow flexion or knee extension.",
            "es": "Valor de patrón de movimiento para trabajo de aislamiento monoarticular; requiere una acción articular separada, como flexión de codo o extensión de rodilla.",
        },
        "aliases": {
            "en": ["single-joint", "single-joint movement"],
            "es": ["una sola articulación", "patrón de una sola articulación"],
        },
        "related": ["term.joint_action", "term.class.isolation"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary"],
    },
    {
        "id": "term.pattern.other",
        "term_type": "movement_pattern",
        "label": {"en": "Other", "es": "Otro"},
        "summary": {
            "en": "A fallback movement-pattern value used when no listed pattern fits; rows that use it remain flagged for review.",
            "es": "Valor de patrón de movimiento alternativo usado cuando ningún patrón listado encaja; las filas que lo usan permanecen marcadas para revisión.",
        },
        "aliases": {
            "en": ["other pattern"],
            "es": ["patrón otro"],
        },
        "related": ["term.movement_pattern"],
        "refs": ["docs/EXERCISE_WIKI.md §6.2 Movement pattern vocabulary", "docs/EXERCISE_CATALOG_COMPLETENESS.md §2"],
    },
]

# Spanish aliases for the 89 existing muscle-group/region source aliases.
MUSCLE_ALIAS_ES = {
    "ab": ["abdominales"],
    "abdominal": ["abdominal"],
    "abdominals": ["abdominales"],
    "abductor": ["abductor", "abductores"],
    "achilles": ["aquiles", "tendón de aquiles"],
    "adductor": ["aductor", "aductores"],
    "anterior-deltoid": ["deltoides anterior"],
    "arms": ["brazos"],
    "back": ["espalda"],
    "back-deltoids": ["deltoides posterior"],
    "bicep": ["bíceps"],
    "biceps-brachii": ["bíceps braquial"],
    "butt": ["trasero", "glúteos"],
    "calf": ["gemelo", "gemelos"],
    "deltoid": ["deltoides"],
    "delts": ["deltoides"],
    "erectors": ["erectores", "erectores de la columna"],
    "forearm": ["antebrazo", "antebrazos"],
    "front-delt": ["deltoides anterior"],
    "front-deltoids": ["deltoides anteriores"],
    "front-delts": ["deltoides anteriores"],
    "gastrocnemius": ["gastrocnemio"],
    "glute": ["glúteo"],
    "gluteal": ["glúteo", "glúteos"],
    "grip": ["agarre"],
    "grip-muscles": ["músculos de agarre"],
    "hams": ["isquiotibiales"],
    "hamstring": ["isquiotibial", "isquiotibiales"],
    "hip-abductors": ["abductores de cadera"],
    "hip-adductors": ["aductores de cadera"],
    "hip-flexor": ["flexor de cadera", "flexores de cadera"],
    "inner-thigh": ["cara interna del muslo", "muslo interno"],
    "inner-thighs": ["cara interna de los muslos", "muslos internos"],
    "it-band": ["banda iliotibial"],
    "lat": ["dorsal ancho", "dorsal"],
    "lateral-deltoid": ["deltoides lateral"],
    "lateral-delts": ["deltoides laterales"],
    "lats": ["dorsales", "dorsal ancho"],
    "legs": ["piernas"],
    "lower-arms": ["antebrazos"],
    "lower-chest": ["pecho inferior"],
    "lower-legs": ["parte inferior de las piernas", "piernas inferiores"],
    "lower-traps": ["trapecio inferior"],
    "medial-deltoid": ["deltoides medio"],
    "mid-back": ["espalda media", "espalda central"],
    "mid-traps": ["trapecio medio"],
    "middle-back": ["espalda central"],
    "middle-chest": ["pecho medio"],
    "middle-deltoid": ["deltoides medio"],
    "middle-traps": ["trapecio medio"],
    "oblique": ["oblicuo", "oblicuos"],
    "obliquus-externus-abdominis": ["oblicuo externo del abdomen"],
    "pecs": ["pectorales"],
    "pectoralis-major": ["pectoral mayor"],
    "pectorals": ["pectorales"],
    "peroneals": ["peroneos"],
    "posterior-deltoid": ["deltoides posterior"],
    "psoas": ["psoas", "iliopsoas"],
    "quad": ["cuádriceps"],
    "quadriceps-femoris": ["cuádriceps femoral"],
    "quads": ["cuádriceps"],
    "rear-delt": ["deltoides posterior"],
    "rear-deltoids": ["deltoides posteriores"],
    "rear-delts": ["deltoides posteriores"],
    "rectus-abdominis": ["recto abdominal", "recto del abdomen"],
    "rhomboid": ["romboides"],
    "serratus": ["serrato", "serrato anterior"],
    "shin": ["espinilla"],
    "shoulder": ["hombro"],
    "shoulders": ["hombros"],
    "side-delt": ["deltoides lateral"],
    "side-deltoids": ["deltoides laterales"],
    "side-delts": ["deltoides laterales"],
    "spinal-erectors": ["erectores de la columna", "erectores espinales"],
    "spine": ["columna", "columna vertebral"],
    "stomach": ["estómago", "abdomen"],
    "teres": ["redondo", "redondos"],
    "thighs": ["muslos"],
    "tibialis": ["tibial", "tibial anterior"],
    "trap": ["trapecio"],
    "traps": ["trapecios"],
    "tricep": ["tríceps"],
    "triceps-brachii": ["tríceps braquial"],
    "upper-arms": ["brazos superiores", "parte superior de los brazos"],
    "upper-legs": ["muslos"],
    "upper-traps": ["trapecio superior"],
    "waist": ["cintura"],
    "wrist-extensor": ["extensor de muñeca", "extensores de muñeca"],
    "wrist-flexor": ["flexor de muñeca", "flexores de muñeca"],
}

# ---------------------------------------------------------------------------
# Build helpers
# ---------------------------------------------------------------------------

CLAIM_CAVEAT = {
    "en": "Project-defined teaching vocabulary from the P1.12 exercise-wiki contract. The definition is an E4 project statement, not peer-reviewed evidence or individualized coaching; human content review is pending.",
    "es": "Vocabulario docente definido por el proyecto en el contrato P1.12 de la wiki de ejercicios. La definición es una afirmación de proyecto E4, no evidencia revisada por pares ni entrenamiento individualizado; la revisión humana de contenido está pendiente.",
}

CLAIM_SOURCE_REFS = {
    "workout_structure": "Project definition from docs/EXERCISE_WIKI.md §3.4 and §12 (workout structures and schema).",
    "workout_variable": "Project definition from docs/EXERCISE_WIKI.md §3.4 (workout structures and set/rep/load model).",
    "classification_concept": "Project definition from docs/EXERCISE_WIKI.md §6.1-§6.2 (class, category, movement pattern, and joint action vocabulary).",
    "exercise_class": "Project definition from docs/EXERCISE_WIKI.md §6.1 (Exercise class).",
    "training_category": "Project definition from docs/EXERCISE_WIKI.md §6.1 (Exercise class and training category mapping).",
    "movement_pattern": "Project definition from docs/EXERCISE_WIKI.md §6.2 (Movement pattern vocabulary).",
    "equipment_family": "Project definition from docs/EXERCISE_WIKI.md §4 (Equipment taxonomy) and assets/data/exercise_catalog.json equipment.",
    "equipment_subtype": "Project definition from docs/EXERCISE_WIKI.md §4 (Equipment taxonomy) and assets/data/exercise_catalog.json equipment.",
}


def target_from_muscle_target(value: str) -> dict:
    kind, sep, identifier = value.partition(":")
    if not sep:
        raise ValueError(f"bad muscle target {value!r}")
    mapping = {"group": "muscle_group", "region": "muscle_region"}
    if kind not in mapping:
        raise ValueError(f"unknown muscle target kind {value!r}")
    return {"target_kind": mapping[kind], "target_id": identifier}


def localized(label: str, summary: str) -> tuple[dict, dict]:
    return {"en": label, "es": summary}


def main() -> None:
    catalog = json.loads(CATALOG_PATH.read_text())
    muscle_wiki = json.loads(MUSCLE_PATH.read_text())

    catalog_families = catalog["equipment"]["families"]
    catalog_subtypes = catalog["equipment"]["subtypes"]
    family_ids = [item["family_id"] for item in catalog_families]
    subtype_to_family = {
        item["equipment_subtype_id"]: item["equipment_family_id"]
        for item in catalog_subtypes
    }
    subtype_ids = list(subtype_to_family)

    if set(family_ids) != set(FAMILY_DATA):
        raise ValueError("family dictionary drift")
    if set(subtype_ids) != set(SUBTYPE_DATA):
        raise ValueError("subtype dictionary drift")

    terms: list[dict] = []
    claims: list[dict] = []

    def add_term(
        term_id: str,
        term_type: str,
        label: dict,
        summary: dict,
        label_key: str,
        summary_key: str,
        claim_id: str,
        claim_subject_kind: str,
        claim_subject_id: str,
        related: list[str],
        refs: list[str],
        equipment_family_id: str | None = None,
        equipment_subtype_id: str | None = None,
    ) -> None:
        term = {
            "term_id": term_id,
            "term_type": term_type,
            "label_key": label_key,
            "summary_key": summary_key,
            "label": label,
            "summary": summary,
            "related_term_ids": related,
            "claim_ids": [claim_id],
            "review_state": "approved",
            "last_reviewed": DATE,
            "definition_source_refs": refs,
        }
        if equipment_family_id is not None:
            term["equipment_family_id"] = equipment_family_id
        if equipment_subtype_id is not None:
            term["equipment_subtype_id"] = equipment_subtype_id
        terms.append(term)
        claims.append(
            {
                "claim_id": claim_id,
                "subject_kind": claim_subject_kind,
                "subject_id": claim_subject_id,
                "claim_type": "definition",
                "claim_text": dict(summary),
                "evidence_grade": "E4",
                "caveat": dict(CLAIM_CAVEAT),
                "review_state": "approved",
                "last_reviewed": DATE,
                "citation_ids": [],
                "claim_text_key": f"{label_key.rsplit('.', 1)[0]}.claim.definition",
                "caveat_key": "wiki.term.caveat.project_definition",
                "basis": CLAIM_SOURCE_REFS[term_type],
                "source_refs": refs,
            }
        )

    # Glossary and classification terms.
    for entry in GLOSSARY_TERMS:
        term_id = entry["id"]
        slug = term_id.removeprefix("term.")
        term_type = entry["term_type"]
        add_term(
            term_id=term_id,
            term_type=term_type,
            label=entry["label"],
            summary=entry["summary"],
            label_key=f"wiki.term.{slug}.label",
            summary_key=f"wiki.term.{slug}.summary",
            claim_id=f"claim.{term_id}.definition",
            claim_subject_kind=(
                "workout_structure"
                if term_type == "workout_structure"
                else "glossary_term"
            ),
            claim_subject_id=term_id,
            related=entry["related"],
            refs=entry["refs"],
        )

    # Equipment families and subtypes.
    family_term_ids = {
        family_id: f"term.equipment.{family_id}" for family_id in family_ids
    }
    subtype_term_ids = {
        subtype_id: f"term.equipment.{subtype_id}" for subtype_id in subtype_ids
    }
    family_subtype_terms = defaultdict(list)
    for subtype_id, family_id in subtype_to_family.items():
        family_subtype_terms[family_id].append(subtype_term_ids[subtype_id])

    for family_id in family_ids:
        data = FAMILY_DATA[family_id]
        term_id = family_term_ids[family_id]
        add_term(
            term_id=term_id,
            term_type="equipment_family",
            label=data["label"],
            summary=data["summary"],
            label_key=f"wiki.term.equipment.{family_id}.label",
            summary_key=f"wiki.term.equipment.{family_id}.summary",
            claim_id=f"claim.equipment_family.{family_id}.definition",
            claim_subject_kind="equipment_family",
            claim_subject_id=family_id,
            related=sorted(family_subtype_terms[family_id]),
            refs=[
                "docs/EXERCISE_WIKI.md §4 Equipment taxonomy",
                "assets/data/exercise_catalog.json equipment.families",
            ],
            equipment_family_id=family_id,
        )

    for subtype_id in subtype_ids:
        family_id = subtype_to_family[subtype_id]
        data = SUBTYPE_DATA[subtype_id]
        add_term(
            term_id=subtype_term_ids[subtype_id],
            term_type="equipment_subtype",
            label=data["label"],
            summary=data["summary"],
            label_key=f"wiki.term.equipment.{subtype_id}.label",
            summary_key=f"wiki.term.equipment.{subtype_id}.summary",
            claim_id=f"claim.equipment_subtype.{subtype_id}.definition",
            claim_subject_kind="equipment_subtype",
            claim_subject_id=subtype_id,
            related=[family_term_ids[family_id]],
            refs=[
                "docs/EXERCISE_WIKI.md §4 Equipment taxonomy",
                "assets/data/exercise_catalog.json equipment.subtypes",
            ],
            equipment_family_id=family_id,
            equipment_subtype_id=subtype_id,
        )

    # Keep term order deterministic: glossary order, then families, then subtypes.
    for index, term in enumerate(terms, start=1):
        term["sort_order"] = index

    # Alias registry: (locale, normalized) -> merged row.
    alias_buckets: dict[tuple[str, str], dict] = {}

    def add_alias(
        locale: str,
        surface: str,
        target_kind: str,
        target_id: str,
        source: str,
        source_alias: str | None = None,
    ) -> None:
        normalized = normalize_alias(surface)
        if not normalized:
            raise ValueError(f"empty normalized alias for {surface!r}")
        key = (locale, normalized)
        bucket = alias_buckets.setdefault(
            key,
            {
                "alias": surface,
                "normalized_alias": normalized,
                "locale": locale,
                "targets": set(),
                "sources": set(),
                "source_aliases": set(),
            },
        )
        target = (target_kind, target_id)
        bucket["targets"].add(target)
        bucket["sources"].add(source)
        if source_alias:
            bucket["source_aliases"].add(source_alias)

    # Term labels and extra aliases.
    for entry in GLOSSARY_TERMS:
        term_id = entry["id"]
        for locale in ("en", "es"):
            add_alias(locale, entry["label"][locale], "wiki_term", term_id, "term_label")
            for alias in entry["aliases"].get(locale, []):
                add_alias(locale, alias, "wiki_term", term_id, "term_alias")

    for family_id in family_ids:
        data = FAMILY_DATA[family_id]
        term_id = family_term_ids[family_id]
        for locale in ("en", "es"):
            add_alias(locale, data["label"][locale], "wiki_term", term_id, "term_label")
            for alias in data["aliases"].get(locale, []):
                add_alias(locale, alias, "wiki_term", term_id, "term_alias")

    for subtype_id in subtype_ids:
        data = SUBTYPE_DATA[subtype_id]
        term_id = subtype_term_ids[subtype_id]
        for locale in ("en", "es"):
            add_alias(locale, data["label"][locale], "wiki_term", term_id, "term_label")
            for alias in data["aliases"].get(locale, []):
                add_alias(locale, alias, "wiki_term", term_id, "term_alias")

    # Source equipment labels documented by the catalog.
    for source_label, mapping in catalog["equipment"][
        "source_equipment_mapping"
    ].items():
        subtype_id = mapping["equipment_subtype_id"]
        add_alias(
            "en",
            source_label,
            "wiki_term",
            subtype_term_ids[subtype_id],
            "equipment_source_label",
        )

    # Existing muscle alias candidates (preserve canonical targets).
    muscle_aliases = muscle_wiki["aliases"]
    missing_es = []
    for record in muscle_aliases:
        source_alias = record["alias"]
        targets = [
            target_from_muscle_target(value)
            for value in record["canonical_targets"]
        ]
        labels = [source_alias.replace("-", " ")]
        if labels[0] != source_alias:
            labels.append(source_alias)
        for surface in labels:
            for target in targets:
                add_alias(
                    "en",
                    surface,
                    target["target_kind"],
                    target["target_id"],
                    "muscle_wiki_source_alias",
                    source_alias=source_alias,
                )
        es_aliases = MUSCLE_ALIAS_ES.get(source_alias)
        if not es_aliases:
            missing_es.append(source_alias)
            continue
        for surface in es_aliases:
            for target in targets:
                add_alias(
                    "es",
                    surface,
                    target["target_kind"],
                    target["target_id"],
                    "muscle_wiki_curated_spanish_alias",
                    source_alias=source_alias,
                )

    if missing_es:
        raise ValueError(f"missing Spanish muscle aliases: {missing_es}")

    allowlists = {"en": HOTLINK_EN, "es": HOTLINK_ES}
    denylists = {"en": HOTLINK_DENYLIST_EN, "es": HOTLINK_DENYLIST_ES}
    for locale in ("en", "es"):
        for surface in allowlists[locale]:
            if surface in denylists[locale]:
                raise ValueError(f"allowlisted denylisted surface {locale}:{surface}")
            bucket = alias_buckets.get((locale, surface))
            if bucket is None:
                raise ValueError(f"allowlisted surface not present: {locale}:{surface}")
            if len(bucket["targets"]) != 1:
                raise ValueError(
                    f"allowlisted multi-target surface: {locale}:{surface}"
                )

    aliases: list[dict] = []
    for bucket in sorted(
        alias_buckets.values(), key=lambda item: (item["locale"], item["normalized_alias"])
    ):
        locale = bucket["locale"]
        normalized = bucket["normalized_alias"]
        targets = sorted(bucket["targets"])
        hotlink = normalized in allowlists[locale] and len(targets) == 1
        aliases.append(
            {
                "alias_id": f"alias.{locale}.{normalized.replace(' ', '_')}",
                "alias": bucket["alias"],
                "normalized_alias": normalized,
                "locale": locale,
                "targets": [
                    {"target_kind": kind, "target_id": identifier}
                    for kind, identifier in targets
                ],
                "hotlink_enabled": hotlink,
                "search_only": not hotlink,
                "sort_order": 0,
                "sources": sorted(bucket["sources"]),
                "source_aliases": sorted(bucket["source_aliases"]),
            }
        )
    aliases.sort(key=lambda item: (item["locale"], item["normalized_alias"]))
    for index, alias in enumerate(aliases, start=1):
        alias["sort_order"] = index

    # Validate terms, claims, and aliases.
    term_ids = {term["term_id"] for term in terms}
    if len(term_ids) != len(terms):
        raise ValueError("duplicate term IDs")
    if len(claims) != len(terms):
        raise ValueError("claim count mismatch")
    if len({claim["claim_id"] for claim in claims}) != len(claims):
        raise ValueError("duplicate claim IDs")
    for entry in GLOSSARY_TERMS:
        for related in entry["related"]:
            if related not in term_ids:
                raise ValueError(f"unknown related term {related}")
    for term in terms:
        for related in term["related_term_ids"]:
            if related not in term_ids:
                raise ValueError(f"unknown related term {related} on {term['term_id']}")
    for alias in aliases:
        for target in alias["targets"]:
            kind, identifier = target["target_kind"], target["target_id"]
            if kind == "wiki_term" and identifier not in term_ids:
                raise ValueError(f"unknown wiki_term target {identifier}")
            if kind == "muscle_group" and not any(
                group["id"] == identifier for group in muscle_wiki["groups"]
            ):
                raise ValueError(f"unknown muscle_group target {identifier}")
            if kind == "muscle_region" and not any(
                region["id"] == identifier for region in muscle_wiki["regions"]
            ):
                raise ValueError(f"unknown muscle_region target {identifier}")
    if any(
        alias["hotlink_enabled"]
        and (len(alias["targets"]) != 1 or alias["normalized_alias"] in denylists[alias["locale"]])
        for alias in aliases
    ):
        raise ValueError("hotlink alias failed ambiguity/denylist check")

    # Equipment usage is informative only; coverage is taxonomy-complete.
    variant_used = set()
    primary_used = set()
    for record in catalog["records"]:
        primary_used.add(record["primary_equipment_subtype_id"])
        for variant in record["equipment_variants"]:
            variant_used.add(variant["equipment_subtype_id"])
    unused_variant_subtypes = [
        subtype_id for subtype_id in subtype_ids if subtype_id not in variant_used
    ]
    families_with_variant_usage = [
        family_id
        for family_id in family_ids
        if any(subtype_to_family[s] == family_id for s in variant_used)
    ]

    muscle_alias_sources = {record["alias"] for record in muscle_aliases}
    muscle_alias_sources_with_es = set()
    for alias in aliases:
        if alias["locale"] == "es":
            for source_alias in alias["source_aliases"]:
                if source_alias in muscle_alias_sources:
                    muscle_alias_sources_with_es.add(source_alias)

    term_type_counts = Counter(term["term_type"] for term in terms)
    alias_locale_counts = Counter(alias["locale"] for alias in aliases)
    hotlink_counts = Counter(
        alias["locale"] for alias in aliases if alias["hotlink_enabled"]
    )
    search_only_counts = Counter(
        alias["locale"] for alias in aliases if alias["search_only"]
    )
    alias_target_kind_counts = Counter(
        target["target_kind"]
        for alias in aliases
        for target in alias["targets"]
    )
    alias_source_counts = Counter(
        source for alias in aliases for source in alias["sources"]
    )
    claim_type_counts = Counter(claim["claim_type"] for claim in claims)
    claim_grade_counts = Counter(claim["evidence_grade"] for claim in claims)
    claim_review_counts = Counter(claim["review_state"] for claim in claims)
    term_review_counts = Counter(term["review_state"] for term in terms)
    term_localized_labels = sum(
        1 for term in terms if term["label"].get("en") and term["label"].get("es")
    )
    term_localized_summaries = sum(
        1 for term in terms if term["summary"].get("en") and term["summary"].get("es")
    )

    data = {
        "schema_version": "1.0",
        "dataset_id": "zen-monkey-wiki-terms",
        "title": "Zen Monkey Wiki Terms & Hotlink Registry — P1.12 accepted (glossary, workout structures, equipment, muscle aliases)",
        "feature": "F-017",
        "task": "P1.12",
        "status": "accepted",
        "review_state": "approved",
        "prepared": DATE,
        "last_reviewed": DATE,
        "scope": {
            "term_count": len(terms),
            "glossary_and_classification_terms": len(GLOSSARY_TERMS),
            "equipment_family_terms": len(family_ids),
            "equipment_subtype_terms": len(subtype_ids),
            "alias_count": len(aliases),
            "muscle_source_alias_count": len(muscle_alias_sources),
            "includes": "Curated glossary/workout-structure/classification terms, all 7 equipment families and 66 equipment subtypes from the catalog, EN/ES labels and definitions, related-term links, E4 project-definition claims with EN/ES caveats, a locale-aware alias registry with conservative hotlink flags, and preserved muscle-group/region alias targets with curated Spanish aliases.",
            "excludes": "Production UI, P2.12 search/hotlink runtime, Drift schema/migrations, pubspec changes, production table seeding, exercise-catalog or exercise-wiki edits, image files, and medical advice.",
        },
        "localization": {
            "required_locales": ["en", "es"],
            "fallback": "en",
            "translation_method": "Curated EN/ES labels, definitions, and aliases authored for this registry. Spanish translations of the 89 muscle-wiki source aliases were added in this registry; Spanish wording has not completed native-speaker, Design, or Exercise Scientist review.",
            "citation_language": "No external citation records are added in this slice; bibliographic language rules remain governed by docs/EXERCISE_WIKI.md §5.4.",
            "disclosure": "Spanish is authored/machine-assisted content; P1.12 acceptance does not record native-speaker, Design, or Exercise Scientist line-by-line review. Hotlink enablement is a curated conservative policy accepted with P1.12, not runtime UI behavior.",
        },
        "source": {
            "contract": "docs/EXERCISE_WIKI.md v1.0 (2026-12-29; updated 2026-12-30), §§3.4, 4, 6, 8, 11-13",
            "taxonomy": "docs/MUSCLE_TAXONOMY.md v1.0 and assets/data/muscle_wiki.json (89 source aliases, 24 groups, 63 regions)",
            "equipment": "assets/data/exercise_catalog.json equipment (7 families, 66 subtypes) and source_equipment_mapping",
            "schema": "docs/SCHEMA.md §2.5 (wiki_terms, wiki_term_aliases, localized_text)",
            "reference_works": "None added. Term definitions are project-defined E4 statements; no journal, institutional, or reference-work citations were created for this slice.",
        },
        "terms": terms,
        "claims": claims,
        "citations": [],
        "aliases": aliases,
        "equipment_coverage": {
            "family_count": len(family_ids),
            "subtype_count": len(subtype_ids),
            "families_covered": family_ids,
            "subtypes_covered": subtype_ids,
            "families_with_catalog_variant_usage": families_with_variant_usage,
            "subtypes_with_catalog_variant_usage": len(variant_used),
            "subtypes_without_catalog_variant_usage": unused_variant_subtypes,
            "subtypes_with_catalog_primary_usage": len(primary_used),
            "note": "Coverage follows the contract taxonomy, not current exercise usage. All families and subtypes are present even when no exercise variant currently uses them.",
        },
        "alias_policy": {
            "normalization": "lowercase; strip diacritics; replace non-alphanumeric characters with spaces; collapse whitespace",
            "unique_key": "locale + normalized_alias",
            "target_kinds": {
                "wiki_term": "term ID in terms[] (glossary, classification, and equipment terms)",
                "muscle_group": "canonical group ID from assets/data/muscle_wiki.json",
                "muscle_region": "canonical region ID from assets/data/muscle_wiki.json",
            },
            "muscle_source_mapping": {
                "group:<id>": {"target_kind": "muscle_group", "target_id": "<id>"},
                "region:<id>": {"target_kind": "muscle_region", "target_id": "<id>"},
            },
            "hotlink_rule": "Only curated surfaces on the hotlink allowlist are hotlink_enabled; they must resolve to exactly one target and are never short/common words, generic equipment words, source/brand labels, or multi-target surfaces.",
            "generic_or_ambiguous_surfaces": {
                "en": sorted(HOTLINK_DENYLIST_EN),
                "es": sorted(HOTLINK_DENYLIST_ES),
            },
            "notes": [
                "Multi-target aliases (for example cardio class/category, balance class/movement pattern, and Spanish estiramiento category/movement pattern) are search_only.",
                "The 89 muscle_wiki source aliases keep their canonical targets via group:/region: mapping; source alias spelling is preserved in source_aliases while the English surface uses spaces instead of hyphens.",
                "The source hotlink_candidate flag is not carried over; this registry applies its own conservative allowlist.",
                "Aliases with exactly one wiki_term target can map to wiki_term_aliases; multi-target and muscle-target aliases are search-index inputs only.",
            ],
        },
        "seeding_contract": {
            "wiki_terms": "terms[] -> wiki_terms (id, term_type, label_key, summary_key, review_state, last_reviewed); labels/summaries are inline accepted text for localized_text key mapping.",
            "wiki_term_aliases": "aliases[] with targets == exactly one wiki_term -> wiki_term_aliases (term_id, locale, alias, normalized_alias, hotlink_enabled, sort_order). Multi-target and muscle-target aliases are not rows in wiki_term_aliases.",
            "localized_text": "Keys follow wiki.term.<slug>.label, wiki.term.<slug>.summary, wiki.term.<slug>.claim.definition, and wiki.term.caveat.project_definition; both EN and ES strings are inline in this accepted dataset.",
            "search_index": "All aliases are search candidates; only hotlink_enabled aliases may auto-link, matching whole tokens/phrases longest-first and case/accent-insensitively.",
            "seeding_status": "This dataset is accepted for F-017/P1.12, but no production seeding task is included; do not seed or serve production tables without a separate approved seeding task.",
        },
        "evidence": {
            "claim_count": len(claims),
            "claim_type_counts": dict(sorted(claim_type_counts.items())),
            "claim_grade_counts": dict(sorted(claim_grade_counts.items())),
            "claim_review_state_counts": dict(sorted(claim_review_counts.items())),
            "citation_count": 0,
            "e1_e3_claim_count": 0,
            "e4_claim_count": len(claims),
            "status": "All term claims are E4 project definitions with EN/ES caveats and no external citations. No E1-E3 claim, journal/institutional citation, or reference-work citation was created.",
            "why": "Definitions for workout structures, classes, categories, movement patterns, and equipment are project vocabulary from docs/EXERCISE_WIKI.md and the equipment catalog, not peer-reviewed evidence. Adding journal citations would require a verified, claim-specific source pair; none was fabricated.",
        },
        "review": {
            "status": "approved",
            "note": "Accepted for F-017/P1.12 on 2026-12-30 after the Approver merge instruction. Term definitions, labels, aliases, and hotlink flags were checked against the contract, equipment catalog, and muscle alias registry by deterministic tests on 2026-12-30. Acceptance covers scope, E4 honesty, and the no-medical-advice review; Exercise Scientist/Design line-by-line review and native-Spanish review remain quality caveats, and no production UI or seeding is included.",
            "term_review_states": dict(sorted(term_review_counts.items())),
            "claim_review_states": dict(sorted(claim_review_counts.items())),
            "citation_review_states": {},
            "last_reviewed": DATE,
            "verification_level": "Contract/catalog/muscle-alias alignment and EN/ES presence checked; not externally sourced. P1.12 was accepted on 2026-12-30 after the Approver merge; acceptance does not claim human line-by-line or native-Spanish review.",
            "caveats": [
                "Approver acceptance on 2026-12-30 covers scope, E4 honesty, and the no-medical-advice review; it is not a line-by-line Exercise Scientist, Design, or native-Spanish review.",
                "Exercise Scientist: definitions, classification vocabulary, equipment labels, and hotlink allowlist remain a quality-review caveat.",
                "Design: EN/ES readability, label wording, and alias naming remain a quality-review caveat.",
                "Native Spanish reviewer: Spanish is authored/machine-assisted; grammar, terminology, and translation quality remain unreviewed.",
                "P2.12/Coder: search, hotlink runtime, longest-match behavior, and UI sheet/back path remain pending.",
            ],
        },
        "counts": {
            "term_count": len(terms),
            "term_type_counts": dict(sorted(term_type_counts.items())),
            "term_review_state_counts": dict(sorted(term_review_counts.items())),
            "term_labels_with_en_es": term_localized_labels,
            "term_summaries_with_en_es": term_localized_summaries,
            "equipment_family_term_count": len(family_ids),
            "equipment_subtype_term_count": len(subtype_ids),
            "claim_count": len(claims),
            "claim_type_counts": dict(sorted(claim_type_counts.items())),
            "claim_grade_counts": dict(sorted(claim_grade_counts.items())),
            "claim_review_state_counts": dict(sorted(claim_review_counts.items())),
            "citation_count": 0,
            "e1_e3_claim_count": 0,
            "e4_claim_count": len(claims),
            "alias_count": len(aliases),
            "alias_count_by_locale": dict(sorted(alias_locale_counts.items())),
            "hotlink_enabled_count": sum(hotlink_counts.values()),
            "hotlink_enabled_by_locale": dict(sorted(hotlink_counts.items())),
            "search_only_count": sum(search_only_counts.values()),
            "search_only_by_locale": dict(sorted(search_only_counts.items())),
            "multi_target_alias_count": sum(
                1 for alias in aliases if len(alias["targets"]) > 1
            ),
            "alias_target_kind_counts": dict(sorted(alias_target_kind_counts.items())),
            "alias_source_counts": dict(sorted(alias_source_counts.items())),
            "muscle_source_alias_count": len(muscle_alias_sources),
            "muscle_source_aliases_with_spanish_alias": len(muscle_alias_sources_with_es),
            "spanish_muscle_alias_row_count": sum(
                1
                for alias in aliases
                if alias["locale"] == "es"
                and "muscle_wiki_curated_spanish_alias" in alias["sources"]
            ),
            "unique_normalized_aliases_by_locale": dict(sorted(alias_locale_counts.items())),
        },
        "review_notes": {
            "what_is_verified": [
                "All 7 equipment families and 66 equipment subtypes from exercise_catalog.json are represented with stable term IDs and canonical equipment IDs.",
                "Every glossary term has EN/ES labels, EN/ES summaries, related-term links, a definition claim, and review metadata.",
                "All 120 claims are E4 project definitions; each has an EN/ES caveat; no E1-E3 or medical claim type was created.",
                "Every alias resolves to a known wiki term, muscle group, or muscle region; normalized aliases are unique per locale.",
                "All 89 muscle_wiki source aliases are present with preserved canonical targets; 89/89 have at least one curated Spanish alias.",
                "Hotlink-enabled aliases have exactly one target and exclude denylisted generic/common surfaces and the SkiErg source label.",
                "P1.12 was accepted by the Approver on 2026-12-30 after the merge instruction; all terms and claims are recorded as approved.",
            ],
            "what_is_not_verified_or_pending": [
                "Acceptance does not record human Exercise Scientist line-by-line review of definitions, Design readability/label review, or native-Spanish review.",
                "No external evidence citations were added; term definitions remain E4 project statements.",
                "No production UI, search/hotlink runtime, Drift schema/migration, pubspec, or table seeding; P2.12 runtime and production seeding remain pending.",
                "Spanish wording and regional terminology need native-speaker review.",
                "The exercise-wiki labels were generated separately; 'skierg' is represented generically as Ski ergometer here while exercise_wiki.json retains the source label SkiErg (left unchanged).",
                "Some source muscle aliases (for example lower-chest to mid-chest, spine to erector-spinae, stomach to abs) are inherited mapping candidates; they are preserved for search and kept search-only where the surface is generic or semantically broad.",
            ],
        },
        "unresolved_gaps": {
            "human_review": "Approver accepted F-017/P1.12 on 2026-12-30 after merge. Exercise Scientist line-by-line review of definitions, Design review of labels, and native-Spanish review of all labels, summaries, aliases, and hotlink flags remain quality caveats.",
            "evidence": "All terms are E4 project definitions with no external citations. If any definition is later upgraded to E1-E3, it needs a verified claim-specific journal + institutional source pair.",
            "hotlinks": "Hotlink allowlist is a curated conservative policy accepted with P1.12; runtime longest-match linking, sheet/back paths, locale fallback, and offline behavior belong to P2.12.",
            "ui_and_seeding": "No production UI, schema/migration, pubspec, or table seeding is changed. The dataset is accepted; production seeding remains pending a separate approved task.",
            "translation": "Spanish labels, summaries, and aliases are unverified by a native speaker; regional terms (for example caminadora versus cinta de correr) need review.",
            "unused_equipment_subtypes": unused_variant_subtypes,
            "label_consistency": "exercise_wiki.json uses the generated label SkiErg for the skierg subtype; this registry uses generic Ski ergometer and keeps SkiErg search-only. The exercise-wiki file was not modified in this slice.",
            "inherited_muscle_aliases": "The 89 muscle aliases keep their source canonical targets even where the colloquial mapping is broad (for example spine, stomach, lower-chest, shoulder); ambiguous or generic surfaces stay search-only.",
            "medical_advice": "No diagnosis, treatment, rehabilitation prescription, or guaranteed outcome content is included; P1.12 acceptance covers the no-medical-advice scope, while human medical-adjacent wording review remains a quality caveat.",
        },
        "attribution": {
            "reference_data": "Equipment family/subtype IDs and source equipment labels come from the pinned exercise_catalog.json; muscle alias candidates and canonical group/region targets come from assets/data/muscle_wiki.json and docs/MUSCLE_TAXONOMY.md.",
            "original_content": "Glossary definitions, equipment definitions, EN/ES labels, Spanish muscle aliases, related-term links, claims, and hotlink policy are project-authored accepted content.",
            "evidence_sources": "No new journal, institutional, or reference-work citation was added or copied into this slice.",
            "not_used": "No exercise images, muscle-map artwork, free-exercise-db images, RepDB images, or brand hotlinks were added.",
        },
    }

    # Internal consistency checks against top-level counts.
    if data["counts"]["term_count"] != len(terms):
        raise ValueError("term count mismatch")
    if data["counts"]["alias_count"] != len(aliases):
        raise ValueError("alias count mismatch")
    if data["counts"]["claim_count"] != len(claims):
        raise ValueError("claim count mismatch")
    if data["counts"]["hotlink_enabled_count"] != sum(hotlink_counts.values()):
        raise ValueError("hotlink count mismatch")

    OUTPUT_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print(
        json.dumps(
            {
                "terms": len(terms),
                "term_types": dict(sorted(term_type_counts.items())),
                "claims": len(claims),
                "aliases": len(aliases),
                "aliases_by_locale": dict(sorted(alias_locale_counts.items())),
                "hotlinks": dict(sorted(hotlink_counts.items())),
                "hotlink_total": sum(hotlink_counts.values()),
                "search_only": dict(sorted(search_only_counts.items())),
                "multi_target": data["counts"]["multi_target_alias_count"],
                "muscle_source_aliases_with_es": len(muscle_alias_sources_with_es),
            },
            ensure_ascii=False,
            indent=2,
        )
    )


if __name__ == "__main__":
    main()

/// Localized labels for the workout module.
///
/// Canonical classification/equipment/block vocabulary labels are read from
/// the approved `wiki_terms.json` asset (only displayable rows). Screen copy
/// uses a small EN/ES UI vocabulary. Resolution falls back to English and
/// marks fallback content; no network or review-only imports are used.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../data/repositories/enum_tokens.dart';
import '../../data/repositories/exercise_types.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/localized_labels.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_types.dart';

/// Resolved workout labels with approved canonical terms and UI copy.
final class WorkoutVocabulary {
  WorkoutVocabulary._(this._terms);

  final Map<String, _TermLabel> _terms;

  /// Loads approved term labels from `assets/data/wiki_terms.json`.
  static Future<WorkoutVocabulary> load({AssetBundle? bundle}) async {
    final assetBundle = bundle ?? rootBundle;
    final text = await assetBundle.loadString('assets/data/wiki_terms.json');
    final decoded = jsonDecode(text);
    final terms = <String, _TermLabel>{};
    if (decoded is Map<String, dynamic> &&
        _displayable(decoded['review_state']) &&
        decoded['terms'] is List) {
      for (final raw in decoded['terms'] as List) {
        if (raw is! Map<String, dynamic>) continue;
        if (!_displayable(raw['review_state'])) continue;
        final id = raw['term_id'];
        final labelKey = raw['label_key'];
        final labels = _labelMap(raw['label']);
        if (id is! String || labelKey is! String || labels.isEmpty) continue;
        terms[id] = _TermLabel(key: labelKey, labels: labels);
      }
    }
    return WorkoutVocabulary._(terms);
  }

  /// Creates a vocabulary with explicit term labels for tests.
  factory WorkoutVocabulary.fromLabels(
    Map<String, Map<String, String>> labelsByTermId,
  ) {
    return WorkoutVocabulary._({
      for (final entry in labelsByTermId.entries)
        entry.key: _TermLabel(key: entry.key, labels: entry.value),
    });
  }

  /// Resolves a term ID or UI label key for [locale].
  LocalizedValue resolve(String key, String locale) {
    final term = _terms[key];
    if (term != null) {
      final resolved = LocalizedLabels.resolve(
        key: term.key,
        labels: term.labels,
        locale: locale,
      );
      if (resolved != null) return resolved;
    }
    final labels = _uiLabels[key];
    if (labels != null) {
      final resolved = LocalizedLabels.resolve(
        key: key,
        labels: labels,
        locale: locale,
      );
      if (resolved != null) return resolved;
    }
    final termResolved = term == null
        ? null
        : LocalizedLabels.resolve(
            key: term.key,
            labels: term.labels,
            locale: locale,
          );
    return LocalizedValue(
      key: term?.key ?? key,
      text: termResolved?.text ?? key,
      locale: locale,
      usedFallback: false,
    );
  }

  /// Resolved label text for [key].
  String text(String key, String locale) => resolve(key, locale).text;

  /// Canonical exercise-class label.
  String exerciseClassLabel(ExerciseClass value, String locale) =>
      text('term.class.${value.name}', locale);

  /// Canonical training-category label.
  String trainingCategoryLabel(TrainingCategory value, String locale) =>
      text('term.category.${value.name}', locale);

  /// Canonical movement-pattern label.
  String movementPatternLabel(MovementPattern value, String locale) =>
      text('term.pattern.${enumValueToken(value)}', locale);

  /// Canonical joint-action label (UI copy for the contract vocabulary).
  String jointActionLabel(JointAction value, String locale) =>
      text('workout.joint_action.${enumValueToken(value)}', locale);

  /// Canonical equipment-family label.
  String equipmentFamilyLabel(String familyId, String locale) =>
      text('term.equipment.$familyId', locale);

  /// Canonical equipment-subtype label.
  String equipmentSubtypeLabel(String subtypeId, String locale) =>
      text('term.equipment.$subtypeId', locale);

  /// Canonical block-format label (never an exercise class).
  String blockTypeLabel(WorkoutBlockType value, String locale) {
    return switch (value) {
      WorkoutBlockType.straight => text('term.straight_set', locale),
      WorkoutBlockType.superset => text('term.superset', locale),
      WorkoutBlockType.circuit => text('term.circuit', locale),
    };
  }

  /// Design-owned body-area label for a canonical ID.
  String bodyAreaLabel(String id, String locale) =>
      text('workout.body_area.$id', locale);

  /// Load-mode label.
  String loadModeLabel(LoadMode mode, String locale) =>
      text('workout.load_mode.${enumValueToken(mode)}', locale);

  /// Effort-tier label.
  String effortLabel(EffortTier tier, String locale) =>
      text('workout.effort.${tier.name}', locale);

  /// Session-kind label.
  String sessionKindLabel(WorkoutKind kind, String locale) =>
      text('workout.kind.${kind.name}', locale);

  /// Record-origin label.
  String originLabel(RecordOrigin origin, String locale) =>
      text('workout.origin.${origin.name}', locale);

  /// Weekday label for 1–7 (Monday–Sunday).
  String dayOfWeekLabel(int day, String locale) =>
      text('workout.weekday.$day', locale);

  /// Localized message for a repository invariant code.
  String errorFor(String code, String locale) {
    final key = 'workout.error.$code';
    if (!_uiLabels.containsKey(key)) {
      return text('workout.error.generic', locale);
    }
    return text(key, locale);
  }

  static bool _displayable(Object? state) =>
      state == 'reviewed' || state == 'approved';

  static Map<String, String> _labelMap(Object? value) {
    if (value is! Map) return const {};
    final result = <String, String>{};
    for (final entry in value.entries) {
      if (entry.key is String && entry.value is String) {
        final text = (entry.value as String).trim();
        if (text.isNotEmpty) result[entry.key as String] = text;
      }
    }
    return result;
  }
}

final class _TermLabel {
  const _TermLabel({required this.key, required this.labels});

  final String key;
  final Map<String, String> labels;
}

const _uiLabels = <String, Map<String, String>>{
  'workout.module.title': {'en': 'Training', 'es': 'Entrenamiento'},
  'workout.module.subtitle': {
    'en': 'Exercise library, custom plans, and session log',
    'es': 'Biblioteca de ejercicios, planes propios y registro de sesiones',
  },
  'workout.section.plans': {'en': 'Plans', 'es': 'Planes'},
  'workout.section.library': {'en': 'Library', 'es': 'Biblioteca'},
  'workout.section.log': {'en': 'Log', 'es': 'Registro'},
  'workout.loading': {
    'en': 'Loading local content…',
    'es': 'Cargando contenido local…',
  },
  'workout.retry': {'en': 'Retry', 'es': 'Reintentar'},
  'workout.cancel': {'en': 'Cancel', 'es': 'Cancelar'},
  'workout.delete': {'en': 'Delete', 'es': 'Eliminar'},
  'workout.close': {'en': 'Close', 'es': 'Cerrar'},
  'workout.save': {'en': 'Save', 'es': 'Guardar'},
  'workout.content_unavailable': {
    'en': 'Local content could not be loaded.',
    'es': 'No se pudo cargar el contenido local.',
  },
  'workout.fallback_english': {
    'en': 'English fallback',
    'es': 'Inglés (respaldo)',
  },
  'workout.library.title': {
    'en': 'Exercise library',
    'es': 'Biblioteca de ejercicios',
  },
  'workout.library.search': {
    'en': 'Search exercises',
    'es': 'Buscar ejercicios',
  },
  'workout.library.filter_class': {'en': 'Class', 'es': 'Clase'},
  'workout.library.filter_category': {
    'en': 'Training category',
    'es': 'Categoría de entrenamiento',
  },
  'workout.library.filter_body_area': {
    'en': 'Body area',
    'es': 'Área corporal',
  },
  'workout.library.filter_equipment': {
    'en': 'Equipment family',
    'es': 'Familia de equipo',
  },
  'workout.library.clear_filters': {
    'en': 'Clear filters',
    'es': 'Borrar filtros',
  },
  'workout.library.empty': {
    'en': 'No approved exercises match these filters.',
    'es': 'Ningún ejercicio aprobado coincide con estos filtros.',
  },
  'workout.library.error': {
    'en': 'The exercise library could not be read.',
    'es': 'No se pudo leer la biblioteca de ejercicios.',
  },
  'workout.library.pick_title': {
    'en': 'Choose an exercise',
    'es': 'Elegir un ejercicio',
  },
  'workout.detail.title': {
    'en': 'Exercise detail',
    'es': 'Detalle del ejercicio',
  },
  'workout.detail.summary': {'en': 'Summary', 'es': 'Resumen'},
  'workout.detail.technique': {'en': 'Technique', 'es': 'Técnica'},
  'workout.detail.classification': {
    'en': 'Classification',
    'es': 'Clasificación',
  },
  'workout.detail.equipment': {'en': 'Equipment', 'es': 'Equipo'},
  'workout.detail.equipment_primary': {'en': 'Primary', 'es': 'Principal'},
  'workout.detail.body_areas': {'en': 'Body areas', 'es': 'Áreas corporales'},
  'workout.detail.muscle_mapping': {
    'en': 'Canonical muscle mapping',
    'es': 'Mapeo muscular canónico',
  },
  'workout.detail.target_groups': {
    'en': 'Target groups',
    'es': 'Grupos objetivo',
  },
  'workout.detail.supporting_groups': {
    'en': 'Supporting groups',
    'es': 'Grupos de apoyo',
  },
  'workout.detail.region_contributions': {
    'en': 'Region contributions',
    'es': 'Contribuciones por región',
  },
  'workout.detail.movement_pattern': {
    'en': 'Movement pattern',
    'es': 'Patrón de movimiento',
  },
  'workout.detail.joint_action': {
    'en': 'Joint action',
    'es': 'Acción articular',
  },
  'workout.detail.canonical_id': {'en': 'Canonical ID', 'es': 'ID canónico'},
  'workout.detail.reviewed': {
    'en': 'Content reviewed',
    'es': 'Contenido revisado',
  },
  'workout.detail.no_technique': {
    'en': 'No approved technique summary is available.',
    'es': 'No hay un resumen técnico aprobado disponible.',
  },
  'workout.detail.not_found': {
    'en': 'This exercise is not available in the approved library.',
    'es': 'Este ejercicio no está disponible en la biblioteca aprobada.',
  },
  'workout.joint_action.shoulder_flexion': {
    'en': 'Shoulder flexion',
    'es': 'Flexión de hombro',
  },
  'workout.joint_action.shoulder_extension': {
    'en': 'Shoulder extension',
    'es': 'Extensión de hombro',
  },
  'workout.joint_action.shoulder_abduction': {
    'en': 'Shoulder abduction',
    'es': 'Abducción de hombro',
  },
  'workout.joint_action.shoulder_adduction': {
    'en': 'Shoulder adduction',
    'es': 'Aducción de hombro',
  },
  'workout.joint_action.shoulder_horizontal_abduction': {
    'en': 'Shoulder horizontal abduction',
    'es': 'Abducción horizontal de hombro',
  },
  'workout.joint_action.shoulder_horizontal_adduction': {
    'en': 'Shoulder horizontal adduction',
    'es': 'Aducción horizontal de hombro',
  },
  'workout.joint_action.shoulder_external_rotation': {
    'en': 'Shoulder external rotation',
    'es': 'Rotación externa de hombro',
  },
  'workout.joint_action.shoulder_internal_rotation': {
    'en': 'Shoulder internal rotation',
    'es': 'Rotación interna de hombro',
  },
  'workout.joint_action.scapular_elevation': {
    'en': 'Scapular elevation',
    'es': 'Elevación escapular',
  },
  'workout.joint_action.scapular_depression': {
    'en': 'Scapular depression',
    'es': 'Depresión escapular',
  },
  'workout.joint_action.scapular_protraction': {
    'en': 'Scapular protraction',
    'es': 'Protracción escapular',
  },
  'workout.joint_action.scapular_retraction': {
    'en': 'Scapular retraction',
    'es': 'Retracción escapular',
  },
  'workout.joint_action.elbow_flexion': {
    'en': 'Elbow flexion',
    'es': 'Flexión de codo',
  },
  'workout.joint_action.elbow_extension': {
    'en': 'Elbow extension',
    'es': 'Extensión de codo',
  },
  'workout.joint_action.forearm_pronation': {
    'en': 'Forearm pronation',
    'es': 'Pronación del antebrazo',
  },
  'workout.joint_action.forearm_supination': {
    'en': 'Forearm supination',
    'es': 'Supinación del antebrazo',
  },
  'workout.joint_action.wrist_flexion': {
    'en': 'Wrist flexion',
    'es': 'Flexión de muñeca',
  },
  'workout.joint_action.wrist_extension': {
    'en': 'Wrist extension',
    'es': 'Extensión de muñeca',
  },
  'workout.joint_action.grip': {'en': 'Grip', 'es': 'Agarre'},
  'workout.joint_action.neck_flexion': {
    'en': 'Neck flexion',
    'es': 'Flexión de cuello',
  },
  'workout.joint_action.neck_extension': {
    'en': 'Neck extension',
    'es': 'Extensión de cuello',
  },
  'workout.joint_action.neck_rotation': {
    'en': 'Neck rotation',
    'es': 'Rotación de cuello',
  },
  'workout.joint_action.neck_lateral_flexion': {
    'en': 'Neck lateral flexion',
    'es': 'Flexión lateral de cuello',
  },
  'workout.joint_action.trunk_flexion': {
    'en': 'Trunk flexion',
    'es': 'Flexión de tronco',
  },
  'workout.joint_action.trunk_extension': {
    'en': 'Trunk extension',
    'es': 'Extensión de tronco',
  },
  'workout.joint_action.trunk_lateral_flexion': {
    'en': 'Trunk lateral flexion',
    'es': 'Flexión lateral de tronco',
  },
  'workout.joint_action.trunk_rotation': {
    'en': 'Trunk rotation',
    'es': 'Rotación de tronco',
  },
  'workout.joint_action.hip_flexion': {
    'en': 'Hip flexion',
    'es': 'Flexión de cadera',
  },
  'workout.joint_action.hip_extension': {
    'en': 'Hip extension',
    'es': 'Extensión de cadera',
  },
  'workout.joint_action.hip_abduction': {
    'en': 'Hip abduction',
    'es': 'Abducción de cadera',
  },
  'workout.joint_action.hip_adduction': {
    'en': 'Hip adduction',
    'es': 'Aducción de cadera',
  },
  'workout.joint_action.hip_external_rotation': {
    'en': 'Hip external rotation',
    'es': 'Rotación externa de cadera',
  },
  'workout.joint_action.hip_internal_rotation': {
    'en': 'Hip internal rotation',
    'es': 'Rotación interna de cadera',
  },
  'workout.joint_action.knee_flexion': {
    'en': 'Knee flexion',
    'es': 'Flexión de rodilla',
  },
  'workout.joint_action.knee_extension': {
    'en': 'Knee extension',
    'es': 'Extensión de rodilla',
  },
  'workout.joint_action.ankle_dorsiflexion': {
    'en': 'Ankle dorsiflexion',
    'es': 'Dorsiflexión de tobillo',
  },
  'workout.joint_action.ankle_plantarflexion': {
    'en': 'Ankle plantarflexion',
    'es': 'Plantarflexión de tobillo',
  },
  'workout.joint_action.ankle_inversion': {
    'en': 'Ankle inversion',
    'es': 'Inversión de tobillo',
  },
  'workout.joint_action.ankle_eversion': {
    'en': 'Ankle eversion',
    'es': 'Eversión de tobillo',
  },
  'workout.joint_action.toe_flexion': {
    'en': 'Toe flexion',
    'es': 'Flexión de dedos del pie',
  },
  'workout.joint_action.toe_extension': {
    'en': 'Toe extension',
    'es': 'Extensión de dedos del pie',
  },
  'workout.joint_action.other': {'en': 'Other', 'es': 'Otro'},
  'workout.body_area.upper_body': {'en': 'Upper body', 'es': 'Tren superior'},
  'workout.body_area.lower_body': {'en': 'Lower body', 'es': 'Tren inferior'},
  'workout.body_area.core': {'en': 'Core', 'es': 'Core'},
  'workout.body_area.full_body': {'en': 'Full body', 'es': 'Cuerpo completo'},
  'workout.plans.title': {
    'en': 'Workout plans',
    'es': 'Planes de entrenamiento',
  },
  'workout.plans.subtitle': {
    'en': 'Straight-set plans built from the approved exercise library',
    'es': 'Planes de series rectas con la biblioteca aprobada',
  },
  'workout.plans.new': {'en': 'New plan', 'es': 'Nuevo plan'},
  'workout.plans.empty': {
    'en': 'No plans yet. Create a simple straight-set plan to begin.',
    'es':
        'Aún no hay planes. Crea un plan simple de series rectas para empezar.',
  },
  'workout.plans.edit': {'en': 'Edit', 'es': 'Editar'},
  'workout.plans.delete': {'en': 'Delete plan', 'es': 'Eliminar plan'},
  'workout.plans.delete_title': {
    'en': 'Delete this plan?',
    'es': '¿Eliminar este plan?',
  },
  'workout.plans.delete_body': {
    'en': 'Historical sessions are kept; their plan link becomes empty.',
    'es':
        'Las sesiones históricas se conservan; su vínculo con el plan queda vacío.',
  },
  'workout.plans.start': {'en': 'Start workout', 'es': 'Iniciar entrenamiento'},
  'workout.plans.active': {'en': 'Active', 'es': 'Activo'},
  'workout.plans.inactive': {'en': 'Inactive', 'es': 'Inactivo'},
  'workout.plans.frequency': {'en': 'times per week', 'es': 'veces por semana'},
  'workout.plan.new_title': {'en': 'New plan', 'es': 'Nuevo plan'},
  'workout.plan.edit_title': {'en': 'Edit plan', 'es': 'Editar plan'},
  'workout.plan.name': {'en': 'Plan name', 'es': 'Nombre del plan'},
  'workout.plan.day': {'en': 'Day of week', 'es': 'Día de la semana'},
  'workout.plan.no_day': {'en': 'No fixed day', 'es': 'Sin día fijo'},
  'workout.plan.frequency': {
    'en': 'Target frequency per week',
    'es': 'Frecuencia objetivo por semana',
  },
  'workout.plan.notes': {'en': 'Notes', 'es': 'Notas'},
  'workout.plan.active': {'en': 'Active plan', 'es': 'Plan activo'},
  'workout.plan.target_groups': {
    'en': 'Target muscle groups',
    'es': 'Grupos musculares objetivo',
  },
  'workout.plan.blocks': {'en': 'Exercises', 'es': 'Ejercicios'},
  'workout.plan.add_exercise': {'en': 'Add exercise', 'es': 'Añadir ejercicio'},
  'workout.plan.remove_exercise': {
    'en': 'Remove exercise',
    'es': 'Quitar ejercicio',
  },
  'workout.plan.equipment_variant': {
    'en': 'Equipment variant',
    'es': 'Variante de equipo',
  },
  'workout.plan.sets': {'en': 'Target sets', 'es': 'Series objetivo'},
  'workout.plan.reps_min': {'en': 'Reps min', 'es': 'Reps mín.'},
  'workout.plan.reps_max': {'en': 'Reps max', 'es': 'Reps máx.'},
  'workout.plan.duration_seconds': {'en': 'Duration (s)', 'es': 'Duración (s)'},
  'workout.plan.load_mode': {'en': 'Load mode', 'es': 'Modo de carga'},
  'workout.plan.load_value': {'en': 'Load', 'es': 'Carga'},
  'workout.plan.load_unit': {'en': 'Unit', 'es': 'Unidad'},
  'workout.plan.rpe': {'en': 'Target RPE', 'es': 'RPE objetivo'},
  'workout.plan.rest_seconds': {'en': 'Rest (s)', 'es': 'Descanso (s)'},
  'workout.plan.save': {'en': 'Save plan', 'es': 'Guardar plan'},
  'workout.plan.no_blocks': {
    'en': 'No exercises yet. Add one from the approved library.',
    'es': 'Aún no hay ejercicios. Añade uno desde la biblioteca aprobada.',
  },
  'workout.plan.unsupported_blocks': {
    'en':
        'This plan contains superset or circuit blocks. Editing those structures belongs to the workout-structures module (P2.13).',
    'es':
        'Este plan contiene bloques de superserie o circuito. La edición de esas estructuras corresponde al módulo de estructuras de entrenamiento (P2.13).',
  },
  'workout.plan.target_summary_groups': {'en': 'Targets', 'es': 'Objetivos'},
  'workout.log.title': {'en': 'Session log', 'es': 'Registro de sesiones'},
  'workout.log.start': {'en': 'Start workout', 'es': 'Iniciar entrenamiento'},
  'workout.log.history': {'en': 'Recent sessions', 'es': 'Sesiones recientes'},
  'workout.log.empty': {
    'en': 'No sessions in this range yet.',
    'es': 'Aún no hay sesiones en este rango.',
  },
  'workout.log.last_7': {'en': 'Last 7 days', 'es': 'Últimos 7 días'},
  'workout.log.last_30': {'en': 'Last 30 days', 'es': 'Últimos 30 días'},
  'workout.log.last_90': {'en': 'Last 90 days', 'es': 'Últimos 90 días'},
  'workout.log.no_plan': {'en': 'No plan', 'es': 'Sin plan'},
  'workout.log.open': {'en': 'Open session', 'es': 'Abrir sesión'},
  'workout.log.duration_min': {'en': 'min', 'es': 'min'},
  'workout.session.new_title': {
    'en': 'Workout in progress',
    'es': 'Entrenamiento en curso',
  },
  'workout.session.edit_title': {
    'en': 'Workout session',
    'es': 'Sesión de entrenamiento',
  },
  'workout.session.kind': {'en': 'Session kind', 'es': 'Tipo de sesión'},
  'workout.session.duration': {
    'en': 'Duration (minutes)',
    'es': 'Duración (minutos)',
  },
  'workout.session.effort': {'en': 'Effort', 'es': 'Esfuerzo'},
  'workout.session.effort_unset': {'en': 'Not set', 'es': 'Sin definir'},
  'workout.session.rpe': {'en': 'Session RPE', 'es': 'RPE de sesión'},
  'workout.session.notes': {'en': 'Session notes', 'es': 'Notas de la sesión'},
  'workout.session.finish': {'en': 'Save & finish', 'es': 'Guardar y terminar'},
  'workout.session.saved_note': {
    'en':
        'Sets and fields are saved as you log them. Completed sets record the completion time.',
    'es':
        'Las series y los campos se guardan al registrarlos. Las series completadas guardan la hora de finalización.',
  },
  'workout.session.sets': {'en': 'Logged sets', 'es': 'Series registradas'},
  'workout.session.no_sets': {
    'en': 'No sets logged yet.',
    'es': 'Aún no hay series registradas.',
  },
  'workout.session.add_set': {'en': 'Add set', 'es': 'Añadir serie'},
  'workout.session.add_planned_set': {
    'en': 'Log planned set',
    'es': 'Registrar serie del plan',
  },
  'workout.session.planned': {
    'en': 'Plan exercises',
    'es': 'Ejercicios del plan',
  },
  'workout.session.target': {'en': 'Target', 'es': 'Objetivo'},
  'workout.session.completed': {'en': 'Completed', 'es': 'Completada'},
  'workout.session.not_completed': {
    'en': 'Not completed',
    'es': 'Sin completar',
  },
  'workout.session.edit_set': {'en': 'Edit set', 'es': 'Editar serie'},
  'workout.session.delete_set': {'en': 'Delete set', 'es': 'Eliminar serie'},
  'workout.session.delete_set_title': {
    'en': 'Delete this set?',
    'es': '¿Eliminar esta serie?',
  },
  'workout.session.delete_set_body': {
    'en': 'The completed set record will be removed.',
    'es': 'Se eliminará el registro de la serie completada.',
  },
  'workout.session.set_index': {
    'en': 'Set number (0-based)',
    'es': 'Número de serie (desde 0)',
  },
  'workout.session.reps': {'en': 'Reps', 'es': 'Repeticiones'},
  'workout.session.duration_seconds': {
    'en': 'Duration (s)',
    'es': 'Duración (s)',
  },
  'workout.session.load_mode': {'en': 'Load mode', 'es': 'Modo de carga'},
  'workout.session.load_value': {'en': 'Load', 'es': 'Carga'},
  'workout.session.load_unit': {'en': 'Unit', 'es': 'Unidad'},
  'workout.session.set_rpe': {'en': 'Set RPE', 'es': 'RPE de la serie'},
  'workout.session.mark_completed': {
    'en': 'Mark set completed',
    'es': 'Marcar serie como completada',
  },
  'workout.session.save_set': {'en': 'Save set', 'es': 'Guardar serie'},
  'workout.session.choose_exercise': {
    'en': 'Choose exercise',
    'es': 'Elegir ejercicio',
  },
  'workout.session.exercise': {'en': 'Exercise', 'es': 'Ejercicio'},
  'workout.session.no_exercise': {
    'en': 'Choose an exercise before saving the set.',
    'es': 'Elige un ejercicio antes de guardar la serie.',
  },
  'workout.session.reps_short': {'en': 'reps', 'es': 'reps'},
  'workout.session.seconds_short': {'en': 's', 'es': 's'},
  'workout.session.rest_short': {'en': 'rest', 'es': 'descanso'},
  'workout.session.sets_short': {'en': 'sets', 'es': 'series'},
  'workout.set.new_title': {'en': 'Log set', 'es': 'Registrar serie'},
  'workout.set.edit_title': {'en': 'Edit set', 'es': 'Editar serie'},
  'workout.load_mode.external': {'en': 'External', 'es': 'Externa'},
  'workout.load_mode.added_bodyweight': {
    'en': 'Added bodyweight',
    'es': 'Peso corporal añadido',
  },
  'workout.load_mode.assisted': {'en': 'Assisted', 'es': 'Asistida'},
  'workout.load_mode.bodyweight': {'en': 'Bodyweight', 'es': 'Peso corporal'},
  'workout.load_mode.band': {'en': 'Band', 'es': 'Banda'},
  'workout.load_mode.none': {'en': 'None', 'es': 'Ninguna'},
  'workout.effort.light': {'en': 'Light', 'es': 'Ligero'},
  'workout.effort.steady': {'en': 'Steady', 'es': 'Constante'},
  'workout.effort.hard': {'en': 'Hard', 'es': 'Intenso'},
  'workout.kind.strength': {'en': 'Strength', 'es': 'Fuerza'},
  'workout.kind.cardio': {'en': 'Cardio', 'es': 'Cardio'},
  'workout.kind.mobility': {'en': 'Mobility', 'es': 'Movilidad'},
  'workout.kind.other': {'en': 'Other', 'es': 'Otro'},
  'workout.origin.manual': {'en': 'Manual', 'es': 'Manual'},
  'workout.origin.imported': {'en': 'Imported', 'es': 'Importado'},
  'workout.weekday.1': {'en': 'Monday', 'es': 'Lunes'},
  'workout.weekday.2': {'en': 'Tuesday', 'es': 'Martes'},
  'workout.weekday.3': {'en': 'Wednesday', 'es': 'Miércoles'},
  'workout.weekday.4': {'en': 'Thursday', 'es': 'Jueves'},
  'workout.weekday.5': {'en': 'Friday', 'es': 'Viernes'},
  'workout.weekday.6': {'en': 'Saturday', 'es': 'Sábado'},
  'workout.weekday.7': {'en': 'Sunday', 'es': 'Domingo'},
  'workout.error.generic': {
    'en': 'Could not save. Check the exercise, targets, and load values.',
    'es': 'No se pudo guardar. Revisa el ejercicio, los objetivos y la carga.',
  },
  'workout.error.form_number': {
    'en': 'Enter a valid number in every numeric field.',
    'es': 'Introduce un número válido en cada campo numérico.',
  },
  'workout.error.form_required': {
    'en': 'Enter the required fields.',
    'es': 'Completa los campos obligatorios.',
  },
  'workout.error.no_exercise': {
    'en': 'Choose an exercise first.',
    'es': 'Elige un ejercicio primero.',
  },
  'workout.error.plan_name_required': {
    'en': 'Enter a plan name.',
    'es': 'Introduce un nombre para el plan.',
  },
  'workout.error.plan_day_of_week_invalid': {
    'en': 'Choose a valid day of the week.',
    'es': 'Elige un día válido de la semana.',
  },
  'workout.error.plan_frequency_invalid': {
    'en': 'Target frequency must be zero or more.',
    'es': 'La frecuencia objetivo debe ser cero o más.',
  },
  'workout.error.plan_target_group_unknown': {
    'en': 'One target muscle group is not canonical.',
    'es': 'Un grupo muscular objetivo no es canónico.',
  },
  'workout.error.plan_exercise_unknown': {
    'en': 'One exercise is not in the approved library.',
    'es': 'Un ejercicio no está en la biblioteca aprobada.',
  },
  'workout.error.plan_equipment_variant_invalid': {
    'en': 'The chosen equipment variant does not belong to that exercise.',
    'es': 'La variante de equipo elegida no pertenece a ese ejercicio.',
  },
  'workout.error.plan_target_sets_invalid': {
    'en': 'Target sets must be between 1 and 20.',
    'es': 'Las series objetivo deben estar entre 1 y 20.',
  },
  'workout.error.plan_target_sets_rounds_mismatch': {
    'en': 'Each position must match the block rounds.',
    'es': 'Cada posición debe coincidir con las rondas del bloque.',
  },
  'workout.error.plan_reps_range_incomplete': {
    'en': 'Enter both reps bounds or neither.',
    'es': 'Introduce ambos límites de repeticiones o ninguno.',
  },
  'workout.error.plan_reps_range_invalid': {
    'en': 'Reps must be non-negative with min no greater than max.',
    'es':
        'Las repeticiones deben ser no negativas y el mínimo no mayor que el máximo.',
  },
  'workout.error.plan_duration_invalid': {
    'en': 'Target duration must be greater than zero.',
    'es': 'La duración objetivo debe ser mayor que cero.',
  },
  'workout.error.plan_target_required': {
    'en': 'Enter target reps or a target duration.',
    'es': 'Introduce repeticiones objetivo o una duración objetivo.',
  },
  'workout.error.plan_rest_invalid': {
    'en': 'Rest must be zero or more seconds.',
    'es': 'El descanso debe ser cero o más segundos.',
  },
  'workout.error.plan_load_invalid': {
    'en': 'Load needs a non-negative value and unit for numeric modes.',
    'es':
        'La carga necesita un valor no negativo y una unidad para modos numéricos.',
  },
  'workout.error.plan_rpe_invalid': {
    'en': 'RPE must be 1–10 in 0.5 steps.',
    'es': 'El RPE debe estar entre 1 y 10 en pasos de 0,5.',
  },
  'workout.error.block_straight_rounds_not_allowed': {
    'en': 'Straight sets do not use rounds.',
    'es': 'Las series rectas no usan rondas.',
  },
  'workout.error.block_straight_item_count_invalid': {
    'en': 'A straight block holds exactly one exercise.',
    'es': 'Un bloque de series rectas contiene exactamente un ejercicio.',
  },
  'workout.error.block_rounds_required': {
    'en': 'Supersets and circuits need positive rounds.',
    'es': 'Las superseries y circuitos necesitan rondas positivas.',
  },
  'workout.error.block_multiple_items_required': {
    'en': 'Supersets and circuits need two or more exercises.',
    'es': 'Las superseries y circuitos necesitan dos o más ejercicios.',
  },
  'workout.error.block_duplicate_exercise': {
    'en': 'An exercise cannot repeat inside one block.',
    'es': 'Un ejercicio no puede repetirse dentro de un bloque.',
  },
  'workout.error.session_duration_invalid': {
    'en': 'Duration must be zero or more minutes.',
    'es': 'La duración debe ser cero o más minutos.',
  },
  'workout.error.session_rpe_invalid': {
    'en': 'Session RPE must be 1–10 in 0.5 steps.',
    'es': 'El RPE de sesión debe estar entre 1 y 10 en pasos de 0,5.',
  },
  'workout.error.set_exercise_required': {
    'en': 'A set needs an exercise.',
    'es': 'Una serie necesita un ejercicio.',
  },
  'workout.error.set_session_required': {
    'en': 'A set must belong to a saved session.',
    'es': 'Una serie debe pertenecer a una sesión guardada.',
  },
  'workout.error.set_block_item_invalid': {
    'en': 'The planned block position is invalid.',
    'es': 'La posición planificada del bloque no es válida.',
  },
  'workout.error.set_index_invalid': {
    'en': 'Set number must be zero or more.',
    'es': 'El número de serie debe ser cero o más.',
  },
  'workout.error.set_round_index_invalid': {
    'en': 'Round index is outside the block rounds.',
    'es': 'El índice de ronda está fuera de las rondas del bloque.',
  },
  'workout.error.set_reps_invalid': {
    'en': 'Reps must be zero or more.',
    'es': 'Las repeticiones deben ser cero o más.',
  },
  'workout.error.set_duration_invalid': {
    'en': 'Set duration must be zero or more seconds.',
    'es': 'La duración de la serie debe ser cero o más segundos.',
  },
  'workout.error.set_metric_required': {
    'en': 'Enter reps or duration.',
    'es': 'Introduce repeticiones o duración.',
  },
  'workout.error.set_load_invalid': {
    'en': 'Load needs a non-negative value and unit for numeric modes.',
    'es':
        'La carga necesita un valor no negativo y una unidad para modos numéricos.',
  },
  'workout.error.set_rpe_invalid': {
    'en': 'Set RPE must be 1–10 in 0.5 steps.',
    'es': 'El RPE de la serie debe estar entre 1 y 10 en pasos de 0,5.',
  },
  'workout.error.set_round_requires_block_item': {
    'en': 'Rounds only apply to planned superset/circuit positions.',
    'es':
        'Las rondas solo aplican a posiciones planificadas de superserie/circuito.',
  },
  'workout.error.set_round_index_not_allowed': {
    'en': 'A straight-set log does not use a round index.',
    'es': 'Un registro de serie recta no usa índice de ronda.',
  },
  'workout.error.set_block_item_not_found': {
    'en': 'The planned block position no longer exists.',
    'es': 'La posición planificada ya no existe.',
  },
  'workout.error.set_block_item_plan_mismatch': {
    'en': 'This planned position belongs to another plan.',
    'es': 'Esta posición planificada pertenece a otro plan.',
  },
  'workout.error.set_exercise_mismatch': {
    'en': 'The set exercise must match its planned position.',
    'es':
        'El ejercicio de la serie debe coincidir con su posición planificada.',
  },
  'workout.error.plan_not_found': {
    'en': 'The plan no longer exists.',
    'es': 'El plan ya no existe.',
  },
  'workout.error.session_not_found': {
    'en': 'The session no longer exists.',
    'es': 'La sesión ya no existe.',
  },
  'workout.error.set_not_found': {
    'en': 'The set no longer exists.',
    'es': 'La serie ya no existe.',
  },
  'workout.error.exercise_unknown': {
    'en': 'That exercise is not approved in the local library.',
    'es': 'Ese ejercicio no está aprobado en la biblioteca local.',
  },
  'workout.error.exercise_reference_incomplete': {
    'en': 'The approved exercise reference is incomplete.',
    'es': 'La referencia aprobada del ejercicio está incompleta.',
  },
  'workout.error.invalid_stored_value': {
    'en': 'Stored data could not be read safely.',
    'es': 'No se pudieron leer los datos guardados de forma segura.',
  },
};

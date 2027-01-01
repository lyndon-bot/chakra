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
  'workout.library.muscle_search.title': {
    'en': 'Search by muscle group',
    'es': 'Buscar por grupo muscular',
  },
  'workout.library.muscle_search.description': {
    'en':
        'Tap a body illustration to filter the approved exercise library. Everything stays on this device.',
    'es':
        'Toca una ilustración del cuerpo para filtrar la biblioteca aprobada de ejercicios. Todo permanece en este dispositivo.',
  },
  'workout.library.muscle_search.match_targets': {
    'en': 'Targets only',
    'es': 'Solo objetivos',
  },
  'workout.library.muscle_search.match_all': {
    'en': 'Targets + supporting',
    'es': 'Objetivos + apoyo',
  },
  'workout.library.muscle_search.match_help': {
    'en':
        'A group matches as a target when one member region has contribution 1.0; supporting groups use 0.6 or 0.3. Group values use the highest member region, never a sum.',
    'es':
        'Un grupo coincide como objetivo cuando una región miembro tiene contribución 1,0; los grupos de apoyo usan 0,6 o 0,3. El valor por grupo usa la región más alta, nunca una suma.',
  },
  'workout.library.muscle_search.group_semantics': {
    'en': 'Filter exercises by {group}',
    'es': 'Filtrar ejercicios por {group}',
  },
  'workout.library.muscle_search.pending_semantics': {
    'en': 'Visual body layer pending',
    'es': 'Capa corporal visual pendiente',
  },
  'workout.library.muscle_search.selected': {
    'en': 'Selected',
    'es': 'Seleccionado',
  },
  'workout.library.muscle_search.filtering': {
    'en': 'Muscle filter: {group} · {mode}',
    'es': 'Filtro muscular: {group} · {mode}',
  },
  'workout.library.muscle_search.clear': {
    'en': 'Clear muscle filter',
    'es': 'Quitar filtro muscular',
  },
  'workout.library.muscle_search.pending_layers': {
    'en':
        'No direct body layer yet: {groups}. Those tiles still filter by group name.',
    'es':
        'Aún no hay capa corporal directa: {groups}. Esas tarjetas siguen filtrando por nombre de grupo.',
  },
  'workout.library.muscle_search.open': {
    'en': 'Search by muscle',
    'es': 'Buscar por músculo',
  },
  'workout.library.muscle_search.open_tooltip': {
    'en': 'Open the visual muscle body map',
    'es': 'Abrir el mapa corporal de músculos',
  },
  'workout.library.result_count_short': {
    'en': '{count} exercises',
    'es': '{count} ejercicios',
  },
  'workout.library.muscle_empty_targets': {
    'en': 'No approved exercises target {group} with the current filters.',
    'es':
        'Ningún ejercicio aprobado tiene como objetivo {group} con los filtros actuales.',
  },
  'workout.library.muscle_empty_any': {
    'en':
        'No approved exercises target or support {group} with the current filters.',
    'es':
        'Ningún ejercicio aprobado tiene como objetivo o apoyo {group} con los filtros actuales.',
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
  'workout.detail.how_to': {'en': 'How to complete', 'es': 'Cómo completarlo'},
  'workout.detail.technique_illustration': {
    'en': 'Technique illustration',
    'es': 'Ilustración de técnica',
  },
  'workout.detail.base_movement': {
    'en': 'Base movement',
    'es': 'Movimiento base',
  },
  'workout.detail.position_start': {'en': 'Start', 'es': 'Inicio'},
  'workout.detail.position_peak': {'en': 'Peak', 'es': 'Punto alto'},
  'workout.detail.position_main': {'en': 'Position', 'es': 'Posición'},
  'workout.detail.position_hold': {'en': 'Hold', 'es': 'Sostén'},
  'workout.detail.base_movement_note': {
    'en':
        'Base movement illustration: {movement}. Follow the steps below for this exact exercise, {exercise}.',
    'es':
        'Ilustración de movimiento base: {movement}. Sigue los pasos de abajo para este ejercicio exacto, {exercise}.',
  },
  'workout.detail.step_flow': {'en': 'Step flow', 'es': 'Secuencia de pasos'},
  'workout.detail.steps_source': {
    'en':
        'Technique steps: {source}. English reference text; technique reference only, not medical advice. Stop if you feel pain.',
    'es':
        'Pasos de técnica: {source}. Texto de referencia en inglés; solo referencia técnica, no consejo médico. Detén el ejercicio si sientes dolor.',
  },
  'workout.detail.illustration_credit_3d': {
    'en':
        'Illustration: 3D-rendered technique pass (project-generated); accepted baseline credit retained (Exercise data by RepDB (repdb.co)).',
    'es':
        'Ilustración: pase técnico 3D (generado por el proyecto); se conserva el crédito de la referencia base aceptada (Exercise data by RepDB (repdb.co)).',
  },
  'workout.detail.illustration_credit_baseline': {
    'en': 'Illustration: Exercise data by RepDB (repdb.co).',
    'es': 'Ilustración: Exercise data by RepDB (repdb.co).',
  },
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
  'workout.detail.affected_muscles': {
    'en': 'Affected muscle groups',
    'es': 'Grupos musculares afectados',
  },
  'workout.detail.body_map_description': {
    'en':
        'Front and back group-level map using the approved body layers. Color and icons show target and supporting groups; exact region contributions are listed below.',
    'es':
        'Mapa de grupos por delante y por detrás con las capas corporales aprobadas. El color y los iconos muestran grupos objetivo y de apoyo; las contribuciones exactas por región aparecen abajo.',
  },
  'workout.detail.body_map_front': {'en': 'Front', 'es': 'Frente'},
  'workout.detail.body_map_back': {'en': 'Back', 'es': 'Espalda'},
  'workout.detail.body_map_target': {'en': 'Target', 'es': 'Objetivo'},
  'workout.detail.body_map_supporting': {'en': 'Supporting', 'es': 'Apoyo'},
  'workout.detail.body_map_pending': {
    'en': 'No direct body layer yet: {groups}.',
    'es': 'Aún no hay capa corporal directa: {groups}.',
  },
  'workout.detail.body_map_no_groups': {
    'en': 'No canonical muscle-group mapping is available for this exercise.',
    'es': 'No hay un mapeo canónico de grupos musculares para este ejercicio.',
  },
  'workout.detail.body_map_note': {
    'en':
        'Group roll-up uses the highest member-region contribution, never a sum. This map is a training reference, not a measurement of activation.',
    'es':
        'El resumen por grupo usa la contribución más alta de sus regiones, nunca una suma. Este mapa es una referencia de entrenamiento, no una medición de activación.',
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
    'en':
        'Straight sets, supersets, and circuits from the approved exercise library',
    'es':
        'Series rectas, superseries y circuitos con la biblioteca aprobada de ejercicios',
  },
  'workout.plans.new': {'en': 'New plan', 'es': 'Nuevo plan'},
  'workout.plans.empty': {
    'en':
        'No plans yet. Create a plan with straight sets, a superset, or a circuit.',
    'es':
        'Aún no hay planes. Crea un plan con series rectas, una superserie o un circuito.',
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
  'workout.plan.blocks': {
    'en': 'Workout blocks',
    'es': 'Bloques de entrenamiento',
  },
  'workout.plan.add_exercise': {
    'en': 'Add straight set',
    'es': 'Añadir serie recta',
  },
  'workout.plan.add_superset': {
    'en': 'Add superset',
    'es': 'Añadir superserie',
  },
  'workout.plan.add_circuit': {'en': 'Add circuit', 'es': 'Añadir circuito'},
  'workout.plan.remove_exercise': {
    'en': 'Remove exercise',
    'es': 'Quitar ejercicio',
  },
  'workout.plan.remove_block': {'en': 'Remove block', 'es': 'Quitar bloque'},
  'workout.plan.block_type': {'en': 'Block format', 'es': 'Formato del bloque'},
  'workout.plan.rounds': {'en': 'Rounds', 'es': 'Rondas'},
  'workout.plan.block_notes': {'en': 'Block notes', 'es': 'Notas del bloque'},
  'workout.plan.position': {'en': 'Position', 'es': 'Posición'},
  'workout.plan.add_position': {'en': 'Add position', 'es': 'Añadir posición'},
  'workout.plan.remove_position': {
    'en': 'Remove position',
    'es': 'Quitar posición',
  },
  'workout.plan.move_block_up': {'en': 'Move block up', 'es': 'Subir bloque'},
  'workout.plan.move_block_down': {
    'en': 'Move block down',
    'es': 'Bajar bloque',
  },
  'workout.plan.move_position_up': {
    'en': 'Move position up',
    'es': 'Subir posición',
  },
  'workout.plan.move_position_down': {
    'en': 'Move position down',
    'es': 'Bajar posición',
  },
  'workout.plan.target_sets_rounds': {
    'en': 'Target sets (matches rounds)',
    'es': 'Series objetivo (igual a rondas)',
  },
  'workout.plan.structured_min_positions': {
    'en': 'Supersets and circuits need at least two distinct exercises.',
    'es':
        'Las superseries y circuitos necesitan al menos dos ejercicios distintos.',
  },
  'workout.plan.straight_single_position': {
    'en': 'A straight-set block holds exactly one exercise and no rounds.',
    'es':
        'Un bloque de series rectas contiene exactamente un ejercicio y no usa rondas.',
  },
  'workout.plan.discard': {'en': 'Discard', 'es': 'Descartar'},
  'workout.plan.discard_title': {
    'en': 'Discard plan changes?',
    'es': '¿Descartar los cambios del plan?',
  },
  'workout.plan.discard_body': {
    'en': 'Unsaved changes to this plan will be lost.',
    'es': 'Se perderán los cambios no guardados de este plan.',
  },
  'workout.plan.keep_editing': {'en': 'Keep editing', 'es': 'Seguir editando'},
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
  'workout.session.discard': {'en': 'Discard', 'es': 'Descartar'},
  'workout.session.discard_title': {
    'en': 'Discard this workout?',
    'es': '¿Descartar este entrenamiento?',
  },
  'workout.session.discard_body': {
    'en': 'The in-progress session and its logged sets will be deleted.',
    'es': 'La sesión en curso y sus series registradas se eliminarán.',
  },
  'workout.log.mappings': {
    'en': 'Exercise mappings',
    'es': 'Asignaciones de ejercicios',
  },
  'workout.mapping.title': {
    'en': 'Imported exercise mappings',
    'es': 'Asignaciones de ejercicios importados',
  },
  'workout.mapping.search': {
    'en': 'Search source exercises',
    'es': 'Buscar ejercicios de origen',
  },
  'workout.mapping.hint': {
    'en':
        'Each row groups all imported sessions using the same source name. Remapping updates every occurrence and rebuilds its imported sets.',
    'es':
        'Cada fila agrupa todas las sesiones importadas que usan el mismo nombre de origen. Reasignar actualiza todas las apariciones y reconstruye sus series importadas.',
  },
  'workout.mapping.empty': {
    'en': 'No imported exercises match that search.',
    'es': 'Ningún ejercicio importado coincide con esa búsqueda.',
  },
  'workout.mapping.entries': {'en': 'entries', 'es': 'entradas'},
  'workout.mapping.sessions': {'en': 'sessions', 'es': 'sesiones'},
  'workout.mapping.source_id': {
    'en': 'Matched by source exercise ID',
    'es': 'Coincidencia por ID de ejercicio de origen',
  },
  'workout.mapping.name_match': {
    'en': 'Matched by normalized name',
    'es': 'Coincidencia por nombre normalizado',
  },
  'workout.log.shared': {
    'en': 'Shared workout',
    'es': 'Entrenamiento compartido',
  },
  'workout.detail.video_title': {
    'en': 'Watch a form tutorial',
    'es': 'Ver un tutorial de técnica',
  },
  'workout.detail.video_search_title': {
    'en': 'Video guidance',
    'es': 'Guía en video',
  },
  'workout.detail.video_search_body': {
    'en': 'Open YouTube search for this exercise.',
    'es': 'Abre una búsqueda de YouTube para este ejercicio.',
  },
  'workout.detail.video_watch': {
    'en': 'Watch on YouTube',
    'es': 'Ver en YouTube',
  },
  'workout.detail.video_search': {
    'en': 'Search YouTube',
    'es': 'Buscar en YouTube',
  },
  'workout.detail.video_note': {
    'en':
        'Opens YouTube in your browser or YouTube app. Zen Monkey itself stays offline and sends no workout data.',
    'es':
        'Abre YouTube en tu navegador o en la app de YouTube. Zen Monkey sigue sin conexión y no envía datos de entrenamiento.',
  },
  'workout.detail.video_failed': {
    'en':
        'Could not open YouTube. Check that a browser or YouTube app is available.',
    'es':
        'No se pudo abrir YouTube. Comprueba que haya un navegador o la app de YouTube.',
  },
  'workout.session.imported_exercises': {
    'en': 'Imported source exercises',
    'es': 'Ejercicios de origen importados',
  },
  'workout.session.imported_entries_need_reimport': {
    'en':
        'This session was imported before exercise details were stored. Re-import the owner journal from Settings to add its muscle groups and remapping.',
    'es':
        'Esta sesión se importó antes de guardar los detalles de los ejercicios. Vuelve a importar el diario del propietario desde Ajustes para añadir sus grupos musculares y la reasignación.',
  },
  'workout.session.remap_hint': {
    'en':
        'Muscle groups from your journal are shown below. Remap applies to every imported entry with the same source name.',
    'es':
        'A continuación se muestran los grupos musculares de tu diario. Reasignar se aplica a todas las entradas importadas con el mismo nombre de origen.',
  },
  'workout.session.source_muscle_groups': {
    'en': 'Journal muscle groups',
    'es': 'Grupos musculares del diario',
  },
  'workout.session.mapped_to': {'en': 'Mapped to', 'es': 'Asignado a'},
  'workout.session.auto_matched': {
    'en': 'Auto-matched by name and muscle groups',
    'es': 'Coincidencia automática por nombre y grupos musculares',
  },
  'workout.session.remapped': {
    'en': 'Remapped by you',
    'es': 'Reasignado por ti',
  },
  'workout.session.remap': {'en': 'Remap', 'es': 'Reasignar'},
  'workout.session.remap_saved': {
    'en': 'Mapping saved for this source exercise.',
    'es': 'Asignación guardada para este ejercicio de origen.',
  },
  'workout.session.remap_failed': {
    'en': 'Could not save that remap. Try again.',
    'es': 'No se pudo guardar la reasignación. Inténtalo de nuevo.',
  },
  'workout.session.view_body_map': {
    'en': 'Affected body parts',
    'es': 'Partes del cuerpo afectadas',
  },
  'workout.session.unmapped_exercise': {
    'en': 'No approved exercise mapping yet.',
    'es': 'Aún no hay una asignación aprobada.',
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
  'workout.set.previous_title': {'en': 'Last time', 'es': 'La última vez'},
  'workout.set.previous_apply': {
    'en': 'Apply last values',
    'es': 'Aplicar últimos valores',
  },
  'workout.set.recent_title': {
    'en': 'Recently logged exercises',
    'es': 'Ejercicios registrados recientemente',
  },
  'workout.set.round': {'en': 'Round', 'es': 'Ronda'},
  'workout.set.round_hint': {
    'en': 'This superset/circuit position must record a round.',
    'es': 'Esta posición de superserie/circuito debe registrar una ronda.',
  },
  'workout.set.timing.start': {'en': 'Start set', 'es': 'Iniciar serie'},
  'workout.set.timing.mark_rep': {'en': 'Mark rep', 'es': 'Marcar repetición'},
  'workout.set.timing.marks': {
    'en': 'Reps marked',
    'es': 'Repeticiones marcadas',
  },
  'workout.set.timing.helper': {
    'en':
        'Timing starts with Start set, pauses while the app is in the background, and only completed new sets keep it. Mark rep records the interval since the previous mark, not tempo.',
    'es':
        'El tiempo empieza con Iniciar serie, se pausa cuando la app está en segundo plano y solo las series nuevas completadas lo conservan. Marcar repetición registra el intervalo desde la marca anterior, no es tempo.',
  },
  'workout.set.deleted': {'en': 'Set deleted.', 'es': 'Serie eliminada.'},
  'workout.undo': {'en': 'Undo', 'es': 'Deshacer'},
  'workout.session.undo_restore_hint': {
    'en': 'Undo restores the deleted set as a new record.',
    'es': 'Deshacer restaura la serie eliminada como un registro nuevo.',
  },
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
  'workout.error.set_round_required': {
    'en': 'Choose a round for this superset/circuit position.',
    'es': 'Elige una ronda para esta posición de superserie/circuito.',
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
  'workout.mode.eyebrow': {'en': 'Workout mode', 'es': 'Modo entrenamiento'},
  'workout.mode.quick': {'en': 'Quick workout', 'es': 'Entrenamiento rápido'},
  'workout.mode.elapsed': {'en': 'Elapsed', 'es': 'Tiempo'},
  'workout.mode.paused': {'en': 'Paused', 'es': 'En pausa'},
  'workout.mode.pause': {'en': 'Pause timer', 'es': 'Pausar tiempo'},
  'workout.mode.resume': {'en': 'Resume timer', 'es': 'Reanudar tiempo'},
  'workout.mode.sets': {'en': 'Sets', 'es': 'Series'},
  'workout.mode.exercises': {'en': 'Exercises', 'es': 'Ejercicios'},
  'workout.mode.rest': {'en': 'Rest', 'es': 'Descanso'},
  'workout.mode.rest_complete': {
    'en': 'Rest complete',
    'es': 'Descanso completado',
  },
  'workout.mode.rest_paused': {'en': 'Rest paused', 'es': 'Descanso en pausa'},
  'workout.mode.rest_hint': {
    'en': 'Rest starts after you save a set.',
    'es': 'El descanso empieza al guardar una serie.',
  },
  'workout.mode.close': {'en': 'Close workout', 'es': 'Cerrar entrenamiento'},
  'workout.mode.sets_title': {
    'en': 'Session sets',
    'es': 'Series de la sesión',
  },
  'workout.mode.no_plan': {
    'en':
        'Pick an exercise and log your first set. The timer is already running.',
    'es':
        'Elige un ejercicio y registra tu primera serie. El tiempo ya está corriendo.',
  },
  'workout.mode.details_hint': {
    'en':
        'Duration is tracked by the app timer. RPE, effort, and notes can be edited later in history.',
    'es':
        'La duración se registra con el temporizador de la app. El RPE, esfuerzo y notas se pueden editar luego en el historial.',
  },
  'workout.mode.finish_hint': {
    'en': 'Saving records the elapsed time and completes this session.',
    'es':
        'Al guardar se registra el tiempo transcurrido y se completa la sesión.',
  },
  'workout.mode.discard_confirm': {
    'en': 'Close and discard this workout?',
    'es': '¿Cerrar y descartar este entrenamiento?',
  },
  'workout.mode.continue': {'en': 'Keep going', 'es': 'Seguir entrenando'},
  'workout.mode.quick_start': {
    'en': 'Start empty workout',
    'es': 'Iniciar entrenamiento vacío',
  },
  'workout.mode.quick_start_hint': {
    'en':
        'No plan? Start a focused session and add any exercise from the library.',
    'es':
        '¿Sin plan? Inicia una sesión enfocada y añade cualquier ejercicio de la biblioteca.',
  },

  // F-030 manual stopwatch and rest controls.
  'workout.stopwatch.title': {'en': 'Stopwatch', 'es': 'Cronómetro'},
  'workout.stopwatch.start': {'en': 'Start', 'es': 'Iniciar'},
  'workout.stopwatch.pause': {'en': 'Pause', 'es': 'Pausar'},
  'workout.stopwatch.resume': {'en': 'Resume', 'es': 'Reanudar'},
  'workout.stopwatch.stop': {'en': 'Stop', 'es': 'Detener'},
  'workout.stopwatch.reset': {'en': 'Reset', 'es': 'Restablecer'},
  'workout.stopwatch.ready': {'en': 'Ready', 'es': 'Listo'},
  'workout.stopwatch.running': {'en': 'Running', 'es': 'En marcha'},
  'workout.stopwatch.paused': {'en': 'Paused', 'es': 'En pausa'},
  'workout.stopwatch.stopped': {'en': 'Stopped', 'es': 'Detenido'},
  'workout.stopwatch.elapsed': {
    'en': 'Elapsed time',
    'es': 'Tiempo transcurrido',
  },
  'workout.stopwatch.hint': {
    'en': 'Stop copies the elapsed seconds into Duration.',
    'es': 'Detener copia los segundos transcurridos en Duración.',
  },
  'workout.mode.rest_pause': {'en': 'Pause rest', 'es': 'Pausar descanso'},
  'workout.mode.rest_resume': {'en': 'Resume rest', 'es': 'Reanudar descanso'},
  'workout.mode.rest_stop': {'en': 'Stop', 'es': 'Detener'},
  'workout.mode.rest_dismiss': {'en': 'Dismiss', 'es': 'Descartar'},
  'workout.mode.paused_banner': {
    'en': 'Session paused',
    'es': 'Sesión en pausa',
  },
};

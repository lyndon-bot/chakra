/// Localized copy for the F-026 Quick Workout planner and quick list.
///
/// New strings live in this dedicated file so the concurrently edited
/// `workout_vocabulary.dart` does not need to be changed. Existing shared
/// labels (for example `workout.session.add_set`) still come from
/// [WorkoutVocabulary] through its public `text` method.
library;

import '../../data/repositories/localized_labels.dart';

/// UI copy keys for F-026.
const _quickLabels = <String, Map<String, String>>{
  'quick.card.hint': {
    'en': 'Pick exercises and targets, or start an empty session.',
    'es': 'Elige ejercicios y objetivos, o inicia una sesión vacía.',
  },
  'quick.card.action': {
    'en': 'Plan quick workout',
    'es': 'Planificar entrenamiento rápido',
  },
  'quick.sheet.title': {'en': 'Quick workout', 'es': 'Entrenamiento rápido'},
  'quick.sheet.subtitle': {
    'en': 'Choose exercises for today. Targets are guidance only.',
    'es': 'Elige ejercicios para hoy. Los objetivos son solo una guía.',
  },
  'quick.sheet.close': {
    'en': 'Close quick workout',
    'es': 'Cerrar entrenamiento rápido',
  },
  'quick.sheet.selected_title': {
    'en': 'Selected exercises',
    'es': 'Ejercicios seleccionados',
  },
  'quick.sheet.no_selection': {
    'en': 'Tap an exercise below to add it to your quick list.',
    'es': 'Toca un ejercicio abajo para añadirlo a tu lista rápida.',
  },
  'quick.sheet.selected_exercise': {
    'en': 'Selected: {name}',
    'es': 'Seleccionado: {name}',
  },
  'quick.sheet.target_sets': {'en': 'Target sets', 'es': 'Series objetivo'},
  'quick.sheet.target_reps': {
    'en': 'Target reps (optional)',
    'es': 'Repeticiones objetivo (opcional)',
  },
  'quick.sheet.decrease_sets': {
    'en': 'Decrease target sets',
    'es': 'Reducir series objetivo',
  },
  'quick.sheet.increase_sets': {
    'en': 'Increase target sets',
    'es': 'Aumentar series objetivo',
  },
  'quick.sheet.start': {'en': 'Start', 'es': 'Iniciar'},
  'quick.sheet.start_hint': {
    'en': 'Select at least one exercise, or start empty.',
    'es': 'Selecciona al menos un ejercicio o inicia vacío.',
  },
  'quick.summary.exercise_one': {
    'en': '{count} exercise',
    'es': '{count} ejercicio',
  },
  'quick.summary.exercise_other': {
    'en': '{count} exercises',
    'es': '{count} ejercicios',
  },
  'quick.summary.sets_one': {
    'en': '{count} target set',
    'es': '{count} serie objetivo',
  },
  'quick.summary.sets_other': {
    'en': '{count} target sets',
    'es': '{count} series objetivo',
  },
  'quick.list.title': {'en': 'Quick list', 'es': 'Lista rápida'},
  'quick.list.guidance': {
    'en': 'Targets are guidance only and are not saved.',
    'es': 'Los objetivos son solo una guía y no se guardan.',
  },
  'quick.list.target': {'en': 'Target: {target}', 'es': 'Objetivo: {target}'},
  'quick.list.progress': {
    'en': '{completed} / {target} sets',
    'es': '{completed} / {target} series',
  },
  'quick.list.target_met': {'en': 'Target met', 'es': 'Objetivo cumplido'},
};

/// Resolves F-026 UI copy for [locale] with English fallback.
String quickWorkoutText(String key, String locale) {
  final labels = _quickLabels[key];
  if (labels == null) return key;
  final resolved = LocalizedLabels.resolve(
    key: key,
    labels: labels,
    locale: locale,
  );
  return resolved?.text ?? key;
}

/// Live summary text: "N exercises · M target sets".
String quickWorkoutSummaryText({
  required int exerciseCount,
  required int targetSetCount,
  required String locale,
}) {
  final exerciseLabel = quickWorkoutText(
    exerciseCount == 1
        ? 'quick.summary.exercise_one'
        : 'quick.summary.exercise_other',
    locale,
  ).replaceAll('{count}', '$exerciseCount');
  final setLabel = quickWorkoutText(
    targetSetCount == 1 ? 'quick.summary.sets_one' : 'quick.summary.sets_other',
    locale,
  ).replaceAll('{count}', '$targetSetCount');
  return '$exerciseLabel · $setLabel';
}

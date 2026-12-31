/// EN/ES copy for the P2.11 insight cards and weekly recap.
///
/// Copy keys follow the P2.10 contract (`insight.<metric_id>.<state-or-type>`)
/// and resolve through the shared locale fallback rules (requested locale,
/// then EN). The table only contains chrome, neutral state wording, metric
/// labels, units, and stable reason messages; it never embeds metric values,
/// causal claims, medical advice, calories, or body-weight wording.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/localized_labels.dart';

/// Resolves localized insight labels for [locale] with EN fallback.
final class InsightCopy {
  /// Creates copy for [locale] (for example `en`, `es`, or `es-MX`).
  const InsightCopy(this.locale);

  /// Requested locale token.
  final String locale;

  /// Locale used when no requested-locale text exists.
  static const String fallbackLocale = kDefaultLocale;

  /// Stable engine copy-key kinds emitted by P2.10.
  static const List<String> copyKinds = [
    'vs_previous',
    'current',
    'insufficient_data',
    'no_baseline',
    'empty',
  ];

  /// All copy keys available for localization audits: chrome/table keys plus
  /// every engine-shaped `insight.<metric_id>.<kind>` key.
  static Iterable<String> get localizationKeys sync* {
    yield* _labels.keys;
    for (final metricId in _metricLabels.keys) {
      for (final kind in copyKinds) {
        yield 'insight.$metricId.$kind';
      }
    }
  }

  /// Resolves [key] with EN fallback; missing keys return the key itself.
  LocalizedValue resolve(String key) {
    final labels = _labels[key];
    if (labels != null) {
      final resolved = LocalizedLabels.resolve(
        key: key,
        labels: labels,
        locale: locale,
      );
      if (resolved != null) return resolved;
      final fallback = labels[fallbackLocale] ?? key;
      return LocalizedValue(
        key: key,
        text: fallback,
        locale: fallbackLocale,
        usedFallback: true,
      );
    }
    final parsed = _parseCopyKey(key);
    if (parsed != null) {
      final metric = _metricLabels[parsed.metricId];
      final kind = _copyKindLabels[parsed.kind];
      if (metric != null && kind != null) {
        final metricValue = LocalizedLabels.resolve(
          key: key,
          labels: metric,
          locale: locale,
        );
        final kindValue = LocalizedLabels.resolve(
          key: key,
          labels: kind,
          locale: locale,
        );
        if (metricValue != null && kindValue != null) {
          final usedFallback =
              metricValue.usedFallback || kindValue.usedFallback;
          return LocalizedValue(
            key: key,
            text: '${metricValue.text}: ${kindValue.text}',
            locale: usedFallback ? fallbackLocale : metricValue.locale,
            usedFallback: usedFallback,
          );
        }
      }
    }
    return LocalizedValue(
      key: key,
      text: key,
      locale: locale,
      usedFallback: false,
    );
  }

  /// Resolved text for [key].
  String text(String key) => resolve(key).text;

  /// Whether this locale uses a comma decimal separator.
  bool get usesCommaDecimal => locale.trim().toLowerCase().startsWith('es');

  /// Resolved metric label for a P2.10 metric ID.
  String metricLabel(String metricId) {
    final labels = _metricLabels[metricId];
    if (labels == null) {
      return AnalyticsMetricRegistry.byId[metricId]?.name ?? metricId;
    }
    final resolved = LocalizedLabels.resolve(
      key: 'insights.metric.$metricId',
      labels: labels,
      locale: locale,
    );
    if (resolved != null) return resolved.text;
    return labels[fallbackLocale] ?? metricId;
  }

  /// Resolved kind phrase from an engine copy key, without the metric label.
  ///
  /// Used as the card descriptor so the engine's `copy_key` is resolved even
  /// though the metric label is already the card title.
  String copyKeyKindText(String key) {
    final parsed = _parseCopyKey(key);
    if (parsed == null) return key;
    final labels = _copyKindLabels[parsed.kind];
    if (labels == null) return key;
    final resolved = LocalizedLabels.resolve(
      key: key,
      labels: labels,
      locale: locale,
    );
    if (resolved != null) return resolved.text;
    return labels[fallbackLocale] ?? key;
  }

  /// Full resolved text for an engine copy key (`metric: kind phrase`).
  String copyKeyText(String key) => resolve(key).text;

  /// Localized grain label.
  String grainLabel(AnalyticsGrain grain) => switch (grain) {
    AnalyticsGrain.day => text('insights.grain.day'),
    AnalyticsGrain.rolling7 => text('insights.grain.rolling7'),
    AnalyticsGrain.week => text('insights.grain.week'),
    AnalyticsGrain.month => text('insights.grain.month'),
    AnalyticsGrain.goalPeriod => text('insights.grain.goalPeriod'),
  };

  /// Localized unit label; unknown tokens are returned as-is.
  String unitLabel(String unit) {
    final key = 'insights.unit.$unit';
    if (_labels.containsKey(key)) return text(key);
    return unit;
  }

  /// Localized display-state label.
  String stateLabel(AnalyticsDisplayState state) => switch (state) {
    AnalyticsDisplayState.ready => text('insights.state.ready'),
    AnalyticsDisplayState.insufficientData => text(
      'insights.state.insufficient',
    ),
    AnalyticsDisplayState.noBaseline => text('insights.state.noBaseline'),
    AnalyticsDisplayState.empty => text('insights.state.empty'),
  };

  /// Localized observed direction label (never framed as good/bad).
  String directionLabel(AnalyticsDirection direction) => switch (direction) {
    AnalyticsDirection.up => text('insights.direction.up'),
    AnalyticsDirection.down => text('insights.direction.down'),
    AnalyticsDirection.stable => text('insights.direction.stable'),
  };

  /// Localized coverage status label.
  String coverageStatusLabel(AnalyticsCoverageStatus status) =>
      switch (status) {
        AnalyticsCoverageStatus.complete => text(
          'insights.coverage.status.complete',
        ),
        AnalyticsCoverageStatus.partial => text(
          'insights.coverage.status.partial',
        ),
        AnalyticsCoverageStatus.insufficient => text(
          'insights.coverage.status.insufficient',
        ),
        AnalyticsCoverageStatus.empty => text('insights.coverage.status.empty'),
        AnalyticsCoverageStatus.notApplicable => text(
          'insights.coverage.status.not_applicable',
        ),
      };

  /// Localized action-reference type label.
  String actionTypeLabel(AnalyticsRefType type) => switch (type) {
    AnalyticsRefType.workoutSession => text('insights.action.workout_session'),
    AnalyticsRefType.workoutSet => text('insights.action.workout_set'),
    AnalyticsRefType.meal => text('insights.action.meal'),
    AnalyticsRefType.sleep => text('insights.action.sleep'),
    AnalyticsRefType.water => text('insights.action.water'),
    AnalyticsRefType.goal => text('insights.action.goal'),
    AnalyticsRefType.zenTransaction => text('insights.action.zen_transaction'),
    AnalyticsRefType.usageEvent => text('insights.action.usage_event'),
  };

  /// Localized action chip/row label with its stable source ID.
  String actionRefLabel(AnalyticsRefType type, int sourceId) =>
      '${actionTypeLabel(type)} #$sourceId';

  /// Localized allowlisted screen label; unknown IDs are returned as-is.
  String screenLabel(String screenId) {
    final key = 'insights.screen.$screenId';
    return _labels.containsKey(key) ? text(key) : screenId;
  }

  /// Localized message for a stable engine reason code.
  String reasonMessage(String? reasonCode) {
    if (reasonCode == null) return text('insights.reason.generic');
    final key = 'insights.reason.$reasonCode';
    return _labels.containsKey(key)
        ? text(key)
        : text('insights.reason.generic');
  }

  /// Localized count of contributing actions.
  String actionCount(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 acción contribuyente'
          : '$count acciones contribuyentes';
    }
    return count == 1 ? '1 contributing action' : '$count contributing actions';
  }

  /// Localized count of local screen-view context refs.
  String contextCount(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 vista de pantalla local'
          : '$count vistas de pantalla locales';
    }
    return count == 1 ? '1 local screen view' : '$count local screen views';
  }

  /// Localized button label to inspect contributing actions.
  String viewContributorsLabel(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? 'Ver 1 acción contribuyente'
          : 'Ver $count acciones contribuyentes';
    }
    return count == 1
        ? 'View 1 contributing action'
        : 'View $count contributing actions';
  }

  /// Localized note when the engine capped the action-reference list.
  String cappedContributors(int shown, int total) {
    if (usesCommaDecimal) {
      return 'Se muestran las primeras $shown de $total acciones '
          'contribuyentes.';
    }
    return 'Showing the first $shown of $total contributing actions.';
  }

  /// Localized note when attached action rows were deleted/unavailable.
  String missingContributors(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 acción de origen adjunta ya no está disponible.'
          : '$count acciones de origen adjuntas ya no están disponibles.';
    }
    return count == 1
        ? '1 attached source action is no longer available.'
        : '$count attached source actions are no longer available.';
  }

  /// Localized note when attached local context rows are unavailable.
  String missingContext(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 vista de pantalla local adjunta ya no está disponible.'
          : '$count vistas de pantalla locales adjuntas ya no están '
                'disponibles.';
    }
    return count == 1
        ? '1 attached local screen view is no longer available.'
        : '$count attached local screen views are no longer available.';
  }

  /// Localized note for imported rows excluded from the primary value.
  String importedExcluded(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 fila importada queda excluida de esta observación.'
          : '$count filas importadas quedan excluidas de esta observación.';
    }
    return count == 1
        ? '1 imported row is excluded from this observation.'
        : '$count imported rows are excluded from this observation.';
  }

  /// Localized recap availability line.
  String recapCount(int count) {
    if (usesCommaDecimal) {
      if (count == 0) return 'Aún no hay observaciones listas esta semana.';
      return count == 1
          ? '1 observación lista esta semana.'
          : '$count observaciones listas esta semana.';
    }
    if (count == 0) return 'No ready observations for this week yet.';
    return count == 1
        ? '1 ready observation for this week.'
        : '$count ready observations for this week.';
  }

  /// Localized date label for a captured local date (no timezone conversion).
  String dateLabel(LocalDate date) => _formatDate(date, usesCommaDecimal);
}

({String metricId, String kind})? _parseCopyKey(String key) {
  final parts = key.split('.');
  if (parts.length != 3 || parts[0] != 'insight') return null;
  final metricId = parts[1];
  final kind = parts[2];
  if (!_metricLabels.containsKey(metricId)) return null;
  if (!_copyKindLabels.containsKey(kind)) return null;
  return (metricId: metricId, kind: kind);
}

const _monthsEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _monthsEs = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String _formatDate(LocalDate date, bool spanish) {
  final index = date.month - 1;
  final month = index >= 0 && index < 12
      ? (spanish ? _monthsEs[index] : _monthsEn[index])
      : '${date.month}';
  return spanish
      ? '${date.day} $month ${date.year}'
      : '$month ${date.day}, ${date.year}';
}

const _metricLabels = <String, Map<String, String>>{
  'M-WRK-01': {'en': 'Strength sessions', 'es': 'Sesiones de fuerza'},
  'M-WRK-02': {'en': 'Cardio minutes', 'es': 'Minutos de cardio'},
  'M-WRK-03': {
    'en': 'Muscle-group coverage',
    'es': 'Cobertura de grupos musculares',
  },
  'M-WRK-04': {
    'en': 'Strength training volume',
    'es': 'Volumen de entrenamiento de fuerza',
  },
  'M-SLP-01': {
    'en': 'Nights inside target range',
    'es': 'Noches dentro del rango objetivo',
  },
  'M-SLP-02': {
    'en': 'Average recovery score',
    'es': 'Puntuación media de recuperación',
  },
  'M-NUT-01': {
    'en': 'Meal color diversity',
    'es': 'Diversidad de colores en comidas',
  },
  'M-NUT-02': {'en': 'Meals with 3+ colors', 'es': 'Comidas con 3+ colores'},
  'M-NUT-03': {
    'en': 'Ultra-processed share',
    'es': 'Proporción de ultraprocesados',
  },
  'M-NUT-04a': {'en': 'Fiber richness', 'es': 'Riqueza en fibra'},
  'M-NUT-04b': {
    'en': 'Protein-source quality',
    'es': 'Calidad de la fuente de proteína',
  },
  'M-NUT-04c': {'en': 'Water content', 'es': 'Contenido de agua'},
  'M-HYD-01': {
    'en': 'Hydration target days',
    'es': 'Días de objetivo de hidratación',
  },
  'M-ECO-01': {'en': 'Zen Coin balance', 'es': 'Saldo de monedas Zen'},
  'M-ECO-02': {'en': 'Workout streak', 'es': 'Racha de entrenamiento'},
  'M-GOAL-01': {'en': 'Goal progress', 'es': 'Progreso del objetivo'},
  'M-AV-01': {
    'en': 'Avatar and Zen Stability',
    'es': 'Avatar y estabilidad Zen',
  },
  'M-COV-01': {'en': 'Data coverage', 'es': 'Cobertura de datos'},
};

const _copyKindLabels = <String, Map<String, String>>{
  'vs_previous': {
    'en': 'current window compared with the previous equal-length window',
    'es': 'ventana actual frente a la ventana anterior equivalente',
  },
  'current': {'en': 'current window', 'es': 'ventana actual'},
  'insufficient_data': {
    'en': 'not enough data in this window',
    'es': 'sin datos suficientes en esta ventana',
  },
  'no_baseline': {
    'en': 'current window; no baseline yet',
    'es': 'ventana actual; aún no hay línea base',
  },
  'empty': {
    'en': 'nothing logged in this window',
    'es': 'sin registros en esta ventana',
  },
};

const _labels = <String, Map<String, String>>{
  // Section and shared chrome.
  'insights.section.title': {'en': 'Insights', 'es': 'Observaciones'},
  'insights.section.subtitle': {
    'en':
        'Local observations from your own logs and the analytics engine. '
        'Nothing leaves this device.',
    'es':
        'Observaciones locales de tus propios registros y del motor de '
        'analítica. Nada sale de este dispositivo.',
  },
  'insights.recap.title': {'en': 'Weekly recap', 'es': 'Resumen semanal'},
  'insights.recap.subtitle': {
    'en':
        'Up to three ready observations for the current local week, in a '
        'fixed order. Missing data is never shown as zero.',
    'es':
        'Hasta tres observaciones listas para la semana local actual, en un '
        'orden fijo. Los datos faltantes nunca se muestran como cero.',
  },
  'insights.recap.emptyTitle': {
    'en': 'No ready observations yet',
    'es': 'Aún no hay observaciones listas',
  },
  'insights.recap.emptyMessage': {
    'en':
        'A recap appears when at least one metric has enough coverage for the '
        'current week and a valid baseline. Nothing is added to fill the '
        'space.',
    'es':
        'El resumen aparece cuando al menos una métrica tiene cobertura '
        'suficiente para la semana actual y una línea base válida. No se '
        'añade nada para llenar el espacio.',
  },
  'insights.loading': {
    'en': 'Loading local insights…',
    'es': 'Cargando observaciones locales…',
  },
  'insights.error.title': {
    'en': 'Insights could not be loaded',
    'es': 'No se pudieron cargar las observaciones',
  },
  'insights.error.message': {
    'en': 'The local analytics data could not be read. Try again.',
    'es':
        'No se pudieron leer los datos locales de analítica. Inténtalo de '
        'nuevo.',
  },
  'insights.retry': {'en': 'Retry', 'es': 'Reintentar'},
  'insights.partial': {'en': 'Partial period', 'es': 'Periodo parcial'},
  'insights.current': {'en': 'Current', 'es': 'Actual'},
  'insights.previous': {'en': 'Previous', 'es': 'Anterior'},
  'insights.target': {'en': 'Target', 'es': 'Objetivo'},
  'insights.coverage': {'en': 'Coverage', 'es': 'Cobertura'},
  'insights.window': {'en': 'Window', 'es': 'Ventana'},
  'insights.baseline': {'en': 'Baseline', 'es': 'Línea base'},
  'insights.baselineWindow': {
    'en': 'Baseline window',
    'es': 'Ventana de línea base',
  },
  'insights.metric': {'en': 'Metric', 'es': 'Métrica'},
  'insights.details': {
    'en': 'How this was calculated',
    'es': 'Cómo se calculó',
  },
  'insights.close': {'en': 'Close', 'es': 'Cerrar'},
  'insights.methodNote': {
    'en':
        'Calculated locally from your logged actions using the approved '
        'analytics metric definitions. Missing data is not treated as zero, '
        'and no population comparison is used.',
    'es':
        'Se calcula localmente a partir de tus acciones registradas con las '
        'definiciones aprobadas de métricas analíticas. Los datos faltantes '
        'no se tratan como cero y no se usa comparación poblacional.',
  },
  'insights.state.ready': {'en': 'Ready', 'es': 'Listo'},
  'insights.state.insufficient': {
    'en': 'Not enough data',
    'es': 'Sin datos suficientes',
  },
  'insights.state.noBaseline': {
    'en': 'No baseline yet',
    'es': 'Aún no hay línea base',
  },
  'insights.state.empty': {
    'en': 'Nothing logged in this window',
    'es': 'Sin registros en esta ventana',
  },
  'insights.state.unknown': {'en': 'Unknown', 'es': 'Desconocido'},
  'insights.empty.message': {
    'en':
        'Nothing is shown as zero. Log an entry to see this observation in '
        'a later window.',
    'es':
        'Nada se muestra como cero. Registra una entrada para ver esta '
        'observación en una ventana posterior.',
  },
  'insights.insufficient.message': {
    'en':
        'Not enough coverage for a comparison yet. The current window is not '
        'shown as a trend.',
    'es':
        'Aún no hay cobertura suficiente para una comparación. La ventana '
        'actual no se muestra como tendencia.',
  },
  'insights.noBaseline.message': {
    'en': 'The current window is reportable, but there is no baseline yet.',
    'es': 'La ventana actual es reportable, pero aún no hay línea base.',
  },
  'insights.direction.up': {'en': 'Up', 'es': 'Sube'},
  'insights.direction.down': {'en': 'Down', 'es': 'Baja'},
  'insights.direction.stable': {'en': 'Steady', 'es': 'Estable'},
  'insights.coverage.status.complete': {'en': 'Complete', 'es': 'Completa'},
  'insights.coverage.status.partial': {'en': 'Partial', 'es': 'Parcial'},
  'insights.coverage.status.insufficient': {
    'en': 'Insufficient',
    'es': 'Insuficiente',
  },
  'insights.coverage.status.empty': {'en': 'No entries', 'es': 'Sin registros'},
  'insights.coverage.status.not_applicable': {
    'en': 'Not applicable',
    'es': 'No aplica',
  },
  'insights.coverage.calendarUnit': {'en': 'days', 'es': 'días'},
  'insights.coverage.recordsUnit': {'en': 'records', 'es': 'registros'},
  'insights.grain.day': {'en': 'day', 'es': 'día'},
  'insights.grain.rolling7': {'en': '7-day', 'es': '7 días'},
  'insights.grain.week': {'en': 'week', 'es': 'semana'},
  'insights.grain.month': {'en': 'month', 'es': 'mes'},
  'insights.grain.goalPeriod': {
    'en': 'goal period',
    'es': 'periodo del objetivo',
  },

  // Contributing actions and source context.
  'insights.contributors.title': {
    'en': 'Contributing actions',
    'es': 'Acciones contribuyentes',
  },
  'insights.contributors.subtitle': {
    'en':
        'Source actions attached by the analytics engine. Tap an action to '
        'inspect its local source summary.',
    'es':
        'Acciones de origen adjuntas por el motor de analítica. Toca una '
        'acción para ver su resumen local de origen.',
  },
  'insights.contributors.empty': {
    'en': 'No contributing source actions are attached to this observation.',
    'es':
        'No hay acciones de origen contribuyentes adjuntas a esta '
        'observación.',
  },
  'insights.contributors.loading': {
    'en': 'Loading contributing actions…',
    'es': 'Cargando acciones contribuyentes…',
  },
  'insights.contributors.error': {
    'en': 'Contributing actions could not be loaded.',
    'es': 'No se pudieron cargar las acciones contribuyentes.',
  },
  'insights.contributors.selected': {'en': 'Selected', 'es': 'Seleccionada'},
  'insights.context.title': {
    'en': 'Local usage context',
    'es': 'Contexto de uso local',
  },
  'insights.context.subtitle': {
    'en':
        'Screen-view context only, shown while your opt-in is on. It is '
        'never used as evidence for a metric.',
    'es':
        'Solo contexto de vistas de pantalla, mostrado mientras tu '
        'consentimiento está activo. Nunca se usa como evidencia de una '
        'métrica.',
  },
  'insights.context.consentOff': {
    'en': 'Local usage context is off. No screen views are included.',
    'es':
        'El contexto de uso local está desactivado. No se incluyen vistas '
        'de pantalla.',
  },
  'insights.context.empty': {
    'en': 'No screen views were recorded in this window.',
    'es': 'No se registraron vistas de pantalla en esta ventana.',
  },
  'insights.context.note': {
    'en': 'Screen ID and local date only; no notes, inputs, or content.',
    'es':
        'Solo identificador de pantalla y fecha local; sin notas, entradas '
        'ni contenido.',
  },
  'insights.context.loading': {
    'en': 'Loading local usage context…',
    'es': 'Cargando contexto de uso local…',
  },
  'insights.context.view': {
    'en': 'View local usage context',
    'es': 'Ver contexto de uso local',
  },
  'insights.about.title': {
    'en': 'Observation details',
    'es': 'Detalles de la observación',
  },
  'insights.about.metricId': {'en': 'Metric ID', 'es': 'ID de métrica'},
  'insights.about.window': {'en': 'Window', 'es': 'Ventana'},
  'insights.about.coverage': {'en': 'Coverage', 'es': 'Cobertura'},
  'insights.about.actions': {
    'en': 'Contributing actions',
    'es': 'Acciones contribuyentes',
  },
  'insights.about.context': {
    'en': 'Local usage context',
    'es': 'Contexto de uso local',
  },
  'insights.about.copyKey': {
    'en': 'Localization key',
    'es': 'Clave de localización',
  },

  // Stable action-ref types.
  'insights.action.workout_session': {
    'en': 'Workout session',
    'es': 'Sesión de entrenamiento',
  },
  'insights.action.workout_set': {
    'en': 'Workout set',
    'es': 'Serie de entrenamiento',
  },
  'insights.action.meal': {'en': 'Meal', 'es': 'Comida'},
  'insights.action.sleep': {'en': 'Sleep night', 'es': 'Noche de sueño'},
  'insights.action.water': {'en': 'Water log', 'es': 'Registro de agua'},
  'insights.action.goal': {'en': 'Goal', 'es': 'Objetivo'},
  'insights.action.zen_transaction': {
    'en': 'Zen Coin entry',
    'es': 'Movimiento de monedas Zen',
  },
  'insights.action.usage_event': {
    'en': 'Screen view',
    'es': 'Vista de pantalla',
  },

  // Allowlisted D-24 local screen IDs.
  'insights.screen.home': {'en': 'Home', 'es': 'Inicio'},
  'insights.screen.training': {'en': 'Training', 'es': 'Entrenamiento'},
  'insights.screen.nutrition': {'en': 'Nutrition', 'es': 'Nutrición'},
  'insights.screen.wellbeing': {'en': 'Wellbeing', 'es': 'Bienestar'},
  'insights.screen.profile': {'en': 'Profile', 'es': 'Perfil'},

  // Neutral reason messages.
  'insights.reason.no_target': {
    'en': 'This metric needs a personal target.',
    'es': 'Esta métrica necesita un objetivo personal.',
  },
  'insights.reason.no_goal': {
    'en': 'No active goal yet.',
    'es': 'Aún no hay un objetivo activo.',
  },
  'insights.reason.invalid_goal': {
    'en': 'No valid active goal is available.',
    'es': 'No hay un objetivo activo válido.',
  },
  'insights.reason.no_loaded_sets': {
    'en': 'No load-bearing sets were logged in this window.',
    'es': 'No se registraron series con carga en esta ventana.',
  },
  'insights.reason.no_color_tags': {
    'en': 'No color-tagged meals were logged in this window.',
    'es': 'No se registraron comidas con colores en esta ventana.',
  },
  'insights.reason.no_ratings': {
    'en': 'No rated meals were logged in this window.',
    'es': 'No se registraron comidas valoradas en esta ventana.',
  },
  'insights.reason.no_avatar_state': {
    'en': 'No avatar state is available yet.',
    'es': 'Aún no hay estado del avatar disponible.',
  },
  'insights.reason.incomplete_dimensions': {
    'en': 'Some avatar dimensions are not available yet.',
    'es': 'Algunas dimensiones del avatar aún no están disponibles.',
  },
  'insights.reason.source_unreadable': {
    'en': 'Local source data could not be read.',
    'es': 'No se pudieron leer los datos locales de origen.',
  },
  'insights.reason.partial_source_repair': {
    'en': 'Local source data is being repaired.',
    'es': 'Los datos locales de origen se están reparando.',
  },
  'insights.reason.generic': {
    'en': 'Not enough data is available for this observation yet.',
    'es': 'Aún no hay suficientes datos para esta observación.',
  },

  // Unit tokens (P2.10 registry units plus target units).
  'insights.unit.sessions': {'en': 'sessions', 'es': 'sesiones'},
  'insights.unit.minutes': {'en': 'minutes', 'es': 'minutos'},
  'insights.unit.cups': {'en': 'cups', 'es': 'tazas'},
  'insights.unit.groups': {'en': 'groups', 'es': 'grupos'},
  'insights.unit.kg': {'en': 'kg', 'es': 'kg'},
  'insights.unit.nights': {'en': 'nights', 'es': 'noches'},
  'insights.unit.domain_points': {'en': 'points', 'es': 'puntos'},
  'insights.unit.colors_per_meal': {
    'en': 'colors per meal',
    'es': 'colores por comida',
  },
  'insights.unit.meals': {'en': 'meals', 'es': 'comidas'},
  'insights.unit.ratio': {'en': 'ratio', 'es': 'proporción'},
  'insights.unit.ordinal_average': {'en': 'level', 'es': 'nivel'},
  'insights.unit.days': {'en': 'days', 'es': 'días'},
  'insights.unit.coins': {'en': 'Zen Coins', 'es': 'Monedas Zen'},
  'insights.unit.goal_units': {
    'en': 'goal units',
    'es': 'unidades del objetivo',
  },
};

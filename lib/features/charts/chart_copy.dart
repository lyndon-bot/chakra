/// EN/ES copy for the P2.7 chart module.
///
/// Chart labels are local UI copy resolved with the shared fallback rules
/// (requested locale, then EN). Metric/canonical content comes from the P2.10
/// registry and taxonomy catalog; this table only holds chart chrome and
/// neutral state wording. No calorie, body-weight, causal, or medical copy is
/// defined here.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/localized_labels.dart';
import 'chart_data.dart';

/// Resolves localized chart labels for [locale].
final class ChartCopy {
  /// Creates copy for [locale] (for example `en`, `es`, or `es-MX`).
  const ChartCopy(this.locale);

  /// Requested locale token.
  final String locale;

  /// Stable UI copy keys available for localization audits.
  static Iterable<String> get localizationKeys => _labels.keys;

  /// Resolves [key] with EN fallback; missing keys return the key itself.
  LocalizedValue resolve(String key) {
    final labels = _labels[key];
    if (labels == null) {
      return LocalizedValue(
        key: key,
        text: key,
        locale: locale,
        usedFallback: false,
      );
    }
    final resolved = LocalizedLabels.resolve(
      key: key,
      labels: labels,
      locale: locale,
    );
    if (resolved != null) return resolved;
    final fallback = labels[kDefaultLocale] ?? key;
    return LocalizedValue(
      key: key,
      text: fallback,
      locale: kDefaultLocale,
      usedFallback: true,
    );
  }

  /// Resolved text for [key].
  String text(String key) => resolve(key).text;

  /// Whether this locale uses a comma decimal separator.
  bool get usesCommaDecimal => locale.trim().toLowerCase().startsWith('es');

  /// Localized metric label from the P2.10 registry ID.
  String metricLabel(String metricId) {
    final key = 'charts.metric.$metricId';
    if (_labels.containsKey(key)) return text(key);
    return AnalyticsMetricRegistry.byId[metricId]?.name ?? metricId;
  }

  /// Localized grain label.
  String grainLabel(AnalyticsGrain grain) => switch (grain) {
    AnalyticsGrain.day => text('charts.grain.day'),
    AnalyticsGrain.rolling7 => text('charts.grain.rolling7'),
    AnalyticsGrain.week => text('charts.grain.week'),
    AnalyticsGrain.month => text('charts.grain.month'),
    AnalyticsGrain.goalPeriod => text('charts.grain.goalPeriod'),
  };

  /// Localized unit label; unknown tokens are returned as-is.
  String unitLabel(String unit) {
    final key = 'charts.unit.$unit';
    if (_labels.containsKey(key)) return text(key);
    return unit;
  }

  /// Localized display-state label.
  String stateLabel(AnalyticsDisplayState state) => switch (state) {
    AnalyticsDisplayState.ready => text('charts.state.ready'),
    AnalyticsDisplayState.insufficientData => text('charts.state.insufficient'),
    AnalyticsDisplayState.noBaseline => text('charts.state.noBaseline'),
    AnalyticsDisplayState.empty => text('charts.state.empty'),
  };

  /// Localized heatmap group-state label.
  String heatmapStateLabel(MuscleHeatmapGroupState state) => switch (state) {
    MuscleHeatmapGroupState.target => text('charts.heatmap.state.target'),
    MuscleHeatmapGroupState.supporting => text(
      'charts.heatmap.state.supporting',
    ),
    MuscleHeatmapGroupState.notLogged => text(
      'charts.heatmap.state.not_logged',
    ),
    MuscleHeatmapGroupState.unknown => text('charts.heatmap.state.unknown'),
  };

  /// Localized direction label (never framed as good/bad).
  String directionLabel(AnalyticsDirection direction) => switch (direction) {
    AnalyticsDirection.up => text('charts.direction.up'),
    AnalyticsDirection.down => text('charts.direction.down'),
    AnalyticsDirection.stable => text('charts.direction.stable'),
  };

  /// Localized coverage status label.
  String coverageStatusLabel(
    AnalyticsCoverageStatus status,
  ) => switch (status) {
    AnalyticsCoverageStatus.complete => text('charts.coverage.status.complete'),
    AnalyticsCoverageStatus.partial => text('charts.coverage.status.partial'),
    AnalyticsCoverageStatus.insufficient => text(
      'charts.coverage.status.insufficient',
    ),
    AnalyticsCoverageStatus.empty => text('charts.coverage.status.empty'),
    AnalyticsCoverageStatus.notApplicable => text(
      'charts.coverage.status.not_applicable',
    ),
  };

  /// Localized full radar dimension label.
  String radarDimensionLabel(String key) => text('charts.radar.dimension.$key');

  /// Localized short radar axis label.
  String radarShortLabel(String key) => text('charts.radar.short.$key');

  /// Localized message for a metric/source reason code.
  String reasonMessage(String? reasonCode) {
    if (reasonCode == null) return text('charts.reason.generic');
    final key = 'charts.reason.$reasonCode';
    return _labels.containsKey(key) ? text(key) : text('charts.reason.generic');
  }

  /// Localized note for completed sets without a canonical mapping.
  String heatmapUnresolved(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 serie completada no se pudo asignar a un grupo muscular canónico.'
          : '$count series completadas no se pudieron asignar a un grupo '
                'muscular canónico.';
    }
    return count == 1
        ? '1 completed set could not be mapped to a canonical muscle group.'
        : '$count completed sets could not be mapped to a canonical muscle '
              'group.';
  }

  /// Localized note for imported rows excluded from the primary value.
  String importedExcluded(int count) {
    if (usesCommaDecimal) {
      return count == 1
          ? '1 fila importada queda excluida de esta gráfica.'
          : '$count filas importadas quedan excluidas de esta gráfica.';
    }
    return count == 1
        ? '1 imported row is excluded from this chart.'
        : '$count imported rows are excluded from this chart.';
  }
}

const _labels = <String, Map<String, String>>{
  // Section and shared chrome.
  'charts.section.title': {
    'en': 'Progress charts',
    'es': 'Gráficas de progreso',
  },
  'charts.section.subtitle': {
    'en':
        'Local views of approved analytics metrics. Nothing leaves this device.',
    'es':
        'Vistas locales de métricas analíticas aprobadas. Nada sale de este '
        'dispositivo.',
  },
  'charts.loading': {
    'en': 'Loading local charts…',
    'es': 'Cargando gráficas locales…',
  },
  'charts.error.title': {
    'en': 'Charts could not be loaded',
    'es': 'No se pudieron cargar las gráficas',
  },
  'charts.error.message': {
    'en': 'The local chart data could not be read. Try again.',
    'es':
        'No se pudieron leer los datos locales de las gráficas. Inténtalo '
        'de nuevo.',
  },
  'charts.retry': {'en': 'Retry', 'es': 'Reintentar'},
  'charts.metric': {'en': 'Metric', 'es': 'Métrica'},
  'charts.window': {'en': 'Window', 'es': 'Ventana'},
  'charts.value': {'en': 'Value', 'es': 'Valor'},
  'charts.current': {'en': 'Current', 'es': 'Actual'},
  'charts.previous': {'en': 'Previous', 'es': 'Anterior'},
  'charts.currentWindow': {'en': 'Current window', 'es': 'Ventana actual'},
  'charts.previousWindow': {'en': 'Previous window', 'es': 'Ventana anterior'},
  'charts.target': {'en': 'Target', 'es': 'Objetivo'},
  'charts.coverage': {'en': 'Coverage', 'es': 'Cobertura'},
  'charts.partial': {'en': 'Partial period', 'es': 'Periodo parcial'},
  'charts.vsPrevious': {
    'en': 'vs previous equal-length period',
    'es': 'frente al periodo anterior equivalente',
  },
  'charts.direction.up': {'en': 'Up', 'es': 'Sube'},
  'charts.direction.down': {'en': 'Down', 'es': 'Baja'},
  'charts.direction.stable': {'en': 'Steady', 'es': 'Estable'},
  'charts.state.ready': {'en': 'Ready', 'es': 'Listo'},
  'charts.state.insufficient': {
    'en': 'Not enough data',
    'es': 'Sin datos suficientes',
  },
  'charts.state.noBaseline': {
    'en': 'No baseline yet',
    'es': 'Aún no hay línea base',
  },
  'charts.state.empty': {
    'en': 'Nothing logged in this window',
    'es': 'Sin registros en esta ventana',
  },
  'charts.state.unknown': {'en': 'Unknown', 'es': 'Desconocido'},
  'charts.coverage.status.complete': {'en': 'Complete', 'es': 'Completa'},
  'charts.coverage.status.partial': {'en': 'Partial', 'es': 'Parcial'},
  'charts.coverage.status.insufficient': {
    'en': 'Insufficient',
    'es': 'Insuficiente',
  },
  'charts.coverage.status.empty': {'en': 'No entries', 'es': 'Sin registros'},
  'charts.coverage.status.not_applicable': {
    'en': 'Not applicable',
    'es': 'No aplica',
  },
  'charts.coverage.calendarUnit': {'en': 'days', 'es': 'días'},
  'charts.coverage.recordsUnit': {'en': 'records', 'es': 'registros'},
  'charts.grain.day': {'en': 'day', 'es': 'día'},
  'charts.grain.rolling7': {'en': '7-day', 'es': '7 días'},
  'charts.grain.week': {'en': 'week', 'es': 'semana'},
  'charts.grain.month': {'en': 'month', 'es': 'mes'},
  'charts.grain.goalPeriod': {
    'en': 'goal period',
    'es': 'periodo del objetivo',
  },

  // Muscle heatmap.
  'charts.heatmap.title': {
    'en': 'Muscle heatmap',
    'es': 'Mapa de calor muscular',
  },
  'charts.heatmap.description': {
    'en':
        'Completed strength sets in this window, grouped by canonical body '
        'area. It is not a measure of muscle size, recovery, or effort.',
    'es':
        'Series de fuerza completadas en esta ventana, agrupadas por área '
        'corporal canónica. No mide el tamaño del músculo, la recuperación ni '
        'el esfuerzo.',
  },
  'charts.heatmap.emptyTitle': {
    'en': 'No strength sets logged',
    'es': 'Sin series de fuerza registradas',
  },
  'charts.heatmap.emptyMessage': {
    'en':
        'Nothing is shown as zero. Log a completed strength set to see muscle '
        'groups here.',
    'es':
        'Nada se muestra como cero. Registra una serie de fuerza completada '
        'para ver grupos musculares aquí.',
  },
  'charts.heatmap.insufficientTitle': {
    'en': 'Not enough data yet',
    'es': 'Aún faltan datos',
  },
  'charts.heatmap.insufficientMessage': {
    'en':
        'Not enough completed strength sets for a full picture. Groups already '
        'logged are shown.',
    'es':
        'No hay suficientes series de fuerza completadas para una vista '
        'completa. Se muestran los grupos ya registrados.',
  },
  'charts.heatmap.unavailableTitle': {
    'en': 'Muscle data unavailable',
    'es': 'Datos musculares no disponibles',
  },
  'charts.heatmap.unavailableMessage': {
    'en': 'Local strength data could not be read.',
    'es': 'No se pudieron leer los datos locales de fuerza.',
  },
  'charts.heatmap.legendTitle': {'en': 'Legend', 'es': 'Leyenda'},
  'charts.heatmap.state.target': {'en': 'Target group', 'es': 'Grupo objetivo'},
  'charts.heatmap.state.supporting': {
    'en': 'Supporting group',
    'es': 'Grupo de apoyo',
  },
  'charts.heatmap.state.not_logged': {
    'en': 'Not in logged sets',
    'es': 'No está en las series registradas',
  },
  'charts.heatmap.state.unknown': {
    'en': 'Not enough data',
    'es': 'Sin datos suficientes',
  },

  // Four-dimension radar.
  'charts.radar.title': {
    'en': 'Four-dimension balance',
    'es': 'Equilibrio de cuatro dimensiones',
  },
  'charts.radar.description': {
    'en':
        'Avatar dimensions from the current state, each scored from 0 to 100. '
        'Unknown dimensions are not drawn as zero.',
    'es':
        'Dimensiones del avatar desde el estado actual, cada una puntuada de 0 '
        'a 100. Las dimensiones desconocidas no se dibujan como cero.',
  },
  'charts.radar.unknownTitle': {
    'en': 'Radar not available',
    'es': 'Radar no disponible',
  },
  'charts.radar.unknownMessage': {
    'en':
        'At least one dimension is not available yet. Known values are listed '
        'below.',
    'es':
        'Al menos una dimensión aún no está disponible. Los valores conocidos '
        'se muestran abajo.',
  },
  'charts.radar.unknownValue': {
    'en': 'Not enough data',
    'es': 'Sin datos suficientes',
  },
  'charts.radar.scale': {'en': 'Scores 0–100', 'es': 'Puntuación de 0 a 100'},
  'charts.radar.zenStability': {'en': 'Zen Stability', 'es': 'Estabilidad Zen'},
  'charts.radar.dimension.muscle_definition': {
    'en': 'Muscle Definition',
    'es': 'Definición muscular',
  },
  'charts.radar.dimension.posture_lightness': {
    'en': 'Posture Lightness',
    'es': 'Ligereza postural',
  },
  'charts.radar.dimension.coat_luster': {
    'en': 'Coat Luster',
    'es': 'Brillo del pelaje',
  },
  'charts.radar.dimension.mental_vitality': {
    'en': 'Mental Vitality',
    'es': 'Vitalidad mental',
  },
  'charts.radar.short.muscle_definition': {'en': 'Muscle', 'es': 'Músculo'},
  'charts.radar.short.posture_lightness': {'en': 'Posture', 'es': 'Postura'},
  'charts.radar.short.coat_luster': {'en': 'Coat', 'es': 'Pelaje'},
  'charts.radar.short.mental_vitality': {'en': 'Mind', 'es': 'Mente'},

  // Trend line and comparison bar.
  'charts.trend.description': {
    'en':
        'Each point is one completed or partial window from the local '
        'analytics engine. Gaps mean not enough data.',
    'es':
        'Cada punto es una ventana completa o parcial del motor local de '
        'analítica. Los huecos indican datos insuficientes.',
  },
  'charts.trend.noLineTitle': {
    'en': 'No trend yet',
    'es': 'Aún no hay tendencia',
  },
  'charts.trend.noLineMessage': {
    'en':
        'At least two windows with a reported value are needed to draw the '
        'line.',
    'es':
        'Se necesitan al menos dos ventanas con un valor reportado para dibujar '
        'la línea.',
  },
  'charts.trend.singlePoint': {
    'en': 'Only one window has a reported value so far.',
    'es': 'Solo una ventana tiene un valor reportado hasta ahora.',
  },
  'charts.comparison.description': {
    'en':
        'Current window compared with the previous equal-length window. No '
        'population comparison is used.',
    'es':
        'Ventana actual comparada con la ventana anterior de igual duración. No '
        'se usa comparación poblacional.',
  },
  'charts.comparison.noBaseline': {
    'en': 'No baseline yet. Showing the current window only.',
    'es': 'Aún no hay línea base. Se muestra solo la ventana actual.',
  },
  'charts.comparison.emptyTitle': {
    'en': 'Nothing to compare yet',
    'es': 'Aún no hay nada que comparar',
  },
  'charts.comparison.emptyMessage': {
    'en':
        'No reportable value is available for this window. Missing data is '
        'shown as not enough data, never as zero.',
    'es':
        'No hay un valor reportable para esta ventana. Los datos faltantes se '
        'muestran como insuficientes, nunca como cero.',
  },
  'charts.comparison.noCurrentTitle': {
    'en': 'Current value not available',
    'es': 'Valor actual no disponible',
  },

  // Neutral reason messages.
  'charts.reason.no_target': {
    'en': 'This metric needs a personal target.',
    'es': 'Esta métrica necesita un objetivo personal.',
  },
  'charts.reason.no_goal': {
    'en': 'No active goal yet.',
    'es': 'Aún no hay un objetivo activo.',
  },
  'charts.reason.invalid_goal': {
    'en': 'No valid active goal is available.',
    'es': 'No hay un objetivo activo válido.',
  },
  'charts.reason.no_loaded_sets': {
    'en': 'No load-bearing sets were logged in this window.',
    'es': 'No se registraron series con carga en esta ventana.',
  },
  'charts.reason.no_color_tags': {
    'en': 'No color-tagged meals were logged in this window.',
    'es': 'No se registraron comidas con colores en esta ventana.',
  },
  'charts.reason.no_ratings': {
    'en': 'No rated meals were logged in this window.',
    'es': 'No se registraron comidas valoradas en esta ventana.',
  },
  'charts.reason.no_avatar_state': {
    'en': 'No avatar state is available yet.',
    'es': 'Aún no hay estado del avatar disponible.',
  },
  'charts.reason.incomplete_dimensions': {
    'en': 'Some avatar dimensions are not available yet.',
    'es': 'Algunas dimensiones del avatar aún no están disponibles.',
  },
  'charts.reason.source_unreadable': {
    'en': 'Local source data could not be read.',
    'es': 'No se pudieron leer los datos locales de origen.',
  },
  'charts.reason.partial_source_repair': {
    'en': 'Local source data is being repaired.',
    'es': 'Los datos locales de origen se están reparando.',
  },
  'charts.reason.generic': {
    'en': 'Not enough data is available for this chart yet.',
    'es': 'Aún no hay suficientes datos para esta gráfica.',
  },

  // Metric labels (P2.10 registry IDs).
  'charts.metric.M-WRK-01': {
    'en': 'Strength sessions',
    'es': 'Sesiones de fuerza',
  },
  'charts.metric.M-WRK-02': {'en': 'Cardio minutes', 'es': 'Minutos de cardio'},
  'charts.metric.M-WRK-03': {
    'en': 'Muscle-group coverage',
    'es': 'Cobertura de grupos musculares',
  },
  'charts.metric.M-WRK-04': {
    'en': 'Strength training volume',
    'es': 'Volumen de entrenamiento de fuerza',
  },
  'charts.metric.M-SLP-01': {
    'en': 'Sleep nights logged',
    'es': 'Noches de sueño registradas',
  },
  'charts.metric.M-SLP-02': {
    'en': 'Recovery score',
    'es': 'Puntuación de recuperación',
  },
  'charts.metric.M-NUT-01': {
    'en': 'Meal color diversity',
    'es': 'Diversidad de colores en comidas',
  },
  'charts.metric.M-NUT-02': {
    'en': 'Color-rich meals',
    'es': 'Comidas con varios colores',
  },
  'charts.metric.M-NUT-03': {
    'en': 'Ultra-processed share',
    'es': 'Proporción de ultraprocesados',
  },
  'charts.metric.M-NUT-04a': {'en': 'Fiber richness', 'es': 'Riqueza en fibra'},
  'charts.metric.M-NUT-04b': {
    'en': 'Protein-source quality',
    'es': 'Calidad de la fuente de proteína',
  },
  'charts.metric.M-NUT-04c': {'en': 'Water content', 'es': 'Contenido de agua'},
  'charts.metric.M-HYD-01': {
    'en': 'Hydration target days',
    'es': 'Días de objetivo de hidratación',
  },
  'charts.metric.M-ECO-01': {
    'en': 'Zen Coin balance',
    'es': 'Saldo de monedas Zen',
  },
  'charts.metric.M-ECO-02': {
    'en': 'Workout streak',
    'es': 'Racha de entrenamiento',
  },
  'charts.metric.M-GOAL-01': {
    'en': 'Goal progress',
    'es': 'Progreso del objetivo',
  },
  'charts.metric.M-AV-01': {
    'en': 'Avatar and Zen Stability',
    'es': 'Avatar y estabilidad Zen',
  },
  'charts.metric.M-COV-01': {'en': 'Data coverage', 'es': 'Cobertura de datos'},

  // Unit tokens (P2.10 registry units).
  'charts.unit.sessions': {'en': 'sessions', 'es': 'sesiones'},
  'charts.unit.minutes': {'en': 'minutes', 'es': 'minutos'},
  'charts.unit.cups': {'en': 'cups', 'es': 'tazas'},
  'charts.unit.groups': {'en': 'groups', 'es': 'grupos'},
  'charts.unit.kg': {'en': 'kg', 'es': 'kg'},
  'charts.unit.nights': {'en': 'nights', 'es': 'noches'},
  'charts.unit.domain_points': {'en': 'points', 'es': 'puntos'},
  'charts.unit.colors_per_meal': {
    'en': 'colors per meal',
    'es': 'colores por comida',
  },
  'charts.unit.meals': {'en': 'meals', 'es': 'comidas'},
  'charts.unit.ratio': {'en': 'ratio', 'es': 'proporción'},
  'charts.unit.ordinal_average': {'en': 'level', 'es': 'nivel'},
  'charts.unit.days': {'en': 'days', 'es': 'días'},
  'charts.unit.coins': {'en': 'Zen Coins', 'es': 'Monedas Zen'},
};

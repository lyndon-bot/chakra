/// Engine-backed loader for the P2.7 chart dashboard.
///
/// Calls the P2.10 [AnalyticsEngine] for the fixed heatmap/radar metrics and
/// for historical windows by re-anchoring `today` (the engine owns all window,
/// baseline, coverage, and metric math). It never reads source rows directly
/// and never computes a metric.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import 'chart_data.dart';

/// Configuration for the trend/comparison cards of the chart dashboard.
final class ChartsDashboardConfig {
  /// Creates a dashboard configuration.
  const ChartsDashboardConfig({
    this.trendMetricId = 'M-WRK-04',
    this.trendGrain = AnalyticsGrain.week,
    this.trendPoints = 8,
    this.comparisonMetricId = 'M-WRK-04',
    this.comparisonGrain = AnalyticsGrain.month,
  });

  /// Metric ID for the line trend.
  final String trendMetricId;

  /// Grain for each trend point.
  final AnalyticsGrain trendGrain;

  /// Number of trend windows (current plus previous), between 2 and 12.
  final int trendPoints;

  /// Metric ID for the current-vs-baseline bar card.
  final String comparisonMetricId;

  /// Grain for the comparison card.
  final AnalyticsGrain comparisonGrain;

  /// Validates metric IDs/grains and the trend point count.
  ///
  /// Throws [ArgumentError] for unknown metrics, unsupported grains,
  /// `goalPeriod`, M-GOAL-01 trend history (its window is domain-owned), or a
  /// point count outside 2–12.
  void validate() {
    if (trendPoints < 2 || trendPoints > 12) {
      throw ArgumentError.value(
        trendPoints,
        'trendPoints',
        'trendPoints must be between 2 and 12',
      );
    }
    final trendSpec = AnalyticsMetricRegistry.requireMetric(trendMetricId);
    _validateGrain(trendSpec, trendGrain);
    if (trendMetricId == 'M-GOAL-01') {
      throw ArgumentError.value(
        trendMetricId,
        'trendMetricId',
        'M-GOAL-01 uses the active goal period and is not a history series',
      );
    }
    final comparisonSpec = AnalyticsMetricRegistry.requireMetric(
      comparisonMetricId,
    );
    _validateGrain(comparisonSpec, comparisonGrain);
  }

  void _validateGrain(AnalyticsMetricSpec spec, AnalyticsGrain grain) {
    if (grain == AnalyticsGrain.goalPeriod ||
        !spec.supportedGrains.contains(grain)) {
      throw ArgumentError.value(
        grain,
        'grain',
        'Unsupported grain for ${spec.id}',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ChartsDashboardConfig &&
      other.trendMetricId == trendMetricId &&
      other.trendGrain == trendGrain &&
      other.trendPoints == trendPoints &&
      other.comparisonMetricId == comparisonMetricId &&
      other.comparisonGrain == comparisonGrain;

  @override
  int get hashCode => Object.hash(
    trendMetricId,
    trendGrain,
    trendPoints,
    comparisonMetricId,
    comparisonGrain,
  );
}

/// Loads engine outputs and maps them to chart data.
final class ChartsDashboardLoader {
  /// Creates a loader over the P2.10 engine and taxonomy repository.
  ChartsDashboardLoader({
    required this.engine,
    required this.taxonomyRepository,
  });

  /// Read-only analytics engine.
  final AnalyticsEngine engine;

  /// Canonical taxonomy repository for body areas/group labels.
  final ExerciseTaxonomyRepository taxonomyRepository;

  LocalDate _today() =>
      engine.localDayService.localDateAt(engine.localDayService.nowUtc());

  /// Loads the fixed M-WRK-03 rolling-7 muscle heatmap insight.
  Future<AnalyticsInsight> loadMuscleHeatmap({LocalDate? today}) {
    return engine.queryMetric(
      metricId: MuscleHeatmapData.metricIdValue,
      grain: AnalyticsGrain.rolling7,
      today: today,
    );
  }

  /// Loads the fixed M-AV-01 week avatar/radar insight.
  Future<AnalyticsInsight> loadRadar({LocalDate? today}) {
    return engine.queryMetric(
      metricId: DimensionRadarData.metricIdValue,
      grain: AnalyticsGrain.week,
      today: today,
    );
  }

  /// Loads one current insight for the comparison card.
  Future<AnalyticsInsight> loadComparison({
    required String metricId,
    required AnalyticsGrain grain,
    LocalDate? today,
  }) {
    return engine.queryMetric(metricId: metricId, grain: grain, today: today);
  }

  /// Loads [points] contiguous windows for [metricId]/[grain], oldest first.
  ///
  /// The current window is queried at [today]; earlier anchors move to the
  /// civil day before each current window start, so calendar weeks/months are
  /// complete and rolling/day windows are contiguous. Every point is a fresh
  /// engine result (window, baseline, coverage included).
  Future<List<AnalyticsInsight>> loadTrendSeries({
    required String metricId,
    required AnalyticsGrain grain,
    int points = 8,
    LocalDate? today,
  }) async {
    if (points < 1) {
      throw ArgumentError.value(points, 'points', 'must be at least 1');
    }
    final resolvedToday = today ?? _today();
    final current = await engine.queryMetric(
      metricId: metricId,
      grain: grain,
      today: resolvedToday,
    );
    final insights = <AnalyticsInsight>[current];
    var windowStart = current.window.start;
    for (var index = 1; index < points; index++) {
      final anchor = addLocalDays(windowStart, -1);
      final previous = await engine.queryMetric(
        metricId: metricId,
        grain: grain,
        today: anchor,
      );
      insights.insert(0, previous);
      windowStart = previous.window.start;
    }
    return insights;
  }

  /// Loads the complete dashboard data through the P2.10 engine.
  Future<ChartsDashboardData> loadDashboard({
    required String locale,
    ChartsDashboardConfig config = const ChartsDashboardConfig(),
    LocalDate? today,
  }) async {
    config.validate();
    final resolvedToday = today ?? _today();
    final catalog = await taxonomyRepository.readCatalog(locale: locale);
    final heatmapInsight = await loadMuscleHeatmap(today: resolvedToday);
    final radarInsight = await loadRadar(today: resolvedToday);
    final trendInsights = await loadTrendSeries(
      metricId: config.trendMetricId,
      grain: config.trendGrain,
      points: config.trendPoints,
      today: resolvedToday,
    );
    final comparisonInsight = await loadComparison(
      metricId: config.comparisonMetricId,
      grain: config.comparisonGrain,
      today: resolvedToday,
    );
    return ChartsDashboardData(
      heatmap: MuscleHeatmapData.fromInsight(
        insight: heatmapInsight,
        catalog: catalog,
      ),
      radar: DimensionRadarData.fromInsight(radarInsight),
      trend: TrendChartData.fromInsights(trendInsights),
      comparison: ComparisonBarData.fromInsight(comparisonInsight),
    );
  }
}

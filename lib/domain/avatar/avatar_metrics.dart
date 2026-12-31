/// Read boundary between the P2.10 analytics engine and the D-06 avatar
/// domain.
///
/// The avatar domain never computes metric values, windows, coverage gates, or
/// baselines. [AnalyticsEngineAvatarMetricReader] asks the approved P2.10
/// engine for the exact rolling-7 inputs and converts each insight into a
/// small immutable [AvatarMetricReading]. Tests can inject a fake
/// [AvatarMetricReader] without constructing an analytics source.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/local_day.dart';
import 'avatar_types.dart';

/// Read port supplying the D-06 rolling-7 inputs for one local date.
abstract interface class AvatarMetricReader {
  /// Reads the current rolling-7 P2.10 readings as of [asOf].
  Future<AvatarMetricInputs> readRolling7Metrics({required LocalDate asOf});
}

/// Production adapter that queries the approved P2.10 [AnalyticsEngine].
///
/// The engine, its [AnalyticsSourceRepository], local-day service, taxonomy
/// mapping adapter, and recovery source remain owned by their P1.5/P2.10
/// boundaries; this adapter only requests the eight D-06 input metrics with
/// the rolling-7 grain and copies the engine's approved results.
final class AnalyticsEngineAvatarMetricReader implements AvatarMetricReader {
  /// Creates the adapter over [engine].
  const AnalyticsEngineAvatarMetricReader({required this.engine});

  /// Approved P2.10 analytics engine.
  final AnalyticsEngine engine;

  @override
  Future<AvatarMetricInputs> readRolling7Metrics({
    required LocalDate asOf,
  }) async {
    final readings = <String, AvatarMetricReading>{};
    LocalDate? windowStart;
    LocalDate? windowEnd;
    for (final metricId in AvatarMetricIds.inputMetricIds) {
      final insight = await engine.queryMetric(
        metricId: metricId,
        grain: AnalyticsGrain.rolling7,
        today: asOf,
      );
      readings[metricId] = AvatarMetricReading(
        metricId: metricId,
        value: insight.value,
        reportable: _isReportable(insight),
        coverageObserved: insight.coverage.observed,
        coverageExpected: insight.coverage.expected,
        coverageRatio: insight.coverage.ratio,
        coverageStatus: insight.coverage.status.token,
        coverageMinimumMet: insight.coverage.minimumMet,
        reasonCode: insight.reasonCode,
        displayState: insight.displayState.token,
        components: Map.unmodifiable(insight.valueComponents ?? const {}),
        windowStart: insight.window.start,
        windowEnd: insight.window.end,
      );
      windowStart ??= insight.window.start;
      windowEnd ??= insight.window.end;
    }
    return AvatarMetricInputs(
      windowStart: windowStart ?? asOf,
      windowEnd: windowEnd ?? asOf,
      metrics: Map.unmodifiable(readings),
    );
  }

  bool _isReportable(AnalyticsInsight insight) {
    if (insight.value == null) return false;
    if (insight.displayState != AnalyticsDisplayState.ready &&
        insight.displayState != AnalyticsDisplayState.noBaseline) {
      return false;
    }
    if (!insight.coverage.minimumMet) return false;
    return insight.coverage.status != AnalyticsCoverageStatus.insufficient &&
        insight.coverage.status != AnalyticsCoverageStatus.empty;
  }
}

/// Structured analytics value types for the P2.10 local analytics engine.
///
/// Everything here is plain Dart and read-only: the engine returns structured
/// metric/insight objects, never UI prose, network calls, or writes. The
/// object shape follows ANALYTICS.md §6 (schema version 1) with explicit
/// window, baseline, coverage, direction, origin, and provenance fields.
library;

import '../data/repositories/repositories.dart';

/// Schema version of the insight object contract (ANALYTICS.md §6).
const int analyticsInsightSchemaVersion = 1;

/// Maximum number of action references attached to one insight.
const int analyticsActionRefLimit = 50;

/// Maximum number of local-usage context references attached to one insight.
const int analyticsContextRefLimit = 20;

/// Supported local-date window grains (ANALYTICS.md §2.1).
///
/// [goalPeriod] is a registry-only marker for M-GOAL-01's active goal period;
/// a returned window resolves to the goal's actual [day]/[week]/[month] grain.
enum AnalyticsGrain { day, rolling7, week, month, goalPeriod }

/// Stable string tokens for [AnalyticsGrain].
extension AnalyticsGrainToken on AnalyticsGrain {
  /// Contract token (for example `rolling-7`).
  String get token => switch (this) {
    AnalyticsGrain.day => 'day',
    AnalyticsGrain.rolling7 => 'rolling-7',
    AnalyticsGrain.week => 'week',
    AnalyticsGrain.month => 'month',
    AnalyticsGrain.goalPeriod => 'active_goal_period',
  };
}

/// Coverage modes from ANALYTICS.md §4/§5.
enum AnalyticsCoverageMode { calendar, records, authoritative, meta }

/// Stable string tokens for [AnalyticsCoverageMode].
extension AnalyticsCoverageModeToken on AnalyticsCoverageMode {
  /// Contract token.
  String get token => switch (this) {
    AnalyticsCoverageMode.calendar => 'calendar',
    AnalyticsCoverageMode.records => 'records',
    AnalyticsCoverageMode.authoritative => 'authoritative',
    AnalyticsCoverageMode.meta => 'meta',
  };
}

/// Coverage status values (ANALYTICS.md §5.1 table).
enum AnalyticsCoverageStatus {
  complete,
  partial,
  insufficient,
  empty,
  notApplicable,
}

/// Stable string tokens for [AnalyticsCoverageStatus].
extension AnalyticsCoverageStatusToken on AnalyticsCoverageStatus {
  /// Contract token.
  String get token => switch (this) {
    AnalyticsCoverageStatus.complete => 'complete',
    AnalyticsCoverageStatus.partial => 'partial',
    AnalyticsCoverageStatus.insufficient => 'insufficient',
    AnalyticsCoverageStatus.empty => 'empty',
    AnalyticsCoverageStatus.notApplicable => 'not_applicable',
  };
}

/// Insight display states (ANALYTICS.md §5.1).
enum AnalyticsDisplayState { ready, insufficientData, noBaseline, empty }

/// Stable string tokens for [AnalyticsDisplayState].
extension AnalyticsDisplayStateToken on AnalyticsDisplayState {
  /// Contract token.
  String get token => switch (this) {
    AnalyticsDisplayState.ready => 'ready',
    AnalyticsDisplayState.insufficientData => 'insufficient_data',
    AnalyticsDisplayState.noBaseline => 'no_baseline',
    AnalyticsDisplayState.empty => 'empty',
  };
}

/// Observed direction of change; it is not automatically "better".
enum AnalyticsDirection { up, down, stable }

/// Stable string tokens for [AnalyticsDirection].
extension AnalyticsDirectionToken on AnalyticsDirection {
  /// Contract token.
  String get token => switch (this) {
    AnalyticsDirection.up => 'up',
    AnalyticsDirection.down => 'down',
    AnalyticsDirection.stable => 'stable',
  };
}

/// Improvement sign copied from the metric dictionary.
enum AnalyticsImprovementSign { up, down, neutral, towardTarget, domainDefined }

/// Stable string tokens for [AnalyticsImprovementSign].
extension AnalyticsImprovementSignToken on AnalyticsImprovementSign {
  /// Contract token.
  String get token => switch (this) {
    AnalyticsImprovementSign.up => 'up',
    AnalyticsImprovementSign.down => 'down',
    AnalyticsImprovementSign.neutral => 'neutral',
    AnalyticsImprovementSign.towardTarget => 'toward_target',
    AnalyticsImprovementSign.domainDefined => 'domain_defined',
  };
}

/// Target requirement encoded in the metric registry.
enum AnalyticsTargetRequirement { none, sleepRange, waterCups, goalProgress }

/// Which origin's rows form the primary metric value.
///
/// Imported rows are always excluded from the primary value while D-09/F-014
/// import is inactive; they are counted and labelled separately.
const RecordOrigin analyticsPrimaryOrigin = RecordOrigin.manual;

/// Stable reference-type tokens for action/context provenance.
extension AnalyticsRefTypeToken on AnalyticsRefType {
  /// Stable token for `action_refs`.
  String get token => switch (this) {
    AnalyticsRefType.workoutSession => 'workout_session',
    AnalyticsRefType.workoutSet => 'workout_set',
    AnalyticsRefType.meal => 'meal',
    AnalyticsRefType.sleep => 'sleep',
    AnalyticsRefType.water => 'water',
    AnalyticsRefType.goal => 'goal',
    AnalyticsRefType.zenTransaction => 'zen_transaction',
    AnalyticsRefType.usageEvent => 'usage_event',
  };
}

/// JSON form of one action reference.
Map<String, Object?> analyticsActionRefToJson(AnalyticsSourceRef ref) => {
  'type': ref.type.token,
  'id': ref.sourceId,
};

/// A local inclusive-date window (ANALYTICS.md §2.1/§6).
final class AnalyticsWindow {
  /// Creates a window. [timezone] is `'local'` for v1.0.
  const AnalyticsWindow({
    required this.grain,
    required this.start,
    required this.end,
    required this.partial,
    this.timezone = 'local',
  });

  /// Window grain.
  final AnalyticsGrain grain;

  /// Inclusive first local date.
  final LocalDate start;

  /// Inclusive last local date.
  final LocalDate end;

  /// Whether the window ends before its natural calendar period ends.
  final bool partial;

  /// Selected timezone token (`local` for v1.0).
  final String timezone;

  /// Number of inclusive local dates in this window.
  int get dayCount {
    final startUtc = DateTime.utc(start.year, start.month, start.day);
    final endUtc = DateTime.utc(end.year, end.month, end.day);
    return endUtc.difference(startUtc).inDays + 1;
  }

  /// JSON form used in insight objects.
  Map<String, Object?> toJson() => {
    'grain': grain.token,
    'start': start.iso8601,
    'end': end.iso8601,
    'timezone': timezone,
    'partial': partial,
  };
}

/// A personal target carried with the comparison, with its unit and source.
final class AnalyticsTarget {
  /// Creates a target.
  const AnalyticsTarget({
    required this.kind,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.source,
    required this.sourceId,
    required this.metricId,
  });

  /// A single-value target (water cups, active goal target).
  const AnalyticsTarget.value({
    required num this.value,
    required this.unit,
    required this.source,
    required this.sourceId,
    this.metricId,
  }) : kind = 'value',
       min = null,
       max = null;

  /// An inclusive target range (sleep minimum/maximum minutes).
  const AnalyticsTarget.range({
    required num this.min,
    required num this.max,
    required this.unit,
    required this.source,
    required this.sourceId,
    this.metricId,
  }) : kind = 'range',
       value = null;

  /// `value` or `range`.
  final String kind;

  /// Scalar target value, when [kind] is `value`.
  final num? value;

  /// Inclusive lower bound, when [kind] is `range`.
  final num? min;

  /// Inclusive upper bound, when [kind] is `range`.
  final num? max;

  /// Stable unit token for the target value.
  final String unit;

  /// Source label (`profile` or `goal`).
  final String source;

  /// Source row ID (profile or goal ID).
  final int? sourceId;

  /// Metric binding for a goal target, when present.
  final String? metricId;

  /// JSON form.
  Map<String, Object?> toJson() => {
    'kind': kind,
    'value': value,
    'min': min,
    'max': max,
    'unit': unit,
    'source': source,
    'source_id': sourceId,
    'metric_id': metricId,
  };
}

/// A previous equal-length baseline comparison.
final class AnalyticsBaseline {
  /// Creates a baseline.
  const AnalyticsBaseline({
    required this.kind,
    required this.value,
    required this.window,
    required this.target,
  });

  /// Baseline kind; `previous_equal_length` for v1.0.
  final String kind;

  /// Value over the baseline window.
  final num value;

  /// Baseline local-date window.
  final AnalyticsWindow window;

  /// Personal target carried alongside the baseline, when the metric has one.
  final AnalyticsTarget? target;

  /// JSON form.
  Map<String, Object?> toJson() => {
    'kind': kind,
    'value': value,
    'window': window.toJson(),
    'target': target?.toJson(),
  };
}

/// Coverage object included in every insight.
final class AnalyticsCoverage {
  /// Creates a coverage object.
  const AnalyticsCoverage({
    required this.mode,
    required this.observed,
    required this.expected,
    required this.ratio,
    required this.status,
    required this.minimumMet,
  });

  /// Coverage mode.
  final AnalyticsCoverageMode mode;

  /// Observed units/records, or `null` for authoritative/meta coverage.
  final int? observed;

  /// Expected units/records, or `null` for authoritative/meta coverage.
  final int? expected;

  /// Observed/expected ratio, when applicable.
  final double? ratio;

  /// Coverage status.
  final AnalyticsCoverageStatus status;

  /// Whether the metric's current-window coverage gate is met.
  final bool minimumMet;

  /// JSON form.
  Map<String, Object?> toJson() => {
    'mode': mode.token,
    'observed': observed,
    'expected': expected,
    'ratio': ratio,
    'status': status.token,
    'minimum_met': minimumMet,
  };
}

/// One local-only usage context reference (never health-metric evidence).
final class AnalyticsContextRef {
  /// Creates a context reference.
  const AnalyticsContextRef({
    required this.eventId,
    required this.screenId,
    required this.localDate,
  });

  /// Local usage-event row ID.
  final int eventId;

  /// Allowlisted screen ID.
  final String screenId;

  /// Captured local date.
  final LocalDate localDate;

  /// Source reference used for provenance resolution.
  AnalyticsSourceRef get sourceRef =>
      AnalyticsSourceRef(type: AnalyticsRefType.usageEvent, sourceId: eventId);

  /// JSON form matching `context_refs` in ANALYTICS.md §6.
  Map<String, Object?> toJson() => {
    'type': 'screen_view',
    'screen_id': screenId,
    'event_id': eventId,
  };
}

/// Deterministic insight/metric result for one metric and window.
final class AnalyticsInsight {
  /// Creates an insight.
  const AnalyticsInsight({
    required this.schemaVersion,
    required this.insightId,
    required this.metricId,
    required this.window,
    required this.value,
    required this.unit,
    required this.valueComponents,
    required this.baseline,
    required this.target,
    required this.delta,
    required this.deltaPercent,
    required this.direction,
    required this.improvementSign,
    required this.coverage,
    required this.actionRefs,
    required this.actionRefCount,
    required this.contextRefs,
    required this.copyKey,
    required this.displayState,
    required this.reasonCode,
    required this.generatedAt,
    required this.primaryOrigin,
    required this.importedSourceRowCount,
  });

  /// Contract schema version (`1`).
  final int schemaVersion;

  /// Deterministic hash of metric/window/baseline/target coefficients.
  final String insightId;

  /// Metric ID (for example `M-WRK-01`).
  final String metricId;

  /// Current window.
  final AnalyticsWindow window;

  /// Primary scalar value, or `null` when unknown/insufficient/empty.
  final num? value;

  /// Stable unit token.
  final String unit;

  /// Structured components; never prose.
  final Map<String, Object?>? valueComponents;

  /// Previous-equal-length baseline, when reportable.
  final AnalyticsBaseline? baseline;

  /// Current personal target, when present.
  final AnalyticsTarget? target;

  /// `value - baseline.value`, only when ready with a baseline.
  final num? delta;

  /// Percent change vs baseline, only when ready with a non-zero baseline.
  final double? deltaPercent;

  /// Observed direction of change, only when ready with a baseline.
  final AnalyticsDirection? direction;

  /// Per-metric improvement sign.
  final AnalyticsImprovementSign improvementSign;

  /// Coverage summary for the current window.
  final AnalyticsCoverage coverage;

  /// Bounded action references, sorted by source row ID, capped at 50.
  final List<AnalyticsSourceRef> actionRefs;

  /// Complete count of valid contributing action references.
  final int actionRefCount;

  /// Bounded local usage context references, capped at 20.
  final List<AnalyticsContextRef> contextRefs;

  /// Stable localization copy key; no embedded prose.
  final String copyKey;

  /// `ready | insufficient_data | no_baseline | empty`.
  final AnalyticsDisplayState displayState;

  /// Optional stable reason code for a missing prerequisite.
  final String? reasonCode;

  /// Local generation timestamp in UTC from the injected time source.
  final DateTime generatedAt;

  /// Origin of the primary value (`manual` for v1.0).
  final RecordOrigin primaryOrigin;

  /// Imported-origin source rows in scope that were excluded from the primary value.
  final int importedSourceRowCount;

  /// Whether this insight can drive a trend comparison.
  bool get isReady => displayState == AnalyticsDisplayState.ready;

  /// JSON form following ANALYTICS.md §6.
  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'insight_id': insightId,
    'metric_id': metricId,
    'window': window.toJson(),
    'value': value,
    'unit': unit,
    'value_components': valueComponents,
    'baseline': baseline?.toJson(),
    'target': target?.toJson(),
    'delta': delta,
    'delta_percent': deltaPercent,
    'direction': direction?.token,
    'improvement_sign': improvementSign.token,
    'coverage': coverage.toJson(),
    'action_refs': actionRefs.map(analyticsActionRefToJson).toList(),
    'action_ref_count': actionRefCount,
    'context_refs': contextRefs.map((ref) => ref.toJson()).toList(),
    'copy_key': copyKey,
    'display_state': displayState.token,
    'reason_code': reasonCode,
    'generated_at': generatedAt.toUtc().toIso8601String(),
    'origin': primaryOrigin.name,
    'imported_source_row_count': importedSourceRowCount,
  };
}

/// Alias used in prose and tests for one metric result.
typedef AnalyticsMetricResult = AnalyticsInsight;

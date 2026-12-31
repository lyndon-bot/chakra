/// Pure chart data mappings over P2.10 analytics outputs (F-007).
///
/// Charts consume structured [AnalyticsInsight] values and local taxonomy
/// labels. They never recompute metric formulas, coverage, baselines, or
/// domain scores; every value, window, baseline, coverage status, and group
/// classification below is copied or filtered from the engine output.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';

/// Heatmap state of one canonical muscle group in the current window.
enum MuscleHeatmapGroupState {
  /// A target group from the engine's `target_group_ids` component.
  target,

  /// A supporting-only group from `supporting_group_ids`.
  supporting,

  /// A canonical group not present in the logged completed sets.
  notLogged,

  /// No usable group data (empty window, unreadable source, or no resolved
  /// group entries). Rendered without implying "not trained".
  unknown,
}

/// One canonical muscle group mapped for the heatmap.
final class MuscleHeatmapGroupData {
  /// Creates a heatmap group row.
  const MuscleHeatmapGroupData({
    required this.id,
    required this.displayName,
    required this.bodyAreaId,
    required this.bodyAreaLabel,
    required this.state,
  });

  /// Canonical muscle group ID from the P1.12 taxonomy.
  final String id;

  /// Localized group display name resolved through the taxonomy catalog.
  final String displayName;

  /// Canonical body-area ID that owns this group.
  final String bodyAreaId;

  /// Localized body-area label.
  final String bodyAreaLabel;

  /// Heatmap state copied/filtered from the engine components.
  final MuscleHeatmapGroupState state;

  /// Whether the group was hit as a target or supporting group.
  bool get isLogged =>
      state == MuscleHeatmapGroupState.target ||
      state == MuscleHeatmapGroupState.supporting;
}

/// One canonical body area and its groups.
final class MuscleHeatmapAreaData {
  /// Creates a heatmap body-area section.
  const MuscleHeatmapAreaData({
    required this.id,
    required this.label,
    required this.groups,
  });

  /// Canonical body-area ID.
  final String id;

  /// Localized body-area label.
  final String label;

  /// Groups in canonical sort order.
  final List<MuscleHeatmapGroupData> groups;
}

/// Mapping of the P2.10 M-WRK-03 insight to the muscle heatmap.
///
/// The 24 canonical groups and their body areas come from the taxonomy
/// catalog. Group states come from the engine's `target_group_ids`,
/// `supporting_group_ids`, and `group_ids` components; unknown or
/// non-canonical IDs are reported separately rather than invented.
final class MuscleHeatmapData {
  /// Creates heatmap data.
  const MuscleHeatmapData({
    required this.metricId,
    required this.window,
    required this.value,
    required this.unit,
    required this.displayState,
    required this.reasonCode,
    required this.coverage,
    required this.copyKey,
    required this.direction,
    required this.areas,
    required this.targetGroupIds,
    required this.supportingGroupIds,
    required this.unmappedGroupIds,
    required this.hasGroupData,
    required this.unresolvedEntries,
    required this.importedSourceRowCount,
  });

  /// Exact analytics metric ID consumed by the heatmap.
  static const String metricIdValue = 'M-WRK-03';

  /// P2.10 metric ID.
  final String metricId;

  /// Engine window for the heatmap.
  final AnalyticsWindow window;

  /// Engine value (distinct canonical groups), when reportable.
  final num? value;

  /// Engine unit token (`groups`).
  final String unit;

  /// Current display state.
  final AnalyticsDisplayState displayState;

  /// Optional engine reason code.
  final String? reasonCode;

  /// Engine coverage summary.
  final AnalyticsCoverage coverage;

  /// Engine localization copy key.
  final String copyKey;

  /// Observed direction of change, copied from the engine.
  final AnalyticsDirection? direction;

  /// Canonical body areas with groups, in catalog order.
  final List<MuscleHeatmapAreaData> areas;

  /// Target group IDs (catalog order, canonical only).
  final List<String> targetGroupIds;

  /// Supporting-only group IDs (catalog order, canonical only).
  final List<String> supportingGroupIds;

  /// IDs present in insight components that do not resolve to the catalog.
  final List<String> unmappedGroupIds;

  /// Whether the insight carried usable group components.
  final bool hasGroupData;

  /// Completed sets the engine could not map to a canonical group.
  final int? unresolvedEntries;

  /// Imported rows excluded from the primary value by the engine.
  final int importedSourceRowCount;

  /// Whether any group was hit as target or supporting.
  bool get hasResolvedGroups =>
      targetGroupIds.isNotEmpty || supportingGroupIds.isNotEmpty;

  /// All groups across body areas.
  List<MuscleHeatmapGroupData> get groups => [
    for (final area in areas) ...area.groups,
  ];

  /// Whether the heatmap can render group states instead of an empty panel.
  bool get showsGroupGrid => hasGroupData;

  /// Count of canonical groups in the catalog mapping.
  int get canonicalGroupCount =>
      areas.fold(0, (count, area) => count + area.groups.length);

  /// Maps an M-WRK-03 insight and the taxonomy catalog to heatmap data.
  ///
  /// Throws [ArgumentError] when [insight] is not an M-WRK-03 result.
  factory MuscleHeatmapData.fromInsight({
    required AnalyticsInsight insight,
    required TaxonomyCatalog catalog,
  }) {
    if (insight.metricId != metricIdValue) {
      throw ArgumentError.value(
        insight.metricId,
        'insight',
        'MuscleHeatmapData requires $metricIdValue',
      );
    }
    final components = insight.valueComponents;
    final hasLists =
        insight.displayState != AnalyticsDisplayState.empty &&
        components != null &&
        components['group_ids'] is List &&
        components['target_group_ids'] is List &&
        components['supporting_group_ids'] is List;
    final rawTarget = hasLists
        ? _stringList(components['target_group_ids'])
        : const <String>[];
    final rawSupporting = hasLists
        ? _stringList(components['supporting_group_ids'])
        : const <String>[];
    final rawGroups = hasLists
        ? _stringList(components['group_ids'])
        : const <String>[];
    final reportableWindow =
        insight.displayState == AnalyticsDisplayState.ready ||
        insight.displayState == AnalyticsDisplayState.noBaseline;
    final hasResolved = rawTarget.isNotEmpty || rawSupporting.isNotEmpty;
    final hasGroupData = hasLists && (hasResolved || reportableWindow);

    final catalogGroups = [...catalog.muscleGroups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final catalogIds = {for (final group in catalogGroups) group.id};
    final areaOrder = [...catalog.bodyAreas]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final areaById = {for (final area in areaOrder) area.id: area};

    final rawIds = <String>{...rawTarget, ...rawSupporting, ...rawGroups};
    final unmapped = rawIds.where((id) => !catalogIds.contains(id)).toList()
      ..sort();
    final targetSet = hasGroupData
        ? rawTarget.where(catalogIds.contains).toSet()
        : const <String>{};
    final supportingSet = hasGroupData
        ? rawSupporting.where(catalogIds.contains).toSet().difference(targetSet)
        : const <String>{};

    final groupsByArea = <String, List<MuscleHeatmapGroupData>>{
      for (final area in areaOrder) area.id: <MuscleHeatmapGroupData>[],
    };
    final targetOrdered = <String>[];
    final supportingOrdered = <String>[];
    for (final group in catalogGroups) {
      final areaId = _bodyAreaFor(
        group.id,
        catalog.bodyAreaIdsByGroupId[group.id],
        areaById,
        areaOrder,
      );
      if (areaId == null) continue;
      final area = areaById[areaId]!;
      final state = !hasGroupData
          ? MuscleHeatmapGroupState.unknown
          : targetSet.contains(group.id)
          ? MuscleHeatmapGroupState.target
          : supportingSet.contains(group.id)
          ? MuscleHeatmapGroupState.supporting
          : MuscleHeatmapGroupState.notLogged;
      if (state == MuscleHeatmapGroupState.target) targetOrdered.add(group.id);
      if (state == MuscleHeatmapGroupState.supporting) {
        supportingOrdered.add(group.id);
      }
      groupsByArea[areaId]!.add(
        MuscleHeatmapGroupData(
          id: group.id,
          displayName: group.displayName.text,
          bodyAreaId: area.id,
          bodyAreaLabel: area.displayName.text,
          state: state,
        ),
      );
    }

    final areas = <MuscleHeatmapAreaData>[
      for (final area in areaOrder)
        if (groupsByArea[area.id]!.isNotEmpty)
          MuscleHeatmapAreaData(
            id: area.id,
            label: area.displayName.text,
            groups: List.unmodifiable(groupsByArea[area.id]!),
          ),
    ];

    return MuscleHeatmapData(
      metricId: insight.metricId,
      window: insight.window,
      value: insight.value,
      unit: insight.unit,
      displayState: insight.displayState,
      reasonCode: insight.reasonCode,
      coverage: insight.coverage,
      copyKey: insight.copyKey,
      direction: insight.direction,
      areas: List.unmodifiable(areas),
      targetGroupIds: List.unmodifiable(targetOrdered),
      supportingGroupIds: List.unmodifiable(supportingOrdered),
      unmappedGroupIds: List.unmodifiable(unmapped),
      hasGroupData: hasGroupData,
      unresolvedEntries: components == null
          ? null
          : _intOrNull(components['unresolved_entries']),
      importedSourceRowCount: insight.importedSourceRowCount,
    );
  }
}

String? _bodyAreaFor(
  String groupId,
  Set<String>? bodyAreaIds,
  Map<String, BodyArea> areaById,
  List<BodyArea> areaOrder,
) {
  if (bodyAreaIds == null) return null;
  for (final area in areaOrder) {
    if (bodyAreaIds.contains(area.id) && areaById.containsKey(area.id)) {
      return area.id;
    }
  }
  return null;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  final result = <String>[];
  for (final item in value) {
    if (item is String && item.isNotEmpty) result.add(item);
  }
  return result;
}

int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

/// Fixed production radar axes (DESIGN.md four-dimension balance).
const List<String> kRadarDimensionKeys = [
  'muscle_definition',
  'posture_lightness',
  'coat_luster',
  'mental_vitality',
];

/// One radar axis value copied from M-AV-01 components.
final class RadarDimensionData {
  /// Creates a radar dimension.
  const RadarDimensionData({
    required this.key,
    required this.value,
    this.unknownReason,
  });

  /// Dimension component key.
  final String key;

  /// 0–100 domain value, or `null` when the domain marked it unknown.
  final double? value;

  /// Optional domain reason code when [value] is null.
  final String? unknownReason;

  /// Whether the dimension has a known domain value.
  bool get isKnown => value != null;
}

/// Mapping of the P2.10 M-AV-01 insight to the four-dimension radar.
final class DimensionRadarData {
  /// Creates radar data.
  const DimensionRadarData({
    required this.metricId,
    required this.window,
    required this.value,
    required this.unit,
    required this.displayState,
    required this.reasonCode,
    required this.coverage,
    required this.copyKey,
    required this.dimensions,
    required this.importedSourceRowCount,
  });

  /// Exact analytics metric ID consumed by the radar.
  static const String metricIdValue = 'M-AV-01';

  /// P2.10 metric ID.
  final String metricId;

  /// Engine window for the avatar state.
  final AnalyticsWindow window;

  /// Zen Stability value copied from the engine, when known.
  final num? value;

  /// Engine unit token (`domain_points`).
  final String unit;

  /// Current display state.
  final AnalyticsDisplayState displayState;

  /// Optional engine reason code.
  final String? reasonCode;

  /// Engine coverage summary.
  final AnalyticsCoverage coverage;

  /// Engine localization copy key.
  final String copyKey;

  /// The four fixed dimensions in display order.
  final List<RadarDimensionData> dimensions;

  /// Imported rows excluded from the primary value by the engine.
  final int importedSourceRowCount;

  /// Whether all four dimensions have known values.
  bool get hasCompleteDimensions =>
      dimensions.length == kRadarDimensionKeys.length &&
      dimensions.every((dimension) => dimension.isKnown);

  /// Whether any dimension has a known value.
  bool get hasAnyKnownDimension =>
      dimensions.any((dimension) => dimension.isKnown);

  /// Maps an M-AV-01 insight to radar data without filling unknown values.
  ///
  /// Throws [ArgumentError] when [insight] is not an M-AV-01 result.
  factory DimensionRadarData.fromInsight(AnalyticsInsight insight) {
    if (insight.metricId != metricIdValue) {
      throw ArgumentError.value(
        insight.metricId,
        'insight',
        'DimensionRadarData requires $metricIdValue',
      );
    }
    final components = insight.valueComponents;
    final dimensions = <RadarDimensionData>[];
    for (final key in kRadarDimensionKeys) {
      final raw = components?[key];
      double? score;
      String? reason;
      if (raw is Map) {
        final status = raw['status'];
        final rawScore = raw['score'];
        final rawReason = raw['reason'];
        reason = rawReason is String ? rawReason : null;
        if (status == 'known' &&
            rawScore is num &&
            rawScore.isFinite &&
            rawScore >= 0 &&
            rawScore <= 100) {
          score = rawScore.toDouble();
        }
      }
      dimensions.add(
        RadarDimensionData(key: key, value: score, unknownReason: reason),
      );
    }
    return DimensionRadarData(
      metricId: insight.metricId,
      window: insight.window,
      value: insight.value,
      unit: insight.unit,
      displayState: insight.displayState,
      reasonCode: insight.reasonCode,
      coverage: insight.coverage,
      copyKey: insight.copyKey,
      dimensions: List.unmodifiable(dimensions),
      importedSourceRowCount: insight.importedSourceRowCount,
    );
  }
}

/// One point of a trend series copied from an engine insight.
final class TrendPoint {
  /// Creates a trend point.
  const TrendPoint({required this.insight, required this.value});

  /// The full engine insight for this window.
  final AnalyticsInsight insight;

  /// Plottable value, or `null` when the engine did not report a value.
  final double? value;

  /// Whether this point can be drawn.
  bool get hasValue => value != null;
}

/// Ordered trend series for one metric and grain.
final class TrendChartData {
  /// Creates trend data.
  const TrendChartData({
    required this.metricId,
    required this.grain,
    required this.points,
  });

  /// Metric ID shared by every point.
  final String metricId;

  /// Window grain shared by every point.
  final AnalyticsGrain grain;

  /// Points ordered oldest to newest by window end.
  final List<TrendPoint> points;

  /// Points with an engine-reported value.
  List<TrendPoint> get plottablePoints =>
      points.where((point) => point.hasValue).toList(growable: false);

  /// Whether at least two points can be connected by a line.
  bool get canDrawLine => plottablePoints.length >= 2;

  /// Whether any point can be drawn.
  bool get hasAnyValue => points.any((point) => point.hasValue);

  /// Latest point (newest window end).
  TrendPoint get latest => points.last;

  /// Lowest plottable value (for honest axis scaling only).
  double? get minPlottableValue {
    final values = plottablePoints.map((point) => point.value!).toList();
    if (values.isEmpty) return null;
    var result = values.first;
    for (final value in values.skip(1)) {
      if (value < result) result = value;
    }
    return result;
  }

  /// Highest plottable value (for honest axis scaling only).
  double? get maxPlottableValue {
    final values = plottablePoints.map((point) => point.value!).toList();
    if (values.isEmpty) return null;
    var result = values.first;
    for (final value in values.skip(1)) {
      if (value > result) result = value;
    }
    return result;
  }

  /// Maps ordered engine insights into one trend series.
  ///
  /// All insights must share a metric ID and window grain. Insights are sorted
  /// by window end; engine values are copied, never recomputed. Points in
  /// `empty`/`insufficient_data` states remain gaps even if a malformed value
  /// were present.
  factory TrendChartData.fromInsights(List<AnalyticsInsight> insights) {
    if (insights.isEmpty) {
      throw ArgumentError.value(
        insights,
        'insights',
        'A trend series needs at least one insight',
      );
    }
    final metricId = insights.first.metricId;
    final grain = insights.first.window.grain;
    for (final insight in insights) {
      if (insight.metricId != metricId) {
        throw ArgumentError.value(
          insight.metricId,
          'insights',
          'Trend series mixes metric IDs',
        );
      }
      if (insight.window.grain != grain) {
        throw ArgumentError.value(
          insight.window.grain,
          'insights',
          'Trend series mixes window grains',
        );
      }
    }
    final sorted = [...insights]
      ..sort((a, b) {
        final byEnd = a.window.end.compareTo(b.window.end);
        if (byEnd != 0) return byEnd;
        return a.window.start.compareTo(b.window.start);
      });
    return TrendChartData(
      metricId: metricId,
      grain: grain,
      points: List.unmodifiable([
        for (final insight in sorted)
          TrendPoint(insight: insight, value: _plottableValue(insight)),
      ]),
    );
  }
}

/// Current-versus-baseline bar data for one engine insight.
final class ComparisonBarData {
  /// Creates comparison bar data.
  const ComparisonBarData({
    required this.metricId,
    required this.window,
    required this.currentValue,
    required this.baselineValue,
    required this.displayState,
    required this.reasonCode,
    required this.coverage,
    required this.copyKey,
    required this.direction,
    required this.delta,
    required this.deltaPercent,
    required this.target,
    required this.importedSourceRowCount,
  });

  /// Metric ID.
  final String metricId;

  /// Current window.
  final AnalyticsWindow window;

  /// Current plottable value, or `null` for empty/insufficient states.
  final double? currentValue;

  /// Previous equal-length baseline value, when reportable.
  final double? baselineValue;

  /// Current display state.
  final AnalyticsDisplayState displayState;

  /// Optional engine reason code.
  final String? reasonCode;

  /// Engine coverage summary.
  final AnalyticsCoverage coverage;

  /// Engine localization copy key.
  final String copyKey;

  /// Observed direction, copied from the engine.
  final AnalyticsDirection? direction;

  /// Delta from the engine, copied when available.
  final num? delta;

  /// Raw percent delta from the engine, copied when available.
  final double? deltaPercent;

  /// Personal target carried by the insight, when present.
  final AnalyticsTarget? target;

  /// Imported rows excluded by the engine.
  final int importedSourceRowCount;

  /// Whether a current bar can be drawn.
  bool get hasCurrentBar => currentValue != null;

  /// Whether a baseline bar can be drawn.
  bool get hasBaselineBar => baselineValue != null;

  /// Number of bars that will be drawn.
  int get barCount => (hasCurrentBar ? 1 : 0) + (hasBaselineBar ? 1 : 0);

  /// Maps one insight into comparison bar data.
  factory ComparisonBarData.fromInsight(AnalyticsInsight insight) {
    final current = _plottableValue(insight);
    final baseline =
        insight.displayState == AnalyticsDisplayState.ready &&
            insight.baseline != null
        ? _finite(insight.baseline!.value)
        : null;
    return ComparisonBarData(
      metricId: insight.metricId,
      window: insight.window,
      currentValue: current,
      baselineValue: baseline,
      displayState: insight.displayState,
      reasonCode: insight.reasonCode,
      coverage: insight.coverage,
      copyKey: insight.copyKey,
      direction: baseline == null ? null : insight.direction,
      delta: baseline == null ? null : insight.delta,
      deltaPercent: baseline == null ? null : insight.deltaPercent,
      target: insight.target,
      importedSourceRowCount: insight.importedSourceRowCount,
    );
  }
}

/// Combined chart data for the embeddable P2.7 dashboard view.
final class ChartsDashboardData {
  /// Creates dashboard data.
  const ChartsDashboardData({
    required this.heatmap,
    required this.radar,
    required this.trend,
    required this.comparison,
  });

  /// Muscle heatmap data.
  final MuscleHeatmapData heatmap;

  /// Four-dimension radar data.
  final DimensionRadarData radar;

  /// Weekly (or configured grain) trend series.
  final TrendChartData trend;

  /// Current-versus-baseline comparison.
  final ComparisonBarData comparison;
}

double? _plottableValue(AnalyticsInsight insight) {
  if (insight.displayState != AnalyticsDisplayState.ready &&
      insight.displayState != AnalyticsDisplayState.noBaseline) {
    return null;
  }
  return _finite(insight.value);
}

double? _finite(num? value) {
  if (value == null) return null;
  final asDouble = value.toDouble();
  return asDouble.isFinite ? asDouble : null;
}

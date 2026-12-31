import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'analytics_test_support.dart';

/// Seeds the synthetic workout/avatar fixtures used by dashboard tests.
void seedChartDashboard(FakeAnalyticsSource source, FakeDomainOutputs domain) {
  source.workoutSessions = [
    // Current calendar week / rolling-7 / December.
    workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
    workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
    // Previous calendar week / rolling-7 baseline / December.
    workoutSession(id: 11, localDate: LocalDate(2026, 12, 21)),
    workoutSession(id: 12, localDate: LocalDate(2026, 12, 22)),
    // Previous calendar month baseline.
    workoutSession(id: 21, localDate: LocalDate(2026, 11, 20)),
    workoutSession(id: 22, localDate: LocalDate(2026, 11, 21)),
  ];
  source.workoutSets = [
    workoutSet(
      id: 101,
      workoutLogId: 1,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 28),
    ),
    workoutSet(
      id: 102,
      workoutLogId: 2,
      exerciseId: 'ex-quad',
      localDate: LocalDate(2026, 12, 29),
    ),
    workoutSet(
      id: 103,
      workoutLogId: 2,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 29),
    ),
    workoutSet(
      id: 111,
      workoutLogId: 11,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 21),
    ),
    workoutSet(
      id: 112,
      workoutLogId: 12,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 22),
    ),
    workoutSet(
      id: 121,
      workoutLogId: 21,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 11, 20),
    ),
    workoutSet(
      id: 122,
      workoutLogId: 22,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 11, 21),
    ),
  ];
  domain.exerciseMappings = {
    'ex-chest': const AnalyticsExerciseMapping(
      exerciseId: 'ex-chest',
      targetGroupIds: {'chest'},
      supportingGroupIds: {'triceps'},
    ),
    'ex-quad': const AnalyticsExerciseMapping(
      exerciseId: 'ex-quad',
      targetGroupIds: {'quadriceps'},
      supportingGroupIds: {'core'},
    ),
  };
  domain.avatarState = AnalyticsAvatarState(
    zenStability: const AnalyticsAvatarScore.known(63.4),
    muscleDefinition: const AnalyticsAvatarScore.known(80),
    postureLightness: const AnalyticsAvatarScore.known(70),
    coatLuster: const AnalyticsAvatarScore.known(60),
    mentalVitality: const AnalyticsAvatarScore.known(50),
    zenAura: const AnalyticsAvatarScore.known(65),
    stage: 3,
    fourDimensionBalance: const AnalyticsAvatarScore.known(65),
    hydration: const AnalyticsAvatarScore.known(75),
    asOfLocalDate: analyticsAnchor,
  );
}

/// Builds a synthetic engine insight for pure chart mapping/formatting tests.
AnalyticsInsight chartInsight({
  String metricId = 'M-WRK-04',
  AnalyticsWindow? window,
  num? value,
  String? unit,
  Map<String, Object?>? valueComponents,
  AnalyticsBaseline? baseline,
  AnalyticsTarget? target,
  num? delta,
  double? deltaPercent,
  AnalyticsDirection? direction,
  AnalyticsDisplayState displayState = AnalyticsDisplayState.ready,
  AnalyticsCoverage? coverage,
  String? reasonCode,
  List<AnalyticsSourceRef> actionRefs = const [],
  int importedSourceRowCount = 0,
}) {
  final spec = AnalyticsMetricRegistry.byId[metricId];
  final resolvedWindow =
      window ??
      AnalyticsWindow(
        grain: spec?.defaultGrain ?? AnalyticsGrain.week,
        start: LocalDate(2026, 12, 21),
        end: LocalDate(2026, 12, 27),
        partial: false,
      );
  return AnalyticsInsight(
    schemaVersion: analyticsInsightSchemaVersion,
    insightId: 'sha1:test-$metricId',
    metricId: metricId,
    window: resolvedWindow,
    value: value,
    unit: unit ?? spec?.unit ?? 'ratio',
    valueComponents: valueComponents,
    baseline: baseline,
    target: target,
    delta: delta,
    deltaPercent: deltaPercent,
    direction: direction,
    improvementSign: spec?.improvementSign ?? AnalyticsImprovementSign.neutral,
    coverage:
        coverage ??
        const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.records,
          observed: 2,
          expected: 2,
          ratio: 1.0,
          status: AnalyticsCoverageStatus.complete,
          minimumMet: true,
        ),
    actionRefs: actionRefs,
    actionRefCount: actionRefs.length,
    contextRefs: const [],
    copyKey: 'insight.$metricId.test',
    displayState: displayState,
    reasonCode: reasonCode,
    generatedAt: analyticsNowUtc,
    primaryOrigin: RecordOrigin.manual,
    importedSourceRowCount: importedSourceRowCount,
  );
}

/// Builds a synthetic baseline window/value for chart tests.
AnalyticsBaseline chartBaseline({
  required num value,
  AnalyticsWindow? window,
  AnalyticsTarget? target,
}) {
  return AnalyticsBaseline(
    kind: 'previous_equal_length',
    value: value,
    window:
        window ??
        AnalyticsWindow(
          grain: AnalyticsGrain.week,
          start: LocalDate(2026, 12, 14),
          end: LocalDate(2026, 12, 20),
          partial: false,
        ),
    target: target,
  );
}

/// Weekly window helper.
AnalyticsWindow chartWeek(int startDay, int endDay, {bool partial = false}) {
  return AnalyticsWindow(
    grain: AnalyticsGrain.week,
    start: LocalDate(2026, 12, startDay),
    end: LocalDate(2026, 12, endDay),
    partial: partial,
  );
}

/// Rolling-7 window helper around the analytics anchor.
AnalyticsWindow chartRolling7Window() {
  return AnalyticsWindow(
    grain: AnalyticsGrain.rolling7,
    start: LocalDate(2026, 12, 24),
    end: LocalDate(2026, 12, 30),
    partial: false,
  );
}

/// M-AV-01 insight with all four dimensions known.
AnalyticsInsight radarReadyInsight({
  AnalyticsDisplayState displayState = AnalyticsDisplayState.ready,
}) {
  return chartInsight(
    metricId: 'M-AV-01',
    window: AnalyticsWindow(
      grain: AnalyticsGrain.week,
      start: LocalDate(2026, 12, 28),
      end: LocalDate(2026, 12, 30),
      partial: true,
    ),
    value: 63.4,
    valueComponents: const {
      'muscle_definition': {'status': 'known', 'score': 100, 'reason': null},
      'posture_lightness': {'status': 'known', 'score': 75.5, 'reason': null},
      'coat_luster': {'status': 'known', 'score': 50, 'reason': null},
      'mental_vitality': {'status': 'known', 'score': 25, 'reason': null},
      'zen_aura': {'status': 'known', 'score': 70.7, 'reason': null},
    },
    displayState: displayState,
    coverage: const AnalyticsCoverage(
      mode: AnalyticsCoverageMode.authoritative,
      observed: null,
      expected: null,
      ratio: null,
      status: AnalyticsCoverageStatus.complete,
      minimumMet: true,
    ),
  );
}

/// M-AV-01 insight with one unknown dimension (never filled with zero).
AnalyticsInsight radarIncompleteInsight() {
  return chartInsight(
    metricId: 'M-AV-01',
    window: AnalyticsWindow(
      grain: AnalyticsGrain.week,
      start: LocalDate(2026, 12, 28),
      end: LocalDate(2026, 12, 30),
      partial: true,
    ),
    value: null,
    valueComponents: const {
      'muscle_definition': {'status': 'known', 'score': 80, 'reason': null},
      'posture_lightness': {'status': 'known', 'score': 70, 'reason': null},
      'coat_luster': {'status': 'known', 'score': 60, 'reason': null},
      'mental_vitality': {
        'status': 'unknown',
        'score': null,
        'reason': 'insufficient_coverage',
      },
    },
    displayState: AnalyticsDisplayState.insufficientData,
    reasonCode: 'incomplete_dimensions',
    coverage: const AnalyticsCoverage(
      mode: AnalyticsCoverageMode.authoritative,
      observed: null,
      expected: null,
      ratio: null,
      status: AnalyticsCoverageStatus.insufficient,
      minimumMet: false,
    ),
  );
}

/// M-WRK-03 insight with two canonical groups hit.
AnalyticsInsight heatmapInsight({
  AnalyticsDisplayState displayState = AnalyticsDisplayState.ready,
  Map<String, Object?>? components,
}) {
  return chartInsight(
    metricId: 'M-WRK-03',
    window: chartRolling7Window(),
    value: displayState == AnalyticsDisplayState.empty ? null : 2,
    valueComponents:
        components ??
        const {
          'group_ids': ['chest', 'triceps'],
          'target_group_ids': ['chest'],
          'supporting_group_ids': ['triceps'],
          'expected_entries': 2,
          'observed_entries': 2,
          'unresolved_entries': 0,
          'valid_sessions': 2,
        },
    baseline: chartBaseline(
      value: 1,
      window: AnalyticsWindow(
        grain: AnalyticsGrain.rolling7,
        start: LocalDate(2026, 12, 17),
        end: LocalDate(2026, 12, 23),
        partial: false,
      ),
    ),
    delta: 1,
    direction: AnalyticsDirection.up,
    displayState: displayState,
    coverage: const AnalyticsCoverage(
      mode: AnalyticsCoverageMode.records,
      observed: 2,
      expected: 2,
      ratio: 1.0,
      status: AnalyticsCoverageStatus.complete,
      minimumMet: true,
    ),
  );
}

/// M-WRK-04 week insight with a baseline.
AnalyticsInsight volumeReadyInsight({
  int startDay = 21,
  int endDay = 27,
  num value = 100,
  num baselineValue = 80,
  bool partial = false,
}) {
  return chartInsight(
    metricId: 'M-WRK-04',
    window: chartWeek(startDay, endDay, partial: partial),
    value: value,
    baseline: chartBaseline(value: baselineValue),
    delta: value - baselineValue,
    deltaPercent: baselineValue == 0
        ? null
        : ((value - baselineValue) / baselineValue * 100).toDouble(),
    direction: value > baselineValue
        ? AnalyticsDirection.up
        : value < baselineValue
        ? AnalyticsDirection.down
        : AnalyticsDirection.stable,
  );
}

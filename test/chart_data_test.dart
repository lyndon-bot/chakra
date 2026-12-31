import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/features/charts/charts.dart';

import 'analytics_test_support.dart';
import 'chart_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;
  late AssetExerciseDataSource taxonomySource;
  late TaxonomyCatalog enCatalog;
  late TaxonomyCatalog esCatalog;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    taxonomySource = AssetExerciseDataSource(preloadedData: catalogData);
    enCatalog = await taxonomySource.readCatalog(locale: 'en');
    esCatalog = await taxonomySource.readCatalog(locale: 'es');
  });

  group('canonical taxonomy', () {
    test('all 24 canonical groups map through canonical body areas', () {
      expect(enCatalog.muscleGroups, hasLength(24));
      expect(
        enCatalog.muscleGroups.map((group) => group.id).toSet(),
        AnalyticsMetricRegistry.canonicalMuscleGroupIdSet,
      );
      expect(enCatalog.bodyAreas.map((area) => area.id).toList(), [
        'upper_body',
        'lower_body',
        'core',
        'full_body',
      ]);
      for (final group in enCatalog.muscleGroups) {
        final areas = enCatalog.bodyAreaIdsByGroupId[group.id];
        expect(areas, isNotNull, reason: group.id);
        expect(areas, isNotEmpty, reason: group.id);
        expect(areas, isNot(contains('full_body')), reason: group.id);
        expect(group.displayName.text.trim(), isNotEmpty);
      }
      expect(
        esCatalog.muscleGroups
            .firstWhere((group) => group.id == 'chest')
            .displayName
            .text,
        'Pectorales',
      );
    });
  });

  group('MuscleHeatmapData', () {
    test('maps target/supporting groups to canonical body areas', () {
      final insight = heatmapInsight();
      final data = MuscleHeatmapData.fromInsight(
        insight: insight,
        catalog: enCatalog,
      );
      expect(data.metricId, 'M-WRK-03');
      expect(data.window, insight.window);
      expect(data.value, 2);
      expect(data.unit, 'groups');
      expect(data.coverage, same(insight.coverage));
      expect(data.displayState, AnalyticsDisplayState.ready);
      expect(data.direction, AnalyticsDirection.up);
      expect(data.canonicalGroupCount, 24);
      expect(data.areas.map((area) => area.id).toList(), [
        'upper_body',
        'lower_body',
        'core',
      ]);
      expect(data.targetGroupIds, ['chest']);
      expect(data.supportingGroupIds, ['triceps']);
      expect(data.unmappedGroupIds, isEmpty);
      expect(data.hasGroupData, isTrue);
      expect(data.showsGroupGrid, isTrue);
      expect(data.unresolvedEntries, 0);
      expect(data.groups.where((group) => group.isLogged), hasLength(2));
      expect(
        data.groups.where(
          (group) => group.state == MuscleHeatmapGroupState.notLogged,
        ),
        hasLength(22),
      );
      final chest = data.groups.firstWhere((group) => group.id == 'chest');
      expect(chest.displayName, 'Chest');
      expect(chest.state, MuscleHeatmapGroupState.target);
      expect(chest.bodyAreaId, 'upper_body');
      final triceps = data.groups.firstWhere((group) => group.id == 'triceps');
      expect(triceps.state, MuscleHeatmapGroupState.supporting);
      final abs = data.groups.firstWhere((group) => group.id == 'abs');
      expect(abs.state, MuscleHeatmapGroupState.notLogged);
      expect(abs.bodyAreaId, 'core');
    });

    test('resolves localized taxonomy labels for Spanish', () {
      final data = MuscleHeatmapData.fromInsight(
        insight: heatmapInsight(),
        catalog: esCatalog,
      );
      final chest = data.groups.firstWhere((group) => group.id == 'chest');
      expect(chest.displayName, 'Pectorales');
      expect(chest.bodyAreaLabel, 'Tren superior');
      expect(
        data.areas.firstWhere((area) => area.id == 'lower_body').label,
        'Tren inferior',
      );
    });

    test('reports non-canonical group IDs instead of inventing groups', () {
      final insight = heatmapInsight(
        components: const {
          'group_ids': ['chest', 'ghost', 'not-a-group'],
          'target_group_ids': ['chest', 'not-a-group'],
          'supporting_group_ids': ['triceps', 'ghost'],
          'unresolved_entries': 1,
        },
      );
      final data = MuscleHeatmapData.fromInsight(
        insight: insight,
        catalog: enCatalog,
      );
      expect(data.targetGroupIds, ['chest']);
      expect(data.supportingGroupIds, ['triceps']);
      expect(data.unmappedGroupIds, ['ghost', 'not-a-group']);
      expect(data.groups.where((group) => group.id == 'not-a-group'), isEmpty);
      expect(data.unresolvedEntries, 1);
      expect(data.canonicalGroupCount, 24);
    });

    test('keeps empty windows unknown, never "not logged"', () {
      final insight = chartInsight(
        metricId: 'M-WRK-03',
        window: chartRolling7Window(),
        value: null,
        valueComponents: null,
        displayState: AnalyticsDisplayState.empty,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.records,
          observed: 0,
          expected: 0,
          ratio: null,
          status: AnalyticsCoverageStatus.empty,
          minimumMet: false,
        ),
      );
      final data = MuscleHeatmapData.fromInsight(
        insight: insight,
        catalog: enCatalog,
      );
      expect(data.hasGroupData, isFalse);
      expect(data.showsGroupGrid, isFalse);
      expect(data.targetGroupIds, isEmpty);
      expect(data.supportingGroupIds, isEmpty);
      expect(
        data.groups.every(
          (group) => group.state == MuscleHeatmapGroupState.unknown,
        ),
        isTrue,
      );
    });

    test(
      'partial insufficient data keeps resolved groups and unresolved count',
      () {
        final insight = chartInsight(
          metricId: 'M-WRK-03',
          window: chartRolling7Window(),
          value: null,
          valueComponents: const {
            'group_ids': ['chest'],
            'target_group_ids': ['chest'],
            'supporting_group_ids': <String>[],
            'expected_entries': 2,
            'observed_entries': 1,
            'unresolved_entries': 1,
            'valid_sessions': 1,
          },
          displayState: AnalyticsDisplayState.insufficientData,
          coverage: const AnalyticsCoverage(
            mode: AnalyticsCoverageMode.records,
            observed: 1,
            expected: 2,
            ratio: 0.5,
            status: AnalyticsCoverageStatus.insufficient,
            minimumMet: false,
          ),
        );
        final data = MuscleHeatmapData.fromInsight(
          insight: insight,
          catalog: enCatalog,
        );
        expect(data.hasGroupData, isTrue);
        expect(data.showsGroupGrid, isTrue);
        expect(data.targetGroupIds, ['chest']);
        expect(data.unresolvedEntries, 1);
        expect(
          data.groups.firstWhere((group) => group.id == 'chest').state,
          MuscleHeatmapGroupState.target,
        );
        expect(
          data.groups.firstWhere((group) => group.id == 'abs').state,
          MuscleHeatmapGroupState.notLogged,
        );
      },
    );

    test('no resolved group entries stays unknown', () {
      final insight = chartInsight(
        metricId: 'M-WRK-03',
        window: chartRolling7Window(),
        value: null,
        valueComponents: const {
          'group_ids': <String>[],
          'target_group_ids': <String>[],
          'supporting_group_ids': <String>[],
          'expected_entries': 2,
          'observed_entries': 0,
          'unresolved_entries': 2,
          'valid_sessions': 0,
        },
        displayState: AnalyticsDisplayState.insufficientData,
      );
      final data = MuscleHeatmapData.fromInsight(
        insight: insight,
        catalog: enCatalog,
      );
      expect(data.hasGroupData, isFalse);
      expect(data.showsGroupGrid, isFalse);
      expect(data.unresolvedEntries, 2);
      expect(
        data.groups.every(
          (group) => group.state == MuscleHeatmapGroupState.unknown,
        ),
        isTrue,
      );
    });

    test('rejects insights from another metric', () {
      expect(
        () => MuscleHeatmapData.fromInsight(
          insight: volumeReadyInsight(),
          catalog: enCatalog,
        ),
        throwsArgumentError,
      );
    });
  });

  group('DimensionRadarData', () {
    test('copies the four known dimensions without recomputing', () {
      final insight = radarReadyInsight();
      final data = DimensionRadarData.fromInsight(insight);
      expect(data.metricId, 'M-AV-01');
      expect(data.value, 63.4);
      expect(data.window, insight.window);
      expect(data.displayState, AnalyticsDisplayState.ready);
      expect(data.hasCompleteDimensions, isTrue);
      expect(
        data.dimensions.map((dimension) => dimension.key).toList(),
        kRadarDimensionKeys,
      );
      expect(data.dimensions.map((dimension) => dimension.value).toList(), [
        100.0,
        75.5,
        50.0,
        25.0,
      ]);
    });

    test('unknown dimensions stay null, never zero', () {
      final data = DimensionRadarData.fromInsight(radarIncompleteInsight());
      expect(data.hasCompleteDimensions, isFalse);
      expect(data.hasAnyKnownDimension, isTrue);
      final mental = data.dimensions.firstWhere(
        (dimension) => dimension.key == 'mental_vitality',
      );
      expect(mental.isKnown, isFalse);
      expect(mental.value, isNull);
      expect(mental.unknownReason, 'insufficient_coverage');
      expect(
        data.dimensions
            .where((dimension) => dimension.isKnown)
            .map((dimension) => dimension.value)
            .toList(),
        [80.0, 70.0, 60.0],
      );
    });

    test('missing or invalid component scores are unknown', () {
      final missing = DimensionRadarData.fromInsight(
        chartInsight(
          metricId: 'M-AV-01',
          displayState: AnalyticsDisplayState.empty,
          coverage: const AnalyticsCoverage(
            mode: AnalyticsCoverageMode.authoritative,
            observed: null,
            expected: null,
            ratio: null,
            status: AnalyticsCoverageStatus.empty,
            minimumMet: false,
          ),
        ),
      );
      expect(missing.hasAnyKnownDimension, isFalse);
      expect(
        missing.dimensions.every((dimension) => dimension.value == null),
        isTrue,
      );

      final invalid = DimensionRadarData.fromInsight(
        chartInsight(
          metricId: 'M-AV-01',
          valueComponents: const {
            'muscle_definition': {'status': 'known', 'score': 150},
            'posture_lightness': {'status': 'known', 'score': -1},
            'coat_luster': {'status': 'known', 'score': 'bad'},
            'mental_vitality': {'status': 'unknown', 'score': null},
          },
        ),
      );
      expect(invalid.hasAnyKnownDimension, isFalse);
    });

    test('rejects insights from another metric', () {
      expect(
        () => DimensionRadarData.fromInsight(volumeReadyInsight()),
        throwsArgumentError,
      );
    });
  });

  group('TrendChartData', () {
    test('sorts windows and copies values without recomputation', () {
      final first = volumeReadyInsight(
        startDay: 7,
        endDay: 13,
        value: 80,
        baselineValue: 60,
      );
      final gap = chartInsight(
        metricId: 'M-WRK-04',
        window: chartWeek(14, 20),
        value: 999,
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'no_loaded_sets',
      );
      final last = volumeReadyInsight(
        startDay: 21,
        endDay: 27,
        value: 100,
        baselineValue: 80,
      );
      final data = TrendChartData.fromInsights([last, first, gap]);
      expect(data.metricId, 'M-WRK-04');
      expect(data.grain, AnalyticsGrain.week);
      expect(data.points.map((point) => point.insight.window.end).toList(), [
        LocalDate(2026, 12, 13),
        LocalDate(2026, 12, 20),
        LocalDate(2026, 12, 27),
      ]);
      expect(data.points.map((point) => point.value).toList(), [
        80.0,
        null,
        100.0,
      ]);
      expect(data.plottablePoints, hasLength(2));
      expect(data.canDrawLine, isTrue);
      expect(data.hasAnyValue, isTrue);
      expect(data.minPlottableValue, 80);
      expect(data.maxPlottableValue, 100);
      expect(data.latest.insight, same(last));
    });

    test('one valid point cannot draw a line', () {
      final data = TrendChartData.fromInsights([volumeReadyInsight()]);
      expect(data.canDrawLine, isFalse);
      expect(data.hasAnyValue, isTrue);
      expect(data.plottablePoints, hasLength(1));
      expect(data.latest.value, 100);
    });

    test('all-empty points stay empty', () {
      final data = TrendChartData.fromInsights([
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(14, 20),
          value: null,
          displayState: AnalyticsDisplayState.empty,
        ),
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(21, 27),
          value: null,
          displayState: AnalyticsDisplayState.empty,
        ),
      ]);
      expect(data.canDrawLine, isFalse);
      expect(data.hasAnyValue, isFalse);
      expect(data.plottablePoints, isEmpty);
    });

    test('rejects empty or mixed series', () {
      expect(() => TrendChartData.fromInsights(const []), throwsArgumentError);
      expect(
        () => TrendChartData.fromInsights([
          volumeReadyInsight(),
          chartInsight(metricId: 'M-WRK-01', window: chartWeek(21, 27)),
        ]),
        throwsArgumentError,
      );
      expect(
        () => TrendChartData.fromInsights([
          volumeReadyInsight(),
          chartInsight(
            metricId: 'M-WRK-04',
            window: AnalyticsWindow(
              grain: AnalyticsGrain.rolling7,
              start: LocalDate(2026, 12, 21),
              end: LocalDate(2026, 12, 27),
              partial: false,
            ),
          ),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('ComparisonBarData', () {
    test('ready insight produces current and baseline bars', () {
      final insight = volumeReadyInsight();
      final data = ComparisonBarData.fromInsight(insight);
      expect(data.currentValue, 100);
      expect(data.baselineValue, 80);
      expect(data.barCount, 2);
      expect(data.direction, AnalyticsDirection.up);
      expect(data.delta, 20);
      expect(data.coverage, same(insight.coverage));
      expect(data.displayState, AnalyticsDisplayState.ready);
    });

    test('no_baseline keeps the current bar only', () {
      final insight = chartInsight(
        metricId: 'M-WRK-04',
        window: chartWeek(21, 27),
        value: 120,
        baseline: null,
        displayState: AnalyticsDisplayState.noBaseline,
        direction: AnalyticsDirection.down,
      );
      final data = ComparisonBarData.fromInsight(insight);
      expect(data.currentValue, 120);
      expect(data.baselineValue, isNull);
      expect(data.barCount, 1);
      expect(data.direction, isNull);
      expect(data.delta, isNull);
    });

    test('empty and insufficient states have no bars', () {
      final empty = ComparisonBarData.fromInsight(
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(21, 27),
          value: null,
          displayState: AnalyticsDisplayState.empty,
          coverage: const AnalyticsCoverage(
            mode: AnalyticsCoverageMode.records,
            observed: 0,
            expected: 0,
            ratio: null,
            status: AnalyticsCoverageStatus.empty,
            minimumMet: false,
          ),
        ),
      );
      expect(empty.currentValue, isNull);
      expect(empty.baselineValue, isNull);
      expect(empty.barCount, 0);

      final insufficient = ComparisonBarData.fromInsight(
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(21, 27),
          value: 500,
          displayState: AnalyticsDisplayState.insufficientData,
          reasonCode: 'no_loaded_sets',
          coverage: const AnalyticsCoverage(
            mode: AnalyticsCoverageMode.records,
            observed: 0,
            expected: 2,
            ratio: 0,
            status: AnalyticsCoverageStatus.insufficient,
            minimumMet: false,
          ),
        ),
      );
      expect(insufficient.currentValue, isNull);
      expect(insufficient.barCount, 0);
      expect(insufficient.reasonCode, 'no_loaded_sets');
    });

    test('copies the engine target', () {
      final target = const AnalyticsTarget.value(
        value: 8,
        unit: 'cups',
        source: 'profile',
        sourceId: 1,
      );
      final data = ComparisonBarData.fromInsight(
        chartInsight(
          metricId: 'M-HYD-01',
          window: chartWeek(21, 27),
          value: 5,
          target: target,
          baseline: chartBaseline(value: 4),
          delta: 1,
          direction: AnalyticsDirection.up,
        ),
      );
      expect(data.target, same(target));
    });
  });

  group('ChartsDashboardConfig', () {
    test('validates metrics, grains, and point count', () {
      const ChartsDashboardConfig().validate();
      expect(
        () => const ChartsDashboardConfig(trendPoints: 1).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ChartsDashboardConfig(trendPoints: 13).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ChartsDashboardConfig(
          trendGrain: AnalyticsGrain.goalPeriod,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ChartsDashboardConfig(trendMetricId: 'M-WRK-99').validate(),
        throwsArgumentError,
      );
      expect(
        () =>
            const ChartsDashboardConfig(trendMetricId: 'M-GOAL-01').validate(),
        throwsArgumentError,
      );
      expect(
        () => const ChartsDashboardConfig(
          comparisonMetricId: 'M-WRK-99',
        ).validate(),
        throwsArgumentError,
      );
    });

    test('equality compares all configuration fields', () {
      expect(const ChartsDashboardConfig(), const ChartsDashboardConfig());
      expect(
        const ChartsDashboardConfig(trendPoints: 6),
        isNot(const ChartsDashboardConfig()),
      );
      expect(
        const ChartsDashboardConfig(trendGrain: AnalyticsGrain.month),
        isNot(const ChartsDashboardConfig()),
      );
    });
  });

  group('ChartsDashboardLoader', () {
    test('loads historical trend windows through the engine', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      final loader = ChartsDashboardLoader(
        engine: engine,
        taxonomyRepository: taxonomySource,
      );
      final insights = await loader.loadTrendSeries(
        metricId: 'M-WRK-04',
        grain: AnalyticsGrain.week,
        points: 3,
      );
      expect(insights.map((insight) => insight.window.end).toList(), [
        LocalDate(2026, 12, 20),
        LocalDate(2026, 12, 27),
        LocalDate(2026, 12, 30),
      ]);
      expect(
        insights.every(
          (insight) =>
              insight.metricId == 'M-WRK-04' &&
              insight.window.grain == AnalyticsGrain.week,
        ),
        isTrue,
      );
      expect(insights.map((insight) => insight.window.partial).toList(), [
        false,
        false,
        true,
      ]);
      expect(
        insights.every(
          (insight) => insight.displayState == AnalyticsDisplayState.empty,
        ),
        isTrue,
      );
    });

    test('loads a populated dashboard from engine outputs', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedChartDashboard(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final loader = ChartsDashboardLoader(
        engine: engine,
        taxonomyRepository: taxonomySource,
      );

      final data = await loader.loadDashboard(locale: 'en');

      expect(data.heatmap.metricId, 'M-WRK-03');
      expect(data.heatmap.displayState, AnalyticsDisplayState.ready);
      expect(data.heatmap.value, 4);
      expect(data.heatmap.targetGroupIds, ['chest', 'quadriceps']);
      expect(data.heatmap.supportingGroupIds, ['core', 'triceps']);
      expect(data.heatmap.canonicalGroupCount, 24);

      expect(data.radar.metricId, 'M-AV-01');
      expect(data.radar.displayState, AnalyticsDisplayState.ready);
      expect(data.radar.hasCompleteDimensions, isTrue);
      expect(
        data.radar.dimensions.map((dimension) => dimension.value).toList(),
        [80.0, 70.0, 60.0, 50.0],
      );
      expect(data.radar.value, 63.4);

      expect(data.trend.metricId, 'M-WRK-04');
      expect(data.trend.grain, AnalyticsGrain.week);
      expect(data.trend.points, hasLength(8));
      expect(data.trend.canDrawLine, isTrue);
      expect(data.trend.latest.insight.window.end, LocalDate(2026, 12, 30));
      expect(data.trend.latest.value, 600);
      expect(data.trend.latest.insight.baseline!.value, 400);

      expect(data.comparison.metricId, 'M-WRK-04');
      expect(data.comparison.window.grain, AnalyticsGrain.month);
      expect(data.comparison.currentValue, 1000);
      expect(data.comparison.baselineValue, 400);
      expect(data.comparison.barCount, 2);
      expect(data.comparison.direction, AnalyticsDirection.up);
    });

    test('empty sources produce explicit empty states, never zeros', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      final loader = ChartsDashboardLoader(
        engine: engine,
        taxonomyRepository: taxonomySource,
      );

      final data = await loader.loadDashboard(locale: 'en');

      expect(data.heatmap.displayState, AnalyticsDisplayState.empty);
      expect(data.heatmap.value, isNull);
      expect(data.heatmap.hasGroupData, isFalse);
      expect(
        data.heatmap.groups.every(
          (group) => group.state == MuscleHeatmapGroupState.unknown,
        ),
        isTrue,
      );
      expect(data.radar.displayState, AnalyticsDisplayState.empty);
      expect(data.radar.value, isNull);
      expect(data.radar.hasCompleteDimensions, isFalse);
      expect(data.trend.points, hasLength(8));
      expect(data.trend.hasAnyValue, isFalse);
      expect(data.trend.canDrawLine, isFalse);
      expect(data.comparison.displayState, AnalyticsDisplayState.empty);
      expect(data.comparison.currentValue, isNull);
      expect(data.comparison.barCount, 0);
    });
  });
}

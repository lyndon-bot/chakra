import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/features/charts/charts.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'analytics_test_support.dart';
import 'chart_test_support.dart';

class _FlakyTaxonomyRepository implements ExerciseTaxonomyRepository {
  _FlakyTaxonomyRepository({
    required this.catalog,
    this.failuresBeforeSuccess = 1,
  });

  final TaxonomyCatalog catalog;
  int failuresBeforeSuccess;

  @override
  Future<TaxonomyCatalog> readCatalog({required String locale}) async {
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      throw StateError('synthetic taxonomy failure');
    }
    return catalog;
  }

  @override
  Future<ExerciseTaxonomyMapping?> readExerciseMapping(
    String exerciseId,
  ) async => null;
}

final _forbiddenCopy = RegExp(
  r'\b(calorie|calories|kcal|burn|burned|weight|weigh|pounds?|lbs?|'
  r'because|caused|causes|diagnos\w*|treatment|treat|cure|medical|clinical|'
  r'deficit|grams?|bodyweight|body-weight|peso|calor[ií]a\w*|quemar|'
  r'diagn[oó]stico|tratamiento|m[eé]dico|cl[ií]nic\w*|d[eé]ficit|gramos?|'
  r'porque|causad\w*)\b',
  caseSensitive: false,
  unicode: true,
);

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

  void configureView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpContent(
    WidgetTester tester,
    Widget child, {
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    configureView(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: navigator!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  void expectNoForbiddenCopy(WidgetTester tester) {
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
        .join(' ');
    final match = _forbiddenCopy.firstMatch(texts);
    expect(
      match,
      isNull,
      reason: 'Chart UI copy contains forbidden term "${match?.group(0)}"',
    );
  }

  MuscleHeatmapData heatmapData({
    AnalyticsInsight? insight,
    TaxonomyCatalog? catalog,
  }) {
    return MuscleHeatmapData.fromInsight(
      insight: insight ?? heatmapInsight(),
      catalog: catalog ?? enCatalog,
    );
  }

  group('MuscleHeatmapCard', () {
    testWidgets('renders body areas, group labels, states, and legend', (
      tester,
    ) async {
      await pumpContent(
        tester,
        MuscleHeatmapCard(data: heatmapData(), copy: const ChartCopy('en')),
      );

      expect(find.text('Muscle heatmap'), findsOneWidget);
      expect(find.textContaining('Muscle-group coverage'), findsOneWidget);
      expect(find.text('Legend'), findsOneWidget);
      expect(find.text('Upper body'), findsOneWidget);
      expect(find.text('Lower body'), findsOneWidget);
      expect(find.text('Core'), findsWidgets);
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);
      expect(find.text('Abdominals'), findsOneWidget);
      expect(find.text('Target group'), findsWidgets);
      expect(find.text('Supporting group'), findsWidgets);
      expect(find.text('Not in logged sets'), findsWidgets);
      expect(find.text('Not enough data'), findsWidgets);
      expect(find.text('No strength sets logged'), findsNothing);
      expect(find.byType(CustomPaint), findsWidgets);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('empty window shows a calm empty panel, not a heat grid', (
      tester,
    ) async {
      final emptyInsight = chartInsight(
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
      await pumpContent(
        tester,
        MuscleHeatmapCard(
          data: heatmapData(insight: emptyInsight),
          copy: const ChartCopy('en'),
        ),
      );

      expect(find.text('No strength sets logged'), findsOneWidget);
      expect(find.textContaining('Nothing is shown as zero'), findsOneWidget);
      expect(find.text('Chest'), findsNothing);
      expect(find.text('Legend'), findsNothing);
      expect(find.text('Not in logged sets'), findsNothing);
    });

    testWidgets('insufficient data keeps resolved groups and shows notice', (
      tester,
    ) async {
      final partialInsight = chartInsight(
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
      await pumpContent(
        tester,
        MuscleHeatmapCard(
          data: heatmapData(insight: partialInsight),
          copy: const ChartCopy('en'),
        ),
      );

      expect(
        find.textContaining('Not enough completed strength sets'),
        findsOneWidget,
      );
      expect(
        find.textContaining('1 completed set could not be mapped'),
        findsOneWidget,
      );
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Not enough data yet'), findsNothing);
      expect(find.text('No strength sets logged'), findsNothing);
    });

    testWidgets('renders Spanish labels from the localized taxonomy', (
      tester,
    ) async {
      await pumpContent(
        tester,
        MuscleHeatmapCard(
          data: heatmapData(catalog: esCatalog),
          copy: const ChartCopy('es'),
        ),
      );

      expect(find.text('Mapa de calor muscular'), findsOneWidget);
      expect(find.text('Pectorales'), findsOneWidget);
      expect(find.text('Tríceps'), findsOneWidget);
      expect(find.text('Tren superior'), findsOneWidget);
      expect(find.text('Leyenda'), findsOneWidget);
      expect(find.text('Grupo objetivo'), findsWidgets);
    });
  });

  group('DimensionRadarCard', () {
    testWidgets('renders the fl_chart radar when all dimensions are known', (
      tester,
    ) async {
      final data = DimensionRadarData.fromInsight(radarReadyInsight());
      await pumpContent(
        tester,
        DimensionRadarCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.text('Four-dimension balance'), findsOneWidget);
      expect(find.byType(RadarChart), findsOneWidget);
      expect(find.text('Muscle Definition'), findsOneWidget);
      expect(find.text('Posture Lightness'), findsOneWidget);
      expect(find.text('Coat Luster'), findsOneWidget);
      expect(find.text('Mental Vitality'), findsOneWidget);
      expect(find.text('100.0 / 100'), findsOneWidget);
      expect(find.text('75.5 / 100'), findsOneWidget);
      expect(find.text('25.0 / 100'), findsOneWidget);
      expect(find.text('Scores 0–100'), findsOneWidget);
      expect(find.text('Radar not available'), findsNothing);
    });

    testWidgets('unknown dimension hides the radar and never shows zero', (
      tester,
    ) async {
      final data = DimensionRadarData.fromInsight(radarIncompleteInsight());
      await pumpContent(
        tester,
        DimensionRadarCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.byType(RadarChart), findsNothing);
      expect(find.text('Radar not available'), findsOneWidget);
      expect(find.text('Not enough data'), findsOneWidget);
      expect(find.text('80.0 / 100'), findsOneWidget);
      expect(find.text('0.0 / 100'), findsNothing);
      expect(find.textContaining('Some avatar dimensions'), findsOneWidget);
    });
  });

  group('TrendLineChartCard', () {
    testWidgets('renders the fl_chart line with current/previous labels', (
      tester,
    ) async {
      final data = TrendChartData.fromInsights([
        volumeReadyInsight(
          startDay: 7,
          endDay: 13,
          value: 80,
          baselineValue: 60,
        ),
        volumeReadyInsight(
          startDay: 14,
          endDay: 20,
          value: 90,
          baselineValue: 70,
        ),
        volumeReadyInsight(
          startDay: 21,
          endDay: 27,
          value: 100,
          baselineValue: 80,
        ),
      ]);
      await pumpContent(
        tester,
        TrendLineChartCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.text('Strength training volume · week'), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.text('Current: 100 kg'), findsOneWidget);
      expect(find.text('Previous: 80 kg'), findsOneWidget);
      expect(find.text('No trend yet'), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('empty series shows a state panel instead of a line', (
      tester,
    ) async {
      final data = TrendChartData.fromInsights([
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(21, 27),
          value: null,
          displayState: AnalyticsDisplayState.empty,
        ),
      ]);
      await pumpContent(
        tester,
        TrendLineChartCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.byType(LineChart), findsNothing);
      expect(find.text('No trend yet'), findsOneWidget);
      expect(find.textContaining('At least two windows'), findsOneWidget);
    });
  });

  group('ComparisonBarChartCard', () {
    testWidgets('renders the fl_chart bars with current and previous labels', (
      tester,
    ) async {
      final data = ComparisonBarData.fromInsight(volumeReadyInsight());
      await pumpContent(
        tester,
        ComparisonBarChartCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.text('Strength training volume · week'), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      final chart = tester.widget<BarChart>(find.byType(BarChart));
      expect(chart.data.barGroups, hasLength(2));
      expect(find.text('Current'), findsOneWidget);
      expect(find.text('Previous'), findsOneWidget);
      expect(find.text('Current: 100 kg'), findsOneWidget);
      expect(find.text('Previous: 80 kg'), findsOneWidget);
      expect(find.text('Nothing to compare yet'), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('no_baseline shows one bar and a no-baseline notice', (
      tester,
    ) async {
      final data = ComparisonBarData.fromInsight(
        chartInsight(
          metricId: 'M-WRK-04',
          window: chartWeek(21, 27),
          value: 120,
          baseline: null,
          displayState: AnalyticsDisplayState.noBaseline,
        ),
      );
      await pumpContent(
        tester,
        ComparisonBarChartCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.byType(BarChart), findsOneWidget);
      final chart = tester.widget<BarChart>(find.byType(BarChart));
      expect(chart.data.barGroups, hasLength(1));
      expect(
        find.text('No baseline yet. Showing the current window only.'),
        findsOneWidget,
      );
      expect(find.text('Current: 120 kg'), findsOneWidget);
      expect(find.text('Previous'), findsNothing);
    });

    testWidgets('empty comparison shows a calm state panel', (tester) async {
      final data = ComparisonBarData.fromInsight(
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
      await pumpContent(
        tester,
        ComparisonBarChartCard(data: data, copy: const ChartCopy('en')),
      );

      expect(find.byType(BarChart), findsNothing);
      expect(find.text('Nothing to compare yet'), findsOneWidget);
      expect(
        find.textContaining('Missing data is shown as not enough data'),
        findsOneWidget,
      );
    });
  });

  group('accessibility semantics', () {
    testWidgets('heatmap cells and overall summary carry semantics labels', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpContent(
        tester,
        MuscleHeatmapCard(data: heatmapData(), copy: const ChartCopy('en')),
      );

      expect(
        find.bySemanticsLabel(RegExp(r'^Chest\. Target group$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Triceps\. Supporting group$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp('Muscle heatmap.*Coverage: 2 of 2 records · Complete'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('radar and trend semantics include values and unknown states', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpContent(
        tester,
        DimensionRadarCard(
          data: DimensionRadarData.fromInsight(radarIncompleteInsight()),
          copy: const ChartCopy('en'),
        ),
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            'Muscle Definition: 80\\.0 / 100.*'
            'Mental Vitality: Not enough data',
          ),
        ),
        findsOneWidget,
      );

      final data = TrendChartData.fromInsights([
        volumeReadyInsight(),
        volumeReadyInsight(
          startDay: 28,
          endDay: 30,
          value: 120,
          baselineValue: 100,
          partial: true,
        ),
      ]);
      await pumpContent(
        tester,
        TrendLineChartCard(data: data, copy: const ChartCopy('en')),
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            'Strength training volume · week.*'
            'Coverage: 2 of 2 records · Complete',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('ChartsModuleView', () {
    testWidgets('empty engine output shows all chart empty states', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        ChartsModuleView(
          engine: engine,
          taxonomyRepository: AssetExerciseDataSource(
            preloadedData: catalogData,
          ),
          locale: 'en',
        ),
      );

      expect(find.text('Progress charts'), findsOneWidget);
      expect(find.text('Muscle heatmap'), findsOneWidget);
      expect(find.text('Four-dimension balance'), findsOneWidget);
      expect(find.text('Strength training volume · week'), findsOneWidget);
      expect(find.text('Strength training volume · month'), findsOneWidget);
      expect(find.text('No strength sets logged'), findsOneWidget);
      expect(find.text('Radar not available'), findsOneWidget);
      expect(find.text('No trend yet'), findsOneWidget);
      expect(find.text('Nothing to compare yet'), findsOneWidget);
      expect(find.byType(RadarChart), findsNothing);
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('populated engine output renders all four charts', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedChartDashboard(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        ChartsModuleView(
          engine: engine,
          taxonomyRepository: AssetExerciseDataSource(
            preloadedData: catalogData,
          ),
          locale: 'en',
        ),
      );

      expect(find.byType(RadarChart), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Quadriceps'), findsOneWidget);
      expect(find.text('Current: 1000 kg'), findsOneWidget);
      expect(find.text('Current: 600 kg'), findsOneWidget);
      expect(find.text('Previous: 400 kg'), findsWidgets);
      expect(find.text('No strength sets logged'), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('renders localized Spanish labels and taxonomy names', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedChartDashboard(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        ChartsModuleView(
          engine: engine,
          taxonomyRepository: AssetExerciseDataSource(
            preloadedData: catalogData,
          ),
          locale: 'es',
        ),
      );

      expect(find.text('Gráficas de progreso'), findsOneWidget);
      expect(find.text('Mapa de calor muscular'), findsOneWidget);
      expect(find.text('Pectorales'), findsOneWidget);
      expect(find.text('Cuádriceps'), findsOneWidget);
      expect(
        find.text('Volumen de entrenamiento de fuerza · semana'),
        findsOneWidget,
      );
      expect(
        find.text('Volumen de entrenamiento de fuerza · mes'),
        findsOneWidget,
      );
      expect(find.text('Equilibrio de cuatro dimensiones'), findsOneWidget);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('load failure shows a calm retry state and retry recovers', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      final flaky = _FlakyTaxonomyRepository(
        catalog: enCatalog,
        failuresBeforeSuccess: 1,
      );
      await pumpContent(
        tester,
        ChartsModuleView(
          engine: engine,
          taxonomyRepository: flaky,
          locale: 'en',
        ),
      );

      expect(find.text('Charts could not be loaded'), findsOneWidget);
      final retry = find.byKey(const Key('charts-retry-button'));
      expect(retry, findsOneWidget);
      await tester.tap(retry);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Charts could not be loaded'), findsNothing);
      expect(find.text('Muscle heatmap'), findsOneWidget);
      expect(find.text('Progress charts'), findsOneWidget);
    });

    testWidgets('populated dashboard supports 200% text scaling', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedChartDashboard(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        ChartsModuleView(
          engine: engine,
          taxonomyRepository: AssetExerciseDataSource(
            preloadedData: catalogData,
          ),
          locale: 'en',
        ),
        textScaler: const TextScaler.linear(2),
      );

      expect(find.byType(RadarChart), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.text('Muscle heatmap'), findsOneWidget);
      expectNoForbiddenCopy(tester);
    });
  });
}

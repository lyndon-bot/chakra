import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/insights/insights.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'analytics_test_support.dart';
import 'insight_test_support.dart';

final _forbiddenCopy = RegExp(
  r'\b(calorie|calories|kcal|burn|burned|weight|weigh|pounds?|lbs?|'
  r'because|caused|causes|diagnos\w*|treatment|treat|cure|medical|clinical|'
  r'deficit|grams?|bodyweight|body-weight|peso|calor[ií]a\w*|quemar|'
  r'diagn[oó]stico|tratamiento|m[eé]dico|cl[ií]nic\w*|d[eé]ficit|gramos?|'
  r'porque|causad\w*)\b',
  caseSensitive: false,
  unicode: true,
);

class _FlakyEngine extends AnalyticsEngine {
  _FlakyEngine({
    required super.source,
    required super.localDayService,
    super.domainOutputs,
    this.metricFailures = 0,
    this.recapFailures = 0,
  });

  int metricFailures;
  int recapFailures;

  @override
  Future<AnalyticsInsight> queryMetric({
    required String metricId,
    AnalyticsGrain? grain,
    LocalDate? today,
  }) {
    if (metricFailures > 0) {
      metricFailures--;
      throw StateError('synthetic metric failure');
    }
    return super.queryMetric(metricId: metricId, grain: grain, today: today);
  }

  @override
  Future<List<AnalyticsInsight>> queryWeeklyRecap({
    LocalDate? today,
    int maxInsights = 3,
  }) {
    if (recapFailures > 0) {
      recapFailures--;
      throw StateError('synthetic recap failure');
    }
    return super.queryWeeklyRecap(today: today, maxInsights: maxInsights);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
      reason: 'Insight UI copy contains forbidden term "${match?.group(0)}"',
    );
  }

  group('InsightCardView', () {
    testWidgets('renders metric, values, coverage, refs, context and details', (
      tester,
    ) async {
      final data = insightCardData(
        metricId: 'M-WRK-01',
        window: insightWeekWindow(),
        value: 3,
        baseline: insightBaseline(value: 2),
        target: const AnalyticsTarget.value(
          value: 4,
          unit: 'sessions',
          source: 'goal',
          sourceId: 7,
        ),
        actionRefs: const [
          AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
          AnalyticsSourceRef(type: AnalyticsRefType.meal, sourceId: 2),
          AnalyticsSourceRef(type: AnalyticsRefType.water, sourceId: 3),
        ],
        actionRefCount: 5,
        contextRefs: [
          insightContextRef(
            eventId: 1,
            screenId: 'home',
            localDate: LocalDate(2026, 12, 28),
          ),
          insightContextRef(
            eventId: 2,
            screenId: 'training',
            localDate: LocalDate(2026, 12, 29),
          ),
        ],
        contextConsentEnabled: true,
      );
      final handle = tester.ensureSemantics();
      try {
        await pumpContent(
          tester,
          InsightCardView(
            data: data,
            copy: const InsightCopy('en'),
            contributorLoader: (card) async =>
                InsightContributorData.unresolvedFromCard(card),
          ),
        );
        expect(find.text('Strength sessions'), findsOneWidget);
        expect(
          find.text(
            'week · current window compared with the previous '
            'equal-length window',
          ),
          findsOneWidget,
        );
        expect(find.text('3 sessions'), findsOneWidget);
        expect(find.text('2 sessions'), findsOneWidget);
        expect(find.text('4 sessions'), findsOneWidget);
        expect(find.text('Up'), findsOneWidget);
        expect(
          find.text('Coverage: 3 of 3 records · Complete'),
          findsOneWidget,
        );
        expect(find.text('Partial period'), findsWidgets);
        expect(find.text('Contributing actions'), findsOneWidget);
        expect(find.text('Workout session #1'), findsOneWidget);
        expect(find.text('Meal #2'), findsOneWidget);
        expect(find.text('View 5 contributing actions'), findsOneWidget);
        expect(find.text('Local usage context'), findsOneWidget);
        expect(find.text('Home · Dec 28, 2026'), findsOneWidget);
        expect(find.text('How this was calculated'), findsOneWidget);
        expectNoForbiddenCopy(tester);

        final node = tester.getSemantics(find.byType(InsightCardView));
        expect(node.label, contains('Strength sessions'));
        expect(node.label, contains('Dec 28–30, 2026'));
        expect(node.label, contains('Baseline'));
        expect(node.label, contains('Coverage'));
        expect(node.label, contains('Partial period'));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
      'empty, insufficient, unknown, and no-baseline states are calm',
      (tester) async {
        final empty = insightCardData(
          metricId: 'M-WRK-01',
          displayState: AnalyticsDisplayState.empty,
          value: null,
          withBaseline: false,
        );
        await pumpContent(
          tester,
          InsightCardView(data: empty, copy: const InsightCopy('en')),
        );
        expect(find.text('Nothing logged in this window'), findsWidgets);
        expect(find.textContaining('Nothing is shown as zero'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('insight-value-M-WRK-01')),
          findsNothing,
        );
        expectNoForbiddenCopy(tester);

        final insufficient = insightCardData(
          metricId: 'M-SLP-01',
          displayState: AnalyticsDisplayState.insufficientData,
          value: null,
          withBaseline: false,
          reasonCode: 'no_target',
        );
        await pumpContent(
          tester,
          InsightCardView(data: insufficient, copy: const InsightCopy('en')),
        );
        expect(find.text('Not enough data'), findsOneWidget);
        expect(
          find.text('This metric needs a personal target.'),
          findsOneWidget,
        );
        expect(find.text('0 nights'), findsNothing);

        final unknown = insightCardData(
          metricId: 'M-WRK-01',
          displayState: AnalyticsDisplayState.ready,
          value: null,
          withBaseline: false,
        );
        await pumpContent(
          tester,
          InsightCardView(data: unknown, copy: const InsightCopy('en')),
        );
        expect(find.text('Unknown'), findsOneWidget);
        expect(
          find.textContaining('Not enough data is available'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('insight-value-M-WRK-01')),
          findsNothing,
        );

        final noBaseline = insightCardData(
          metricId: 'M-WRK-01',
          displayState: AnalyticsDisplayState.noBaseline,
          value: 2,
          withBaseline: false,
        );
        await pumpContent(
          tester,
          InsightCardView(data: noBaseline, copy: const InsightCopy('en')),
        );
        expect(find.text('2 sessions'), findsOneWidget);
        expect(
          find.text(
            'The current window is reportable, but there is no baseline yet.',
          ),
          findsOneWidget,
        );
        expect(find.text('Up'), findsNothing);
        expect(find.text('Down'), findsNothing);
        expect(find.text('Steady'), findsNothing);
      },
    );

    testWidgets('tapping an action ref opens the contributor detail sheet', (
      tester,
    ) async {
      final actionRef = const AnalyticsSourceRef(
        type: AnalyticsRefType.workoutSession,
        sourceId: 1,
      );
      final data = insightCardData(
        metricId: 'M-WRK-01',
        actionRefs: [actionRef],
        contextRefs: [
          insightContextRef(
            eventId: 1,
            screenId: 'home',
            localDate: LocalDate(2026, 12, 28),
          ),
        ],
        contextConsentEnabled: true,
      );
      final contributor = InsightContributorData(
        actionRecords: [
          InsightActionRecord(
            ref: const AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: 1,
            ),
            localDate: LocalDate(2026, 12, 28),
            occurredAtUtc: null,
            origin: RecordOrigin.manual,
          ),
        ],
        contextRecords: [
          InsightContextRecord(
            eventId: 1,
            screenId: 'home',
            localDate: LocalDate(2026, 12, 28),
            occurredAtUtc: null,
          ),
        ],
        actionRefCount: 1,
        listedActionRefs: 1,
        missingActionRefs: 0,
        missingContextRefs: 0,
        contextConsentEnabled: true,
      );
      await pumpContent(
        tester,
        InsightCardView(
          data: data,
          copy: const InsightCopy('en'),
          contributorLoader: (card) async => contributor,
        ),
      );
      await tester.tap(
        find.byKey(const ValueKey('insight-action-chip-workoutSession-1')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('insight-contributor-sheet')),
        findsOneWidget,
      );
      expect(find.text('Observation details'), findsOneWidget);
      expect(find.text('Contributing actions'), findsWidgets);
      expect(find.text('Workout session #1'), findsWidgets);
      expect(find.text('Selected'), findsOneWidget);
      expect(find.text('Home · Dec 28, 2026'), findsWidgets);
      expect(find.text('insight.M-WRK-01.vs_previous'), findsOneWidget);
      expectNoForbiddenCopy(tester);

      await tester.tap(find.byKey(const Key('insight-contributor-close')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('insight-contributor-sheet')),
        findsNothing,
      );
    });

    testWidgets('contributor sheet shows consent off and can retry errors', (
      tester,
    ) async {
      final data = insightCardData(
        metricId: 'M-WRK-01',
        actionRefs: const [
          AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
        ],
        contextConsentEnabled: false,
      );
      var calls = 0;
      final contributor = InsightContributorData(
        actionRecords: [
          InsightActionRecord(
            ref: const AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: 1,
            ),
            localDate: LocalDate(2026, 12, 28),
            occurredAtUtc: null,
            origin: RecordOrigin.manual,
          ),
        ],
        contextRecords: const [],
        actionRefCount: 1,
        listedActionRefs: 1,
        missingActionRefs: 0,
        missingContextRefs: 0,
        contextConsentEnabled: false,
      );
      await pumpContent(
        tester,
        InsightCardView(
          data: data,
          copy: const InsightCopy('en'),
          contributorLoader: (card) async {
            calls++;
            if (calls == 1) throw StateError('synthetic contributor failure');
            return contributor;
          },
        ),
      );
      await tester.tap(
        find.byKey(const ValueKey('insight-action-chip-workoutSession-1')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Contributing actions could not be loaded.'),
        findsWidgets,
      );
      await tester.ensureVisible(
        find.byKey(const Key('insight-contributors-retry')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('insight-contributors-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Workout session #1'), findsWidgets);
      expect(
        find.text('Local usage context is off. No screen views are included.'),
        findsWidgets,
      );
      expect(find.text('Home · Dec 28, 2026'), findsNothing);
    });
  });

  group('InsightCardsView', () {
    testWidgets('loads cards from the engine and renders states', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(tester, InsightCardsView(engine: engine));
      expect(find.byKey(const ValueKey('insight-cards-view')), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Strength training volume'), findsOneWidget);
      expect(find.text('400 kg'), findsWidgets);
      expect(find.text('Strength sessions'), findsOneWidget);
      expect(find.text('2 sessions'), findsWidgets);
      expect(find.text('Local usage context'), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('shows opt-in local context only when consent is on', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain, usageEventsOptIn: true);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        InsightCardsView(
          engine: engine,
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-WRK-01')],
          ),
        ),
      );
      expect(find.text('Local usage context'), findsOneWidget);
      expect(find.text('Home · Dec 28, 2026'), findsOneWidget);
      expect(find.textContaining('secret-screen'), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('localizes ES cards with fallback rules', (tester) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        InsightCardsView(
          engine: engine,
          locale: 'es',
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-WRK-01')],
          ),
        ),
      );
      expect(find.text('Observaciones'), findsOneWidget);
      expect(find.text('Sesiones de fuerza'), findsOneWidget);
      expect(find.text('Actual'), findsOneWidget);
      expect(find.textContaining('Anterior'), findsWidgets);
      expect(find.textContaining('Cobertura:'), findsOneWidget);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('shows an error card and retries', (tester) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = _FlakyEngine(
        source: source,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
        domainOutputs: domain,
        metricFailures: 1,
      );
      await pumpContent(
        tester,
        InsightCardsView(
          engine: engine,
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-WRK-01')],
          ),
        ),
      );
      expect(find.text('Insights could not be loaded'), findsOneWidget);
      expect(find.byKey(const Key('insights-retry-button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('insights-retry-button')));
      await tester.pumpAndSettle();
      expect(find.text('Insights could not be loaded'), findsNothing);
      expect(find.text('Strength sessions'), findsOneWidget);
    });

    testWidgets('handles 200% text scaling without exceptions', (tester) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(
        tester,
        InsightCardsView(
          engine: engine,
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-WRK-01')],
          ),
        ),
        textScaler: const TextScaler.linear(2),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('WeeklyRecapView', () {
    testWidgets('renders up to three engine-selected ready insights', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(tester, WeeklyRecapView(engine: engine));
      expect(find.byKey(const ValueKey('weekly-recap-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('weekly-recap-card')), findsOneWidget);
      expect(find.text('Weekly recap'), findsOneWidget);
      expect(find.text('Dec 28–30, 2026 · Partial period'), findsWidgets);
      expect(find.text('3 ready observations for this week.'), findsOneWidget);
      expect(find.byType(InsightCardView), findsNWidgets(3));
      expect(find.text('Strength training volume'), findsOneWidget);
      expect(find.text('Strength sessions'), findsOneWidget);
      expect(find.text('Average recovery score'), findsOneWidget);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('empty recap shows honest empty state and partial week', (
      tester,
    ) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(tester, WeeklyRecapView(engine: engine));
      expect(find.text('No ready observations yet'), findsOneWidget);
      expect(
        find.textContaining('A recap appears when at least one metric'),
        findsOneWidget,
      );
      expect(
        find.text('No ready observations for this week yet.'),
        findsOneWidget,
      );
      expect(find.textContaining('Partial period'), findsWidgets);
      expect(find.byType(InsightCardView), findsNothing);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('localizes the recap in ES', (tester) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      await pumpContent(tester, WeeklyRecapView(engine: engine, locale: 'es'));
      expect(find.text('Resumen semanal'), findsOneWidget);
      expect(find.textContaining('Periodo parcial'), findsWidgets);
      expect(find.textContaining('observaciones listas'), findsWidgets);
      expectNoForbiddenCopy(tester);
    });

    testWidgets('recap error state retries', (tester) async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = _FlakyEngine(
        source: source,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
        domainOutputs: domain,
        recapFailures: 1,
      );
      await pumpContent(tester, WeeklyRecapView(engine: engine));
      expect(find.text('Insights could not be loaded'), findsOneWidget);
      expect(
        find.byKey(const Key('weekly-recap-retry-button')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('weekly-recap-retry-button')));
      await tester.pumpAndSettle();
      expect(find.text('Insights could not be loaded'), findsNothing);
      expect(find.byType(InsightCardView), findsNWidgets(3));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/insights/insights.dart';

import 'analytics_test_support.dart';
import 'insight_test_support.dart';

void main() {
  group('InsightPresentationService card mapping', () {
    test(
      'loads configured cards in order and copies engine fields exactly',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        seedInsightFixtures(source, domain);
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);

        final loaded = await service.loadCards();
        expect(loaded.contextConsentEnabled, isFalse);
        expect(loaded.cards.map((card) => card.metricId).toList(), [
          'M-WRK-04',
          'M-WRK-01',
          'M-SLP-02',
          'M-NUT-02',
          'M-HYD-01',
          'M-ECO-01',
        ]);

        const expectedGrains = <String, AnalyticsGrain?>{
          'M-WRK-04': AnalyticsGrain.week,
          'M-WRK-01': null,
          'M-SLP-02': null,
          'M-NUT-02': null,
          'M-HYD-01': null,
          'M-ECO-01': AnalyticsGrain.week,
        };
        for (final card in loaded.cards) {
          final insight = await engine.queryMetric(
            metricId: card.metricId,
            grain: expectedGrains[card.metricId],
          );
          expect(card.insightId, insight.insightId, reason: card.metricId);
          expect(
            card.window.start,
            insight.window.start,
            reason: card.metricId,
          );
          expect(card.window.end, insight.window.end, reason: card.metricId);
          expect(
            card.window.grain,
            insight.window.grain,
            reason: card.metricId,
          );
          expect(
            card.window.partial,
            insight.window.partial,
            reason: card.metricId,
          );
          expect(card.value, insight.value, reason: card.metricId);
          expect(card.unit, insight.unit, reason: card.metricId);
          expect(
            card.baseline?.value,
            insight.baseline?.value,
            reason: card.metricId,
          );
          expect(
            card.baseline?.window.start,
            insight.baseline?.window.start,
            reason: card.metricId,
          );
          expect(
            card.coverage.status,
            insight.coverage.status,
            reason: card.metricId,
          );
          expect(
            card.coverage.observed,
            insight.coverage.observed,
            reason: card.metricId,
          );
          expect(
            card.coverage.expected,
            insight.coverage.expected,
            reason: card.metricId,
          );
          expect(
            card.coverage.ratio,
            insight.coverage.ratio,
            reason: card.metricId,
          );
          expect(card.copyKey, insight.copyKey, reason: card.metricId);
          expect(
            card.displayState,
            insight.displayState,
            reason: card.metricId,
          );
          expect(card.reasonCode, insight.reasonCode, reason: card.metricId);
          expect(card.direction, insight.direction, reason: card.metricId);
          expect(card.delta, insight.delta, reason: card.metricId);
          expect(card.actionRefs, insight.actionRefs, reason: card.metricId);
          expect(
            card.actionRefCount,
            insight.actionRefCount,
            reason: card.metricId,
          );
          expect(card.contextRefs, isEmpty, reason: card.metricId);
          expect(
            card.importedSourceRowCount,
            insight.importedSourceRowCount,
            reason: card.metricId,
          );
        }

        final volume = loaded.cards.firstWhere((c) => c.metricId == 'M-WRK-04');
        expect(volume.displayState, AnalyticsDisplayState.ready);
        expect(volume.value, 400);
        expect(volume.baseline?.value, 400);
        expect(volume.window.partial, isTrue);
        expect(volume.copyKey, 'insight.M-WRK-04.vs_previous');
        expect(volume.actionRefs, isNotEmpty);

        final sessions = loaded.cards.firstWhere(
          (c) => c.metricId == 'M-WRK-01',
        );
        expect(sessions.displayState, AnalyticsDisplayState.ready);
        expect(sessions.value, 2);
        expect(sessions.actionRefs, [
          const AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
          const AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 2,
          ),
        ]);
      },
    );

    test('supports every v1.0 metric and validates config', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final all = InsightCardsConfig(
        cards: [
          for (final spec in AnalyticsMetricRegistry.metrics)
            InsightCardSpec(spec.id),
        ],
      );
      final loaded = await service.loadCards(config: all);
      expect(
        loaded.cards.map((c) => c.metricId).toList(),
        AnalyticsMetricRegistry.metricIds,
      );

      expect(
        () => const InsightCardsConfig(
          cards: [InsightCardSpec('M-UNKNOWN')],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const InsightCardsConfig(
          cards: [
            InsightCardSpec('M-WRK-01', grain: AnalyticsGrain.goalPeriod),
          ],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const InsightCardsConfig(
          cards: [InsightCardSpec('M-GOAL-01', grain: AnalyticsGrain.week)],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const InsightCardsConfig(
          cards: [InsightCardSpec('M-GOAL-01')],
        ).validate(),
        returnsNormally,
      );
    });

    test(
      'maps empty/insufficient/unknown states honestly from the engine',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);
        final config = InsightCardsConfig(
          cards: [
            const InsightCardSpec('M-WRK-01'),
            const InsightCardSpec('M-SLP-01'),
            const InsightCardSpec('M-ECO-01'),
            const InsightCardSpec('M-AV-01'),
            const InsightCardSpec('M-GOAL-01'),
            const InsightCardSpec('M-COV-01'),
          ],
        );
        final loaded = await service.loadCards(config: config);
        for (final card in loaded.cards) {
          final insight = await engine.queryMetric(metricId: card.metricId);
          expect(
            card.displayState,
            insight.displayState,
            reason: card.metricId,
          );
          expect(card.reasonCode, insight.reasonCode, reason: card.metricId);
          expect(card.value, insight.value, reason: card.metricId);
          expect(card.actionRefs, isEmpty, reason: card.metricId);
          expect(card.actionRefCount, 0, reason: card.metricId);
          expect(card.contextRefs, isEmpty, reason: card.metricId);
        }
        final sessions = loaded.cards.firstWhere(
          (c) => c.metricId == 'M-WRK-01',
        );
        expect(sessions.displayState, AnalyticsDisplayState.empty);
        expect(sessions.value, isNull);
        expect(sessions.copyKey, 'insight.M-WRK-01.empty');
        final economy = loaded.cards.firstWhere(
          (c) => c.metricId == 'M-ECO-01',
        );
        expect(economy.displayState, AnalyticsDisplayState.insufficientData);
        expect(economy.reasonCode, 'source_unreadable');
        final coverage = loaded.cards.firstWhere(
          (c) => c.metricId == 'M-COV-01',
        );
        expect(coverage.coverage.mode, AnalyticsCoverageMode.meta);
      },
    );

    test(
      'missing target remains insufficient with no fabricated value',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        source.profile = profileSnapshot(
          sleepTargetMin: null,
          sleepTargetMax: null,
        );
        source.sleepNights = [
          for (var day = 17; day <= 30; day++)
            sleepNight(
              id: 200 + day,
              localNightDate: LocalDate(2026, 12, day),
              recoveryScore: 70,
            ),
        ];
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);
        final loaded = await service.loadCards(
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-SLP-01')],
          ),
        );
        final card = loaded.cards.single;
        expect(card.displayState, AnalyticsDisplayState.insufficientData);
        expect(card.reasonCode, 'no_target');
        expect(card.value, isNull);
        final engineInsight = await engine.queryMetric(metricId: 'M-SLP-01');
        expect(card.actionRefs, isNotEmpty);
        expect(card.actionRefs, engineInsight.actionRefs);
      },
    );
  });

  group('weekly recap selection', () {
    test('copies engine priority selection and window', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final engineRecap = await engine.queryWeeklyRecap();
      expect(engineRecap, isNotEmpty);
      expect(
        engineRecap.every((i) => i.displayState == AnalyticsDisplayState.ready),
        isTrue,
      );
      expect(engineRecap.map((i) => i.metricId).take(3).toList(), [
        'M-WRK-04',
        'M-WRK-01',
        'M-SLP-02',
      ]);

      final recap = await service.loadWeeklyRecap();
      expect(
        recap.cards.map((c) => c.metricId).toList(),
        engineRecap.take(3).map((i) => i.metricId).toList(),
      );
      expect(recap.cards.length, lessThanOrEqualTo(3));
      expect(
        recap.cards.every((c) => c.displayState == AnalyticsDisplayState.ready),
        isTrue,
      );
      expect(recap.window.start, LocalDate(2026, 12, 28));
      expect(recap.window.end, LocalDate(2026, 12, 30));
      expect(recap.window.partial, isTrue);
      expect(recap.isPartial, isTrue);
      expect(recap.contextConsentEnabled, isFalse);
      for (final card in recap.cards) {
        final insight = await engine.queryMetric(
          metricId: card.metricId,
          grain: AnalyticsGrain.week,
        );
        expect(card.value, insight.value, reason: card.metricId);
        expect(card.copyKey, insight.copyKey, reason: card.metricId);
      }

      final limited = await service.loadWeeklyRecap(maxInsights: 1);
      expect(limited.cards.map((c) => c.metricId).toList(), ['M-WRK-04']);
    });

    test('empty recap is honest and still labels the current week', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final recap = await service.loadWeeklyRecap();
      expect(recap.cards, isEmpty);
      expect(recap.window.start, LocalDate(2026, 12, 28));
      expect(recap.window.end, LocalDate(2026, 12, 30));
      expect(recap.window.partial, isTrue);
      expect(
        const InsightCopy('en').recapCount(0),
        'No ready observations for this week yet.',
      );
    });

    test(
      'recap skips non-ready metrics instead of inventing content',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        source.profile = profileSnapshot();
        // Current week workouts only: no baseline, so M-WRK-01 is no_baseline.
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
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
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 29),
          ),
        ];
        domain.exerciseMappings = {
          'ex-chest': const AnalyticsExerciseMapping(
            exerciseId: 'ex-chest',
            targetGroupIds: {'chest'},
            supportingGroupIds: {'triceps'},
          ),
        };
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);
        final workoutInsight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          grain: AnalyticsGrain.week,
        );
        expect(workoutInsight.displayState, isNot(AnalyticsDisplayState.ready));
        final recap = await service.loadWeeklyRecap();
        expect(
          recap.cards.where((card) => card.metricId == 'M-WRK-01'),
          isEmpty,
        );
        expect(
          recap.cards.every(
            (card) => card.displayState == AnalyticsDisplayState.ready,
          ),
          isTrue,
        );
      },
    );
  });

  group('consent, filtering, action refs, and provenance', () {
    test(
      'opt-in context is filtered to allowlisted in-window screens',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        seedInsightFixtures(source, domain, usageEventsOptIn: true);
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);
        final loaded = await service.loadCards(
          config: const InsightCardsConfig(
            cards: [InsightCardSpec('M-WRK-01')],
          ),
        );
        expect(loaded.contextConsentEnabled, isTrue);
        final card = loaded.cards.single;
        expect(card.contextRefs.map((ref) => ref.eventId).toList(), [
          1,
          2,
          3,
          4,
        ]);
        final engineInsight = await engine.queryMetric(metricId: 'M-WRK-01');
        // The raw engine fake exposes the non-allowlisted row; the
        // presentation service filters it out (the production source adapter
        // also enforces the allowlist on read).
        expect(engineInsight.contextRefs.map((ref) => ref.eventId).toList(), [
          1,
          2,
          3,
          4,
          6,
        ]);

        final contributors = await service.loadContributors(card);
        expect(contributors.contextConsentEnabled, isTrue);
        expect(contributors.contextRecords.map((r) => r.eventId).toList(), [
          1,
          2,
          3,
          4,
        ]);
        expect(contributors.contextRecords.map((r) => r.screenId).toList(), [
          'home',
          'training',
          'nutrition',
          'profile',
        ]);
        expect(contributors.actionRecords, isNotEmpty);
        expect(
          contributors.actionRecords.map((r) => r.ref).toList(),
          card.actionRefs,
        );
        expect(
          contributors.actionRecords.every(
            (r) => r.origin == RecordOrigin.manual,
          ),
          isTrue,
        );
      },
    );

    test('opt-out hides context and never calls it evidence', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain, usageEventsOptIn: false);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final loaded = await service.loadCards(
        config: const InsightCardsConfig(cards: [InsightCardSpec('M-WRK-01')]),
      );
      expect(loaded.contextConsentEnabled, isFalse);
      final card = loaded.cards.single;
      expect(card.contextRefs, isEmpty);
      final contributors = await service.loadContributors(card);
      expect(contributors.contextConsentEnabled, isFalse);
      expect(contributors.contextRecords, isEmpty);

      // Defense in depth: a stale card carrying context refs is still hidden
      // while the current profile has opt-in off.
      final stale = insightCardData(
        contextConsentEnabled: true,
        contextRefs: [insightContextRef(eventId: 1, screenId: 'home')],
        actionRefs: const [
          AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
        ],
      );
      final staleContributors = await service.loadContributors(stale);
      expect(staleContributors.contextConsentEnabled, isFalse);
      expect(staleContributors.contextRecords, isEmpty);
      expect(staleContributors.actionRecords, hasLength(1));
    });

    test(
      'contributor loader re-filters context and reports missing rows',
      () async {
        final source = FakeAnalyticsSource();
        final domain = FakeDomainOutputs();
        seedInsightFixtures(source, domain, usageEventsOptIn: true);
        final engine = buildAnalyticsEngine(source, domain: domain);
        final service = InsightPresentationService(engine: engine);
        final card = insightCardData(
          contextConsentEnabled: true,
          contextRefs: [
            insightContextRef(
              eventId: 1,
              screenId: 'home',
              localDate: LocalDate(2026, 12, 28),
            ),
            insightContextRef(
              eventId: 6,
              screenId: 'secret-screen',
              localDate: LocalDate(2026, 12, 29),
            ),
            insightContextRef(
              eventId: 5,
              screenId: 'home',
              localDate: LocalDate(2026, 12, 1),
            ),
          ],
          actionRefs: const [
            AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: 1,
            ),
            AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: 2,
            ),
          ],
        );
        final contributors = await service.loadContributors(card);
        expect(contributors.contextRecords.map((r) => r.eventId).toList(), [1]);

        source.missingRefs = {
          const AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
        };
        final missing = await service.loadContributors(card);
        expect(missing.actionRecords.map((r) => r.ref.sourceId).toList(), [2]);
        expect(missing.missingActionRefs, 1);
      },
    );

    test('capped action refs are reported without fabricating rows', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final card = insightCardData(
        actionRefs: const [
          AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
          AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 2,
          ),
        ],
        actionRefCount: 60,
      );
      final contributors = await service.loadContributors(card);
      expect(contributors.isCapped, isTrue);
      expect(contributors.actionRefCount, 60);
      expect(contributors.listedActionRefs, 2);
      expect(contributors.actionRecords, hasLength(2));
      expect(
        const InsightCopy('en').cappedContributors(2, 60),
        'Showing the first 2 of 60 contributing actions.',
      );
    });

    test('service is read-only and adds no tracking or streams', () async {
      final source = FakeAnalyticsSource();
      final domain = FakeDomainOutputs();
      seedInsightFixtures(source, domain, usageEventsOptIn: true);
      final engine = buildAnalyticsEngine(source, domain: domain);
      final service = InsightPresentationService(engine: engine);
      final eventsBefore = List.of(source.usageEvents);
      final loaded = await service.loadCards();
      await service.loadWeeklyRecap();
      await service.loadContributors(loaded.cards.first);
      expect(source.usageEvents, eventsBefore);
      expect(source.invalidationsListenCount, 0);
      expect(source.totalReads, greaterThan(0));
      expect(source.calls.any((call) => call.contains('usage')), isTrue);
    });
  });
}

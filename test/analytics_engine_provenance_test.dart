import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

import 'analytics_test_support.dart';

class _ThrowingDomainOutputs extends AnalyticsDomainOutputs {
  const _ThrowingDomainOutputs();

  @override
  Future<ZenLedgerBalance?> readBalance({required LocalDate through}) async {
    throw StateError('ledger unavailable');
  }
}

void main() {
  late FakeAnalyticsSource source;
  late FakeDomainOutputs domain;
  late AnalyticsEngine engine;

  setUp(() {
    source = FakeAnalyticsSource();
    domain = FakeDomainOutputs();
    engine = buildAnalyticsEngine(source, domain: domain);
  });

  void seedTwoByTwoStrengthSessions() {
    source.workoutSessions = [
      workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
      workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
      workoutSession(id: 11, localDate: LocalDate(2026, 12, 18)),
      workoutSession(id: 12, localDate: LocalDate(2026, 12, 19)),
    ];
    source.workoutSets = [
      workoutSet(id: 101, workoutLogId: 1, localDate: LocalDate(2026, 12, 25)),
      workoutSet(id: 102, workoutLogId: 2, localDate: LocalDate(2026, 12, 26)),
      workoutSet(id: 111, workoutLogId: 11, localDate: LocalDate(2026, 12, 18)),
      workoutSet(id: 112, workoutLogId: 12, localDate: LocalDate(2026, 12, 19)),
    ];
  }

  group('provenance, context refs, and determinism', () {
    test(
      'action_refs are sorted, capped at 50, and action_ref_count reports the total',
      () async {
        final sessions = <AnalyticsWorkoutSessionRow>[];
        final sets = <AnalyticsWorkoutSetRow>[];
        for (var id = 1; id <= 60; id++) {
          sessions.add(
            workoutSession(id: id, localDate: LocalDate(2026, 12, 25)),
          );
          sets.add(
            workoutSet(
              id: 1000 + id,
              workoutLogId: id,
              localDate: LocalDate(2026, 12, 25),
            ),
          );
        }
        sessions.add(
          workoutSession(id: 101, localDate: LocalDate(2026, 12, 18)),
        );
        sessions.add(
          workoutSession(id: 102, localDate: LocalDate(2026, 12, 19)),
        );
        sets.add(
          workoutSet(
            id: 1101,
            workoutLogId: 101,
            localDate: LocalDate(2026, 12, 18),
          ),
        );
        sets.add(
          workoutSet(
            id: 1102,
            workoutLogId: 102,
            localDate: LocalDate(2026, 12, 19),
          ),
        );
        source.workoutSessions = sessions;
        source.workoutSets = sets;

        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 60);
        expect(insight.actionRefCount, 60);
        expect(insight.actionRefs.length, 50);
        expect(insight.actionRefs.map((ref) => ref.sourceId).toList(), [
          for (var id = 1; id <= 50; id++) id,
        ]);
        expect(
          insight.actionRefs.every(
            (ref) => ref.type == AnalyticsRefType.workoutSession,
          ),
          isTrue,
        );
        final json = insight.toJson();
        expect((json['action_refs'] as List).length, 50);
        expect(json['action_ref_count'], 60);
        expect((json['action_refs'] as List).first, {
          'type': 'workout_session',
          'id': 1,
        });
      },
    );

    test(
      'opt-in usage context refs are filtered to the window and capped at 20',
      () async {
        source.profile = profileSnapshot(usageEventsOptIn: true);
        seedTwoByTwoStrengthSessions();
        source.usageEvents = [
          for (var id = 1; id <= 25; id++)
            usageContextRow(id: id, screenId: 'screen-$id'),
          usageContextRow(
            id: 0,
            screenId: 'outside-window',
            localDate: LocalDate(2026, 12, 1),
          ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 2);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2]);
        expect(insight.contextRefs.length, 20);
        expect(insight.contextRefs.map((ref) => ref.eventId).toList(), [
          for (var id = 1; id <= 20; id++) id,
        ]);
        expect(insight.contextRefs.first.screenId, 'screen-1');
        expect(insight.contextRefs.first.localDate, analyticsAnchor);
        expect(
          insight.toJson()['context_refs']!.toString().contains(
            'outside-window',
          ),
          isFalse,
        );
        expect(source.calls.any((call) => call.startsWith('usage:')), isTrue);
      },
    );

    test(
      'usage context is all-or-nothing with consent and never changes values',
      () async {
        source.profile = profileSnapshot(usageEventsOptIn: false);
        seedTwoByTwoStrengthSessions();
        source.usageEvents = [
          for (var id = 1; id <= 25; id++) usageContextRow(id: id),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 2);
        expect(insight.contextRefs, isEmpty);
        expect(source.calls.any((call) => call.startsWith('usage:')), isFalse);
        expect(insight.toJson()['context_refs'], isEmpty);
      },
    );

    test(
      'deleted or unauthorized refs are dropped from action and context refs',
      () async {
        source.profile = profileSnapshot(usageEventsOptIn: true);
        seedTwoByTwoStrengthSessions();
        source.usageEvents = [
          usageContextRow(id: 1),
          usageContextRow(id: 2),
          usageContextRow(id: 3),
        ];
        source.missingRefs = {
          const AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 2,
          ),
          const AnalyticsSourceRef(
            type: AnalyticsRefType.usageEvent,
            sourceId: 2,
          ),
        };
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1]);
        expect(insight.actionRefCount, 1);
        expect(insight.contextRefs.map((ref) => ref.eventId), [1, 3]);
        expect(insight.value, 2);
      },
    );

    test(
      'imported workout rows count; imported nutrition rows are labelled separately',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
          workoutSession(id: 3, localDate: LocalDate(2026, 12, 27)),
          workoutSession(id: 4, localDate: LocalDate(2026, 12, 28)),
          workoutSession(
            id: 21,
            localDate: LocalDate(2026, 12, 25),
            origin: RecordOrigin.imported,
          ),
          workoutSession(
            id: 22,
            localDate: LocalDate(2026, 12, 26),
            origin: RecordOrigin.imported,
          ),
          workoutSession(id: 11, localDate: LocalDate(2026, 12, 18)),
          workoutSession(id: 12, localDate: LocalDate(2026, 12, 19)),
        ];
        source.workoutSets = [
          for (final entry in [
            (101, 1, LocalDate(2026, 12, 25)),
            (102, 2, LocalDate(2026, 12, 26)),
            (103, 3, LocalDate(2026, 12, 27)),
            (104, 4, LocalDate(2026, 12, 28)),
            (121, 21, LocalDate(2026, 12, 25)),
            (122, 22, LocalDate(2026, 12, 26)),
            (111, 11, LocalDate(2026, 12, 18)),
            (112, 12, LocalDate(2026, 12, 19)),
          ])
            workoutSet(
              id: entry.$1,
              workoutLogId: entry.$2,
              localDate: entry.$3,
              origin: entry.$2 >= 21 && entry.$2 <= 22
                  ? RecordOrigin.imported
                  : RecordOrigin.manual,
            ),
        ];
        final workout = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(workout.displayState, AnalyticsDisplayState.ready);
        expect(workout.value, 6);
        expect(workout.importedSourceRowCount, 0);
        expect(workout.actionRefs.map((ref) => ref.sourceId).toList(), [
          1,
          2,
          3,
          4,
          21,
          22,
        ]);

        source.meals = [
          for (var i = 0; i < 4; i++)
            meal(
              id: 1 + i,
              localDate: LocalDate(2026, 12, 24 + i),
              colors: const {MealColor.red},
            ),
          for (var i = 0; i < 4; i++)
            meal(
              id: 11 + i,
              localDate: LocalDate(2026, 12, 17 + i),
              colors: const {MealColor.red},
            ),
          meal(
            id: 21,
            localDate: LocalDate(2026, 12, 24),
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
              MealColor.whiteBrown,
            },
            origin: RecordOrigin.imported,
          ),
        ];
        final nutrition = await engine.queryMetric(
          metricId: 'M-NUT-01',
          today: analyticsAnchor,
        );
        expect(nutrition.displayState, AnalyticsDisplayState.ready);
        expect(nutrition.value, 1.0);
        expect(nutrition.importedSourceRowCount, 1);
        expect(nutrition.valueComponents!['meals_logged'], 4);
        expect(nutrition.actionRefs.map((ref) => ref.sourceId).toList(), [
          1,
          2,
          3,
          4,
        ]);
      },
    );

    test(
      'window anchor uses the injected local-day service, not UTC date',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
          workoutSession(id: 11, localDate: LocalDate(2026, 12, 18)),
          workoutSession(id: 12, localDate: LocalDate(2026, 12, 19)),
        ];
        source.workoutSets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            localDate: LocalDate(2026, 12, 25),
          ),
          workoutSet(
            id: 102,
            workoutLogId: 2,
            localDate: LocalDate(2026, 12, 26),
          ),
          workoutSet(
            id: 111,
            workoutLogId: 11,
            localDate: LocalDate(2026, 12, 18),
          ),
          workoutSet(
            id: 112,
            workoutLogId: 12,
            localDate: LocalDate(2026, 12, 19),
          ),
        ];
        final utcInstant = DateTime.utc(2026, 12, 31, 2);
        final localEngine = buildAnalyticsEngine(
          source,
          domain: domain,
          nowUtc: utcInstant,
          today: analyticsAnchor,
        );
        final insight = await localEngine.queryMetric(metricId: 'M-WRK-01');
        expect(insight.window.start, LocalDate(2026, 12, 24));
        expect(insight.window.end, LocalDate(2026, 12, 30));
        expect(insight.window.timezone, 'local');
        expect(insight.generatedAt, utcInstant);
        expect(insight.generatedAt.isUtc, isTrue);
        expect(source.calls, contains('sessions:2026-12-24..2026-12-30'));
        expect(
          source.calls.any((call) => call.contains('2026-12-31')),
          isFalse,
        );
      },
    );

    test(
      'sleep metrics bucket by captured local wake date, not UTC end date',
      () async {
        source.profile = profileSnapshot();
        source.sleepNights = [
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 1 + i,
              localNightDate: LocalDate(2026, 12, 24 + i),
              durationMin: 480,
            ),
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 11 + i,
              localNightDate: LocalDate(2026, 12, 17 + i),
              durationMin: 480,
            ),
          // Captured local wake date is in the baseline window even though the
          // UTC end instant is on the current window's last date.
          AnalyticsSleepRow(
            id: 30,
            sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
            sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
            localNightDate: LocalDate(2026, 12, 23),
            durationMin: 480,
            qualityScore: 4,
            recoveryFeeling: 3,
            recoveryScore: null,
            origin: RecordOrigin.manual,
            occurredAtUtc: analyticsBaseUtc,
            createdAtUtc: analyticsBaseUtc,
            updatedAtUtc: analyticsBaseUtc,
          ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 4);
        expect(insight.coverage.observed, 4);
        expect(insight.baseline!.window.end, LocalDate(2026, 12, 23));
      },
    );

    test(
      'insight IDs are deterministic and change with window or target coefficients',
      () async {
        source.profile = profileSnapshot();
        source.sleepNights = [
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 1 + i,
              localNightDate: LocalDate(2026, 12, 24 + i),
              durationMin: 480,
            ),
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 11 + i,
              localNightDate: LocalDate(2026, 12, 17 + i),
              durationMin: 480,
            ),
        ];
        final first = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        final second = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(first.insightId, second.insightId);
        expect(first.insightId, startsWith('sha1:'));

        final otherDay = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: LocalDate(2026, 12, 29),
        );
        expect(otherDay.insightId, isNot(first.insightId));

        source.profile = profileSnapshot(sleepTargetMax: 600);
        final changedTarget = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(changedTarget.insightId, isNot(first.insightId));
        expect(changedTarget.target!.max, 600);
      },
    );

    test(
      'generated_at comes from the injected local-day clock and JSON has no causal prose fields',
      () async {
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.generatedAt, analyticsNowUtc);
        final json = insight.toJson();
        final serialized = json.toString().toLowerCase();
        expect(serialized.contains('because'), isFalse);
        expect(serialized.contains('caused'), isFalse);
        expect(serialized.contains('treatment'), isFalse);
        expect(serialized.contains('diagnosis'), isFalse);
        expect(serialized.contains('calorie'), isFalse);
        expect(
          insight.copyKey,
          matches(RegExp(r'^insight\.M-[A-Z0-9-]+\.[a-z_]+$')),
        );
        expect(
          json.keys,
          containsAll(<String>[
            'schema_version',
            'insight_id',
            'metric_id',
            'window',
            'value',
            'unit',
            'value_components',
            'baseline',
            'delta',
            'delta_percent',
            'direction',
            'improvement_sign',
            'coverage',
            'action_refs',
            'action_ref_count',
            'context_refs',
            'copy_key',
            'display_state',
            'reason_code',
            'generated_at',
          ]),
        );
      },
    );

    test(
      'domain adapter failures become insufficient_data without throwing',
      () async {
        final failingEngine = buildAnalyticsEngine(
          source,
          domain: const _ThrowingDomainOutputs(),
          today: analyticsAnchor,
        );
        final insight = await failingEngine.queryMetric(
          metricId: 'M-ECO-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'source_unreadable');
        expect(insight.value, isNull);
        expect(insight.coverage.minimumMet, isFalse);
      },
    );

    test(
      'queries are read-only and do not subscribe to invalidations',
      () async {
        source.profile = profileSnapshot(usageEventsOptIn: true);
        seedTwoByTwoStrengthSessions();
        source.workoutSessions.add(
          workoutSession(
            id: 30,
            kind: WorkoutKind.cardio,
            durationMin: 30,
            localDate: LocalDate(2026, 12, 27),
          ),
        );
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            colors: const {MealColor.red},
          ),
        ];
        source.waterLogs = [
          waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 27)),
        ];
        source.sleepNights = [
          sleepNight(
            id: 1,
            localNightDate: LocalDate(2026, 12, 27),
            recoveryScore: 70,
          ),
        ];
        source.goalRows = [goalRow(id: 7)];
        source.ledgerEntries = [
          ledgerRow(id: 1, amount: 5, localDate: LocalDate(2026, 12, 28)),
        ];
        source.usageEvents = [usageContextRow(id: 1)];
        domain.balances[analyticsAnchor.iso8601] = ledgerBalance(
          balance: 5,
          through: analyticsAnchor,
        );
        domain.scoreboards[analyticsAnchor.iso8601] = scoreboard(
          currentWorkoutStreak: 1,
          lastWorkoutLocalDate: analyticsAnchor,
        );
        domain.activeGoal = goalProgress(goalId: 7);
        final before = <String, int>{
          'sessions': source.workoutSessions.length,
          'sets': source.workoutSets.length,
          'meals': source.meals.length,
          'sleep': source.sleepNights.length,
          'water': source.waterLogs.length,
          'goals': source.goalRows.length,
          'ledger': source.ledgerEntries.length,
          'usage': source.usageEvents.length,
        };

        await engine.queryAllMetrics(today: analyticsAnchor);
        await engine.queryWeeklyRecap(today: analyticsAnchor);

        expect(source.invalidationsListenCount, 0);
        expect(source.totalReads, greaterThan(0));
        expect(source.resolveCalls, greaterThan(0));
        expect(source.workoutSessions.length, before['sessions']);
        expect(source.workoutSets.length, before['sets']);
        expect(source.meals.length, before['meals']);
        expect(source.sleepNights.length, before['sleep']);
        expect(source.waterLogs.length, before['water']);
        expect(source.goalRows.length, before['goals']);
        expect(source.ledgerEntries.length, before['ledger']);
        expect(source.usageEvents.length, before['usage']);
        expect(
          source.calls.every(
            (call) => const [
              'sessions:',
              'sets:',
              'meals:',
              'sleep:',
              'water:',
              'goals:',
              'ledger:',
              'profile',
              'usage:',
            ].any(call.startsWith),
          ),
          isTrue,
        );
        expect(
          domain.calls.every(
            (call) => const [
              'balance:',
              'scoreboard:',
              'avatar:',
              'goal:',
              'recovery:',
              'mapping:',
            ].any(call.startsWith),
          ),
          isTrue,
        );
      },
    );
  });
}

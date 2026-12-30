import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

import 'analytics_test_support.dart';

void main() {
  late FakeAnalyticsSource source;
  late FakeDomainOutputs domain;
  late AnalyticsEngine engine;

  setUp(() {
    source = FakeAnalyticsSource();
    domain = FakeDomainOutputs();
    engine = buildAnalyticsEngine(source, domain: domain);
  });

  group('general insight shape and empty states', () {
    test('unknown metric IDs and goalPeriod grains are rejected', () async {
      await expectLater(
        engine.queryMetric(metricId: 'M-WRK-99'),
        throwsArgumentError,
      );
      await expectLater(
        engine.queryMetric(
          metricId: 'M-WRK-01',
          grain: AnalyticsGrain.goalPeriod,
        ),
        throwsArgumentError,
      );
    });

    test(
      'empty workout window returns empty state with deterministic fields',
      () async {
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.schemaVersion, 1);
        expect(insight.metricId, 'M-WRK-01');
        expect(insight.displayState, AnalyticsDisplayState.empty);
        expect(insight.value, isNull);
        expect(insight.unit, 'sessions');
        expect(insight.reasonCode, isNull);
        expect(insight.coverage.mode, AnalyticsCoverageMode.records);
        expect(insight.coverage.status, AnalyticsCoverageStatus.empty);
        expect(insight.coverage.minimumMet, isFalse);
        expect(insight.coverage.ratio, isNull);
        expect(insight.actionRefs, isEmpty);
        expect(insight.actionRefCount, 0);
        expect(insight.contextRefs, isEmpty);
        expect(insight.primaryOrigin, RecordOrigin.manual);
        expect(insight.importedSourceRowCount, 0);
        expect(insight.copyKey, 'insight.M-WRK-01.empty');
        expect(insight.window.grain, AnalyticsGrain.rolling7);
        expect(insight.window.start, LocalDate(2026, 12, 24));
        expect(insight.window.end, LocalDate(2026, 12, 30));
        expect(insight.window.timezone, 'local');
        expect(insight.window.partial, isFalse);
        expect(insight.baseline, isNull);
        expect(insight.target, isNull);
        expect(insight.direction, isNull);
        expect(insight.delta, isNull);
        expect(insight.improvementSign, AnalyticsImprovementSign.up);
        expect(insight.generatedAt, analyticsNowUtc);
        expect(insight.insightId, startsWith('sha1:'));
        expect(insight.insightId.length, 45);
        expect(insight.toJson()['display_state'], 'empty');
        expect(insight.toJson()['schema_version'], 1);
      },
    );

    test('missing sleep target is insufficient_data with no_target', () async {
      source.profile = profileSnapshot(
        sleepTargetMin: null,
        sleepTargetMax: null,
      );
      source.sleepNights = [
        for (var day = 24; day <= 27; day++)
          sleepNight(id: day, localNightDate: LocalDate(2026, 12, day)),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.reasonCode, 'no_target');
      expect(insight.value, isNull);
      expect(insight.target, isNull);
      expect(insight.coverage.mode, AnalyticsCoverageMode.calendar);
      expect(insight.actionRefs, isNotEmpty);
    });

    test('missing recovery target and water target report no_target', () async {
      source.profile = profileSnapshot(
        sleepTargetMin: null,
        sleepTargetMax: null,
        waterTargetCups: null,
      );
      source.waterLogs = [
        waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 27)),
      ];
      final hydration = await engine.queryMetric(
        metricId: 'M-HYD-01',
        today: analyticsAnchor,
      );
      expect(hydration.displayState, AnalyticsDisplayState.insufficientData);
      expect(hydration.reasonCode, 'no_target');
      expect(hydration.value, isNull);

      source.sleepNights = [
        for (var day = 24; day <= 27; day++)
          sleepNight(
            id: day,
            localNightDate: LocalDate(2026, 12, day),
            recoveryScore: 80,
          ),
      ];
      final recovery = await engine.queryMetric(
        metricId: 'M-SLP-02',
        today: analyticsAnchor,
      );
      expect(recovery.displayState, AnalyticsDisplayState.insufficientData);
      expect(recovery.reasonCode, 'no_target');
      expect(recovery.value, isNull);
    });

    test('authoritative outputs with no state are empty, not zero', () async {
      final avatar = await engine.queryMetric(
        metricId: 'M-AV-01',
        today: analyticsAnchor,
      );
      expect(avatar.displayState, AnalyticsDisplayState.empty);
      expect(avatar.reasonCode, 'no_avatar_state');
      expect(avatar.value, isNull);
      expect(avatar.coverage.mode, AnalyticsCoverageMode.authoritative);
      expect(avatar.coverage.status, AnalyticsCoverageStatus.empty);
      expect(avatar.coverage.minimumMet, isFalse);
      expect(avatar.baseline, isNull);

      final goal = await engine.queryMetric(
        metricId: 'M-GOAL-01',
        today: analyticsAnchor,
      );
      expect(goal.displayState, AnalyticsDisplayState.insufficientData);
      expect(goal.reasonCode, 'no_goal');
      expect(goal.value, isNull);
      expect(goal.coverage.status, AnalyticsCoverageStatus.insufficient);

      final economy = await engine.queryMetric(
        metricId: 'M-ECO-01',
        today: analyticsAnchor,
      );
      expect(economy.displayState, AnalyticsDisplayState.insufficientData);
      expect(economy.reasonCode, 'source_unreadable');
      expect(economy.value, isNull);

      final streak = await engine.queryMetric(
        metricId: 'M-ECO-02',
        today: analyticsAnchor,
      );
      expect(streak.displayState, AnalyticsDisplayState.insufficientData);
      expect(streak.reasonCode, 'source_unreadable');
    });

    test(
      'queryAllMetrics returns all 18 metrics without throwing on empty data',
      () async {
        final results = await engine.queryAllMetrics(today: analyticsAnchor);
        expect(results.keys, AnalyticsMetricRegistry.metricIds);
        expect(results.length, 18);
        for (final insight in results.values) {
          expect(insight.schemaVersion, 1);
          expect(insight.insightId, startsWith('sha1:'));
          expect(insight.generatedAt, analyticsNowUtc);
          expect(insight.window.timezone, 'local');
          expect(insight.toJson().containsKey('value'), isTrue);
        }
        expect(results['M-COV-01']!.displayState, AnalyticsDisplayState.empty);
        expect(results['M-COV-01']!.coverage.mode, AnalyticsCoverageMode.meta);
        expect(
          results['M-COV-01']!.coverage.status,
          AnalyticsCoverageStatus.notApplicable,
        );
        expect(results['M-COV-01']!.coverage.minimumMet, isFalse);
      },
    );
  });

  group('M-WRK-01 strength sessions', () {
    void seedStrengthSessions(
      FakeAnalyticsSource source, {
      required List<int> currentIds,
      required List<int> baselineIds,
      Map<int, int>? validSetCounts,
    }) {
      final sessions = <AnalyticsWorkoutSessionRow>[];
      final sets = <AnalyticsWorkoutSetRow>[];
      var setId = 1000;
      for (final id in currentIds) {
        sessions.add(
          workoutSession(id: id, localDate: LocalDate(2026, 12, 25)),
        );
      }
      for (final id in baselineIds) {
        sessions.add(
          workoutSession(id: id, localDate: LocalDate(2026, 12, 18)),
        );
      }
      for (final id in [...currentIds, ...baselineIds]) {
        final count = validSetCounts?[id] ?? 1;
        final date = currentIds.contains(id)
            ? LocalDate(2026, 12, 25)
            : LocalDate(2026, 12, 18);
        for (var i = 0; i < count; i++) {
          sets.add(workoutSet(id: setId++, workoutLogId: id, localDate: date));
        }
      }
      source.workoutSessions = sessions;
      source.workoutSets = sets;
    }

    test(
      'ready current/baseline comparison carries value, delta, baseline and refs',
      () async {
        seedStrengthSessions(source, currentIds: [1, 2], baselineIds: [11, 12]);
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 2);
        expect(insight.baseline, isNotNull);
        expect(insight.baseline!.kind, 'previous_equal_length');
        expect(insight.baseline!.value, 2);
        expect(insight.baseline!.window.start, LocalDate(2026, 12, 17));
        expect(insight.baseline!.window.end, LocalDate(2026, 12, 23));
        expect(insight.delta, 0);
        expect(insight.deltaPercent, 0);
        expect(insight.direction, AnalyticsDirection.stable);
        expect(insight.copyKey, 'insight.M-WRK-01.vs_previous');
        expect(insight.coverage.observed, 2);
        expect(insight.coverage.expected, 2);
        expect(insight.coverage.ratio, 1.0);
        expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
        expect(insight.coverage.minimumMet, isTrue);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2]);
        expect(insight.actionRefs.first.type, AnalyticsRefType.workoutSession);
        expect(insight.actionRefCount, 2);
        expect(insight.target, isNull);
      },
    );

    test('records coverage ratio 0.8 is reportable and partial', () async {
      seedStrengthSessions(
        source,
        currentIds: [1, 2, 3, 4, 5],
        baselineIds: [11, 12],
        validSetCounts: {5: 0},
      );
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 4);
      expect(insight.baseline!.value, 2);
      expect(insight.delta, 2);
      expect(insight.direction, AnalyticsDirection.up);
      expect(insight.coverage.observed, 4);
      expect(insight.coverage.expected, 5);
      expect(insight.coverage.ratio, 0.8);
      expect(insight.coverage.status, AnalyticsCoverageStatus.partial);
      expect(insight.coverage.minimumMet, isTrue);
    });

    test(
      'one valid session fails the at-least-two minimum evidence gate',
      () async {
        seedStrengthSessions(source, currentIds: [1], baselineIds: [11, 12]);
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.value, isNull);
        expect(insight.coverage.observed, 1);
        expect(insight.coverage.expected, 1);
        expect(insight.coverage.ratio, 1.0);
        expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
        expect(insight.coverage.minimumMet, isFalse);
      },
    );

    test('missing completed sets are expected but not observed', () async {
      seedStrengthSessions(
        source,
        currentIds: [1, 2, 3],
        baselineIds: [11, 12],
        validSetCounts: {3: 0},
      );
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 3);
      expect(insight.coverage.ratio, closeTo(2 / 3, 1e-9));
      expect(insight.coverage.status, AnalyticsCoverageStatus.insufficient);
      expect(insight.coverage.minimumMet, isFalse);
    });

    test(
      'current reportable with weak baseline is no_baseline and makes no trend',
      () async {
        seedStrengthSessions(source, currentIds: [1, 2], baselineIds: [11]);
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.noBaseline);
        expect(insight.value, 2);
        expect(insight.baseline, isNull);
        expect(insight.delta, isNull);
        expect(insight.deltaPercent, isNull);
        expect(insight.direction, isNull);
        expect(insight.copyKey, 'insight.M-WRK-01.no_baseline');
      },
    );

    test('active goal target is carried with unit and goal source', () async {
      seedStrengthSessions(source, currentIds: [1, 2], baselineIds: [11, 12]);
      source.goalRows = [
        goalRow(
          id: 7,
          metricKey: 'M-WRK-01',
          targetValue: 3,
          currentValue: 2,
          unit: 'sessions',
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.target, isNotNull);
      expect(insight.target!.kind, 'value');
      expect(insight.target!.value, 3);
      expect(insight.target!.unit, 'sessions');
      expect(insight.target!.source, 'goal');
      expect(insight.target!.sourceId, 7);
      expect(insight.target!.metricId, 'M-WRK-01');
      expect(insight.baseline!.target?.value, 3);
    });
  });

  group('M-WRK-02 cardio minutes', () {
    test('sums valid cardio duration and compares to baseline', () async {
      source.workoutSessions = [
        workoutSession(
          id: 1,
          kind: WorkoutKind.cardio,
          durationMin: 30,
          localDate: LocalDate(2026, 12, 25),
        ),
        workoutSession(
          id: 2,
          kind: WorkoutKind.cardio,
          durationMin: 45,
          localDate: LocalDate(2026, 12, 26),
        ),
        workoutSession(
          id: 11,
          kind: WorkoutKind.cardio,
          durationMin: 20,
          localDate: LocalDate(2026, 12, 18),
        ),
        workoutSession(
          id: 12,
          kind: WorkoutKind.cardio,
          durationMin: 30,
          localDate: LocalDate(2026, 12, 19),
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 75);
      expect(insight.baseline!.value, 50);
      expect(insight.delta, 25);
      expect(insight.deltaPercent, 50.0);
      expect(insight.direction, AnalyticsDirection.up);
      expect(insight.unit, 'minutes');
      expect(insight.valueComponents, {'session_count': 2});
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 2);
      expect(insight.coverage.minimumMet, isTrue);
      expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2]);
    });

    test('missing duration counts in expected coverage only', () async {
      source.workoutSessions = [
        workoutSession(
          id: 1,
          kind: WorkoutKind.cardio,
          durationMin: 30,
          localDate: LocalDate(2026, 12, 25),
        ),
        workoutSession(
          id: 2,
          kind: WorkoutKind.cardio,
          durationMin: 45,
          localDate: LocalDate(2026, 12, 26),
        ),
        workoutSession(
          id: 3,
          kind: WorkoutKind.cardio,
          durationMin: null,
          localDate: LocalDate(2026, 12, 27),
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 3);
      expect(insight.coverage.ratio, closeTo(2 / 3, 1e-9));
      expect(insight.coverage.minimumMet, isFalse);
    });

    test('no cardio sessions is empty', () async {
      source.workoutSessions = [
        workoutSession(id: 1, kind: WorkoutKind.strength),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.empty);
      expect(insight.value, isNull);
    });
  });

  group('M-WRK-03 muscle-group coverage', () {
    test(
      'counts distinct canonical target/supporting groups without duplicates',
      () async {
        final sessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
          workoutSession(id: 11, localDate: LocalDate(2026, 12, 18)),
          workoutSession(id: 12, localDate: LocalDate(2026, 12, 19)),
        ];
        final sets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 25),
          ),
          workoutSet(
            id: 102,
            workoutLogId: 2,
            exerciseId: 'ex-quad',
            localDate: LocalDate(2026, 12, 26),
          ),
          workoutSet(
            id: 103,
            workoutLogId: 2,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 26),
          ),
          workoutSet(
            id: 111,
            workoutLogId: 11,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 18),
          ),
          workoutSet(
            id: 112,
            workoutLogId: 12,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 19),
          ),
        ];
        source.workoutSessions = sessions;
        source.workoutSets = sets;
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
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-03',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 4); // chest, triceps, quadriceps, core
        expect(insight.baseline!.value, 2); // chest, triceps
        expect(insight.delta, 2);
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.valueComponents!['group_ids'], [
          'chest',
          'core',
          'quadriceps',
          'triceps',
        ]);
        expect(insight.valueComponents!['target_group_ids'], [
          'chest',
          'quadriceps',
        ]);
        expect(insight.valueComponents!['supporting_group_ids'], [
          'core',
          'triceps',
        ]);
        expect(insight.valueComponents!['target_count'], 2);
        expect(insight.valueComponents!['supporting_count'], 2);
        expect(insight.valueComponents!['observed_entries'], 3);
        expect(insight.valueComponents!['expected_entries'], 3);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [101, 102, 103]);
        expect(insight.actionRefs.first.type, AnalyticsRefType.workoutSet);
      },
    );

    test('unresolved mappings lower coverage and fail the 0.8 gate', () async {
      source.workoutSessions = [
        workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
        workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
      ];
      source.workoutSets = [
        workoutSet(
          id: 101,
          workoutLogId: 1,
          exerciseId: 'ex-chest',
          localDate: LocalDate(2026, 12, 25),
        ),
        workoutSet(
          id: 102,
          workoutLogId: 2,
          exerciseId: 'ex-quad',
          localDate: LocalDate(2026, 12, 26),
        ),
        workoutSet(
          id: 103,
          workoutLogId: 2,
          exerciseId: 'ex-unknown',
          localDate: LocalDate(2026, 12, 26),
        ),
      ];
      domain.exerciseMappings = {
        'ex-chest': const AnalyticsExerciseMapping(
          exerciseId: 'ex-chest',
          targetGroupIds: {'chest'},
          supportingGroupIds: {},
        ),
        'ex-quad': const AnalyticsExerciseMapping(
          exerciseId: 'ex-quad',
          targetGroupIds: {'quadriceps'},
          supportingGroupIds: {},
        ),
      };
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-03',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 3);
      expect(insight.coverage.ratio, closeTo(2 / 3, 1e-9));
      expect(insight.coverage.minimumMet, isFalse);
      expect(insight.valueComponents!['unresolved_entries'], 1);
    });

    test(
      'requires at least two valid sessions and ignores non-canonical group IDs',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
        ];
        source.workoutSets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 25),
          ),
          workoutSet(
            id: 102,
            workoutLogId: 1,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 25),
          ),
        ];
        domain.exerciseMappings = {
          'ex-chest': const AnalyticsExerciseMapping(
            exerciseId: 'ex-chest',
            targetGroupIds: {'chest', 'not-a-canonical-group'},
            supportingGroupIds: {},
          ),
        };
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-03',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.value, isNull);
        expect(insight.coverage.observed, 2);
        expect(insight.coverage.ratio, 1.0);
        expect(insight.coverage.minimumMet, isFalse);
        expect(insight.valueComponents!['group_ids'], ['chest']);
      },
    );

    test(
      'no mappings leaves entries unresolved and empty groups are not observed',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
        ];
        source.workoutSets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 25),
          ),
          workoutSet(
            id: 102,
            workoutLogId: 2,
            exerciseId: 'ex-quad',
            localDate: LocalDate(2026, 12, 26),
          ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-03',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.value, isNull);
        expect(insight.coverage.observed, 0);
        expect(insight.coverage.expected, 2);
        expect(insight.coverage.minimumMet, isFalse);
      },
    );
  });

  group('M-WRK-04 strength training volume', () {
    void seedVolumeFixture() {
      source.workoutSessions = [
        workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
        workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
        workoutSession(id: 11, localDate: LocalDate(2026, 12, 21)),
        workoutSession(id: 12, localDate: LocalDate(2026, 12, 22)),
      ];
      source.workoutSets = [
        workoutSet(
          id: 101,
          workoutLogId: 1,
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 28),
        ),
        workoutSet(
          id: 102,
          workoutLogId: 1,
          reps: 5,
          load: const WorkoutLoad.addedBodyweight(
            value: 10,
            unit: WeightUnit.kg,
          ),
          localDate: LocalDate(2026, 12, 28),
        ),
        workoutSet(
          id: 103,
          workoutLogId: 2,
          reps: 2,
          load: const WorkoutLoad.external(value: 100, unit: WeightUnit.lb),
          localDate: LocalDate(2026, 12, 29),
        ),
        workoutSet(
          id: 104,
          workoutLogId: 2,
          reps: 10,
          load: const WorkoutLoad.assisted(value: 30, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 29),
        ),
        workoutSet(
          id: 105,
          workoutLogId: 2,
          reps: 12,
          load: const WorkoutLoad.bodyweight(),
          localDate: LocalDate(2026, 12, 29),
        ),
        workoutSet(
          id: 106,
          workoutLogId: 2,
          reps: 10,
          load: const WorkoutLoad.band(),
          localDate: LocalDate(2026, 12, 29),
        ),
        workoutSet(
          id: 107,
          workoutLogId: 2,
          reps: 10,
          load: const WorkoutLoad.none(),
          localDate: LocalDate(2026, 12, 29),
        ),
        workoutSet(
          id: 111,
          workoutLogId: 11,
          reps: 10,
          load: const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 21),
        ),
        workoutSet(
          id: 112,
          workoutLogId: 12,
          reps: 10,
          load: const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 22),
        ),
      ];
    }

    test(
      'sums load-bearing sets in kg, converts lb, and excludes other modes',
      () async {
        seedVolumeFixture();
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-04',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.unit, 'kg');
        expect(insight.value, 341); // 200 + 50 + 90.718474 rounded nearest kg
        expect(insight.baseline!.value, 200);
        expect(insight.delta, 141);
        expect(insight.direction, AnalyticsDirection.up);
        final components = insight.valueComponents!;
        expect(components['sets'], 3);
        expect(components['reps'], 17);
        expect(components['total_load_kg'], closeTo(75.359237, 1e-6));
        expect(components['volume_kg'], closeTo(340.718474, 1e-6));
        expect(components['excluded_sets'], 4);
        expect(components['assisted_sets'], 1);
        expect(components['bodyweight_sets'], 1);
        expect(components['band_sets'], 1);
        expect(components['none_load_sets'], 1);
        expect(components['invalid_load_bearing_sets'], 0);
        expect(insight.coverage.observed, 3);
        expect(insight.coverage.expected, 3);
        expect(insight.coverage.minimumMet, isTrue);
        expect(insight.actionRefs.length, 7);
      },
    );

    test(
      'bodyweight-only sets report no_loaded_sets, not zero volume',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
        ];
        source.workoutSets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            reps: 12,
            load: const WorkoutLoad.bodyweight(),
            localDate: LocalDate(2026, 12, 28),
          ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-04',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'no_loaded_sets');
        expect(insight.value, isNull);
        expect(insight.coverage.status, AnalyticsCoverageStatus.empty);
        expect(insight.coverage.minimumMet, isFalse);
        expect(insight.valueComponents!['excluded_sets'], 1);
      },
    );

    test('missing reps lowers load-bearing coverage', () async {
      source.workoutSessions = [
        workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
        workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
      ];
      source.workoutSets = [
        workoutSet(
          id: 101,
          workoutLogId: 1,
          reps: null,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 28),
        ),
        workoutSet(
          id: 102,
          workoutLogId: 2,
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 29),
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-04',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 1);
      expect(insight.coverage.expected, 2);
      expect(insight.coverage.minimumMet, isFalse);
      expect(insight.valueComponents!['invalid_load_bearing_sets'], 1);
    });

    test('one valid session fails the at-least-two-sessions gate', () async {
      source.workoutSessions = [
        workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
      ];
      source.workoutSets = [
        workoutSet(
          id: 101,
          workoutLogId: 1,
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 28),
        ),
        workoutSet(
          id: 102,
          workoutLogId: 1,
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          localDate: LocalDate(2026, 12, 28),
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-04',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 2);
      expect(insight.coverage.minimumMet, isFalse);
    });

    test('empty strength set window is empty', () async {
      final insight = await engine.queryMetric(
        metricId: 'M-WRK-04',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.empty);
      expect(insight.reasonCode, isNull);
      expect(insight.value, isNull);
    });
  });

  group('M-SLP-01 nights inside target range', () {
    void seedSleepNights(
      FakeAnalyticsSource source, {
      required List<int> currentIds,
      required List<int> baselineIds,
      required Map<int, int> durations,
    }) {
      final rows = <AnalyticsSleepRow>[];
      for (final id in currentIds) {
        rows.add(
          sleepNight(
            id: id,
            localNightDate: LocalDate(2026, 12, 24 + currentIds.indexOf(id)),
            durationMin: durations[id],
          ),
        );
      }
      for (final id in baselineIds) {
        rows.add(
          sleepNight(
            id: id,
            localNightDate: LocalDate(2026, 12, 17 + baselineIds.indexOf(id)),
            durationMin: durations[id],
          ),
        );
      }
      source.sleepNights = rows;
    }

    test(
      'counts target-hit nights with inclusive range and computes baseline',
      () async {
        source.profile = profileSnapshot();
        seedSleepNights(
          source,
          currentIds: [1, 2, 3, 4],
          baselineIds: [11, 12, 13, 14],
          durations: {
            1: 480,
            2: 500,
            3: 400,
            4: 540,
            11: 480,
            12: 480,
            13: 480,
            14: 480,
          },
        );
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 3);
        expect(insight.baseline!.value, 4);
        expect(insight.delta, -1);
        expect(insight.deltaPercent, -25.0);
        expect(insight.direction, AnalyticsDirection.down);
        expect(insight.coverage.observed, 4);
        expect(insight.coverage.expected, 7);
        expect(insight.coverage.ratio, closeTo(4 / 7, 1e-9));
        expect(insight.coverage.status, AnalyticsCoverageStatus.partial);
        expect(insight.coverage.minimumMet, isTrue);
        expect(insight.target!.kind, 'range');
        expect(insight.target!.min, 420);
        expect(insight.target!.max, 540);
        expect(insight.target!.unit, 'minutes');
        expect(insight.target!.source, 'profile');
        expect(insight.target!.sourceId, 1);
        expect(insight.baseline!.target!.min, 420);
        expect(insight.valueComponents, {
          'nights_logged': 4,
          'nights_inside_range': 3,
          'duplicate_nights': 0,
        });
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3, 4]);
      },
    );

    test(
      'current target is applied to both current and baseline windows',
      () async {
        source.profile = profileSnapshot();
        seedSleepNights(
          source,
          currentIds: [1, 2, 3, 4],
          baselineIds: [11, 12, 13, 14],
          durations: {
            1: 480,
            2: 480,
            3: 480,
            4: 480,
            11: 400,
            12: 400,
            13: 400,
            14: 400,
          },
        );
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 4);
        expect(insight.baseline!.value, 0);
        expect(insight.delta, 4);
        expect(insight.deltaPercent, isNull);
        expect(insight.direction, AnalyticsDirection.up);
      },
    );

    test('three of seven nights fails the calendar gate', () async {
      source.profile = profileSnapshot();
      seedSleepNights(
        source,
        currentIds: [1, 2, 3],
        baselineIds: [11, 12, 13, 14],
        durations: {1: 480, 2: 480, 3: 480, 11: 480, 12: 480, 13: 480, 14: 480},
      );
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 3);
      expect(insight.coverage.expected, 7);
      expect(insight.coverage.status, AnalyticsCoverageStatus.insufficient);
      expect(insight.coverage.minimumMet, isFalse);
    });

    test(
      'duplicate local nights count once using latest updatedAt then highest ID',
      () async {
        source.profile = profileSnapshot();
        source.sleepNights = [
          sleepNight(
            id: 1,
            localNightDate: LocalDate(2026, 12, 24),
            durationMin: 480,
          ),
          sleepNight(
            id: 2,
            localNightDate: LocalDate(2026, 12, 25),
            durationMin: 480,
          ),
          sleepNight(
            id: 3,
            localNightDate: LocalDate(2026, 12, 26),
            durationMin: 480,
          ),
          sleepNight(
            id: 4,
            localNightDate: LocalDate(2026, 12, 27),
            durationMin: 400,
            updatedAtUtc: DateTime.utc(2026, 12, 30, 10),
          ),
          sleepNight(
            id: 5,
            localNightDate: LocalDate(2026, 12, 27),
            durationMin: 480,
            updatedAtUtc: DateTime.utc(2026, 12, 30, 11),
          ),
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 11 + i,
              localNightDate: LocalDate(2026, 12, 17 + i),
              durationMin: 480,
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 4);
        expect(insight.valueComponents!['nights_logged'], 4);
        expect(insight.valueComponents!['duplicate_nights'], 1);
        expect(insight.actionRefCount, 5);
      },
    );

    test('imported sleep rows are excluded and counted separately', () async {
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
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 21 + i,
            localNightDate: LocalDate(2026, 12, 24 + i),
            durationMin: 400,
            origin: RecordOrigin.imported,
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 4);
      expect(insight.importedSourceRowCount, 4);
      expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3, 4]);
    });
  });

  group('M-SLP-02 average recovery score', () {
    test(
      'consumes stored recovery scores, rounds mean half-up, and exposes quality average',
      () async {
        source.profile = profileSnapshot();
        source.sleepNights = [
          sleepNight(
            id: 1,
            localNightDate: LocalDate(2026, 12, 24),
            qualityScore: 4,
            recoveryScore: 80,
          ),
          sleepNight(
            id: 2,
            localNightDate: LocalDate(2026, 12, 25),
            qualityScore: 4,
            recoveryScore: 70,
          ),
          sleepNight(
            id: 3,
            localNightDate: LocalDate(2026, 12, 26),
            qualityScore: 5,
            recoveryScore: 90,
          ),
          sleepNight(
            id: 4,
            localNightDate: LocalDate(2026, 12, 27),
            qualityScore: 3,
            recoveryScore: 75,
          ),
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 11 + i,
              localNightDate: LocalDate(2026, 12, 17 + i),
              qualityScore: 3,
              recoveryScore: 70,
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-02',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 78.8);
        expect(insight.baseline!.value, 70.0);
        expect(insight.delta, closeTo(8.8, 1e-9));
        expect(insight.deltaPercent, closeTo(8.8 / 70 * 100, 1e-9));
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.unit, 'domain_points');
        expect(insight.target, isNull);
        expect(insight.valueComponents!['nights_with_score'], 4);
        expect(insight.valueComponents!['quality_average'], 4.0);
        expect(insight.valueComponents!['nights_logged'], 4);
        expect(insight.coverage.observed, 4);
        expect(insight.coverage.expected, 7);
        expect(insight.coverage.status, AnalyticsCoverageStatus.partial);
        expect(insight.coverage.minimumMet, isTrue);
      },
    );

    test(
      'adapter-provided approved recovery outputs are consumed without recomputation',
      () async {
        source.profile = profileSnapshot();
        source.sleepNights = [
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 1 + i,
              localNightDate: LocalDate(2026, 12, 24 + i),
              recoveryScore: null,
            ),
          for (var i = 0; i < 4; i++)
            sleepNight(
              id: 11 + i,
              localNightDate: LocalDate(2026, 12, 17 + i),
              recoveryScore: 60,
            ),
        ];
        for (var i = 1; i <= 4; i++) {
          domain.recoveryScores[i] = 80;
        }
        final insight = await engine.queryMetric(
          metricId: 'M-SLP-02',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 80.0);
        expect(insight.baseline!.value, 60.0);
        expect(insight.valueComponents!['nights_with_score'], 4);
        expect(
          domain.calls.where((call) => call.startsWith('recovery:')).length,
          8,
        );
      },
    );

    test('three scored nights fails the calendar gate', () async {
      source.profile = profileSnapshot();
      source.sleepNights = [
        for (var i = 0; i < 3; i++)
          sleepNight(
            id: 1 + i,
            localNightDate: LocalDate(2026, 12, 24 + i),
            recoveryScore: 80,
          ),
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 11 + i,
            localNightDate: LocalDate(2026, 12, 17 + i),
            recoveryScore: 80,
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 3);
      expect(insight.coverage.minimumMet, isFalse);
    });

    test('duplicate nights use the selected latest row', () async {
      source.profile = profileSnapshot();
      source.sleepNights = [
        sleepNight(
          id: 1,
          localNightDate: LocalDate(2026, 12, 24),
          recoveryScore: 80,
        ),
        sleepNight(
          id: 2,
          localNightDate: LocalDate(2026, 12, 25),
          recoveryScore: 80,
        ),
        sleepNight(
          id: 3,
          localNightDate: LocalDate(2026, 12, 26),
          recoveryScore: 80,
        ),
        sleepNight(
          id: 4,
          localNightDate: LocalDate(2026, 12, 27),
          recoveryScore: 50,
          updatedAtUtc: DateTime.utc(2026, 12, 30, 10),
        ),
        sleepNight(
          id: 5,
          localNightDate: LocalDate(2026, 12, 27),
          recoveryScore: 90,
          updatedAtUtc: DateTime.utc(2026, 12, 30, 11),
        ),
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 11 + i,
            localNightDate: LocalDate(2026, 12, 17 + i),
            recoveryScore: 80,
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 82.5);
      expect(insight.valueComponents!['duplicate_nights'], 1);
      expect(insight.valueComponents!['nights_with_score'], 4);
    });

    test('imported nights do not contribute recovery coverage', () async {
      source.profile = profileSnapshot();
      source.sleepNights = [
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 1 + i,
            localNightDate: LocalDate(2026, 12, 24 + i),
            recoveryScore: 80,
          ),
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 11 + i,
            localNightDate: LocalDate(2026, 12, 17 + i),
            recoveryScore: 80,
          ),
        for (var i = 0; i < 4; i++)
          sleepNight(
            id: 21 + i,
            localNightDate: LocalDate(2026, 12, 24 + i),
            recoveryScore: 10,
            origin: RecordOrigin.imported,
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-SLP-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 80.0);
      expect(insight.importedSourceRowCount, 4);
      expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3, 4]);
    });
  });

  group('M-NUT-01 meal color diversity', () {
    test(
      'mean distinct colors excludes untagged meals while coverage counts meal days',
      () async {
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            colors: const {MealColor.red, MealColor.green},
          ),
          meal(
            id: 2,
            localDate: LocalDate(2026, 12, 25),
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
          ),
          meal(id: 3, localDate: LocalDate(2026, 12, 26), colors: const {}),
          meal(
            id: 4,
            localDate: LocalDate(2026, 12, 27),
            colors: const {MealColor.whiteBrown},
          ),
          for (var i = 0; i < 4; i++)
            meal(
              id: 11 + i,
              localDate: LocalDate(2026, 12, 17 + i),
              colors: const {MealColor.red},
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 2.0);
        expect(insight.baseline!.value, 1.0);
        expect(insight.delta, 1.0);
        expect(insight.deltaPercent, 100.0);
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.unit, 'colors_per_meal');
        final components = insight.valueComponents!;
        expect(components['meals_logged'], 4);
        expect(components['color_tagged_meals'], 3);
        expect(components['meals_without_color_tags'], 1);
        expect(components['share_with_color_tags'], 0.75);
        expect(components['share_red'], closeTo(2 / 3, 1e-9));
        expect(components['share_green'], closeTo(2 / 3, 1e-9));
        expect(components['share_orange_yellow'], 0.0);
        expect(components['share_blue_purple'], closeTo(1 / 3, 1e-9));
        expect(components['share_white_brown'], closeTo(1 / 3, 1e-9));
        expect(insight.coverage.observed, 4);
        expect(insight.coverage.expected, 7);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3, 4]);
      },
    );

    test('meals without color tags are unknown, not zero', () async {
      source.meals = [
        for (var i = 0; i < 4; i++)
          meal(
            id: 1 + i,
            localDate: LocalDate(2026, 12, 24 + i),
            colors: const {},
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-NUT-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.reasonCode, 'no_color_tags');
      expect(insight.value, isNull);
      expect(insight.valueComponents!['color_tagged_meals'], 0);
      expect(insight.valueComponents!['share_with_color_tags'], 0.0);
      expect(insight.valueComponents!['share_red'], isNull);
    });

    test('insufficient meal-day coverage reports insufficient_data', () async {
      source.meals = [
        meal(
          id: 1,
          localDate: LocalDate(2026, 12, 24),
          colors: const {MealColor.red},
        ),
        meal(
          id: 2,
          localDate: LocalDate(2026, 12, 25),
          colors: const {MealColor.green},
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-NUT-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.expected, 7);
      expect(insight.coverage.status, AnalyticsCoverageStatus.insufficient);
      expect(insight.coverage.minimumMet, isFalse);
    });
  });

  group('M-NUT-02 meals with 3+ colors', () {
    test(
      'counts color-tagged meals with three or more colors and exposes shares',
      () async {
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
          ),
          meal(
            id: 2,
            localDate: LocalDate(2026, 12, 25),
            colors: const {MealColor.red, MealColor.green},
          ),
          meal(
            id: 3,
            localDate: LocalDate(2026, 12, 26),
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
              MealColor.whiteBrown,
            },
          ),
          meal(id: 4, localDate: LocalDate(2026, 12, 27), colors: const {}),
          for (var i = 0; i < 4; i++)
            meal(
              id: 11 + i,
              localDate: LocalDate(2026, 12, 17 + i),
              colors: const {MealColor.red},
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-02',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 2);
        expect(insight.baseline!.value, 0);
        expect(insight.delta, 2);
        expect(insight.deltaPercent, isNull);
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.unit, 'meals');
        expect(insight.valueComponents!['meals_logged'], 4);
        expect(insight.valueComponents!['color_tagged_meals'], 3);
        expect(insight.valueComponents!['meals_with_three_plus_colors'], 2);
        expect(
          insight.valueComponents!['share_with_three_plus_colors'],
          closeTo(2 / 3, 1e-9),
        );
        expect(insight.valueComponents!['share_of_logged_meals'], 0.5);
      },
    );

    test('no color tags is insufficient rather than zero meals', () async {
      source.meals = [
        for (var i = 0; i < 4; i++)
          meal(
            id: 1 + i,
            localDate: LocalDate(2026, 12, 24 + i),
            colors: const {},
          ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-NUT-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.reasonCode, 'no_color_tags');
      expect(insight.value, isNull);
    });
  });

  group('M-NUT-03 processing mix', () {
    test(
      'ultra-processed share keeps unknown separate and rounds display precision',
      () async {
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            processingLevel: ProcessingLevel.whole,
          ),
          meal(
            id: 2,
            localDate: LocalDate(2026, 12, 25),
            processingLevel: ProcessingLevel.minimallyProcessed,
          ),
          meal(
            id: 3,
            localDate: LocalDate(2026, 12, 26),
            processingLevel: ProcessingLevel.ultraProcessed,
          ),
          meal(id: 4, localDate: LocalDate(2026, 12, 27)),
          for (var i = 0; i < 4; i++)
            meal(
              id: 11 + i,
              localDate: LocalDate(2026, 12, 17 + i),
              processingLevel: ProcessingLevel.whole,
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-03',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 0.25);
        expect(insight.baseline!.value, 0.0);
        expect(insight.delta, 0.25);
        expect(insight.deltaPercent, isNull);
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.improvementSign, AnalyticsImprovementSign.down);
        expect(insight.unit, 'ratio');
        final components = insight.valueComponents!;
        expect(components['whole'], 1);
        expect(components['minimally_processed'], 1);
        expect(components['ultra_processed'], 1);
        expect(components['unknown'], 1);
        expect(components['whole_share'], 0.25);
        expect(components['minimally_processed_share'], 0.25);
        expect(components['ultra_processed_share'], 0.25);
        expect(components['unknown_share'], 0.25);
        expect(components['meals_logged'], 4);
      },
    );

    test(
      'unknown processing is not counted as whole or minimally processed',
      () async {
        source.meals = [
          for (var i = 0; i < 4; i++)
            meal(id: 1 + i, localDate: LocalDate(2026, 12, 24 + i)),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-03',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.noBaseline);
        expect(insight.value, 0.0);
        expect(insight.valueComponents!['unknown'], 4);
        expect(insight.valueComponents!['whole'], 0);
        expect(insight.valueComponents!['minimally_processed'], 0);
        expect(insight.valueComponents!['ultra_processed'], 0);
      },
    );
  });

  group('M-NUT-04 ordinal nutrition quality', () {
    test(
      'fiber richness mean excludes unknown and exposes distribution',
      () async {
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            fiberRichness: MealQualityRating.low,
          ),
          meal(
            id: 2,
            localDate: LocalDate(2026, 12, 25),
            fiberRichness: MealQualityRating.medium,
          ),
          meal(
            id: 3,
            localDate: LocalDate(2026, 12, 26),
            fiberRichness: MealQualityRating.high,
          ),
          meal(
            id: 4,
            localDate: LocalDate(2026, 12, 27),
            fiberRichness: MealQualityRating.low,
          ),
          meal(id: 5, localDate: LocalDate(2026, 12, 27)),
          for (var i = 0; i < 4; i++)
            meal(
              id: 11 + i,
              localDate: LocalDate(2026, 12, 17 + i),
              fiberRichness: MealQualityRating.low,
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-04a',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 1.8);
        expect(insight.baseline!.value, 1.0);
        expect(insight.delta, closeTo(0.8, 1e-9));
        expect(insight.deltaPercent, closeTo(80.0, 1e-9));
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.unit, 'ordinal_average');
        final components = insight.valueComponents!;
        expect(components['low'], 2);
        expect(components['medium'], 1);
        expect(components['high'], 1);
        expect(components['unknown'], 1);
        expect(components['rated_meals'], 4);
        expect(components['meals_logged'], 5);
        expect(components['low_share'], 0.5);
        expect(components['medium_share'], 0.25);
        expect(components['high_share'], 0.25);
        expect(components['unknown_share'], 0.2);
        expect(insight.coverage.observed, 4);
        expect(insight.coverage.expected, 7);
      },
    );

    test('protein-source quality uses low/mixed/high mapping', () async {
      source.meals = [
        meal(
          id: 1,
          localDate: LocalDate(2026, 12, 24),
          proteinSourceQuality: ProteinSourceQuality.low,
        ),
        meal(
          id: 2,
          localDate: LocalDate(2026, 12, 25),
          proteinSourceQuality: ProteinSourceQuality.mixed,
        ),
        meal(
          id: 3,
          localDate: LocalDate(2026, 12, 26),
          proteinSourceQuality: ProteinSourceQuality.high,
        ),
        meal(
          id: 4,
          localDate: LocalDate(2026, 12, 27),
          proteinSourceQuality: ProteinSourceQuality.mixed,
        ),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-NUT-04b',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.noBaseline);
      expect(insight.value, 2.0);
      expect(insight.valueComponents!['low'], 1);
      expect(insight.valueComponents!['mixed'], 2);
      expect(insight.valueComponents!['high'], 1);
      expect(insight.valueComponents!['unknown'], 0);
    });

    test(
      'water-content quality maps low/medium/high and rounds mean',
      () async {
        source.meals = [
          meal(
            id: 1,
            localDate: LocalDate(2026, 12, 24),
            waterContent: MealQualityRating.low,
          ),
          meal(
            id: 2,
            localDate: LocalDate(2026, 12, 25),
            waterContent: MealQualityRating.medium,
          ),
          meal(
            id: 3,
            localDate: LocalDate(2026, 12, 26),
            waterContent: MealQualityRating.high,
          ),
          meal(
            id: 4,
            localDate: LocalDate(2026, 12, 27),
            waterContent: MealQualityRating.high,
          ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-04c',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.noBaseline);
        expect(insight.value, 2.3);
        expect(insight.valueComponents!['high'], 2);
      },
    );

    test(
      'meals with no ratings report no_ratings, not a zero average',
      () async {
        source.meals = [
          for (var i = 0; i < 4; i++)
            meal(id: 1 + i, localDate: LocalDate(2026, 12, 24 + i)),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-NUT-04a',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'no_ratings');
        expect(insight.value, isNull);
        expect(insight.valueComponents!['rated_meals'], 0);
        expect(insight.valueComponents!['unknown'], 4);
        expect(insight.coverage.observed, 0);
        expect(insight.coverage.minimumMet, isFalse);
      },
    );
  });

  group('M-HYD-01 hydration target-hit days', () {
    test(
      'sums cups per local day and counts target hits against current target',
      () async {
        source.profile = profileSnapshot();
        source.waterLogs = [
          waterLog(id: 1, cups: 4, localDate: LocalDate(2026, 12, 24)),
          waterLog(id: 2, cups: 4, localDate: LocalDate(2026, 12, 24)),
          waterLog(id: 3, cups: 7, localDate: LocalDate(2026, 12, 25)),
          waterLog(id: 4, cups: 9, localDate: LocalDate(2026, 12, 26)),
          waterLog(id: 5, cups: 8, localDate: LocalDate(2026, 12, 27)),
          for (var i = 0; i < 4; i++)
            waterLog(
              id: 11 + i,
              cups: 8,
              localDate: LocalDate(2026, 12, 17 + i),
            ),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-HYD-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 3);
        expect(insight.baseline!.value, 4);
        expect(insight.delta, -1);
        expect(insight.deltaPercent, -25.0);
        expect(insight.direction, AnalyticsDirection.down);
        expect(insight.unit, 'days');
        expect(insight.valueComponents, {
          'cups_total': 32,
          'target_cups': 8,
          'days_logged': 4,
          'days_target_hit': 3,
        });
        expect(insight.target!.value, 8);
        expect(insight.target!.unit, 'cups');
        expect(insight.target!.source, 'profile');
        expect(insight.coverage.observed, 4);
        expect(insight.coverage.expected, 7);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3, 4, 5]);
      },
    );

    test('unlogged days are coverage, not target failures', () async {
      source.profile = profileSnapshot();
      source.waterLogs = [
        for (var i = 0; i < 4; i++)
          waterLog(id: 1 + i, cups: 8, localDate: LocalDate(2026, 12, 24 + i)),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-HYD-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.noBaseline);
      expect(insight.value, 4);
      expect(insight.coverage.observed, 4);
      expect(insight.coverage.expected, 7);
      expect(insight.coverage.minimumMet, isTrue);
    });

    test('two logged days fails the calendar gate', () async {
      source.profile = profileSnapshot();
      source.waterLogs = [
        waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 24)),
        waterLog(id: 2, cups: 8, localDate: LocalDate(2026, 12, 25)),
      ];
      final insight = await engine.queryMetric(
        metricId: 'M-HYD-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.insufficientData);
      expect(insight.value, isNull);
      expect(insight.coverage.observed, 2);
      expect(insight.coverage.minimumMet, isFalse);
    });
  });

  group('M-ECO-01 Zen Coin balance', () {
    test(
      'consumes domain balance and computes earned/spent components from ledger rows',
      () async {
        domain.balances[analyticsAnchor.iso8601] = ledgerBalance(
          balance: 42,
          through: analyticsAnchor,
        );
        domain.balances[LocalDate(2026, 12, 23).iso8601] = ledgerBalance(
          balance: 20,
          through: LocalDate(2026, 12, 23),
        );
        source.ledgerEntries = [
          ledgerRow(id: 1, amount: 10, localDate: LocalDate(2026, 12, 28)),
          ledgerRow(id: 2, amount: -3, localDate: LocalDate(2026, 12, 29)),
          ledgerRow(id: 3, amount: 5, localDate: LocalDate(2026, 12, 30)),
        ];
        final insight = await engine.queryMetric(
          metricId: 'M-ECO-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 42);
        expect(insight.baseline!.value, 20);
        expect(insight.delta, 22);
        expect(insight.deltaPercent, closeTo(110.0, 1e-9));
        expect(insight.direction, AnalyticsDirection.up);
        expect(insight.unit, 'coins');
        expect(insight.improvementSign, AnalyticsImprovementSign.neutral);
        expect(insight.valueComponents, {
          'earned_in_window': 15,
          'spent_in_window': 3,
          'net_in_window': 12,
          'entry_count': 3,
        });
        expect(insight.coverage.mode, AnalyticsCoverageMode.authoritative);
        expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
        expect(insight.coverage.observed, isNull);
        expect(insight.coverage.expected, isNull);
        expect(insight.coverage.ratio, isNull);
        expect(insight.coverage.minimumMet, isTrue);
        expect(insight.actionRefs.map((ref) => ref.sourceId), [1, 2, 3]);
        expect(insight.actionRefs.first.type, AnalyticsRefType.zenTransaction);
      },
    );

    test(
      'readable empty ledger reports zero balance, not empty or insufficient',
      () async {
        domain.balances[analyticsAnchor.iso8601] = ledgerBalance(
          balance: 0,
          through: analyticsAnchor,
        );
        domain.balances[LocalDate(2026, 12, 23).iso8601] = ledgerBalance(
          balance: 0,
          through: LocalDate(2026, 12, 23),
        );
        final insight = await engine.queryMetric(
          metricId: 'M-ECO-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 0);
        expect(insight.baseline!.value, 0);
        expect(insight.delta, 0);
        expect(insight.direction, AnalyticsDirection.stable);
        expect(insight.actionRefs, isEmpty);
        expect(insight.valueComponents!['entry_count'], 0);
      },
    );

    test('missing baseline ledger balance is no_baseline', () async {
      domain.balances[analyticsAnchor.iso8601] = ledgerBalance(
        balance: 42,
        through: analyticsAnchor,
      );
      final insight = await engine.queryMetric(
        metricId: 'M-ECO-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.noBaseline);
      expect(insight.value, 42);
      expect(insight.baseline, isNull);
      expect(insight.delta, isNull);
      expect(insight.direction, isNull);
    });
  });

  group('M-ECO-02 workout streak', () {
    test('consumes scoreboard streak and last-workout component', () async {
      domain.scoreboards[analyticsAnchor.iso8601] = scoreboard(
        balance: 50,
        currentWorkoutStreak: 5,
        lastWorkoutLocalDate: analyticsAnchor,
      );
      domain.scoreboards[LocalDate(2026, 12, 23).iso8601] = scoreboard(
        balance: 20,
        currentWorkoutStreak: 2,
        lastWorkoutLocalDate: LocalDate(2026, 12, 23),
      );
      final insight = await engine.queryMetric(
        metricId: 'M-ECO-02',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 5);
      expect(insight.baseline!.value, 2);
      expect(insight.delta, 3);
      expect(insight.deltaPercent, 150.0);
      expect(insight.direction, AnalyticsDirection.up);
      expect(insight.unit, 'days');
      expect(insight.valueComponents, {
        'last_workout_local_date': '2026-12-30',
      });
      expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
      expect(insight.coverage.minimumMet, isTrue);
      expect(insight.actionRefs, isEmpty);
    });

    test(
      'no workout data is empty, while a broken streak of zero is reportable',
      () async {
        domain.scoreboards[analyticsAnchor.iso8601] = scoreboard();
        domain.scoreboards[LocalDate(2026, 12, 23).iso8601] = scoreboard();
        final empty = await engine.queryMetric(
          metricId: 'M-ECO-02',
          today: analyticsAnchor,
        );
        expect(empty.displayState, AnalyticsDisplayState.empty);
        expect(empty.value, isNull);
        expect(empty.coverage.status, AnalyticsCoverageStatus.empty);
        expect(empty.coverage.minimumMet, isFalse);

        domain.scoreboards[analyticsAnchor.iso8601] = scoreboard(
          currentWorkoutStreak: 0,
          lastWorkoutLocalDate: LocalDate(2026, 12, 20),
        );
        domain.scoreboards[LocalDate(2026, 12, 23).iso8601] = scoreboard(
          currentWorkoutStreak: 0,
          lastWorkoutLocalDate: LocalDate(2026, 12, 15),
        );
        final broken = await engine.queryMetric(
          metricId: 'M-ECO-02',
          today: analyticsAnchor,
        );
        expect(broken.displayState, AnalyticsDisplayState.ready);
        expect(broken.value, 0);
        expect(broken.baseline!.value, 0);
        expect(broken.direction, AnalyticsDirection.stable);
        expect(
          broken.valueComponents!['last_workout_local_date'],
          '2026-12-20',
        );
      },
    );
  });

  group('M-GOAL-01 goal progress', () {
    test(
      'copies domain progress ratio and active goal period window',
      () async {
        source.goalRows = [goalRow(id: 7)];
        domain.activeGoal = goalProgress(goalId: 7, progress: 0.6);
        final insight = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 0.6);
        expect(insight.unit, 'ratio');
        expect(insight.window.grain, AnalyticsGrain.week);
        expect(insight.window.start, LocalDate(2026, 12, 28));
        expect(insight.window.end, analyticsAnchor);
        expect(insight.window.partial, isTrue);
        expect(insight.baseline, isNull);
        expect(insight.delta, isNull);
        expect(insight.direction, isNull);
        expect(insight.target!.value, 5);
        expect(insight.target!.unit, 'days');
        expect(insight.target!.source, 'goal');
        expect(insight.target!.sourceId, 7);
        expect(insight.target!.metricId, 'M-HYD-01');
        expect(insight.valueComponents, {
          'goal_type': 'habit',
          'current': 3,
          'target': 5,
          'period': 'week',
          'goal_id': 7,
          'metric_key': 'M-HYD-01',
        });
        expect(insight.coverage.mode, AnalyticsCoverageMode.authoritative);
        expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
        expect(insight.coverage.minimumMet, isTrue);
        expect(insight.actionRefs.single.type, AnalyticsRefType.goal);
        expect(insight.actionRefs.single.sourceId, 7);
        expect(insight.improvementSign, AnalyticsImprovementSign.towardTarget);
        expect(insight.copyKey, 'insight.M-GOAL-01.current');
      },
    );

    test('does not recompute goal progress from current/target', () async {
      source.goalRows = [goalRow(id: 7, currentValue: 3, targetValue: 5)];
      domain.activeGoal = goalProgress(
        goalId: 7,
        currentValue: 3,
        targetValue: 5,
        progress: 0.4,
      );
      final insight = await engine.queryMetric(
        metricId: 'M-GOAL-01',
        today: analyticsAnchor,
      );
      expect(insight.value, 0.4);
    });

    test(
      'active goal without a domain output is insufficient_data, not zero',
      () async {
        source.goalRows = [goalRow(id: 7)];
        final insight = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'source_unreadable');
        expect(insight.value, isNull);
        expect(insight.window.start, LocalDate(2026, 12, 28));
        expect(insight.window.end, analyticsAnchor);
        expect(insight.actionRefs.single.sourceId, 7);
      },
    );

    test('invalid active goals report invalid_goal', () async {
      source.goalRows = [goalRow(id: 7, metricKey: null, targetValue: 5)];
      domain.activeGoal = goalProgress(
        goalId: 7,
        metricKey: null,
        targetValue: 5,
        progress: 0.6,
      );
      final missingKey = await engine.queryMetric(
        metricId: 'M-GOAL-01',
        today: analyticsAnchor,
      );
      expect(missingKey.displayState, AnalyticsDisplayState.insufficientData);
      expect(missingKey.reasonCode, 'invalid_goal');
      expect(missingKey.value, isNull);

      source.goalRows = [goalRow(id: 7, targetValue: 0)];
      domain.activeGoal = goalProgress(
        goalId: 7,
        targetValue: 0,
        progress: 0.0,
      );
      final zeroTarget = await engine.queryMetric(
        metricId: 'M-GOAL-01',
        today: analyticsAnchor,
      );
      expect(zeroTarget.displayState, AnalyticsDisplayState.insufficientData);
      expect(zeroTarget.reasonCode, 'invalid_goal');
    });

    test(
      'domain output that is no longer active is no_goal; mismatched goal ID is invalid_goal',
      () async {
        source.goalRows = [goalRow(id: 7)];
        domain.activeGoal = goalProgress(
          goalId: 7,
          status: GoalStatus.completed,
          progress: 1.0,
        );
        final completed = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(completed.displayState, AnalyticsDisplayState.insufficientData);
        expect(completed.reasonCode, 'no_goal');
        expect(completed.value, isNull);
        expect(completed.actionRefs, isEmpty);

        domain.activeGoal = goalProgress(goalId: 8, progress: 0.5);
        final mismatched = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(mismatched.displayState, AnalyticsDisplayState.insufficientData);
        expect(mismatched.reasonCode, 'invalid_goal');
      },
    );

    test(
      'multiple active goals are invalid and no active goal is no_goal',
      () async {
        source.goalRows = [goalRow(id: 7), goalRow(id: 8)];
        final multiple = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(multiple.displayState, AnalyticsDisplayState.insufficientData);
        expect(multiple.reasonCode, 'invalid_goal');

        source.goalRows = [
          goalRow(id: 9, status: GoalStatus.completed, active: false),
        ];
        final none = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(none.displayState, AnalyticsDisplayState.insufficientData);
        expect(none.reasonCode, 'no_goal');
      },
    );

    test(
      'unknown progress carries the domain reason and target metadata',
      () async {
        source.goalRows = [goalRow(id: 7)];
        domain.activeGoal = goalProgress(
          goalId: 7,
          progress: null,
          reasonCode: 'underlying_metric_insufficient',
        );
        final insight = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'underlying_metric_insufficient');
        expect(insight.value, isNull);
        expect(insight.target!.value, 5);
        expect(insight.coverage.status, AnalyticsCoverageStatus.insufficient);
        expect(insight.valueComponents!['goal_id'], 7);
      },
    );

    test(
      'monthly goal window is partial when today is before period end',
      () async {
        source.goalRows = [
          goalRow(
            id: 7,
            period: 'month',
            periodStart: LocalDate(2026, 12, 1),
            periodEnd: LocalDate(2026, 12, 31),
          ),
        ];
        domain.activeGoal = goalProgress(
          goalId: 7,
          period: 'month',
          periodStart: LocalDate(2026, 12, 1),
          periodEnd: LocalDate(2026, 12, 31),
          progress: 0.5,
        );
        final insight = await engine.queryMetric(
          metricId: 'M-GOAL-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.window.grain, AnalyticsGrain.month);
        expect(insight.window.start, LocalDate(2026, 12, 1));
        expect(insight.window.end, analyticsAnchor);
        expect(insight.window.partial, isTrue);
      },
    );
  });

  group('M-AV-01 Zen Stability and avatar state', () {
    test('copies approved avatar domain output without recomputing', () async {
      domain.avatarState = AnalyticsAvatarState(
        zenStability: const AnalyticsAvatarScore.known(63.4),
        muscleDefinition: const AnalyticsAvatarScore.known(100),
        postureLightness: const AnalyticsAvatarScore.known(100),
        coatLuster: const AnalyticsAvatarScore.known(100),
        mentalVitality: const AnalyticsAvatarScore.known(25),
        zenAura: const AnalyticsAvatarScore.known(70.7),
        stage: 4,
        fourDimensionBalance: null,
        hydration: const AnalyticsAvatarScore.known(75),
        asOfLocalDate: analyticsAnchor,
      );
      final insight = await engine.queryMetric(
        metricId: 'M-AV-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, 63.4);
      expect(insight.unit, 'domain_points');
      expect(insight.baseline, isNull);
      expect(insight.delta, isNull);
      expect(insight.direction, isNull);
      expect(insight.target, isNull);
      expect(insight.coverage.mode, AnalyticsCoverageMode.authoritative);
      expect(insight.coverage.status, AnalyticsCoverageStatus.complete);
      expect(insight.coverage.minimumMet, isTrue);
      expect(insight.actionRefs, isEmpty);
      expect(insight.improvementSign, AnalyticsImprovementSign.domainDefined);
      expect(insight.copyKey, 'insight.M-AV-01.current');
      final components = insight.valueComponents!;
      expect(components['stage'], 4);
      expect((components['muscle_definition'] as Map)['score'], 100);
      expect((components['four_dimension_balance'] as Map)['score'], 70.7);
      expect((components['hydration'] as Map)['score'], 75);
      expect(components['as_of_local_date'], '2026-12-30');
      expect(insight.window.grain, AnalyticsGrain.week);
      expect(insight.window.partial, isTrue);
    });

    test(
      'unknown Zen Stability is insufficient_data with incomplete_dimensions',
      () async {
        domain.avatarState = AnalyticsAvatarState(
          zenStability: const AnalyticsAvatarScore.unknown(
            reason: 'incomplete_dimensions',
          ),
          muscleDefinition: const AnalyticsAvatarScore.known(80),
          postureLightness: const AnalyticsAvatarScore.known(80),
          coatLuster: const AnalyticsAvatarScore.known(80),
          mentalVitality: const AnalyticsAvatarScore.unknown(
            reason: 'insufficient_coverage',
          ),
          zenAura: const AnalyticsAvatarScore.unknown(),
          stage: 3,
          fourDimensionBalance: const AnalyticsAvatarScore.unknown(),
          hydration: const AnalyticsAvatarScore.known(75),
          asOfLocalDate: analyticsAnchor,
        );
        final insight = await engine.queryMetric(
          metricId: 'M-AV-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.insufficientData);
        expect(insight.reasonCode, 'incomplete_dimensions');
        expect(insight.value, isNull);
        expect(insight.coverage.status, AnalyticsCoverageStatus.insufficient);
        expect(insight.coverage.minimumMet, isFalse);
        expect(insight.valueComponents!['stage'], 3);
        expect(
          (insight.valueComponents!['muscle_definition'] as Map)['status'],
          'known',
        );
        expect(
          (insight.valueComponents!['mental_vitality'] as Map)['status'],
          'unknown',
        );
        expect(insight.copyKey, 'insight.M-AV-01.insufficient_data');
      },
    );
  });

  group('M-COV-01 coverage meta metric', () {
    test(
      'reports per-domain and per-metric coverage without a trend gate',
      () async {
        source.workoutSessions = [
          workoutSession(id: 1, localDate: LocalDate(2026, 12, 25)),
          workoutSession(id: 2, localDate: LocalDate(2026, 12, 26)),
        ];
        source.workoutSets = [
          workoutSet(
            id: 101,
            workoutLogId: 1,
            exerciseId: 'ex-chest',
            localDate: LocalDate(2026, 12, 25),
          ),
          workoutSet(
            id: 102,
            workoutLogId: 2,
            exerciseId: 'ex-quad',
            localDate: LocalDate(2026, 12, 26),
          ),
        ];
        domain.exerciseMappings = {
          'ex-chest': const AnalyticsExerciseMapping(
            exerciseId: 'ex-chest',
            targetGroupIds: {'chest'},
            supportingGroupIds: {},
          ),
          'ex-quad': const AnalyticsExerciseMapping(
            exerciseId: 'ex-quad',
            targetGroupIds: {'quadriceps'},
            supportingGroupIds: {},
          ),
        };
        final insight = await engine.queryMetric(
          metricId: 'M-COV-01',
          today: analyticsAnchor,
        );
        expect(insight.displayState, AnalyticsDisplayState.ready);
        expect(insight.value, 1.0);
        expect(insight.baseline, isNull);
        expect(insight.delta, isNull);
        expect(insight.direction, isNull);
        expect(insight.coverage.mode, AnalyticsCoverageMode.meta);
        expect(insight.coverage.status, AnalyticsCoverageStatus.notApplicable);
        expect(insight.coverage.observed, isNull);
        expect(insight.coverage.expected, isNull);
        expect(insight.coverage.ratio, isNull);
        expect(insight.coverage.minimumMet, isFalse);
        expect(insight.copyKey, 'insight.M-COV-01.current');
        final components = insight.valueComponents!;
        final perMetric = components['per_metric_coverage'] as Map;
        expect(perMetric.length, 17);
        expect(components['active_metrics'], [
          'M-WRK-01',
          'M-WRK-03',
          'M-WRK-04',
        ]);
        expect(components['active_domain_count'], 1);
        expect(components['active_metric_count'], 3);
        final perDomain = components['per_domain_coverage'] as Map;
        expect((perDomain['workout'] as Map)['coverage_ratio'], 1.0);
        expect((perDomain['sleep'] as Map)['coverage_ratio'], isNull);
        expect((perMetric['M-WRK-01'] as Map)['display_state'], 'no_baseline');
        expect((perMetric['M-WRK-01'] as Map)['active'], isTrue);
      },
    );

    test('no active domain coverage is empty and lists all metrics', () async {
      final insight = await engine.queryMetric(
        metricId: 'M-COV-01',
        today: analyticsAnchor,
      );
      expect(insight.displayState, AnalyticsDisplayState.empty);
      expect(insight.value, isNull);
      final components = insight.valueComponents!;
      expect((components['per_metric_coverage'] as Map).length, 17);
      expect((components['per_domain_coverage'] as Map).keys, [
        'workout',
        'sleep',
        'nutrition',
        'hydration',
        'economy',
        'goals',
        'avatar',
      ]);
      expect(components['active_metrics'], isEmpty);
      expect(components['active_domain_count'], 0);
      expect(insight.coverage.status, AnalyticsCoverageStatus.notApplicable);
    });
  });

  group('weekly recap selection', () {
    void seedWeekStrength() {
      source.workoutSessions = [
        workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
        workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
        workoutSession(id: 11, localDate: LocalDate(2026, 12, 21)),
        workoutSession(id: 12, localDate: LocalDate(2026, 12, 22)),
      ];
      source.workoutSets = [
        for (final entry in [
          (101, 1, LocalDate(2026, 12, 28)),
          (102, 2, LocalDate(2026, 12, 29)),
          (111, 11, LocalDate(2026, 12, 21)),
          (112, 12, LocalDate(2026, 12, 22)),
        ])
          workoutSet(id: entry.$1, workoutLogId: entry.$2, localDate: entry.$3),
      ];
    }

    test(
      'selects ready metrics in fixed priority order and skips non-ready',
      () async {
        seedWeekStrength();
        final recap = await engine.queryWeeklyRecap(today: analyticsAnchor);
        expect(recap.map((insight) => insight.metricId), [
          'M-WRK-04',
          'M-WRK-01',
          'M-COV-01',
        ]);
        expect(recap.every((insight) => insight.isReady), isTrue);
        expect(recap.first.window.grain, AnalyticsGrain.week);
        expect(recap.first.window.partial, isTrue);
      },
    );

    test('honours the maxInsights bound', () async {
      seedWeekStrength();
      final one = await engine.queryWeeklyRecap(
        today: analyticsAnchor,
        maxInsights: 1,
      );
      expect(one.map((insight) => insight.metricId), ['M-WRK-04']);
      final none = await engine.queryWeeklyRecap(
        today: analyticsAnchor,
        maxInsights: 0,
      );
      expect(none, isEmpty);
    });
  });
}

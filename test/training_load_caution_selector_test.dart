import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/analytics/training_load_caution.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

import 'analytics_test_support.dart';
import 'training_load_caution_test_support.dart';

void main() {
  group('F-028 training-load caution selector', () {
    test(
      'threshold equality triggers caution and reconciles with all five M-WRK-04 windows',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedCaution();
        final selector = TrainingLoadCautionSelector(engine: fixture.engine);

        final result = await selector.evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.caution);
        expect(result.windows, hasLength(5));
        expect(result.currentKg, 250);
        expect(result.baselineValuesKg, [200, 200, 200, 200]);
        expect(result.baselineSumKg, 800);
        expect(result.baselineAverageKg, 200);
        expect(result.baselineAverageDisplayKg, 200);
        expect(result.origin, TrainingLoadHistoryOrigin.none);
        expect(result.reasonCode, isNull);
        expect(result.weekStart, LocalDate(2026, 12, 28));
        expect(result.partial, isTrue);

        expect(result.windows[0].weeksAgo, 0);
        expect(result.windows[0].start, LocalDate(2026, 12, 28));
        expect(result.windows[0].end, today);
        expect(result.windows[0].partial, isTrue);
        expect(result.windows[4].weeksAgo, 4);
        expect(result.windows[4].start, LocalDate(2026, 11, 30));
        expect(result.windows[4].end, LocalDate(2026, 12, 3));
        expect(result.windows[4].partial, isTrue);

        for (var weeksAgo = 0; weeksAgo <= 4; weeksAgo++) {
          final anchor = weeksAgo == 0
              ? today
              : addLocalDays(today, -7 * weeksAgo);
          final insight = await fixture.engine.queryMetric(
            metricId: 'M-WRK-04',
            grain: AnalyticsGrain.week,
            today: anchor,
          );
          final window = result.windows[weeksAgo];
          expect(window.passed, isTrue, reason: 'week $weeksAgo');
          expect(window.start, insight.window.start);
          expect(window.end, insight.window.end);
          expect(window.partial, insight.window.partial);
          expect(window.valueKg, insight.value);
          expect(window.coverage?.ratio, insight.coverage.ratio);
          expect(window.coverage?.minimumMet, insight.coverage.minimumMet);
          expect(window.displayState, insight.displayState);
          expect(window.reasonCode, insight.reasonCode);
        }
        // The oldest baseline has no prior week of its own, so M-WRK-04
        // reports no_baseline for its own comparison while the window itself
        // still passes the gates. The selector must accept that.
        expect(
          result.windows[4].displayState,
          AnalyticsDisplayState.noBaseline,
        );
      },
    );

    test('below-threshold current volume is notTriggered', () async {
      final today = LocalDate(2026, 12, 31);
      final fixture = TrainingLoadFixture(today: today);
      fixture.seedCaution(currentLoadKg: 12); // 240 kg vs 200 kg average
      final result = await TrainingLoadCautionSelector(
        engine: fixture.engine,
      ).evaluate(today: today);

      expect(result.state, TrainingLoadCautionState.notTriggered);
      expect(result.currentKg, 240);
      expect(result.baselineAverageKg, 200);
      expect(result.windows.every((window) => window.passed), isTrue);
    });

    test(
      'zero baseline volume is notTriggered even with high current',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        final monday = firstDayOfLocalWeek(today);
        fixture.seedWeek(monday, loadKg: 10);
        for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
          final weekMonday = firstDayOfLocalWeek(
            addLocalDays(today, -7 * weeksAgo),
          );
          fixture.seedWeek(weekMonday, loadKg: 0);
        }
        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.notTriggered);
        expect(result.baselineValuesKg, [0, 0, 0, 0]);
        expect(result.baselineSumKg, 0);
        expect(result.windows.every((window) => window.passed), isTrue);
      },
    );

    test(
      'missing baseline week yields insufficientData with no interpolation',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
        for (var weeksAgo = 1; weeksAgo <= 3; weeksAgo++) {
          fixture.seedWeek(
            firstDayOfLocalWeek(addLocalDays(today, -7 * weeksAgo)),
          );
        }
        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.insufficientData);
        expect(result.reasonCode, 'window_insufficient');
        expect(result.currentKg, isNull);
        expect(result.baselineValuesKg, isEmpty);
        expect(result.windows, hasLength(5));
        expect(result.windows[4].passed, isFalse);
        expect(result.windows[4].valueKg, isNull);
      },
    );

    test(
      'a baseline window with fewer than two valid sessions is insufficient',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
        for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
          final weekMonday = firstDayOfLocalWeek(
            addLocalDays(today, -7 * weeksAgo),
          );
          if (weeksAgo == 2) {
            final sessionId = fixture.addSession(weekMonday);
            fixture.addSet(sessionId: sessionId, date: weekMonday);
            fixture.addSet(sessionId: sessionId, date: weekMonday);
          } else {
            fixture.seedWeek(weekMonday);
          }
        }
        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.insufficientData);
        expect(result.windows[2].passed, isFalse);
        expect(result.windows[2].coverage?.minimumMet, isFalse);
        expect(result.windows[2].valueKg, isNull);
      },
    );

    test(
      'missing reps lowers coverage below 0.8 and yields insufficientData',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
        for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
          final weekMonday = firstDayOfLocalWeek(
            addLocalDays(today, -7 * weeksAgo),
          );
          if (weeksAgo == 3) {
            final validSession = fixture.addSession(weekMonday);
            fixture.addSet(sessionId: validSession, date: weekMonday);
            fixture.addSet(
              sessionId: validSession,
              date: weekMonday,
              reps: null,
            );
            final secondSession = fixture.addSession(weekMonday);
            fixture.addSet(sessionId: secondSession, date: weekMonday);
          } else {
            fixture.seedWeek(weekMonday);
          }
        }
        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.insufficientData);
        final window = result.windows[3];
        expect(window.passed, isFalse);
        expect(window.coverage?.expected, 3);
        expect(window.coverage?.observed, 2);
        expect(window.coverage?.ratio, closeTo(2 / 3, 1e-9));
        expect(window.coverage?.minimumMet, isFalse);
        expect(window.valueKg, isNull);
      },
    );

    test('invalid load fails its window instead of counting as zero', () async {
      final today = LocalDate(2026, 12, 31);
      final fixture = TrainingLoadFixture(today: today);
      fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
      for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
        final weekMonday = firstDayOfLocalWeek(
          addLocalDays(today, -7 * weeksAgo),
        );
        if (weeksAgo == 4) {
          final validSession = fixture.addSession(weekMonday);
          fixture.addSet(sessionId: validSession, date: weekMonday);
          fixture.addSet(
            sessionId: validSession,
            date: weekMonday,
            load: const WorkoutLoad.external(value: -5, unit: WeightUnit.kg),
          );
          final secondSession = fixture.addSession(weekMonday);
          fixture.addSet(sessionId: secondSession, date: weekMonday);
        } else {
          fixture.seedWeek(weekMonday);
        }
      }
      final result = await TrainingLoadCautionSelector(
        engine: fixture.engine,
      ).evaluate(today: today);

      expect(result.state, TrainingLoadCautionState.insufficientData);
      expect(result.windows[4].passed, isFalse);
      expect(result.windows[4].coverage?.observed, 2);
      expect(result.windows[4].coverage?.expected, 3);
    });

    test(
      'bodyweight and assisted-only windows yield insufficientData',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
        for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
          final weekMonday = firstDayOfLocalWeek(
            addLocalDays(today, -7 * weeksAgo),
          );
          if (weeksAgo == 1) {
            final sessionId = fixture.addSession(weekMonday);
            fixture.addSet(
              sessionId: sessionId,
              date: weekMonday,
              load: const WorkoutLoad.bodyweight(),
            );
            fixture.addSet(
              sessionId: sessionId,
              date: weekMonday,
              load: const WorkoutLoad.assisted(value: 20, unit: WeightUnit.kg),
            );
            fixture.addSet(
              sessionId: sessionId,
              date: weekMonday,
              load: const WorkoutLoad.band(),
            );
            final secondSession = fixture.addSession(weekMonday);
            fixture.addSet(
              sessionId: secondSession,
              date: weekMonday,
              load: const WorkoutLoad.bodyweight(),
            );
          } else {
            fixture.seedWeek(weekMonday);
          }
        }
        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.insufficientData);
        expect(result.windows[1].passed, isFalse);
        expect(result.windows[1].valueKg, isNull);
        expect(result.windows[1].reasonCode, 'no_loaded_sets');
        expect(result.windows[1].coverage?.minimumMet, isFalse);
      },
    );

    test('coverage ratio of exactly 0.8 passes the M-WRK-04 gate', () async {
      final today = LocalDate(2026, 12, 31);
      final fixture = TrainingLoadFixture(today: today);
      fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
      for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
        final weekMonday = firstDayOfLocalWeek(
          addLocalDays(today, -7 * weeksAgo),
        );
        if (weeksAgo == 1) {
          final sessionId = fixture.addSession(weekMonday);
          fixture.addSet(sessionId: sessionId, date: weekMonday);
          fixture.addSet(sessionId: sessionId, date: weekMonday);
          fixture.addSet(sessionId: sessionId, date: weekMonday, reps: null);
          final secondSession = fixture.addSession(weekMonday);
          fixture.addSet(sessionId: secondSession, date: weekMonday);
          fixture.addSet(sessionId: secondSession, date: weekMonday);
        } else {
          fixture.seedWeek(weekMonday);
        }
      }
      final result = await TrainingLoadCautionSelector(
        engine: fixture.engine,
      ).evaluate(today: today);

      final window = result.windows[1];
      expect(window.passed, isTrue);
      expect(window.coverage?.ratio, 0.8);
      expect(window.coverage?.minimumMet, isTrue);
      expect(window.valueKg, 400);
      expect(result.state, TrainingLoadCautionState.notTriggered);
    });

    test('week boundary crosses the year using civil local dates', () async {
      final today = LocalDate(2026, 1, 1);
      final fixture = TrainingLoadFixture(today: today);
      fixture.seedWeek(firstDayOfLocalWeek(today), loadKg: 12.5);
      for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
        fixture.seedWeek(
          firstDayOfLocalWeek(addLocalDays(today, -7 * weeksAgo)),
        );
      }
      // Sunday before the current Monday must not leak into any prefix.
      fixture.addVolumeSession(LocalDate(2025, 12, 28), reps: 50, loadKg: 999);

      final result = await TrainingLoadCautionSelector(
        engine: fixture.engine,
      ).evaluate(today: today);

      expect(result.state, TrainingLoadCautionState.caution);
      expect(result.currentKg, 250);
      expect(result.baselineValuesKg, [200, 200, 200, 200]);
      expect(result.windows.map((window) => window.start).toList(), [
        LocalDate(2025, 12, 29),
        LocalDate(2025, 12, 22),
        LocalDate(2025, 12, 15),
        LocalDate(2025, 12, 8),
        LocalDate(2025, 12, 1),
      ]);
      expect(result.windows.map((window) => window.end).toList(), [
        LocalDate(2026, 1, 1),
        LocalDate(2025, 12, 25),
        LocalDate(2025, 12, 18),
        LocalDate(2025, 12, 11),
        LocalDate(2025, 12, 4),
      ]);
      expect(result.windows.every((window) => window.partial), isTrue);
    });

    test(
      'DST Sunday full week uses captured local dates, not UTC projection',
      () async {
        final today = LocalDate(2026, 3, 8); // Sunday; US DST starts.
        final fixture = TrainingLoadFixture(today: today);
        // Two sessions captured on local Sunday 8 March, completed near local
        // midnight (UTC already Monday 9 March). A future Monday session must
        // not count.
        for (var i = 0; i < 2; i++) {
          final sessionId = fixture.addSession(today);
          fixture.addSet(
            sessionId: sessionId,
            date: today,
            load: const WorkoutLoad.external(value: 12.5, unit: WeightUnit.kg),
            completedAtUtc: DateTime.utc(2026, 3, 9, 5, 30),
          );
        }
        fixture.addVolumeSession(LocalDate(2026, 3, 9), reps: 50, loadKg: 999);
        for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
          fixture.seedWeek(
            firstDayOfLocalWeek(addLocalDays(today, -7 * weeksAgo)),
          );
        }

        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.caution);
        expect(result.currentKg, 250);
        expect(result.partial, isFalse);
        expect(result.windows[0].start, LocalDate(2026, 3, 2));
        expect(result.windows[0].end, LocalDate(2026, 3, 8));
        expect(result.windows[0].partial, isFalse);
        expect(result.windows[1].start, LocalDate(2026, 2, 23));
        expect(result.windows[1].end, LocalDate(2026, 3, 1));
        expect(result.windows[1].partial, isFalse);
        expect(result.windows[4].start, LocalDate(2026, 2, 2));
        expect(result.windows[4].end, LocalDate(2026, 2, 8));
      },
    );

    test(
      'imported-only, mixed, and manual history produce agreed origin labels',
      () async {
        final today = LocalDate(2026, 12, 31);
        final importedOnly = TrainingLoadFixture(today: today)
          ..seedCaution(
            currentOrigin: RecordOrigin.imported,
            baselineOrigin: RecordOrigin.imported,
          );
        final mixed = TrainingLoadFixture(today: today)
          ..seedCaution(
            currentOrigin: RecordOrigin.manual,
            baselineOrigin: RecordOrigin.imported,
          );
        final manualOnly = TrainingLoadFixture(today: today)..seedCaution();

        final importedResult = await TrainingLoadCautionSelector(
          engine: importedOnly.engine,
        ).evaluate(today: today);
        final mixedResult = await TrainingLoadCautionSelector(
          engine: mixed.engine,
        ).evaluate(today: today);
        final manualResult = await TrainingLoadCautionSelector(
          engine: manualOnly.engine,
        ).evaluate(today: today);

        expect(importedResult.state, TrainingLoadCautionState.caution);
        expect(
          importedResult.origin,
          TrainingLoadHistoryOrigin.basedOnImported,
        );
        expect(mixedResult.state, TrainingLoadCautionState.caution);
        expect(mixedResult.origin, TrainingLoadHistoryOrigin.includesImported);
        expect(manualResult.state, TrainingLoadCautionState.caution);
        expect(manualResult.origin, TrainingLoadHistoryOrigin.none);
      },
    );

    test(
      'selector is read-only and has no economy, avatar, or usage side effects',
      () async {
        final today = LocalDate(2026, 12, 31);
        final fixture = TrainingLoadFixture(today: today);
        fixture.seedCaution();
        final sessionCount = fixture.source.workoutSessions.length;
        final setCount = fixture.source.workoutSets.length;
        final sessionSnapshot = List.of(fixture.source.workoutSessions);
        final setSnapshot = List.of(fixture.source.workoutSets);

        final result = await TrainingLoadCautionSelector(
          engine: fixture.engine,
        ).evaluate(today: today);

        expect(result.state, TrainingLoadCautionState.caution);
        expect(fixture.domain.calls, isEmpty);
        expect(fixture.source.workoutSessions.length, sessionCount);
        expect(fixture.source.workoutSets.length, setCount);
        expect(fixture.source.workoutSessions, orderedEquals(sessionSnapshot));
        expect(fixture.source.workoutSets, orderedEquals(setSnapshot));
        expect(
          fixture.source.calls.where((call) => call.startsWith('usage:')),
          isEmpty,
        );
      },
    );

    test('unreadable source returns explicit insufficientData', () async {
      final today = LocalDate(2026, 12, 31);
      final source = _ThrowingAnalyticsSource();
      final engine = AnalyticsEngine(
        source: source,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: today,
        ),
        domainOutputs: FakeDomainOutputs(),
      );
      final result = await TrainingLoadCautionSelector(
        engine: engine,
      ).evaluate(today: today);

      expect(result.state, TrainingLoadCautionState.insufficientData);
      expect(result.reasonCode, 'source_unreadable');
      expect(result.currentKg, isNull);
      expect(result.windows, isEmpty);
    });
  });
}

final class _ThrowingAnalyticsSource extends FakeAnalyticsSource {
  @override
  Future<List<AnalyticsWorkoutSessionRow>> readWorkoutSessions({
    required LocalDateRange range,
  }) async {
    throw StateError('unreadable');
  }
}

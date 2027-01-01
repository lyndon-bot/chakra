import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/workout/workout_progress.dart';

WorkoutSessionDetail _detail({
  required int id,
  required LocalDate date,
  WorkoutKind kind = WorkoutKind.strength,
  int? durationMin,
  List<WorkoutSet> sets = const [],
}) {
  final now = DateTime.utc(2026, 12, 31, 12);
  return WorkoutSessionDetail(
    session: WorkoutSession(
      id: id,
      planId: null,
      kind: kind,
      localDate: date,
      startedAtUtc: now,
      durationMin: durationMin,
      effortTier: EffortTier.steady,
      rpe: null,
      notes: null,
      origin: RecordOrigin.manual,
      createdAtUtc: now,
      updatedAtUtc: now,
    ),
    sets: sets,
  );
}

WorkoutSet _set({
  required int id,
  required int sessionId,
  required LocalDate date,
  required int reps,
  required WorkoutLoad load,
  bool completed = true,
  String exerciseId = 'Leg_Press',
}) {
  final now = DateTime.utc(2026, 12, 31, 12);
  return WorkoutSet(
    id: id,
    workoutLogId: sessionId,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: id,
    localDate: date,
    reps: reps,
    durationSeconds: null,
    load: load,
    rpe: null,
    completedAtUtc: completed ? now : null,
    origin: RecordOrigin.manual,
    createdAtUtc: now,
    updatedAtUtc: now,
  );
}

void main() {
  test('empty details produce an honest empty summary and week buckets', () {
    final summary = WorkoutProgressSummary.fromDetails(
      details: const [],
      today: LocalDate(2026, 12, 31),
      weeksCount: 4,
    );
    expect(summary.sessions, 0);
    expect(summary.minutes, 0);
    expect(summary.completedSets, 0);
    expect(summary.volumeKg, 0);
    expect(summary.sessionsWithDuration, 0);
    expect(summary.averageMinutes, isNull);
    expect(summary.weeks, hasLength(4));
    expect(summary.weeks.first.start, LocalDate(2026, 12, 7));
    expect(summary.weeks.last.start, LocalDate(2026, 12, 28));
    expect(summary.sessionsByKind[WorkoutKind.strength], 0);
  });

  test('aggregates completed sets, durations, kinds, and weekly buckets', () {
    final d1 = LocalDate(2026, 12, 7);
    final d2 = LocalDate(2026, 12, 14);
    final d3 = LocalDate(2026, 12, 21);
    final d4 = LocalDate(2026, 12, 28);
    final details = [
      _detail(
        id: 1,
        date: d1,
        durationMin: 45,
        sets: [
          _set(
            id: 1,
            sessionId: 1,
            date: d1,
            reps: 10,
            load: const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
            exerciseId: 'Chest_Press',
          ),
          _set(
            id: 2,
            sessionId: 1,
            date: d1,
            reps: 8,
            load: const WorkoutLoad.addedBodyweight(
              value: 5,
              unit: WeightUnit.kg,
            ),
            exerciseId: 'Chest_Press',
          ),
          _set(
            id: 3,
            sessionId: 1,
            date: d1,
            reps: 10,
            load: const WorkoutLoad.external(value: 100, unit: WeightUnit.kg),
            completed: false,
            exerciseId: 'Chest_Press',
          ),
          _set(
            id: 4,
            sessionId: 1,
            date: d1,
            reps: 20,
            load: const WorkoutLoad.bodyweight(),
            exerciseId: 'Chest_Press',
          ),
          _set(
            id: 5,
            sessionId: 1,
            date: d1,
            reps: 10,
            load: const WorkoutLoad.assisted(value: 20, unit: WeightUnit.kg),
            exerciseId: 'Chest_Press',
          ),
          _set(
            id: 6,
            sessionId: 1,
            date: d1,
            reps: 10,
            load: const WorkoutLoad.external(
              value: 44.09245,
              unit: WeightUnit.lb,
            ),
            exerciseId: 'Leg_Press',
          ),
        ],
      ),
      _detail(id: 2, date: d2, kind: WorkoutKind.cardio, durationMin: 30),
      _detail(id: 3, date: d3, kind: WorkoutKind.mobility, durationMin: 15),
      _detail(
        id: 4,
        date: d4,
        sets: [
          _set(
            id: 7,
            sessionId: 4,
            date: d4,
            reps: 5,
            load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
            exerciseId: 'Leg_Press',
          ),
        ],
      ),
      // Empty in-progress rows (no duration and no completed sets) are not
      // sessions for progress reporting.
      _detail(id: 6, date: LocalDate(2026, 12, 30)),
      // Sunday before the first Monday bucket must not count.
      _detail(id: 5, date: LocalDate(2026, 12, 6), durationMin: 99),
    ];

    final summary = WorkoutProgressSummary.fromDetails(
      details: details,
      today: LocalDate(2026, 12, 31),
      weeksCount: 4,
    );

    expect(summary.sessions, 4);
    expect(summary.minutes, 90);
    expect(summary.sessionsWithDuration, 3);
    expect(summary.averageMinutes, 30);
    expect(summary.completedSets, 6);
    expect(summary.exerciseCount, 2);
    expect(summary.activeDays, 4);
    expect(summary.volumeKg, closeTo(440, 0.001));
    expect(summary.sessionsByKind[WorkoutKind.strength], 2);
    expect(summary.sessionsByKind[WorkoutKind.cardio], 1);
    expect(summary.sessionsByKind[WorkoutKind.mobility], 1);
    expect(summary.sessionsByKind[WorkoutKind.other], 0);

    expect(summary.weeks.map((week) => week.sessions).toList(), [1, 1, 1, 1]);
    expect(summary.weeks.first.minutes, 45);
    expect(summary.weeks.first.completedSets, 5);
    expect(summary.weeks.first.volumeKg, closeTo(340, 0.001));
    expect(summary.weeks.last.completedSets, 1);
    expect(summary.weeks.last.volumeKg, closeTo(100, 0.001));
    expect(summary.latestWeek.start, LocalDate(2026, 12, 28));
  });

  test('trailing weeks start on Monday and clamp invalid week counts', () {
    final summary = WorkoutProgressSummary.fromDetails(
      details: const [],
      today: LocalDate(2026, 12, 31),
      weeksCount: 0,
    );
    expect(summary.weeksCount, 1);
    expect(summary.start, LocalDate(2026, 12, 28));
    expect(summary.end, LocalDate(2026, 12, 31));
    expect(summary.weeks.single.start, LocalDate(2026, 12, 28));
  });
}

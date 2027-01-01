import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/quick_workout.dart';
import 'package:zen_monkey/features/workout/quick_workout_copy.dart';
import 'package:zen_monkey/features/workout/quick_workout_sheet.dart';

WorkoutSet _set({
  required int id,
  required String exerciseId,
  required int setIndex,
  bool completed = true,
}) {
  final timestamp = DateTime.utc(2026, 12, 31, 12, 0, id);
  return WorkoutSet(
    id: id,
    workoutLogId: 7,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: setIndex,
    localDate: LocalDate(2026, 12, 31),
    reps: 10,
    durationSeconds: null,
    load: const WorkoutLoad.none(),
    rpe: null,
    completedAtUtc: completed ? timestamp : null,
    origin: RecordOrigin.manual,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
  );
}

void main() {
  group('QuickExerciseTarget', () {
    test('defaults to three target sets and no rep target', () {
      const target = QuickExerciseTarget(exerciseId: 'Barbell_Curl');
      expect(target.targetSets, 3);
      expect(target.targetReps, isNull);
      expect(QuickExerciseTarget.defaultTargetSets, 3);
    });

    test('accepts approved ranges and rejects out-of-range values', () {
      const min = QuickExerciseTarget(
        exerciseId: 'a',
        targetSets: QuickExerciseTarget.minTargetSets,
        targetReps: QuickExerciseTarget.minTargetReps,
      );
      const max = QuickExerciseTarget(
        exerciseId: 'a',
        targetSets: QuickExerciseTarget.maxTargetSets,
        targetReps: QuickExerciseTarget.maxTargetReps,
      );
      expect(min.targetSets, 1);
      expect(min.targetReps, 1);
      expect(max.targetSets, 10);
      expect(max.targetReps, 50);
      expect(
        () => QuickExerciseTarget(exerciseId: 'a', targetSets: 11),
        throwsAssertionError,
      );
      expect(
        () => QuickExerciseTarget(exerciseId: 'a', targetSets: 0),
        throwsAssertionError,
      );
      expect(
        () => QuickExerciseTarget(exerciseId: 'a', targetReps: 51),
        throwsAssertionError,
      );
      expect(
        () => QuickExerciseTarget(exerciseId: 'a', targetReps: 0),
        throwsAssertionError,
      );
    });

    test('copyWith replaces or clears optional rep targets', () {
      const base = QuickExerciseTarget(
        exerciseId: 'a',
        targetSets: 4,
        targetReps: 12,
      );
      expect(
        base.copyWith(targetSets: 5),
        const QuickExerciseTarget(
          exerciseId: 'a',
          targetSets: 5,
          targetReps: 12,
        ),
      );
      expect(
        base.copyWith(clearTargetReps: true),
        const QuickExerciseTarget(exerciseId: 'a', targetSets: 4),
      );
      expect(
        base.copyWith(targetReps: 8),
        const QuickExerciseTarget(
          exerciseId: 'a',
          targetSets: 4,
          targetReps: 8,
        ),
      );
    });

    test('value equality covers exercise, sets, and optional reps', () {
      const a = QuickExerciseTarget(
        exerciseId: 'a',
        targetSets: 3,
        targetReps: 8,
      );
      const b = QuickExerciseTarget(
        exerciseId: 'a',
        targetSets: 3,
        targetReps: 8,
      );
      const c = QuickExerciseTarget(exerciseId: 'a', targetSets: 3);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('quick plan count helpers', () {
    const targets = [
      QuickExerciseTarget(exerciseId: 'a', targetSets: 3, targetReps: 10),
      QuickExerciseTarget(exerciseId: 'b', targetSets: 5),
    ];

    test('counts exercises and total target sets', () {
      expect(quickPlanExerciseCount(targets), 2);
      expect(quickPlanTargetSetCount(targets), 8);
      expect(quickPlanTargetSetCount(const []), 0);
    });

    test('counts only completed sets and matches by exercise id', () {
      final sets = [
        _set(id: 1, exerciseId: 'a', setIndex: 0),
        _set(id: 2, exerciseId: 'a', setIndex: 1),
        _set(id: 3, exerciseId: 'a', setIndex: 2, completed: false),
        _set(id: 4, exerciseId: 'b', setIndex: 0),
        _set(id: 5, exerciseId: 'b', setIndex: 1),
        _set(id: 6, exerciseId: 'b', setIndex: 2),
        _set(id: 7, exerciseId: 'other', setIndex: 0),
      ];
      expect(quickCompletedSetsByExercise(sets), {'a': 2, 'b': 3, 'other': 1});
      expect(quickCompletedSetsFor(sets, 'a'), 2);
      expect(quickCompletedSetsFor(sets, 'missing'), 0);
    });

    test('statuses report progress, met state, and over-target sets', () {
      final statuses = quickExerciseStatuses(targets, [
        _set(id: 1, exerciseId: 'a', setIndex: 0),
        _set(id: 2, exerciseId: 'a', setIndex: 1),
        _set(id: 3, exerciseId: 'b', setIndex: 0),
        _set(id: 4, exerciseId: 'b', setIndex: 1),
        _set(id: 5, exerciseId: 'b', setIndex: 2),
        _set(id: 6, exerciseId: 'b', setIndex: 3),
        _set(id: 7, exerciseId: 'b', setIndex: 4, completed: false),
        _set(id: 8, exerciseId: 'b', setIndex: 5),
        _set(id: 9, exerciseId: 'b', setIndex: 6),
      ]);
      expect(statuses, hasLength(2));
      expect(statuses[0].completedSets, 2);
      expect(statuses[0].targetMet, isFalse);
      expect(statuses[0].remainingSets, 1);
      expect(statuses[1].completedSets, 6);
      expect(statuses[1].targetMet, isTrue);
      expect(statuses[1].remainingSets, 0);
    });

    test('next set index is per exercise', () {
      final sets = [
        _set(id: 1, exerciseId: 'a', setIndex: 0),
        _set(id: 2, exerciseId: 'a', setIndex: 1),
        _set(id: 3, exerciseId: 'b', setIndex: 0),
        _set(id: 4, exerciseId: 'a', setIndex: 2, completed: false),
      ];
      expect(quickNextSetIndex(sets, 'a'), 3);
      expect(quickNextSetIndex(sets, 'b'), 1);
      expect(quickNextSetIndex(sets, 'c'), 0);
    });
  });

  group('quick copy', () {
    test('summary format in English and Spanish', () {
      expect(
        quickWorkoutSummaryText(
          exerciseCount: 1,
          targetSetCount: 1,
          locale: 'en',
        ),
        '1 exercise · 1 target set',
      );
      expect(
        quickWorkoutSummaryText(
          exerciseCount: 2,
          targetSetCount: 6,
          locale: 'en',
        ),
        '2 exercises · 6 target sets',
      );
      expect(
        quickWorkoutSummaryText(
          exerciseCount: 2,
          targetSetCount: 6,
          locale: 'es',
        ),
        '2 ejercicios · 6 series objetivo',
      );
      expect(quickWorkoutText('quick.sheet.start', 'es'), 'Iniciar');
      expect(
        quickWorkoutText('quick.list.target_met', 'es'),
        'Objetivo cumplido',
      );
    });

    test('reduced motion removes the sheet transition', () {
      final instant = quickWorkoutSheetAnimationStyle(disableAnimations: true);
      expect(instant, isNotNull);
      expect(instant!.duration, Duration.zero);
      expect(instant.reverseDuration, Duration.zero);
      expect(quickWorkoutSheetAnimationStyle(disableAnimations: false), isNull);
    });
  });
}

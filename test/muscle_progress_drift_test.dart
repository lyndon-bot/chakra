import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';

import 'support/workout_test_support.dart';

WorkoutSessionDraft _session({
  required WorkoutKind kind,
  required LocalDate localDate,
}) {
  return WorkoutSessionDraft(
    planId: null,
    kind: kind,
    localDate: localDate,
    startedAtUtc: null,
    durationMin: null,
    effortTier: null,
    rpe: null,
    notes: null,
    origin: RecordOrigin.manual,
  );
}

WorkoutSetDraft _set({
  required int workoutLogId,
  required LocalDate localDate,
  required DateTime? completedAtUtc,
}) {
  return WorkoutSetDraft(
    workoutLogId: workoutLogId,
    blockItemId: null,
    roundIndex: null,
    exerciseId: 'Barbell_Curl',
    setIndex: 0,
    localDate: localDate,
    reps: 10,
    durationSeconds: null,
    load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
    rpe: null,
    completedAtUtc: completedAtUtc,
    origin: RecordOrigin.manual,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AssetExerciseDataSource dataSource;

  setUpAll(() async {
    configureTestSqlite();
    dataSource = AssetExerciseDataSource();
    await dataSource.load();
  });

  test('earliest completed strength-set local date ignores other kinds '
      'and incomplete sets', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final localDay = FixedLocalDayService();
    final sessions = DriftWorkoutSessionRepository(
      db,
      localDayService: localDay,
      exerciseReferences: dataSource,
    );
    final source = DriftAnalyticsSourceRepository(
      db,
      localDayService: localDay,
    );

    expect(await source.readEarliestCompletedStrengthSetLocalDate(), isNull);

    // Cardio completed set (earlier) must not qualify.
    final cardioId = await sessions.recordSession(
      _session(kind: WorkoutKind.cardio, localDate: LocalDate(2026, 8, 1)),
    );
    await sessions.logSet(
      _set(
        workoutLogId: cardioId,
        localDate: LocalDate(2026, 8, 1),
        completedAtUtc: DateTime.utc(2026, 8, 1, 12),
      ),
    );

    // Incomplete strength set (earlier) must not qualify.
    final incompleteId = await sessions.recordSession(
      _session(kind: WorkoutKind.strength, localDate: LocalDate(2026, 9, 1)),
    );
    await sessions.logSet(
      _set(
        workoutLogId: incompleteId,
        localDate: LocalDate(2026, 9, 1),
        completedAtUtc: null,
      ),
    );

    // Completed strength set is the earliest eligible local date.
    final strengthId = await sessions.recordSession(
      _session(kind: WorkoutKind.strength, localDate: LocalDate(2026, 10, 15)),
    );
    await sessions.logSet(
      _set(
        workoutLogId: strengthId,
        localDate: LocalDate(2026, 10, 15),
        completedAtUtc: DateTime.utc(2026, 10, 16, 2),
      ),
    );

    expect(
      await source.readEarliestCompletedStrengthSetLocalDate(),
      LocalDate(2026, 10, 15),
    );
    expect(await sessions.readSession(strengthId), isNotNull);
  });
}

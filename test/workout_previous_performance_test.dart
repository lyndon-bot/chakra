import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/workout_previous_performance.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/workout_test_support.dart';

final class _Env {
  _Env({required this.db, required this.sessions});

  final AppDatabase db;
  final DriftWorkoutSessionRepository sessions;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late AssetExerciseDataSource dataSource;
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    dataSource = AssetExerciseDataSource();
    await dataSource.load();
    vocabulary = await WorkoutVocabulary.load();
  });

  _Env createEnv() {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedLocalDayService();
    return _Env(
      db: db,
      sessions: DriftWorkoutSessionRepository(
        db,
        localDayService: clock,
        exerciseReferences: dataSource,
      ),
    );
  }

  Future<int> recordSession(
    _Env env, {
    required LocalDate localDate,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    return env.sessions.recordSession(
      WorkoutSessionDraft(
        planId: null,
        kind: WorkoutKind.strength,
        localDate: localDate,
        startedAtUtc: DateTime.utc(
          localDate.year,
          localDate.month,
          localDate.day,
          10,
        ),
        durationMin: null,
        effortTier: null,
        rpe: null,
        notes: null,
        origin: origin,
      ),
    );
  }

  Future<int> logSet(
    _Env env, {
    required int sessionId,
    required String exerciseId,
    required LocalDate localDate,
    int? reps = 10,
    int? durationSeconds,
    WorkoutLoad load = const WorkoutLoad.external(
      value: 20,
      unit: WeightUnit.kg,
    ),
    double? rpe = 8,
    DateTime? completedAtUtc,
    bool incomplete = false,
    RecordOrigin origin = RecordOrigin.manual,
    int setIndex = 0,
  }) {
    return env.sessions.logSet(
      WorkoutSetDraft(
        workoutLogId: sessionId,
        blockItemId: null,
        roundIndex: null,
        exerciseId: exerciseId,
        setIndex: setIndex,
        localDate: localDate,
        reps: reps,
        durationSeconds: durationSeconds,
        load: load,
        rpe: rpe,
        completedAtUtc: incomplete
            ? null
            : (completedAtUtc ??
                  DateTime.utc(
                    localDate.year,
                    localDate.month,
                    localDate.day,
                    12,
                  )),
        origin: origin,
      ),
    );
  }

  test(
    'latest completed set returns the newest set for the exercise',
    () async {
      final env = createEnv();
      const curl = 'Barbell_Curl';
      final first = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 10),
      );
      final second = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 20),
      );
      await logSet(
        env,
        sessionId: first,
        exerciseId: curl,
        localDate: LocalDate(2026, 12, 10),
        reps: 8,
        load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        rpe: 7,
      );
      await logSet(
        env,
        sessionId: second,
        exerciseId: curl,
        localDate: LocalDate(2026, 12, 20),
        reps: 10,
        load: const WorkoutLoad.external(value: 25, unit: WeightUnit.kg),
        rpe: 8.5,
      );
      final otherDay = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 21),
      );
      await logSet(
        env,
        sessionId: otherDay,
        exerciseId: 'Leg_Press',
        localDate: LocalDate(2026, 12, 21),
        reps: 12,
        load: const WorkoutLoad.external(value: 40, unit: WeightUnit.kg),
        rpe: 9,
      );

      final previous = await env.sessions.latestCompletedSetForExercise(
        exerciseId: curl,
      );
      expect(previous, isNotNull);
      expect(previous!.exerciseId, curl);
      expect(previous.localDate, LocalDate(2026, 12, 20));
      expect(previous.reps, 10);
      expect(previous.load.mode, LoadMode.external);
      expect(previous.load.value, 25);
      expect(previous.load.unit, WeightUnit.kg);
      expect(previous.rpe, 8.5);

      final legPress = await env.sessions.latestCompletedSetForExercise(
        exerciseId: 'Leg_Press',
      );
      expect(legPress!.reps, 12);

      expect(
        await env.sessions.latestCompletedSetForExercise(exerciseId: 'Plank'),
        isNull,
      );
    },
  );

  test(
    'prefers the same load mode, then falls back to the latest set',
    () async {
      final env = createEnv();
      const curl = 'Barbell_Curl';
      final bodyweightDay = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 10),
      );
      final externalDay = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 20),
      );
      await logSet(
        env,
        sessionId: bodyweightDay,
        exerciseId: curl,
        localDate: LocalDate(2026, 12, 10),
        reps: 12,
        load: const WorkoutLoad.bodyweight(),
        rpe: 7,
      );
      await logSet(
        env,
        sessionId: externalDay,
        exerciseId: curl,
        localDate: LocalDate(2026, 12, 20),
        reps: 10,
        load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        rpe: 8,
      );

      final bodyweight = await env.sessions.latestCompletedSetForExercise(
        exerciseId: curl,
        preferredLoadMode: LoadMode.bodyweight,
      );
      expect(bodyweight!.localDate, LocalDate(2026, 12, 10));
      expect(bodyweight.load.mode, LoadMode.bodyweight);
      expect(bodyweight.reps, 12);

      final external = await env.sessions.latestCompletedSetForExercise(
        exerciseId: curl,
        preferredLoadMode: LoadMode.external,
      );
      expect(external!.localDate, LocalDate(2026, 12, 20));
      expect(external.load.mode, LoadMode.external);

      final fallback = await env.sessions.latestCompletedSetForExercise(
        exerciseId: curl,
        preferredLoadMode: LoadMode.band,
      );
      expect(fallback!.localDate, LocalDate(2026, 12, 20));
      expect(fallback.load.mode, LoadMode.external);
    },
  );

  test('excludes incomplete sets and the current session', () async {
    final env = createEnv();
    const curl = 'Barbell_Curl';
    final oldDay = await recordSession(env, localDate: LocalDate(2026, 12, 10));
    final currentDay = await recordSession(
      env,
      localDate: LocalDate(2026, 12, 25),
    );
    final incompleteDay = await recordSession(
      env,
      localDate: LocalDate(2026, 12, 26),
    );
    await logSet(
      env,
      sessionId: oldDay,
      exerciseId: curl,
      localDate: LocalDate(2026, 12, 10),
      reps: 9,
    );
    await logSet(
      env,
      sessionId: currentDay,
      exerciseId: curl,
      localDate: LocalDate(2026, 12, 25),
      reps: 12,
    );
    await logSet(
      env,
      sessionId: incompleteDay,
      exerciseId: curl,
      localDate: LocalDate(2026, 12, 26),
      reps: 99,
      incomplete: true,
    );
    await logSet(
      env,
      sessionId: incompleteDay,
      exerciseId: 'Plank',
      localDate: LocalDate(2026, 12, 26),
      reps: 1,
      incomplete: true,
    );

    final excludingCurrent = await env.sessions.latestCompletedSetForExercise(
      exerciseId: curl,
      excludeSessionId: currentDay,
    );
    expect(excludingCurrent!.reps, 9);
    expect(excludingCurrent.localDate, LocalDate(2026, 12, 10));

    final includingCurrent = await env.sessions.latestCompletedSetForExercise(
      exerciseId: curl,
    );
    expect(includingCurrent!.reps, 12);
    expect(includingCurrent.localDate, LocalDate(2026, 12, 25));

    expect(
      await env.sessions.latestCompletedSetForExercise(
        exerciseId: 'Plank',
        excludeSessionId: currentDay,
      ),
      isNull,
    );
  });

  test(
    'recent completed exercises are distinct, ordered, and limited',
    () async {
      final env = createEnv();
      final curlOld = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 10),
      );
      final plank = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 15),
      );
      final curlRecent = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 18),
      );
      final legPress = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 20),
      );
      final bench = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 22),
      );
      final current = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 28),
      );
      final incomplete = await recordSession(
        env,
        localDate: LocalDate(2026, 12, 30),
      );
      await logSet(
        env,
        sessionId: curlOld,
        exerciseId: 'Barbell_Curl',
        localDate: LocalDate(2026, 12, 10),
      );
      await logSet(
        env,
        sessionId: plank,
        exerciseId: 'Plank',
        localDate: LocalDate(2026, 12, 15),
      );
      await logSet(
        env,
        sessionId: curlRecent,
        exerciseId: 'Barbell_Curl',
        localDate: LocalDate(2026, 12, 18),
      );
      await logSet(
        env,
        sessionId: legPress,
        exerciseId: 'Leg_Press',
        localDate: LocalDate(2026, 12, 20),
      );
      await logSet(
        env,
        sessionId: bench,
        exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
        localDate: LocalDate(2026, 12, 22),
      );
      await logSet(
        env,
        sessionId: current,
        exerciseId: 'Barbell_Curl',
        localDate: LocalDate(2026, 12, 28),
      );
      await logSet(
        env,
        sessionId: incomplete,
        exerciseId: '3_4_Sit-Up',
        localDate: LocalDate(2026, 12, 30),
        incomplete: true,
      );

      final recent = await env.sessions.recentCompletedExercises(
        limit: 3,
        excludeSessionId: current,
      );
      expect(recent.map((item) => item.exerciseId), [
        'Barbell_Bench_Press_-_Medium_Grip',
        'Leg_Press',
        'Barbell_Curl',
      ]);
      expect(recent[2].lastLocalDate, LocalDate(2026, 12, 18));
      expect(recent[2].lastCompletedAtUtc, DateTime.utc(2026, 12, 18, 12));

      final limited = await env.sessions.recentCompletedExercises(
        limit: 2,
        excludeSessionId: current,
      );
      expect(limited.map((item) => item.exerciseId), [
        'Barbell_Bench_Press_-_Medium_Grip',
        'Leg_Press',
      ]);

      final withCurrent = await env.sessions.recentCompletedExercises(limit: 3);
      expect(withCurrent.first.exerciseId, 'Barbell_Curl');
      expect(withCurrent.first.lastLocalDate, LocalDate(2026, 12, 28));

      expect(await env.sessions.recentCompletedExercises(limit: 0), isEmpty);
    },
  );

  test('ties break deterministically by newest set id', () async {
    final env = createEnv();
    const curl = 'Barbell_Curl';
    final date = LocalDate(2026, 12, 20);
    final completedAt = DateTime.utc(2026, 12, 20, 12);
    final first = await recordSession(env, localDate: date);
    final second = await recordSession(env, localDate: date);
    await logSet(
      env,
      sessionId: first,
      exerciseId: curl,
      localDate: date,
      reps: 8,
      completedAtUtc: completedAt,
    );
    await logSet(
      env,
      sessionId: second,
      exerciseId: curl,
      localDate: date,
      reps: 9,
      completedAtUtc: completedAt,
    );

    final previous = await env.sessions.latestCompletedSetForExercise(
      exerciseId: curl,
    );
    expect(previous!.reps, 9);
    expect(previous.localDate, date);
    expect(previous.completedAtUtc, completedAt);
  });

  test('imported completed rows are returned and labelled honestly', () async {
    final env = createEnv();
    const curl = 'Barbell_Curl';
    final importedDay = await recordSession(
      env,
      localDate: LocalDate(2026, 12, 20),
      origin: RecordOrigin.imported,
    );
    await logSet(
      env,
      sessionId: importedDay,
      exerciseId: curl,
      localDate: LocalDate(2026, 12, 20),
      reps: 10,
      load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
      rpe: 8,
      origin: RecordOrigin.imported,
    );

    final imported = await env.sessions.latestCompletedSetForExercise(
      exerciseId: curl,
    );
    expect(imported, isNotNull);
    expect(imported!.origin, RecordOrigin.imported);

    final importedSummary = formatPreviousPerformance(
      imported,
      vocabulary,
      'en',
    );
    expect(importedSummary, '2026-12-20 · 10 reps · 20 kg · RPE 8 · Imported');
    expect(
      formatPreviousPerformance(imported, vocabulary, 'es'),
      endsWith('Importado'),
    );
  });

  test('formatting covers manual origin, duration, bodyweight, and no RPE', () {
    final manual = WorkoutSet(
      id: 1,
      workoutLogId: 1,
      blockItemId: null,
      roundIndex: null,
      exerciseId: 'Barbell_Curl',
      setIndex: 0,
      localDate: LocalDate(2026, 12, 20),
      reps: 10,
      durationSeconds: null,
      load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
      rpe: 8,
      completedAtUtc: DateTime.utc(2026, 12, 20, 12),
      origin: RecordOrigin.manual,
      createdAtUtc: DateTime.utc(2026, 12, 20, 12),
      updatedAtUtc: DateTime.utc(2026, 12, 20, 12),
    );
    expect(
      formatPreviousPerformance(manual, vocabulary, 'en'),
      '2026-12-20 · 10 reps · 20 kg · RPE 8 · Manual',
    );

    final timed = WorkoutSet(
      id: 2,
      workoutLogId: 2,
      blockItemId: null,
      roundIndex: null,
      exerciseId: 'Plank',
      setIndex: 0,
      localDate: LocalDate(2026, 12, 21),
      reps: null,
      durationSeconds: 45,
      load: const WorkoutLoad.bodyweight(),
      rpe: null,
      completedAtUtc: DateTime.utc(2026, 12, 21, 12),
      origin: RecordOrigin.manual,
      createdAtUtc: DateTime.utc(2026, 12, 21, 12),
      updatedAtUtc: DateTime.utc(2026, 12, 21, 12),
    );
    expect(
      formatPreviousPerformance(timed, vocabulary, 'en'),
      '2026-12-21 · 45 s · Bodyweight · Manual',
    );
  });

  test('new set-assist vocabulary keys load in English and Spanish', () {
    expect(vocabulary.text('workout.set.previous_title', 'en'), 'Last time');
    expect(
      vocabulary.text('workout.set.previous_title', 'es'),
      'La última vez',
    );
    expect(
      vocabulary.text('workout.set.previous_apply', 'en'),
      'Apply last values',
    );
    expect(
      vocabulary.text('workout.set.previous_apply', 'es'),
      'Aplicar últimos valores',
    );
    expect(
      vocabulary.text('workout.set.recent_title', 'en'),
      'Recently logged exercises',
    );
    expect(
      vocabulary.text('workout.set.recent_title', 'es'),
      'Ejercicios registrados recientemente',
    );
  });
}

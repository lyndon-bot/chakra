import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/workout_share.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

WorkoutSet _set({
  required int id,
  required String exerciseId,
  required int setIndex,
  required LocalDate date,
  required DateTime completed,
  int? reps,
}) => WorkoutSet(
  id: id,
  workoutLogId: 77,
  blockItemId: null,
  roundIndex: null,
  exerciseId: exerciseId,
  setIndex: setIndex,
  localDate: date,
  reps: reps,
  durationSeconds: null,
  load: const WorkoutLoad.none(),
  rpe: null,
  completedAtUtc: completed,
  origin: RecordOrigin.manual,
  createdAtUtc: completed,
  updatedAtUtc: completed,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AssetExerciseDataSource library;
  late TaxonomyCatalog catalog;
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    library = AssetExerciseDataSource();
    await library.load();
    catalog = await library.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
  });

  WorkoutSessionDetail buildDetail() {
    final date = LocalDate(2026, 12, 31);
    final completed = DateTime.utc(2026, 12, 31, 18, 0);
    return WorkoutSessionDetail(
      session: WorkoutSession(
        id: 77,
        planId: null,
        kind: WorkoutKind.strength,
        localDate: date,
        startedAtUtc: DateTime.utc(2026, 12, 31, 17, 20),
        durationMin: 35,
        effortTier: EffortTier.steady,
        rpe: 8,
        notes: 'PRIVATE note should never enter the share image',
        origin: RecordOrigin.manual,
        createdAtUtc: DateTime.utc(2026, 12, 31, 17, 20),
        updatedAtUtc: completed,
      ),
      sets: [
        _set(
          id: 1,
          exerciseId: 'Leg_Press',
          setIndex: 0,
          date: date,
          completed: completed,
          reps: 10,
        ),
        _set(
          id: 2,
          exerciseId: 'Leg_Press',
          setIndex: 1,
          date: date,
          completed: completed.add(const Duration(minutes: 2)),
          reps: 12,
        ),
        _set(
          id: 3,
          exerciseId: '3_4_Sit-Up',
          setIndex: 0,
          date: date,
          completed: completed.add(const Duration(minutes: 4)),
          reps: 15,
        ),
      ],
    );
  }

  test('builds a local share summary without private notes', () async {
    final summary = await buildWorkoutShareSummary(
      detail: buildDetail(),
      library: library,
      catalog: catalog,
      vocabulary: vocabulary,
      locale: 'en',
      stageNumber: 3,
    );
    expect(summary.sessionId, 77);
    expect(summary.dateLabel, '31 Dec 2026');
    expect(summary.kindLabel, 'Strength');
    expect(summary.durationMin, 35);
    expect(summary.completedSets, 3);
    expect(summary.exerciseCount, 2);
    expect(summary.exerciseNames, ['Leg Press', '3/4 Sit-Up']);
    expect(summary.targetGroupIds, isNotEmpty);
    expect(summary.targetGroupNames, isNotEmpty);
    expect(summary.stageName, 'Rooted Balance');
    expect(summary.effortLabel, 'Steady');
    expect(
      summary.caption,
      contains('Just finished a workout with Zen Monkey'),
    );
    expect(summary.caption, contains('35 min'));
    expect(summary.caption, contains('3 sets'));
    expect(summary.caption, contains('2 exercises'));
    expect(summary.caption, isNot(contains('PRIVATE')));
    expect(summary.fileName, 'zen_monkey_workout_77.png');
  });

  test('the Spanish share copy uses local labels and date', () async {
    final summary = await buildWorkoutShareSummary(
      detail: buildDetail(),
      library: library,
      catalog: catalog,
      vocabulary: vocabulary,
      locale: 'es',
      stageNumber: 3,
    );
    expect(summary.dateLabel, '31 dic 2026');
    expect(summary.kindLabel, 'Fuerza');
    expect(summary.caption, contains('Entrenamiento completado'));
    expect(summary.caption, isNot(contains('PRIVATE')));
  });

  testWidgets('share card renders the workout, monkey, and coverage image', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final summary = await tester.runAsync(
      () => buildWorkoutShareSummary(
        detail: buildDetail(),
        library: library,
        catalog: catalog,
        vocabulary: vocabulary,
        locale: 'en',
        stageNumber: 4,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              child: WorkoutShareCard(summary: summary!),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutShareCard), findsOneWidget);
    expect(find.text('Workout complete!'), findsOneWidget);
    expect(find.text('Muscle groups trained'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.textContaining('Clear Radiance'), findsOneWidget);
    expect(find.textContaining('PRIVATE'), findsNothing);
  });

  testWidgets(
    'share sheet captures a local png and passes caption to the launcher',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final summary = await tester.runAsync(
        () => buildWorkoutShareSummary(
          detail: buildDetail(),
          library: library,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: 'en',
          stageNumber: 3,
        ),
      );
      Uint8List? received;
      String? receivedName;
      String? receivedCaption;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkoutShareSheet(
              summary: summary!,
              launcher:
                  ({
                    required Uint8List imageBytes,
                    required String fileName,
                    required String caption,
                  }) async {
                    received = imageBytes;
                    receivedName = fileName;
                    receivedCaption = caption;
                    return WorkoutShareLaunchResult.shared;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('workout-share-button')));
      await tester.pump();
      for (var attempt = 0; attempt < 30 && received == null; attempt++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();
      }
      expect(received, isNotNull);
      expect(received!.length, greaterThan(1000));
      expect(receivedName, 'zen_monkey_workout_77.png');
      expect(receivedCaption, contains('Just finished a workout'));
    },
  );
}

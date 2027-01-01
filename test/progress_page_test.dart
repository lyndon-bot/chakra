import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_weight_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/progress/progress_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/workout_test_support.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int attempts = 20,
}) async {
  for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  testWidgets('body composition and cardio entries save through the UI', (
    tester,
  ) async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final localDay = FixedLocalDayService();
    final weightRepository = DriftWeightRepository(db, localDay);
    final sessionRepository = DriftWorkoutSessionRepository(
      db,
      localDayService: localDay,
      exerciseReferences: AssetExerciseDataSource(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: ProgressPage(
          weightRepository: weightRepository,
          sessionRepository: sessionRepository,
          localDayService: localDay,
          preferredWeightUnit: WeightUnit.kg,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
    await _pumpUntilFound(tester, find.text('Body composition'));

    expect(find.text('Body composition'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('body.log')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('body.log.weight')),
      '82.4',
    );
    await tester.enterText(
      find.byKey(const ValueKey('body.log.body-fat')),
      '18.5',
    );
    await tester.tap(find.byKey(const ValueKey('body.log.density.4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('body.log.save')));
    await tester.pump();
    await _pumpUntilFound(tester, find.text('82.4 kg'));

    expect(find.text('82.4 kg'), findsAtLeastNWidgets(1));
    expect(find.text('18.5%'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
    expect(find.textContaining('From weight and body fat'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('progress.tab.cardio')));
    await tester.pumpAndSettle();
    await _pumpUntilFound(tester, find.text('Cardio points'));
    expect(find.text('Cardio points'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cardio.log')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cardio.log.minutes')),
      '30',
    );
    await tester.tap(find.byKey(const ValueKey('cardio.log.save')));
    await tester.pump();
    await _pumpUntilFound(tester, find.text('45'));
    expect(find.text('45'), findsOneWidget);
    expect(find.text('30'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  });

  testWidgets('Workouts tab shows empty workout progress state', (
    tester,
  ) async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final localDay = FixedLocalDayService();
    final weightRepository = DriftWeightRepository(db, localDay);
    final sessionRepository = DriftWorkoutSessionRepository(
      db,
      localDayService: localDay,
      exerciseReferences: AssetExerciseDataSource(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: ProgressPage(
          weightRepository: weightRepository,
          sessionRepository: sessionRepository,
          localDayService: localDay,
          preferredWeightUnit: WeightUnit.kg,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('progress.tab.workouts')));
    await tester.pumpAndSettle();
    await _pumpUntilFound(tester, find.text('Workout totals'));
    expect(
      find.byKey(const ValueKey('workout.progress.summary')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workout.progress.empty')),
      findsOneWidget,
    );
    expect(find.text('Sessions'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  });
}

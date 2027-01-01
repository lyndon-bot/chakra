import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/features/feedback/activity_feedback_overlay.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/features/feedback/zen_activity_scope.dart';
import 'package:zen_monkey/features/workout/set_editor_page.dart';
import 'package:zen_monkey/features/workout/workout_session_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/workout_test_support.dart';

final class _RecordingPlatform implements FeedbackPlatform {
  final List<String> calls = [];

  @override
  Future<void> lightHaptic() async => calls.add('light');

  @override
  Future<void> mediumHaptic() async => calls.add('medium');

  @override
  Future<void> selectionHaptic() async => calls.add('selection');

  @override
  Future<void> clickSound() async => calls.add('click');

  @override
  Future<void> alertSound() async => calls.add('alert');
}

Widget _host({
  required Widget page,
  required FeedbackService feedback,
  required ZenEconomyService economy,
}) {
  return ZenActivityScope(
    feedback: feedback,
    economy: economy,
    child: MaterialApp(
      theme: buildZenTheme(),
      builder: (context, child) => ActivityFeedbackOverlay(
        feedback: feedback,
        rewardAppends: economy.rewardAppends,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              key: const Key('open-page'),
              onPressed: () => Navigator.of(
                context,
              ).push<void>(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  int attempts = 40,
}) async {
  for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump();
}

Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late ApprovedExerciseCatalogData catalogData;
  late TaxonomyCatalog catalog;
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    catalog = await loader.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
  });

  testWidgets('saving a completed workout set confirms and reveals +20 once', (
    tester,
  ) async {
    final database = openMemoryDatabase();
    addTearDown(database.close);
    final localDay = FixedLocalDayService();
    final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    final sessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    final economy = DriftEconomyRepository(database);
    final service = ZenEconomyService(
      economyRepository: economy,
      localDayService: localDay,
      workoutSessionRepository: sessionRepository,
    );
    addTearDown(service.dispose);
    final platform = _RecordingPlatform();
    final feedback = FeedbackService(
      store: InMemoryFeedbackSettingsStore(),
      platform: platform,
    );
    await feedback.load();
    addTearDown(feedback.dispose);

    final localDate = LocalDate(2026, 12, 30);
    final sessionId = await tester.runAsync(
      () => sessionRepository.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.strength,
          localDate: localDate,
          startedAtUtc: DateTime.utc(2026, 12, 30, 10),
          durationMin: 30,
          effortTier: EffortTier.steady,
          rpe: null,
          notes: null,
          origin: RecordOrigin.manual,
        ),
      ),
    );
    final exerciseId = catalogData.exercises.first.id;

    await tester.pumpWidget(
      _host(
        page: SetEditorPage(
          sessionRepository: sessionRepository,
          library: exerciseData,
          catalog: catalog,
          localDayService: localDay,
          vocabulary: vocabulary,
          locale: 'en',
          sessionId: sessionId!,
          localDate: localDate,
          fixedExerciseId: exerciseId,
        ),
        feedback: feedback,
        economy: service,
      ),
    );
    await tester.tap(find.byKey(const Key('open-page')));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.byKey(const ValueKey('workout.set.save')));

    await tester.enterText(
      find.byKey(const ValueKey('workout.set.reps')),
      '10',
    );
    final save = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);

    await _waitFor(tester, find.text('+20 Zen Coins'));
    expect(find.text('+20 Zen Coins'), findsOneWidget);
    expect(platform.calls.where((call) => call == 'light'), hasLength(1));
    final entries = await tester.runAsync(() => economy.readEntries());
    expect(entries, hasLength(1));
    expect(entries!.single.kind, ZenTransactionKind.workout);
    expect(entries.single.amount, 20);
    expect(entries.single.sourceEventId, 'workout_session:$sessionId');
    await tester.pumpAndSettle();
    await _disposeTree(tester);
  });

  testWidgets(
    'finishing a session with effort reveals its workout reward once',
    (tester) async {
      final database = openMemoryDatabase();
      addTearDown(database.close);
      final localDay = FixedLocalDayService();
      final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
      final sessionRepository = DriftWorkoutSessionRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      );
      final planRepository = DriftWorkoutPlanRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      );
      final economy = DriftEconomyRepository(database);
      final service = ZenEconomyService(
        economyRepository: economy,
        localDayService: localDay,
        workoutSessionRepository: sessionRepository,
      );
      addTearDown(service.dispose);
      final platform = _RecordingPlatform();
      final feedback = FeedbackService(
        store: InMemoryFeedbackSettingsStore(),
        platform: platform,
      );
      await feedback.load();
      addTearDown(feedback.dispose);

      final localDate = LocalDate(2026, 12, 30);
      final sessionId = await tester.runAsync(() async {
        final id = await sessionRepository.recordSession(
          WorkoutSessionDraft(
            planId: null,
            kind: WorkoutKind.strength,
            localDate: localDate,
            startedAtUtc: DateTime.utc(2026, 12, 30, 10),
            durationMin: 30,
            effortTier: null,
            rpe: null,
            notes: null,
            origin: RecordOrigin.manual,
          ),
        );
        await sessionRepository.logSet(
          WorkoutSetDraft(
            workoutLogId: id,
            blockItemId: null,
            roundIndex: null,
            exerciseId: catalogData.exercises.first.id,
            setIndex: 0,
            localDate: localDate,
            reps: 10,
            durationSeconds: null,
            load: const WorkoutLoad.bodyweight(),
            rpe: null,
            completedAtUtc: DateTime.utc(2026, 12, 30, 10, 5),
            origin: RecordOrigin.manual,
          ),
        );
        return id;
      });

      await tester.pumpWidget(
        _host(
          page: WorkoutSessionPage(
            sessionRepository: sessionRepository,
            planRepository: planRepository,
            library: exerciseData,
            catalog: catalog,
            localDayService: localDay,
            vocabulary: vocabulary,
            locale: 'en',
            sessionId: sessionId!,
            focusMode: false,
          ),
          feedback: feedback,
          economy: service,
        ),
      );
      await tester.tap(find.byKey(const Key('open-page')));
      await tester.pumpAndSettle();
      final effortField = find.byKey(const ValueKey('workout.session.effort'));
      await _waitFor(tester, effortField);
      await tester.ensureVisible(effortField);
      await tester.pumpAndSettle();
      await tester.tap(effortField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Steady').last);
      await tester.pumpAndSettle();

      final finish = find.byKey(const ValueKey('workout.session.finish'));
      await tester.ensureVisible(finish);
      await tester.pumpAndSettle();
      await tester.tap(finish);

      await _waitFor(tester, find.text('+20 Zen Coins'));
      expect(find.text('+20 Zen Coins'), findsOneWidget);
      expect(platform.calls.where((call) => call == 'light'), hasLength(1));
      final entries = await tester.runAsync(() => economy.readEntries());
      expect(entries, hasLength(1));
      expect(entries!.single.kind, ZenTransactionKind.workout);
      expect(entries.single.amount, 20);
      expect(entries.single.sourceEventId, 'workout_session:$sessionId');
      await tester.pumpAndSettle();
      await _disposeTree(tester);
    },
  );
}

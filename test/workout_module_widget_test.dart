import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/exercise_library_page.dart';
import 'package:zen_monkey/features/workout/workout_module_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/workout_test_support.dart';

final class _Env {
  _Env({
    required this.db,
    required this.clock,
    required this.dataSource,
    required this.plans,
    required this.sessions,
  });

  final AppDatabase db;
  final FixedLocalDayService clock;
  final AssetExerciseDataSource dataSource;
  final DriftWorkoutPlanRepository plans;
  final DriftWorkoutSessionRepository sessions;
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

  _Env createEnv() {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedLocalDayService();
    final dataSource = AssetExerciseDataSource(preloadedData: catalogData);
    return _Env(
      db: db,
      clock: clock,
      dataSource: dataSource,
      plans: DriftWorkoutPlanRepository(
        db,
        localDayService: clock,
        exerciseReferences: dataSource,
      ),
      sessions: DriftWorkoutSessionRepository(
        db,
        localDayService: clock,
        exerciseReferences: dataSource,
      ),
    );
  }

  Future<void> pumpModule(
    WidgetTester tester,
    _Env env, {
    WorkoutSection initialSection = WorkoutSection.plans,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: WorkoutModulePage(
            exerciseLibrary: env.dataSource,
            exerciseTaxonomy: env.dataSource,
            planRepository: env.plans,
            sessionRepository: env.sessions,
            localDayService: env.clock,
            vocabulary: vocabulary,
            catalog: catalog,
            initialSection: initialSection,
          ),
        ),
      ),
    );
    await tester.pump();
    // Drift queries and native SQLite work complete on the real event loop;
    // give them a turn before settling the widget tree.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> disposeModule(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  testWidgets(
    'library search/filter and exercise detail show canonical mapping',
    (tester) async {
      final env = createEnv();
      await pumpModule(tester, env, initialSection: WorkoutSection.library);

      await tester.enterText(
        find.byKey(const ValueKey('workout.library.search')),
        'barbell curl',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('workout.filter.class.isolation')),
      );
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('workout.exercise.Barbell_Curl'));
      expect(card, findsOneWidget);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.text('Barbell Curl'), findsAtLeastNWidgets(1));
      expect(find.text('Isolation'), findsAtLeastNWidgets(1));
      expect(find.text('Target groups'), findsOneWidget);
      expect(find.text('Biceps'), findsAtLeastNWidgets(1));
      expect(find.text('Region contributions'), findsOneWidget);
      expect(find.text('Supporting groups'), findsOneWidget);
      expect(find.textContaining('Biceps, long head'), findsAtLeastNWidgets(1));
      // P2.12 wiki claims/evidence/citation UI is intentionally not part of P2.1.
      expect(find.textContaining('Evidence grade'), findsNothing);

      await disposeModule(tester);
    },
  );

  testWidgets('create a straight-set plan with approved exercise and targets', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env);

    await tester.tap(find.byKey(const ValueKey('workout.plans.new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('workout.plan.name')),
      'Push day',
    );
    await tester.pump();

    final chest = find.byKey(const ValueKey('workout.plan.group.chest'));
    await tester.ensureVisible(chest);
    await tester.pumpAndSettle();
    await tester.tap(chest);
    await tester.pump();

    final addExercise = find.byKey(const ValueKey('workout.plan.add_exercise'));
    await tester.ensureVisible(addExercise);
    await tester.pumpAndSettle();
    await tester.tap(addExercise);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      'barbell bench press',
    );
    await tester.pumpAndSettle();
    final exercise = find.byKey(
      const ValueKey('workout.exercise.Barbell_Bench_Press_-_Medium_Grip'),
    );
    expect(exercise, findsOneWidget);
    await tester.tap(exercise);
    await tester.pumpAndSettle();

    expect(find.text('Barbell Bench Press - Medium Grip'), findsOneWidget);
    expect(find.text('Straight set'), findsAtLeastNWidgets(1));
    expect(find.text('Compound'), findsAtLeastNWidgets(1));

    final save = find.byKey(const ValueKey('workout.plan.save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Push day'), findsAtLeastNWidgets(1));
    await tester.runAsync(() async {
      final plans = await env.plans.watchPlans().first;
      expect(plans, hasLength(1));
      expect(plans.single.name, 'Push day');
      expect(plans.single.targetMuscleGroupIds, {'chest'});
      final saved = await env.plans.readPlan(plans.single.id);
      expect(saved!.blocks.single.type, WorkoutBlockType.straight);
      expect(
        saved.blocks.single.items.single.exerciseId,
        'Barbell_Bench_Press_-_Medium_Grip',
      );
      expect(saved.blocks.single.items.single.targetSets, 3);
      expect(saved.blocks.single.items.single.targetRepsMin, 8);
      expect(saved.blocks.single.items.single.targetRepsMax, 12);
    });

    await disposeModule(tester);
  });

  testWidgets('start workout, log a load/reps set, and finish the session', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env, initialSection: WorkoutSection.log);

    await tester.tap(find.byKey(const ValueKey('workout.log.start')));
    await tester.pumpAndSettle();

    final addSet = find.byKey(const ValueKey('workout.session.add_set'));
    await tester.ensureVisible(addSet);
    await tester.pumpAndSettle();
    await tester.tap(addSet);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('workout.set.choose_exercise')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      'leg press',
    );
    await tester.pumpAndSettle();
    final legPress = find.byKey(const ValueKey('workout.exercise.Leg_Press'));
    await tester.ensureVisible(legPress);
    await tester.pumpAndSettle();
    await tester.tap(legPress);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('workout.set.reps')),
      '10',
    );
    await tester.pump();
    final loadMode = find.byKey(const ValueKey('workout.set.load_mode'));
    await tester.ensureVisible(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('External').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('workout.set.load_value')),
      '40',
    );
    await tester.pump();

    final saveSet = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(saveSet);
    await tester.pumpAndSettle();
    await tester.tap(saveSet);
    await tester.pumpAndSettle();

    expect(find.text('Leg Press'), findsAtLeastNWidgets(1));

    await tester.enterText(
      find.byKey(const ValueKey('workout.session.duration')),
      '35',
    );
    await tester.enterText(
      find.byKey(const ValueKey('workout.session.rpe')),
      '8',
    );
    await tester.pump();
    final finish = find.byKey(const ValueKey('workout.session.finish'));
    await tester.scrollUntilVisible(
      finish,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(finish);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final sessions = await env.sessions
          .watchSessions(
            dateRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2026, 12, 31),
            ),
          )
          .first;
      expect(sessions, hasLength(1));
      final detail = await env.sessions.readSession(sessions.single.id);
      expect(detail, isNotNull);
      expect(detail!.session.durationMin, 35);
      expect(detail.session.rpe, 8);
      final set = detail.sets.single;
      expect(set.exerciseId, 'Leg_Press');
      expect(set.reps, 10);
      expect(set.durationSeconds, isNull);
      expect(set.load.mode, LoadMode.external);
      expect(set.load.value, 40);
      expect(set.load.unit, WeightUnit.kg);
      expect(set.isCompleted, isTrue);
    });

    expect(find.textContaining('35 min'), findsAtLeastNWidgets(1));

    await disposeModule(tester);
  });

  testWidgets('start a plan workout and log a planned straight set', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env);

    await tester.tap(find.byKey(const ValueKey('workout.plans.new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('workout.plan.name')),
      'Curl day',
    );
    await tester.pump();

    final biceps = find.byKey(const ValueKey('workout.plan.group.biceps'));
    await tester.ensureVisible(biceps);
    await tester.pumpAndSettle();
    await tester.tap(biceps);
    await tester.pump();

    final addExercise = find.byKey(const ValueKey('workout.plan.add_exercise'));
    await tester.ensureVisible(addExercise);
    await tester.pumpAndSettle();
    await tester.tap(addExercise);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      'barbell curl',
    );
    await tester.pumpAndSettle();
    final exercise = find.byKey(
      const ValueKey('workout.exercise.Barbell_Curl'),
    );
    await tester.ensureVisible(exercise);
    await tester.pumpAndSettle();
    await tester.tap(exercise);
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('workout.plan.save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Curl day'), findsAtLeastNWidgets(1));

    late int planId;
    late int itemId;
    await tester.runAsync(() async {
      final plans = await env.plans.watchPlans().first;
      planId = plans.single.id;
      itemId = (await env.plans.readPlan(
        planId,
      ))!.blocks.single.items.single.id;
    });
    await tester.pump();

    await tester.tap(find.byKey(ValueKey('workout.plan.start.$planId')));
    await tester.pumpAndSettle();
    final logPlanned = find.byKey(
      ValueKey('workout.session.log_planned.$itemId'),
    );
    await tester.ensureVisible(logPlanned);
    await tester.pumpAndSettle();
    await tester.tap(logPlanned);
    await tester.pumpAndSettle();

    // A planned set shows the approved localized exercise name, never the ID.
    expect(find.text('Barbell Curl'), findsAtLeastNWidgets(1));
    expect(find.text('Barbell_Curl'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('workout.set.reps')),
      '10',
    );
    final saveSet = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(saveSet);
    await tester.pumpAndSettle();
    await tester.tap(saveSet);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final sessions = await env.sessions
          .watchSessions(
            dateRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2026, 12, 31),
            ),
          )
          .first;
      expect(sessions, hasLength(1));
      expect(sessions.single.planId, planId);
      final detail = await env.sessions.readSession(sessions.single.id);
      final set = detail!.sets.single;
      expect(set.blockItemId, itemId);
      expect(set.exerciseId, 'Barbell_Curl');
      expect(set.reps, 10);
      expect(set.isCompleted, isTrue);
    });

    await disposeModule(tester);
  });

  testWidgets('unknown exercise detail shows an honest not-found state', (
    tester,
  ) async {
    final env = createEnv();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: ExerciseDetailPage.load(
          library: env.dataSource,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: 'en',
          exerciseId: 'No_Such_Exercise',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('This exercise is not available in the approved library.'),
      findsOneWidget,
    );
    await disposeModule(tester);
  });
}

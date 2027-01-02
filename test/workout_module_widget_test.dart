import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_how_to_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/exercise_library_page.dart';
import 'package:zen_monkey/features/workout/workout_module_page.dart';
import 'package:zen_monkey/features/visuals/visual_pass_assets.dart';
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

  Future<void> settleDrift(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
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

    // Saving a set auto-starts the rest timer with ±15s, pause, and stop
    // controls. Stop dismisses the active rest instead of showing a lingering
    // complete card; natural completion keeps its own complete state.
    expect(find.byKey(const ValueKey('workout.rest.pill')), findsOneWidget);
    expect(find.text('01:30'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('workout.rest.plus')));
    await tester.pumpAndSettle();
    expect(find.text('01:45'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('workout.rest.minus')));
    await tester.pumpAndSettle();
    expect(find.text('01:30'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('workout.rest.pause')));
    await tester.pumpAndSettle();
    expect(find.text('Rest paused'), findsOneWidget);
    // Rest pause freezes the countdown even while the session clock moves.
    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(seconds: 30)));
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('workout.rest.remaining')))
          .data,
      '01:30',
    );
    // A session pause/resume must not silently resume a rest the user paused.
    await tester.tap(find.byKey(const ValueKey('workout.session.pause')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workout.mode.paused_banner')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('workout.session.pause')));
    await tester.pumpAndSettle();
    expect(find.text('Rest paused'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('workout.rest.pause')));
    await tester.pumpAndSettle();
    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(seconds: 15)));
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('workout.rest.remaining')))
          .data,
      '01:15',
    );
    await tester.tap(find.byKey(const ValueKey('workout.rest.stop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workout.rest.pill')), findsNothing);

    // Focus/Gym Mode tracks duration with the app timer. The paused-rest
    // checks above advanced the injected clock by 45 seconds; advance a
    // further 35 minutes (35:45 total) and finish. Duration rounds to minutes
    // and requires no manual duration field.
    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(minutes: 35)));
    await tester.pump();
    final finish = find.byKey(const ValueKey('workout.session.finish'));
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
      expect(detail!.session.durationMin, 36);
      // RPE is edited later in history; focus mode records duration itself.
      expect(detail.session.rpe, isNull);
      final set = detail.sets.single;
      expect(set.exerciseId, 'Leg_Press');
      expect(set.reps, 10);
      expect(set.durationSeconds, isNull);
      expect(set.load.mode, LoadMode.external);
      expect(set.load.value, 40);
      expect(set.load.unit, WeightUnit.kg);
      expect(set.isCompleted, isTrue);
    });

    expect(find.textContaining('36 min'), findsAtLeastNWidgets(1));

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

  testWidgets('loaded exercise detail has exactly one scaffold header', (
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
          exerciseId: 'Barbell_Curl',
        ),
      ),
    );
    await tester.pumpAndSettle();
    // B-017: the loading wrapper and the loaded page must not nest AppBars.
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Exercise detail'), findsOneWidget);
    await disposeModule(tester);
  });

  testWidgets('exercise detail shows 3D how-to illustrations and steps', (
    tester,
  ) async {
    final env = createEnv();
    // Preload the cached local how-to guide so the async asset parse does not
    // depend on real-time scheduling in the shared test process.
    await tester.runAsync(() async {
      await loadExerciseHowToGuide('Barbell_Curl');
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: ExerciseDetailPage.load(
          library: env.dataSource,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: 'en',
          exerciseId: 'Barbell_Curl',
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workout.detail.how_to')), findsOneWidget);
    expect(find.text('How to complete'), findsOneWidget);
    expect(find.text('Step flow'), findsOneWidget);
    expect(
      find.textContaining(
        kUse3dVisualPasses
            ? 'Illustration: 3D-rendered technique pass (project-generated)'
            : 'Illustration: Exercise data by RepDB (repdb.co)',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workout.detail.illustration.Start')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workout.detail.illustration.Peak')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Stand up with your torso upright'),
      findsOneWidget,
    );
    await disposeModule(tester);
  });

  testWidgets('gym mode elapsed timer pauses and resumes without drift', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env, initialSection: WorkoutSection.log);
    await tester.tap(find.byKey(const ValueKey('workout.log.start')));
    await settleDrift(tester);

    final elapsedFinder = find.byKey(const ValueKey('workout.mode.elapsed'));
    expect(tester.widget<Text>(elapsedFinder).data, '00:00');

    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(seconds: 65)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(tester.widget<Text>(elapsedFinder).data, '01:05');

    await tester.tap(find.byKey(const ValueKey('workout.session.pause')));
    await tester.pumpAndSettle();
    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(seconds: 30)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(tester.widget<Text>(elapsedFinder).data, '01:05');

    await tester.tap(find.byKey(const ValueKey('workout.session.pause')));
    await tester.pumpAndSettle();
    env.clock.set(nowUtc: env.clock.nowUtc().add(const Duration(seconds: 30)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(tester.widget<Text>(elapsedFinder).data, '01:35');

    await tester.tap(find.byKey(const ValueKey('workout.session.discard')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await settleDrift(tester);
    await disposeModule(tester);
  });

  testWidgets('gym mode system back asks before leaving an active session', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env, initialSection: WorkoutSection.log);
    await tester.tap(find.byKey(const ValueKey('workout.log.start')));
    await settleDrift(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard this workout?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await settleDrift(tester);

    await tester.runAsync(() async {
      final sessions = await env.sessions
          .watchSessions(
            dateRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2026, 12, 31),
            ),
          )
          .first;
      expect(sessions, isEmpty);
    });
    await disposeModule(tester);
  });

  testWidgets('history editing keeps manual duration, RPE, and notes', (
    tester,
  ) async {
    final env = createEnv();
    late int sessionId;
    await tester.runAsync(() async {
      sessionId = await env.sessions.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.strength,
          localDate: LocalDate(2026, 12, 30),
          startedAtUtc: env.clock.nowUtc(),
          durationMin: 20,
          effortTier: EffortTier.steady,
          rpe: 8,
          notes: 'Original note',
          origin: RecordOrigin.manual,
        ),
      );
    });
    await pumpModule(tester, env, initialSection: WorkoutSection.log);

    await tester.tap(find.byKey(ValueKey('workout.session.card.$sessionId')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workout.session.duration')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('workout.session.duration')),
      '25',
    );
    await tester.enterText(
      find.byKey(const ValueKey('workout.session.rpe')),
      '7.5',
    );
    await tester.enterText(
      find.byKey(const ValueKey('workout.session.notes')),
      'Edited in history',
    );
    await tester.pump();
    final finish = find.byKey(const ValueKey('workout.session.finish'));
    await tester.ensureVisible(finish);
    await tester.pumpAndSettle();
    await tester.tap(finish);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final detail = await env.sessions.readSession(sessionId);
      expect(detail, isNotNull);
      expect(detail!.session.durationMin, 25);
      expect(detail.session.rpe, 7.5);
      expect(detail.session.notes, 'Edited in history');
    });
    await disposeModule(tester);
  });

  testWidgets('session log shows the latest five and expands to all sessions', (
    tester,
  ) async {
    final env = createEnv();
    final ids = <int>[];
    await tester.runAsync(() async {
      for (var i = 0; i < 7; i++) {
        ids.add(
          await env.sessions.recordSession(
            WorkoutSessionDraft(
              planId: null,
              kind: WorkoutKind.strength,
              localDate: LocalDate(2026, 12, 30),
              startedAtUtc: DateTime.utc(2026, 12, 30, 8 + i),
              durationMin: 20,
              effortTier: EffortTier.steady,
              rpe: null,
              notes: null,
              origin: RecordOrigin.manual,
            ),
          ),
        );
      }
    });
    await pumpModule(tester, env, initialSection: WorkoutSection.log);
    await settleDrift(tester);

    expect(find.byKey(const ValueKey('workout.log.timeline')), findsOneWidget);
    for (final id in ids.skip(2)) {
      expect(find.byKey(ValueKey('workout.session.card.$id')), findsOneWidget);
    }
    for (final id in ids.take(2)) {
      expect(find.byKey(ValueKey('workout.session.card.$id')), findsNothing);
    }
    final timelineScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('workout.log.timeline')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('workout.log.show_all')),
      180,
      scrollable: timelineScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Show all 7 sessions'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('workout.log.show_all')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('workout.session.card.${ids.first}')),
      -180,
      scrollable: timelineScrollable,
    );
    expect(
      find.byKey(ValueKey('workout.session.card.${ids.first}')),
      findsOneWidget,
    );
    await disposeModule(tester);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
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
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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

  Future<void> selectExerciseInSheet(
    WidgetTester tester, {
    required String search,
    required String exerciseId,
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      search,
    );
    await settleDrift(tester);
    final card = find.byKey(ValueKey('workout.exercise.$exerciseId'));
    if (card.evaluate().isEmpty) {
      final scrollable = find
          .descendant(
            of: find.byKey(const ValueKey('workout.library.scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        card,
        160,
        scrollable: scrollable,
        maxScrolls: 80,
      );
    }
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await settleDrift(tester);
  }

  testWidgets(
    'Plans quick start opens the planner; Start empty workout starts a plan-less session',
    (tester) async {
      final env = createEnv();
      await pumpModule(tester, env);

      await tester.tap(find.byKey(const ValueKey('workout.plans.quick_start')));
      await settleDrift(tester);
      expect(find.byKey(const ValueKey('workout.quick.sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('workout.mode.page')), findsNothing);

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
        expect(await env.plans.watchPlans().first, isEmpty);
      });
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('workout.quick.start_empty')));
      await settleDrift(tester);
      expect(find.byKey(const ValueKey('workout.mode.page')), findsOneWidget);
      expect(find.byKey(const ValueKey('workout.quick.sheet')), findsNothing);
      expect(
        find.byKey(const ValueKey('workout.session.quick_list')),
        findsNothing,
      );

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
        expect(sessions.single.planId, isNull);
        expect(await env.plans.watchPlans().first, isEmpty);
        expect(await env.db.select(env.db.workoutBlocks).get(), isEmpty);
        expect(await env.db.select(env.db.workoutBlockItems).get(), isEmpty);
      });
      await tester.pump();

      // Discard stays intact and removes the empty session.
      await tester.tap(find.byKey(const ValueKey('workout.session.discard')));
      await tester.pumpAndSettle();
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
    },
  );

  testWidgets(
    'planner selection starts a quick list; Add set is fixed per exercise; targets persist nothing',
    (tester) async {
      final env = createEnv();
      await pumpModule(tester, env);

      await tester.tap(find.byKey(const ValueKey('workout.plans.quick_start')));
      await settleDrift(tester);
      await selectExerciseInSheet(
        tester,
        search: 'barbell curl',
        exerciseId: 'Barbell_Curl',
      );

      // Two target sets, optional 10 reps.
      await tester.tap(
        find.byKey(const ValueKey('workout.quick.sets_minus.Barbell_Curl')),
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('workout.quick.reps.Barbell_Curl')),
        '10',
      );
      await tester.pump();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '1 exercise · 2 target sets',
      );

      await tester.tap(find.byKey(const ValueKey('workout.quick.start')));
      await settleDrift(tester);

      expect(find.byKey(const ValueKey('workout.mode.page')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('workout.session.quick_list')),
        findsOneWidget,
      );
      expect(find.text('Quick list'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workout.quick.progress.Barbell_Curl')),
            )
            .data,
        '0 / 2 sets',
      );
      expect(find.text('Target: 2 sets × 10 reps'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('workout.quick.met.Barbell_Curl')),
        findsNothing,
      );

      late int sessionId;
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
        expect(sessions.single.planId, isNull);
        sessionId = sessions.single.id;
        expect(await env.plans.watchPlans().first, isEmpty);
        expect(await env.db.select(env.db.workoutBlocks).get(), isEmpty);
        expect(await env.db.select(env.db.workoutBlockItems).get(), isEmpty);
      });
      await tester.pump();

      // First quick "Add set": fixed exercise, index 0, reps not pre-filled.
      final quickAdd = find.byKey(
        const ValueKey('workout.quick.add_set.Barbell_Curl'),
      );
      await tester.ensureVisible(quickAdd);
      await tester.pumpAndSettle();
      await tester.tap(quickAdd);
      await settleDrift(tester);
      expect(
        find.byKey(const ValueKey('workout.set.choose_exercise')),
        findsNothing,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('workout.set.index')))
            .controller!
            .text,
        '0',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('workout.set.reps')))
            .controller!
            .text,
        isEmpty,
      );
      await tester.enterText(
        find.byKey(const ValueKey('workout.set.reps')),
        '10',
      );
      await tester.pump();
      final timingStart = find.byKey(
        const ValueKey('workout.set.timing.start'),
      );
      await tester.ensureVisible(timingStart);
      await tester.pumpAndSettle();
      await tester.tap(timingStart);
      await tester.pump();
      final saveSet = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(saveSet);
      await tester.pumpAndSettle();
      await tester.tap(saveSet);
      await settleDrift(tester);

      await tester.runAsync(() async {
        final detail = await env.sessions.readSession(sessionId);
        expect(detail!.sets, hasLength(1));
        expect(
          detail.sets.single.timingActiveMs,
          isNotNull,
          reason: 'quick/add set saves capture explicit Start set timing',
        );
        expect(detail.sets.single.timingActiveMs, greaterThanOrEqualTo(0));
        expect(detail.sets.single.repTimings, isEmpty);
      });
      await tester.pump();

      expect(find.byKey(const ValueKey('workout.rest.pill')), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workout.quick.progress.Barbell_Curl')),
            )
            .data,
        '1 / 2 sets',
      );

      // Second quick "Add set": per-exercise suggested index is now 1.
      await tester.ensureVisible(quickAdd);
      await tester.pumpAndSettle();
      await tester.tap(quickAdd);
      await settleDrift(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('workout.set.index')))
            .controller!
            .text,
        '1',
      );
      await tester.enterText(
        find.byKey(const ValueKey('workout.set.reps')),
        '10',
      );
      await tester.pump();
      await tester.ensureVisible(saveSet);
      await tester.pumpAndSettle();
      await tester.tap(saveSet);
      await settleDrift(tester);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workout.quick.progress.Barbell_Curl')),
            )
            .data,
        '2 / 2 sets',
      );
      expect(
        find.byKey(const ValueKey('workout.quick.met.Barbell_Curl')),
        findsOneWidget,
      );
      expect(find.text('Target met'), findsOneWidget);

      // A third completed set is allowed and stays over-target.
      await tester.ensureVisible(quickAdd);
      await tester.pumpAndSettle();
      await tester.tap(quickAdd);
      await settleDrift(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('workout.set.index')))
            .controller!
            .text,
        '2',
      );
      await tester.enterText(
        find.byKey(const ValueKey('workout.set.reps')),
        '10',
      );
      await tester.pump();
      await tester.ensureVisible(saveSet);
      await tester.pumpAndSettle();
      await tester.tap(saveSet);
      await settleDrift(tester);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workout.quick.progress.Barbell_Curl')),
            )
            .data,
        '3 / 2 sets',
      );
      expect(
        find.byKey(const ValueKey('workout.quick.met.Barbell_Curl')),
        findsOneWidget,
      );

      // Finish persists only the normal session/sets, never plan rows.
      await tester.tap(find.byKey(const ValueKey('workout.session.finish')));
      await settleDrift(tester);
      expect(find.byKey(const ValueKey('workout.mode.page')), findsNothing);

      await tester.runAsync(() async {
        final detail = await env.sessions.readSession(sessionId);
        expect(detail, isNotNull);
        expect(detail!.session.planId, isNull);
        expect(detail.sets, hasLength(3));
        expect(
          detail.sets.every(
            (set) =>
                set.exerciseId == 'Barbell_Curl' && set.blockItemId == null,
          ),
          isTrue,
        );
        expect(await env.plans.watchPlans().first, isEmpty);
        expect(await env.db.select(env.db.workoutBlocks).get(), isEmpty);
        expect(await env.db.select(env.db.workoutBlockItems).get(), isEmpty);
      });
      await tester.pump();

      // Reopening from history shows no in-memory quick list.
      await tester.tap(find.text('Log'));
      await settleDrift(tester);
      final historyCard = find.byKey(
        ValueKey('workout.session.card.$sessionId'),
      );
      await tester.ensureVisible(historyCard);
      await tester.pumpAndSettle();
      await tester.tap(historyCard);
      await settleDrift(tester);
      expect(
        find.byKey(const ValueKey('workout.session.quick_list')),
        findsNothing,
      );
      expect(find.text('Quick list'), findsNothing);
      await disposeModule(tester);
    },
  );

  testWidgets('Log Start workout remains one tap and skips the planner', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env, initialSection: WorkoutSection.log);

    await tester.tap(find.byKey(const ValueKey('workout.log.start')));
    await settleDrift(tester);
    expect(find.byKey(const ValueKey('workout.mode.page')), findsOneWidget);
    expect(find.byKey(const ValueKey('workout.quick.sheet')), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.session.quick_list')),
      findsNothing,
    );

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
      expect(sessions.single.planId, isNull);
    });
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('workout.session.discard')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await settleDrift(tester);
    await disposeModule(tester);
  });
}

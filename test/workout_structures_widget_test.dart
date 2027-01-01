import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' hide WorkoutPlan;
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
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

WorkoutBlockItemDraft _item({
  required String exerciseId,
  required String equipmentSubtypeId,
  required int targetSets,
  int? repsMin = 8,
  int? repsMax = 12,
  int? duration,
  WorkoutLoad load = const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
  double? rpe = 8,
  int? rest = 60,
}) {
  return WorkoutBlockItemDraft(
    exerciseId: exerciseId,
    equipmentSubtypeId: equipmentSubtypeId,
    targetSets: targetSets,
    targetRepsMin: repsMin,
    targetRepsMax: repsMax,
    targetDurationSeconds: duration,
    targetLoad: load,
    targetRpe: rpe,
    restSeconds: rest,
  );
}

WorkoutPlanDraft _draft({required List<WorkoutBlockDraft> blocks}) {
  return WorkoutPlanDraft(
    name: 'Structured plan',
    dayOfWeek: 1,
    targetFrequencyPerWeek: 2,
    targetMuscleGroupIds: const {'biceps', 'quadriceps'},
    notes: null,
    active: true,
    blocks: blocks,
  );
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

  Future<void> enterField(WidgetTester tester, String key, String text) async {
    final field = find.byKey(ValueKey(key));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, text);
    await tester.pump();
  }

  /// Drift queries run on the real event loop; the widget test's fake-async
  /// zone needs a few real-async turns (each followed by a pump) for
  /// multi-step repository writes to finish.
  Future<void> settleDrift(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> pickExercise(
    WidgetTester tester, {
    required String search,
    required String exerciseId,
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      search,
    );
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey('workout.exercise.$exerciseId'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
  }

  Future<void> selectExternalLoad(
    WidgetTester tester,
    String fieldPrefix,
    String value,
  ) async {
    final loadMode = find.byKey(
      ValueKey('workout.plan.load_mode.$fieldPrefix'),
    );
    await tester.ensureVisible(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('External').last);
    await tester.pumpAndSettle();
    await enterField(tester, 'workout.plan.load_value.$fieldPrefix', value);
  }

  testWidgets(
    'block builder creates a superset with ordered positions and synced rounds',
    (tester) async {
      final env = createEnv();
      await pumpModule(tester, env);

      await tester.tap(find.byKey(const ValueKey('workout.plans.new')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('workout.plan.name')),
        'Superset day',
      );
      await tester.pump();

      final addSuperset = find.byKey(
        const ValueKey('workout.plan.add_superset'),
      );
      await tester.ensureVisible(addSuperset);
      await tester.pumpAndSettle();
      await tester.tap(addSuperset);
      await tester.pumpAndSettle();
      await pickExercise(tester, search: 'leg press', exerciseId: 'Leg_Press');

      expect(
        find.byKey(const ValueKey('workout.plan.rounds.0')),
        findsOneWidget,
      );
      expect(find.text('Superset'), findsAtLeastNWidgets(1));
      expect(find.text('Compound'), findsAtLeastNWidgets(1));

      final addPosition = find.byKey(
        const ValueKey('workout.plan.add_position.0'),
      );
      await tester.ensureVisible(addPosition);
      await tester.pumpAndSettle();
      await tester.tap(addPosition);
      await tester.pumpAndSettle();
      await pickExercise(
        tester,
        search: 'barbell curl',
        exerciseId: 'Barbell_Curl',
      );
      expect(find.text('Isolation'), findsAtLeastNWidgets(1));

      // A duplicate exercise inside the same block is rejected in the UI.
      await tester.ensureVisible(addPosition);
      await tester.pumpAndSettle();
      await tester.tap(addPosition);
      await tester.pumpAndSettle();
      await pickExercise(tester, search: 'leg press', exerciseId: 'Leg_Press');
      expect(
        find.text('An exercise cannot repeat inside one block.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.plan.position.0.2')),
        findsNothing,
      );

      await enterField(tester, 'workout.plan.rounds.0', '2');
      final sets0 = tester.widget<TextField>(
        find.byKey(const ValueKey('workout.plan.sets.0.0')),
      );
      final sets1 = tester.widget<TextField>(
        find.byKey(const ValueKey('workout.plan.sets.0.1')),
      );
      expect(sets0.controller?.text, '2');
      expect(sets1.controller?.text, '2');
      expect(sets0.enabled, isFalse);
      expect(sets1.enabled, isFalse);

      await selectExternalLoad(tester, '0.0', '100');
      await enterField(tester, 'workout.plan.rpe.0.0', '8.5');
      await enterField(tester, 'workout.plan.rest.0.0', '90');
      await enterField(tester, 'workout.plan.block_notes.0', 'Alternate');

      final save = find.byKey(const ValueKey('workout.plan.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleDrift(tester);

      expect(find.text('Superset day'), findsAtLeastNWidgets(1));

      late WorkoutPlan? saved;
      await tester.runAsync(() async {
        final plans = await env.plans.watchPlans().first;
        expect(plans, hasLength(1));
        saved = await env.plans.readPlan(plans.single.id);
      });
      expect(saved, isNotNull);
      final block = saved!.blocks.single;
      expect(block.type, WorkoutBlockType.superset);
      expect(block.rounds, 2);
      expect(block.notes, 'Alternate');
      expect(block.items, hasLength(2));
      expect(block.items.map((item) => item.exerciseId), [
        'Leg_Press',
        'Barbell_Curl',
      ]);
      expect(block.items.map((item) => item.orderIndex), [0, 1]);
      expect(block.items.map((item) => item.targetSets), [2, 2]);
      expect(block.items.first.restSeconds, 90);
      expect(block.items.first.targetRpe, 8.5);
      expect(block.items.first.targetLoad.mode, LoadMode.external);
      expect(block.items.first.targetLoad.value, 100);
      expect(block.items.first.targetLoad.unit, WeightUnit.kg);

      await disposeModule(tester);
    },
  );

  testWidgets(
    'editing an existing circuit reorders blocks/positions and updates rounds',
    (tester) async {
      final env = createEnv();
      late int planId;
      await tester.runAsync(() async {
        planId = await env.plans.savePlan(
          _draft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.straight,
                rounds: null,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                    targetSets: 3,
                  ),
                ],
              ),
              WorkoutBlockDraft(
                type: WorkoutBlockType.circuit,
                rounds: 3,
                notes: 'Loop note',
                items: [
                  _item(
                    exerciseId: 'Leg_Press',
                    equipmentSubtypeId: 'leg_press_machine',
                    targetSets: 3,
                  ),
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                    targetSets: 3,
                  ),
                ],
              ),
            ],
          ),
        );
      });

      await pumpModule(tester, env);
      final edit = find.byKey(ValueKey('workout.plan.edit.$planId'));
      await tester.ensureVisible(edit);
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await settleDrift(tester);

      expect(find.text('Circuit'), findsAtLeastNWidgets(1));
      expect(find.text('Straight set'), findsAtLeastNWidgets(1));
      expect(find.text('Loop note'), findsOneWidget);

      // Move the circuit block in front of the straight block.
      final moveBlockUp = find.byKey(
        const ValueKey('workout.plan.move_block_up.1'),
      );
      await tester.ensureVisible(moveBlockUp);
      await tester.pumpAndSettle();
      await tester.tap(moveBlockUp);
      await tester.pumpAndSettle();

      final rounds = find.byKey(const ValueKey('workout.plan.rounds.0'));
      await tester.ensureVisible(rounds);
      await tester.pumpAndSettle();
      final roundsField = tester.widget<TextField>(rounds);
      expect(roundsField.controller?.text, '3');

      // Reverse the circuit positions.
      final movePositionUp = find.byKey(
        const ValueKey('workout.plan.move_position_up.0.1'),
      );
      await tester.ensureVisible(movePositionUp);
      await tester.pumpAndSettle();
      await tester.tap(movePositionUp);
      await tester.pumpAndSettle();

      await enterField(tester, 'workout.plan.rounds.0', '2');

      final save = find.byKey(const ValueKey('workout.plan.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleDrift(tester);

      late WorkoutPlan? saved;
      await tester.runAsync(() async {
        saved = await env.plans.readPlan(planId);
      });
      expect(saved, isNotNull);
      final loaded = saved!;
      expect(loaded.blocks, hasLength(2));
      expect(loaded.blocks.first.type, WorkoutBlockType.circuit);
      expect(loaded.blocks.first.rounds, 2);
      expect(loaded.blocks.first.notes, 'Loop note');
      expect(loaded.blocks.first.items.map((item) => item.exerciseId), [
        'Barbell_Curl',
        'Leg_Press',
      ]);
      expect(loaded.blocks.first.items.map((item) => item.targetSets), [2, 2]);
      expect(loaded.blocks.last.type, WorkoutBlockType.straight);
      expect(loaded.blocks.last.items.single.exerciseId, 'Barbell_Curl');
      expect(loaded.blocks.last.items.single.targetSets, 3);

      await disposeModule(tester);
    },
  );

  testWidgets('session logs per-position sets across rounds for a superset', (
    tester,
  ) async {
    final env = createEnv();
    late int planId;
    late int legItemId;
    late int curlItemId;
    await tester.runAsync(() async {
      planId = await env.plans.savePlan(
        _draft(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.superset,
              rounds: 2,
              notes: null,
              items: [
                _item(
                  exerciseId: 'Leg_Press',
                  equipmentSubtypeId: 'leg_press_machine',
                  targetSets: 2,
                  rest: 90,
                ),
                _item(
                  exerciseId: 'Barbell_Curl',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 2,
                  rest: 45,
                ),
              ],
            ),
          ],
        ),
      );
      final plan = (await env.plans.readPlan(planId))!;
      legItemId = plan.blocks.single.items[0].id;
      curlItemId = plan.blocks.single.items[1].id;
    });

    await pumpModule(tester, env);
    final start = find.byKey(ValueKey('workout.plan.start.$planId'));
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await settleDrift(tester);

    expect(find.text('Superset'), findsAtLeastNWidgets(1));
    expect(find.text('Round 1'), findsAtLeastNWidgets(1));
    expect(find.text('Round 2'), findsAtLeastNWidgets(1));

    final legRound0 = find.byKey(
      ValueKey('workout.session.log_planned.$legItemId.round.0'),
    );
    await tester.ensureVisible(legRound0);
    await tester.pumpAndSettle();
    await tester.tap(legRound0);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('workout.set.round')), findsOneWidget);
    await enterField(tester, 'workout.set.reps', '10');
    final loadMode = find.byKey(const ValueKey('workout.set.load_mode'));
    await tester.ensureVisible(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(loadMode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('External').last);
    await tester.pumpAndSettle();
    await enterField(tester, 'workout.set.load_value', '100');
    await enterField(tester, 'workout.set.rpe', '8.5');
    final saveSet = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(saveSet);
    await tester.pumpAndSettle();
    await tester.tap(saveSet);
    await settleDrift(tester);

    final legRound1 = find.byKey(
      ValueKey('workout.session.log_planned.$legItemId.round.1'),
    );
    await tester.ensureVisible(legRound1);
    await tester.pumpAndSettle();
    await tester.tap(legRound1);
    await tester.pumpAndSettle();
    await enterField(tester, 'workout.set.reps', '8');
    await enterField(tester, 'workout.set.rpe', '9');
    await tester.ensureVisible(saveSet);
    await tester.pumpAndSettle();
    await tester.tap(saveSet);
    await settleDrift(tester);

    final curlRound0 = find.byKey(
      ValueKey('workout.session.log_planned.$curlItemId.round.0'),
    );
    await tester.ensureVisible(curlRound0);
    await tester.pumpAndSettle();
    await tester.tap(curlRound0);
    await tester.pumpAndSettle();
    await enterField(tester, 'workout.set.reps', '');
    await enterField(tester, 'workout.set.duration', '45');
    await tester.ensureVisible(saveSet);
    await tester.pumpAndSettle();
    await tester.tap(saveSet);
    await settleDrift(tester);

    late WorkoutSessionDetail? detail;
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
      detail = await env.sessions.readSession(sessions.single.id);
    });
    expect(detail, isNotNull);
    final loadedDetail = detail!;
    expect(loadedDetail.sets, hasLength(3));
    final legSets = loadedDetail.sets
        .where((set) => set.blockItemId == legItemId)
        .toList();
    expect(legSets.map((set) => set.roundIndex), [0, 1]);
    expect(legSets.map((set) => set.setIndex), [0, 1]);
    expect(legSets.first.exerciseId, 'Leg_Press');
    expect(legSets.first.reps, 10);
    expect(legSets.first.load.mode, LoadMode.external);
    expect(legSets.first.load.value, 100);
    expect(legSets.first.load.unit, WeightUnit.kg);
    expect(legSets.first.rpe, 8.5);
    expect(legSets.first.isCompleted, isTrue);
    expect(legSets.last.reps, 8);
    expect(legSets.last.rpe, 9);
    final curlSet = loadedDetail.sets.singleWhere(
      (set) => set.blockItemId == curlItemId,
    );
    expect(curlSet.exerciseId, 'Barbell_Curl');
    expect(curlSet.roundIndex, 0);
    expect(curlSet.reps, isNull);
    expect(curlSet.durationSeconds, 45);
    expect(loadedDetail.session.planId, planId);
    expect(find.text('Logged sets'), findsOneWidget);

    await disposeModule(tester);
  });

  testWidgets('leaving an edited plan asks before discarding unsaved changes', (
    tester,
  ) async {
    final env = createEnv();
    await pumpModule(tester, env);

    await tester.tap(find.byKey(const ValueKey('workout.plans.new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('workout.plan.name')),
      'Unsaved plan',
    );
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard plan changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workout.plan.save')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Plans'), findsAtLeastNWidgets(1));

    await tester.runAsync(() async {
      final plans = await env.plans.watchPlans().first;
      expect(plans, isEmpty);
    });
    await disposeModule(tester);
  });

  testWidgets(
    'deleting a set can be undone and a new session can be discarded',
    (tester) async {
      final env = createEnv();
      await pumpModule(tester, env, initialSection: WorkoutSection.log);

      await tester.tap(find.byKey(const ValueKey('workout.log.start')));
      await settleDrift(tester);

      final addSet = find.byKey(const ValueKey('workout.session.add_set'));
      await tester.ensureVisible(addSet);
      await tester.pumpAndSettle();
      await tester.tap(addSet);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('workout.set.choose_exercise')),
      );
      await tester.pumpAndSettle();
      await pickExercise(tester, search: 'leg press', exerciseId: 'Leg_Press');
      await enterField(tester, 'workout.set.reps', '1');
      final timingStart = find.byKey(
        const ValueKey('workout.set.timing.start'),
      );
      await tester.ensureVisible(timingStart);
      await tester.pumpAndSettle();
      await tester.tap(timingStart);
      await tester.pump();
      final markRep = find.byKey(const ValueKey('workout.set.timing.mark_rep'));
      await tester.ensureVisible(markRep);
      await tester.pumpAndSettle();
      await tester.tap(markRep);
      await tester.pump();
      final saveSet = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(saveSet);
      await tester.pumpAndSettle();
      await tester.tap(saveSet);
      await settleDrift(tester);

      late int sessionId;
      late int setId;
      int? timingActiveMs;
      List<WorkoutSetRepTiming> repTimings = const [];
      await tester.runAsync(() async {
        final sessions = await env.sessions
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 12, 1),
                end: LocalDate(2026, 12, 31),
              ),
            )
            .first;
        sessionId = sessions.single.id;
        final detail = await env.sessions.readSession(sessionId);
        final savedSet = detail!.sets.single;
        setId = savedSet.id;
        timingActiveMs = savedSet.timingActiveMs;
        repTimings = savedSet.repTimings;
        expect(timingActiveMs, isNotNull);
        expect(repTimings, hasLength(1));
        expect(repTimings.single.repIndex, 0);
      });

      final deleteSet = find.byKey(ValueKey('workout.set.delete.$setId'));
      await tester.ensureVisible(deleteSet);
      await tester.pumpAndSettle();
      await tester.tap(deleteSet);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await settleDrift(tester);
      expect(find.text('No sets logged yet.'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await settleDrift(tester);
      late WorkoutSessionDetail? restored;
      await tester.runAsync(() async {
        restored = await env.sessions.readSession(sessionId);
      });
      expect(restored!.sets, hasLength(1));
      expect(restored!.sets.single.exerciseId, 'Leg_Press');
      expect(restored!.sets.single.reps, 1);
      expect(
        restored!.sets.single.timingActiveMs,
        timingActiveMs,
        reason: 'undo-delete restore keeps set timing',
      );
      expect(restored!.sets.single.repTimings, hasLength(1));
      expect(restored!.sets.single.repTimings.single.repIndex, 0);
      expect(
        restored!.sets.single.repTimings.single.activeMs,
        repTimings.single.activeMs,
        reason: 'undo-delete restore keeps rep timing intervals',
      );

      await tester.tap(find.byKey(const ValueKey('workout.session.discard')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
      await settleDrift(tester);

      expect(find.text('Session log'), findsAtLeastNWidgets(1));
      await tester.runAsync(() async {
        expect(await env.sessions.readSession(sessionId), isNull);
      });

      await disposeModule(tester);
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';

import 'support/workout_test_support.dart';

Matcher _invariant(String code) => throwsA(
  isA<RepositoryInvariantException>().having(
    (error) => error.code,
    'code',
    code,
  ),
);

WorkoutPlanDraft _planDraft({
  String name = 'Arm day',
  int? dayOfWeek = 1,
  int? frequency = 2,
  Set<String> groups = const {'biceps', 'forearms'},
  bool active = true,
  List<WorkoutBlockDraft>? blocks,
}) {
  return WorkoutPlanDraft(
    name: name,
    dayOfWeek: dayOfWeek,
    targetFrequencyPerWeek: frequency,
    targetMuscleGroupIds: groups,
    notes: '  Keep elbows calm  ',
    active: active,
    blocks:
        blocks ??
        [
          WorkoutBlockDraft(
            type: WorkoutBlockType.straight,
            rounds: null,
            notes: null,
            items: [
              WorkoutBlockItemDraft(
                exerciseId: 'Barbell_Curl',
                equipmentSubtypeId: 'barbell',
                targetSets: 3,
                targetRepsMin: 8,
                targetRepsMax: 12,
                targetDurationSeconds: null,
                targetLoad: const WorkoutLoad.external(
                  value: 20,
                  unit: WeightUnit.kg,
                ),
                targetRpe: 8,
                restSeconds: 90,
              ),
            ],
          ),
        ],
  );
}

WorkoutBlockItemDraft _item({
  required String exerciseId,
  required String? equipmentSubtypeId,
  int targetSets = 3,
  int? repsMin = 8,
  int? repsMax = 12,
  int? duration,
  WorkoutLoad load = const WorkoutLoad.bodyweight(),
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

WorkoutSessionDraft _sessionDraft({
  int? planId,
  WorkoutKind kind = WorkoutKind.strength,
  LocalDate? localDate,
  DateTime? startedAtUtc,
  bool withoutStartedAt = false,
  int? durationMin = 45,
  EffortTier? effortTier = EffortTier.steady,
  double? rpe = 8.5,
  String? notes = 'Good pace',
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return WorkoutSessionDraft(
    planId: planId,
    kind: kind,
    localDate: localDate ?? LocalDate(2026, 12, 30),
    startedAtUtc: withoutStartedAt
        ? null
        : (startedAtUtc ?? DateTime.utc(2026, 12, 30, 17)),
    durationMin: durationMin,
    effortTier: effortTier,
    rpe: rpe,
    notes: notes,
    origin: origin,
  );
}

WorkoutSetDraft _setDraft({
  required int sessionId,
  required String exerciseId,
  int? blockItemId,
  int? roundIndex,
  int setIndex = 0,
  LocalDate? localDate,
  int? reps = 10,
  int? durationSeconds,
  WorkoutLoad load = const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
  double? rpe = 8,
  DateTime? completedAtUtc,
  bool incomplete = false,
  RecordOrigin origin = RecordOrigin.manual,
  int? timingActiveMs,
  List<WorkoutRepTimingDraft> repTimings = const [],
}) {
  return WorkoutSetDraft(
    workoutLogId: sessionId,
    blockItemId: blockItemId,
    roundIndex: roundIndex,
    exerciseId: exerciseId,
    setIndex: setIndex,
    localDate: localDate ?? LocalDate(2026, 12, 30),
    reps: reps,
    durationSeconds: durationSeconds,
    load: load,
    rpe: rpe,
    completedAtUtc: incomplete
        ? null
        : (completedAtUtc ?? DateTime.utc(2026, 12, 30, 17, 20)),
    origin: origin,
    timingActiveMs: timingActiveMs,
    repTimings: repTimings,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    configureTestSqlite();
  });

  late AssetExerciseDataSource dataSource;

  setUpAll(() async {
    dataSource = AssetExerciseDataSource();
    await dataSource.load();
  });

  Future<
    ({
      AppDatabase db,
      DriftWorkoutPlanRepository plans,
      DriftWorkoutSessionRepository sessions,
      FixedLocalDayService clock,
    })
  >
  setup() async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedLocalDayService();
    return (
      db: db,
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
      clock: clock,
    );
  }

  test(
    'plan saves atomically, reads back, and seeds only approved structural rows',
    () async {
      final env = await setup();
      final id = await env.plans.savePlan(_planDraft());
      expect(id, greaterThan(0));

      final plan = await env.plans.readPlan(id);
      expect(plan, isNotNull);
      final summary = plan!.summary;
      expect(summary.name, 'Arm day');
      expect(summary.dayOfWeek, 1);
      expect(summary.targetFrequencyPerWeek, 2);
      expect(summary.targetMuscleGroupIds, {'biceps', 'forearms'});
      expect(summary.notes, 'Keep elbows calm');
      expect(summary.active, isTrue);
      expect(summary.createdAtUtc, DateTime.utc(2026, 12, 30, 18));
      expect(summary.updatedAtUtc, DateTime.utc(2026, 12, 30, 18));
      expect(plan.blocks, hasLength(1));
      final block = plan.blocks.single;
      expect(block.type, WorkoutBlockType.straight);
      expect(block.orderIndex, 0);
      expect(block.rounds, isNull);
      final item = block.items.single;
      expect(item.exerciseId, 'Barbell_Curl');
      expect(item.equipmentSubtypeId, 'barbell');
      expect(item.targetSets, 3);
      expect(item.targetRepsMin, 8);
      expect(item.targetRepsMax, 12);
      expect(item.targetDurationSeconds, isNull);
      expect(item.targetLoad.mode, LoadMode.external);
      expect(item.targetLoad.value, 20);
      expect(item.targetLoad.unit, WeightUnit.kg);
      expect(item.targetRpe, 8);
      expect(item.restSeconds, 90);

      final watched = await env.plans.watchPlans().first;
      expect(watched.map((p) => p.id), [id]);
      final watchedPlan = await env.plans.watchPlan(id).first;
      expect(watchedPlan!.summary.name, 'Arm day');
      expect(watchedPlan.blocks.single.items.single.exerciseId, 'Barbell_Curl');

      final exercises = await env.db.select(env.db.exerciseEntries).get();
      expect(exercises.map((row) => row.id), ['Barbell_Curl']);
      expect(exercises.single.exerciseClass, 'isolation');
      expect(exercises.single.reviewState, 'approved');
      final contributions = await env.db
          .select(env.db.exerciseMuscleContributions)
          .get();
      expect(contributions, hasLength(7));
      final variants = await env.db
          .select(env.db.exerciseEquipmentVariants)
          .get();
      expect(variants.single.equipmentSubtypeId, 'barbell');
      expect(variants.single.isPrimary, isTrue);
      expect(await env.db.select(env.db.exerciseBodyAreas).get(), isNotEmpty);
      expect(
        await env.db.select(env.db.exerciseSourceTokens).get(),
        isNotEmpty,
      );
      expect(await env.db.select(env.db.muscleGroups).get(), hasLength(24));
      expect(await env.db.select(env.db.muscleRegions).get(), hasLength(63));
      expect(await env.db.select(env.db.bodyAreas).get(), hasLength(4));
      expect(await env.db.select(env.db.equipmentFamilies).get(), hasLength(7));
      expect(
        await env.db.select(env.db.equipmentSubtypes).get(),
        hasLength(66),
      );
      // Only structural reference rows are seeded for workout writes.
      expect(await env.db.select(env.db.localizedText).get(), isEmpty);
      expect(await env.db.select(env.db.wikiClaims).get(), isEmpty);
      expect(await env.db.select(env.db.wikiTerms).get(), isEmpty);
    },
  );

  test(
    'plan watch is reactive, active-only filters, updates preserve createdAt',
    () async {
      final env = await setup();
      final firstId = await env.plans.savePlan(_planDraft(name: 'A plan'));
      final secondId = await env.plans.savePlan(_planDraft(name: 'B plan'));

      final all = await env.plans.watchPlans().first;
      expect(all.map((p) => p.name), ['A plan', 'B plan']);
      final active = await env.plans.watchPlans(activeOnly: true).first;
      expect(active, hasLength(2));

      final emissions = <String>[];
      final subscription = env.plans.watchPlan(firstId).listen((plan) {
        if (plan != null) emissions.add(plan.summary.name);
      });
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(emissions, ['A plan']);

      env.clock.set(nowUtc: DateTime.utc(2026, 12, 31, 9));
      await env.plans.savePlan(
        _planDraft(name: 'A plan updated', active: false),
        planId: firstId,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(emissions.last, 'A plan updated');

      final updated = await env.plans.readPlan(firstId);
      expect(updated!.summary.name, 'A plan updated');
      expect(updated.summary.active, isFalse);
      expect(updated.summary.createdAtUtc, DateTime.utc(2026, 12, 30, 18));
      expect(updated.summary.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
      expect(await env.plans.watchPlans(activeOnly: true).first, hasLength(1));
      expect(secondId, isNot(firstId));

      await env.plans.deletePlan(firstId);
      expect(await env.plans.readPlan(firstId), isNull);
      expect((await env.plans.watchPlans().first).map((p) => p.id), [secondId]);

      await expectLater(
        env.plans.savePlan(_planDraft(), planId: 999),
        _invariant('plan_not_found'),
      );
    },
  );

  test(
    'plan validation rejects invalid block/item/catalog combinations',
    () async {
      final env = await setup();

      await expectLater(
        env.plans.savePlan(_planDraft(name: '   ')),
        _invariant('plan_name_required'),
      );
      await expectLater(
        env.plans.savePlan(_planDraft(dayOfWeek: 8)),
        _invariant('plan_day_of_week_invalid'),
      );
      await expectLater(
        env.plans.savePlan(_planDraft(frequency: -1)),
        _invariant('plan_frequency_invalid'),
      );
      await expectLater(
        env.plans.savePlan(_planDraft(groups: {'not-a-group'})),
        _invariant('plan_target_group_unknown'),
      );

      Future<void> saveItem(WorkoutBlockItemDraft item) {
        return env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.straight,
                rounds: null,
                notes: null,
                items: [item],
              ),
            ],
          ),
        );
      }

      await expectLater(
        saveItem(
          _item(exerciseId: 'Made_Up_Exercise', equipmentSubtypeId: null),
        ),
        _invariant('plan_exercise_unknown'),
      );
      await expectLater(
        saveItem(
          _item(exerciseId: 'Barbell_Curl', equipmentSubtypeId: 'dumbbell'),
        ),
        _invariant('plan_equipment_variant_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            targetSets: 21,
          ),
        ),
        _invariant('plan_target_sets_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            repsMin: null,
            repsMax: 10,
          ),
        ),
        _invariant('plan_reps_range_incomplete'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            repsMin: 12,
            repsMax: 8,
          ),
        ),
        _invariant('plan_reps_range_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            repsMin: null,
            repsMax: null,
            duration: null,
          ),
        ),
        _invariant('plan_target_required'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            repsMin: null,
            repsMax: null,
            duration: 0,
          ),
        ),
        _invariant('plan_duration_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            rest: -5,
          ),
        ),
        _invariant('plan_rest_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            rpe: 7.25,
          ),
        ),
        _invariant('plan_rpe_invalid'),
      );
      await expectLater(
        saveItem(
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            load: const WorkoutLoad.external(value: -1, unit: WeightUnit.kg),
          ),
        ),
        _invariant('plan_load_invalid'),
      );

      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.straight,
                rounds: 3,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('block_straight_rounds_not_allowed'),
      );
      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.straight,
                rounds: null,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                  _item(
                    exerciseId: 'Leg_Press',
                    equipmentSubtypeId: 'leg_press_machine',
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('block_straight_item_count_invalid'),
      );
    },
  );

  test(
    'superset/circuit block rules are validated without conflating class',
    () async {
      final env = await setup();
      final superset = WorkoutBlockDraft(
        type: WorkoutBlockType.superset,
        rounds: 3,
        notes: 'Alternate',
        items: [
          _item(
            exerciseId: 'Barbell_Curl',
            equipmentSubtypeId: 'barbell',
            targetSets: 3,
          ),
          _item(
            exerciseId: 'Leg_Press',
            equipmentSubtypeId: 'leg_press_machine',
            targetSets: 3,
          ),
        ],
      );
      final id = await env.plans.savePlan(
        _planDraft(blocks: [superset], groups: const {'biceps', 'quadriceps'}),
      );
      final plan = await env.plans.readPlan(id);
      expect(plan!.blocks.single.type, WorkoutBlockType.superset);
      expect(plan.blocks.single.rounds, 3);
      expect(plan.blocks.single.items, hasLength(2));

      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.superset,
                rounds: 3,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('block_multiple_items_required'),
      );
      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.superset,
                rounds: 3,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('block_duplicate_exercise'),
      );
      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.circuit,
                rounds: 3,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                    targetSets: 4,
                  ),
                  _item(
                    exerciseId: 'Leg_Press',
                    equipmentSubtypeId: 'leg_press_machine',
                    targetSets: 3,
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('plan_target_sets_rounds_mismatch'),
      );
      await expectLater(
        env.plans.savePlan(
          _planDraft(
            blocks: [
              WorkoutBlockDraft(
                type: WorkoutBlockType.circuit,
                rounds: null,
                notes: null,
                items: [
                  _item(
                    exerciseId: 'Barbell_Curl',
                    equipmentSubtypeId: 'barbell',
                  ),
                  _item(
                    exerciseId: 'Leg_Press',
                    equipmentSubtypeId: 'leg_press_machine',
                  ),
                ],
              ),
            ],
          ),
        ),
        _invariant('block_rounds_required'),
      );
    },
  );

  test(
    'session and set flows round-trip with stable local dates and load columns',
    () async {
      final env = await setup();
      final planId = await env.plans.savePlan(_planDraft());
      final plan = (await env.plans.readPlan(planId))!;
      final itemId = plan.blocks.single.items.single.id;

      final sessionId = await env.sessions.recordSession(
        _sessionDraft(planId: planId),
      );
      final adHocSetId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Leg_Press',
          blockItemId: null,
          setIndex: 0,
          reps: 12,
          load: const WorkoutLoad.external(value: 100, unit: WeightUnit.kg),
          rpe: 8.5,
        ),
      );
      final plannedSetId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: itemId,
          setIndex: 1,
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        ),
      );
      expect(adHocSetId, greaterThan(0));
      expect(plannedSetId, greaterThan(0));

      final detail = await env.sessions.readSession(sessionId);
      expect(detail, isNotNull);
      final session = detail!.session;
      expect(session.planId, planId);
      expect(session.kind, WorkoutKind.strength);
      expect(session.localDate, LocalDate(2026, 12, 30));
      expect(session.startedAtUtc, DateTime.utc(2026, 12, 30, 17));
      expect(session.durationMin, 45);
      expect(session.effortTier, EffortTier.steady);
      expect(session.rpe, 8.5);
      expect(session.notes, 'Good pace');
      expect(session.origin, RecordOrigin.manual);
      expect(session.createdAtUtc, DateTime.utc(2026, 12, 30, 18));
      expect(detail.sets, hasLength(2));
      // Planned sets sort before ad-hoc sets.
      expect(detail.sets.first.blockItemId, itemId);
      expect(detail.sets.first.exerciseId, 'Barbell_Curl');
      expect(detail.sets.first.setIndex, 1);
      expect(detail.sets.first.localDate, LocalDate(2026, 12, 30));
      expect(
        detail.sets.first.completedAtUtc,
        DateTime.utc(2026, 12, 30, 17, 20),
      );
      final adHoc = detail.sets.last;
      expect(adHoc.blockItemId, isNull);
      expect(adHoc.exerciseId, 'Leg_Press');
      expect(adHoc.reps, 12);
      expect(adHoc.load.mode, LoadMode.external);
      expect(adHoc.load.value, 100);
      expect(adHoc.load.unit, WeightUnit.kg);

      final watched = await env.sessions
          .watchSessions(
            dateRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2026, 12, 31),
            ),
          )
          .first;
      expect(watched.map((s) => s.id), [sessionId]);
      final watchedDetail = await env.sessions.watchSession(sessionId).first;
      expect(watchedDetail!.sets, hasLength(2));

      // Update session fields, preserving createdAt.
      env.clock.set(nowUtc: DateTime.utc(2026, 12, 31, 8));
      await env.sessions.updateSession(
        sessionId,
        _sessionDraft(
          planId: planId,
          kind: WorkoutKind.mobility,
          durationMin: 50,
          effortTier: EffortTier.hard,
          rpe: 9,
          notes: null,
        ),
      );
      final updated = (await env.sessions.readSession(sessionId))!;
      expect(updated.session.kind, WorkoutKind.mobility);
      expect(updated.session.durationMin, 50);
      expect(updated.session.effortTier, EffortTier.hard);
      expect(updated.session.rpe, 9);
      expect(updated.session.notes, isNull);
      expect(updated.session.createdAtUtc, DateTime.utc(2026, 12, 30, 18));
      expect(updated.session.updatedAtUtc, DateTime.utc(2026, 12, 31, 8));

      // Update a set and add an incomplete set, then complete it.
      await env.sessions.updateSet(
        adHocSetId,
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Leg_Press',
          blockItemId: null,
          setIndex: 2,
          reps: null,
          durationSeconds: 60,
          load: const WorkoutLoad.bodyweight(),
          rpe: null,
          incomplete: true,
        ),
      );
      final updatedSet = (await env.sessions.readSession(
        sessionId,
      ))!.sets.firstWhere((set) => set.id == adHocSetId);
      expect(updatedSet.reps, isNull);
      expect(updatedSet.durationSeconds, 60);
      expect(updatedSet.load.mode, LoadMode.bodyweight);
      expect(updatedSet.isCompleted, isFalse);
      await env.sessions.markSetCompleted(
        adHocSetId,
        completedAtUtc: DateTime.utc(2026, 12, 31, 8, 30),
      );
      final completed = (await env.sessions.readSession(
        sessionId,
      ))!.sets.firstWhere((set) => set.id == adHocSetId);
      expect(completed.isCompleted, isTrue);
      expect(completed.completedAtUtc, DateTime.utc(2026, 12, 31, 8, 30));

      await env.sessions.deleteSet(plannedSetId);
      expect(
        (await env.sessions.readSession(sessionId))!.sets.map((s) => s.id),
        [adHocSetId],
      );
      await env.sessions.deleteSession(sessionId);
      expect(await env.sessions.readSession(sessionId), isNull);
      expect(await env.db.select(env.db.workoutSetLogs).get(), isEmpty);
    },
  );

  test(
    'set timing and rep marks round-trip only when marks match saved reps',
    () async {
      final env = await setup();
      final sessionId = await env.sessions.recordSession(_sessionDraft());

      final matchedId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 0,
          reps: 2,
          timingActiveMs: 5000,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 1200),
            WorkoutRepTimingDraft(repIndex: 1, activeMs: 1100),
          ],
        ),
      );
      var detail = (await env.sessions.readSession(sessionId))!;
      var set = detail.sets.singleWhere((row) => row.id == matchedId);
      expect(set.timingActiveMs, 5000);
      expect(set.repTimings, hasLength(2));
      expect(set.repTimings.first.setLogId, matchedId);
      expect(set.repTimings.map((row) => row.repIndex).toList(), [0, 1]);
      final marks = await (env.db.select(
        env.db.workoutRepTimings,
      )..orderBy([(row) => OrderingTerm.asc(row.repIndex)])).get();
      expect(marks.map((row) => row.activeMs).toList(), [1200, 1100]);

      // Mismatched mark count: set timing persists, all rep rows are omitted.
      final mismatchId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 1,
          reps: 3,
          timingActiveMs: 6000,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 1000),
            WorkoutRepTimingDraft(repIndex: 1, activeMs: 900),
          ],
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      set = detail.sets.singleWhere((row) => row.id == mismatchId);
      expect(set.timingActiveMs, 6000);
      expect(set.repTimings, isEmpty);

      // No marks tapped: set timing still persists with no rep rows.
      final marksOmittedId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 2,
          reps: 2,
          timingActiveMs: 4000,
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      set = detail.sets.singleWhere((row) => row.id == marksOmittedId);
      expect(set.timingActiveMs, 4000);
      expect(set.repTimings, isEmpty);

      // No reps (duration-only set): timing persists, rep rows are omitted.
      final durationOnlyId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 3,
          reps: null,
          durationSeconds: 30,
          timingActiveMs: 3000,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 3000),
          ],
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      set = detail.sets.singleWhere((row) => row.id == durationOnlyId);
      expect(set.timingActiveMs, 3000);
      expect(set.repTimings, isEmpty);

      // Untimed and imported completed sets keep null timing and no rep rows.
      final untimedId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 4,
          reps: 2,
        ),
      );
      final importedId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 5,
          reps: 2,
          origin: RecordOrigin.imported,
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      final untimed = detail.sets.singleWhere((row) => row.id == untimedId);
      expect(untimed.timingActiveMs, isNull);
      expect(untimed.repTimings, isEmpty);
      final imported = detail.sets.singleWhere((row) => row.id == importedId);
      expect(imported.origin, RecordOrigin.imported);
      expect(imported.timingActiveMs, isNull);
      expect(imported.repTimings, isEmpty);

      // Incomplete new sets stay untimed; timing on an incomplete new set is
      // rejected by draft validation.
      final incompleteId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: 6,
          reps: 2,
          incomplete: true,
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      final incomplete = detail.sets.singleWhere(
        (row) => row.id == incompleteId,
      );
      expect(incomplete.timingActiveMs, isNull);
      expect(incomplete.repTimings, isEmpty);
      await expectLater(
        env.sessions.logSet(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            setIndex: 7,
            reps: 2,
            incomplete: true,
            timingActiveMs: 5,
          ),
        ),
        _invariant('set_timing_requires_completion'),
      );

      // Latest completed lookup reads the persisted timing and rep rows.
      final latest = await env.sessions.latestCompletedSetForExercise(
        exerciseId: 'Barbell_Curl',
      );
      expect(latest, isNotNull);
      expect(latest!.id, importedId);
      expect(latest.timingActiveMs, isNull);
      expect(latest.repTimings, isEmpty);

      final rows = await env.db.select(env.db.workoutRepTimings).get();
      expect(rows, hasLength(2));
      expect(rows.every((row) => row.setLogId == matchedId), isTrue);
    },
  );

  test(
    'updating sets preserves timing on completion and clears on incompletion',
    () async {
      final env = await setup();
      final sessionId = await env.sessions.recordSession(_sessionDraft());
      final setId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          reps: 2,
          timingActiveMs: 5000,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 1200),
            WorkoutRepTimingDraft(repIndex: 1, activeMs: 1100),
          ],
        ),
      );
      var detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets.single.timingActiveMs, 5000);
      expect(detail.sets.single.repTimings, hasLength(2));

      // Editing a completed set never replaces its stored timing or rep rows
      // when the rep count is unchanged, even if the draft supplies values.
      await env.sessions.updateSet(
        setId,
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          reps: 2,
          timingActiveMs: 999,
          repTimings: const [WorkoutRepTimingDraft(repIndex: 0, activeMs: 10)],
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets.single.reps, 2);
      expect(detail.sets.single.timingActiveMs, 5000);
      expect(
        detail.sets.single.repTimings.map((row) => row.activeMs).toList(),
        [1200, 1100],
      );

      // Changing the saved rep count preserves set timing but drops rep rows
      // that no longer match the saved count (D-69 invariant).
      await env.sessions.updateSet(
        setId,
        _setDraft(sessionId: sessionId, exerciseId: 'Barbell_Curl', reps: 5),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets.single.reps, 5);
      expect(detail.sets.single.timingActiveMs, 5000);
      expect(detail.sets.single.repTimings, isEmpty);

      // An existing completed set made incomplete clears timing and rep rows.
      await env.sessions.updateSet(
        setId,
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          reps: 5,
          incomplete: true,
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets.single.isCompleted, isFalse);
      expect(detail.sets.single.timingActiveMs, isNull);
      expect(detail.sets.single.repTimings, isEmpty);
      expect(await env.db.select(env.db.workoutRepTimings).get(), isEmpty);

      // Completing a previously incomplete set never creates timing or reps.
      await env.sessions.updateSet(
        setId,
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          reps: 2,
          timingActiveMs: 1234,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 600),
            WorkoutRepTimingDraft(repIndex: 1, activeMs: 500),
          ],
        ),
      );
      detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets.single.isCompleted, isTrue);
      expect(detail.sets.single.timingActiveMs, isNull);
      expect(detail.sets.single.repTimings, isEmpty);
      expect(await env.db.select(env.db.workoutRepTimings).get(), isEmpty);
    },
  );

  test('deleting sets and sessions cascades to rep timing rows', () async {
    final env = await setup();
    final sessionId = await env.sessions.recordSession(_sessionDraft());
    Future<int> logTimedSet(int setIndex) {
      return env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          setIndex: setIndex,
          reps: 2,
          timingActiveMs: 2000,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 700),
            WorkoutRepTimingDraft(repIndex: 1, activeMs: 600),
          ],
        ),
      );
    }

    final firstId = await logTimedSet(0);
    final secondId = await logTimedSet(1);
    expect(await env.db.select(env.db.workoutRepTimings).get(), hasLength(4));

    await env.sessions.deleteSet(firstId);
    final remaining = await env.db.select(env.db.workoutRepTimings).get();
    expect(remaining, hasLength(2));
    expect(remaining.every((row) => row.setLogId == secondId), isTrue);

    await env.sessions.deleteSession(sessionId);
    expect(await env.db.select(env.db.workoutSetLogs).get(), isEmpty);
    expect(await env.db.select(env.db.workoutRepTimings).get(), isEmpty);
  });

  test(
    'session/date/kind filters, import origin, and no reward side effects',
    () async {
      final env = await setup();
      final sessionId = await env.sessions.recordSession(
        _sessionDraft(
          localDate: LocalDate(2026, 12, 20),
          kind: WorkoutKind.cardio,
          origin: RecordOrigin.imported,
          withoutStartedAt: true,
          durationMin: null,
          effortTier: null,
          rpe: null,
          notes: null,
        ),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          localDate: LocalDate(2026, 12, 20),
          origin: RecordOrigin.imported,
        ),
      );
      final detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.session.origin, RecordOrigin.imported);
      expect(detail.session.startedAtUtc, isNull);
      expect(detail.session.durationMin, isNull);
      expect(detail.session.effortTier, isNull);
      expect(detail.session.rpe, isNull);
      expect(detail.sets.single.origin, RecordOrigin.imported);

      expect(
        await env.sessions
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 12, 1),
                end: LocalDate(2026, 12, 31),
              ),
              kind: WorkoutKind.cardio,
            )
            .first,
        hasLength(1),
      );
      expect(
        await env.sessions
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 12, 1),
                end: LocalDate(2026, 12, 31),
              ),
              kind: WorkoutKind.strength,
            )
            .first,
        isEmpty,
      );
      expect(
        await env.sessions
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 12, 21),
                end: LocalDate(2026, 12, 31),
              ),
            )
            .first,
        isEmpty,
      );
      // Imported rows are stored as-is; rewards remain P2.5 work.
      expect(await env.db.select(env.db.zenTransactions).get(), isEmpty);
      expect(await env.db.select(env.db.milestones).get(), isEmpty);
    },
  );

  test(
    'deleting a plan keeps historical sessions and clears plan/block links',
    () async {
      final env = await setup();
      final planId = await env.plans.savePlan(_planDraft());
      final plan = (await env.plans.readPlan(planId))!;
      final itemId = plan.blocks.single.items.single.id;
      final sessionId = await env.sessions.recordSession(
        _sessionDraft(planId: planId),
      );
      final setId = await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: itemId,
        ),
      );

      await env.plans.deletePlan(planId);
      final detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.session.planId, isNull);
      expect(detail.sets.single.id, setId);
      expect(detail.sets.single.blockItemId, isNull);
      expect(await env.db.select(env.db.workoutBlocks).get(), isEmpty);
      expect(await env.db.select(env.db.workoutBlockItems).get(), isEmpty);
    },
  );

  test(
    'set validation and placement constraints raise stable invariant codes',
    () async {
      final env = await setup();
      final planId = await env.plans.savePlan(_planDraft());
      final plan = (await env.plans.readPlan(planId))!;
      final itemId = plan.blocks.single.items.single.id;
      final otherPlanId = await env.plans.savePlan(
        _planDraft(name: 'Other plan'),
      );
      final otherItemId = (await env.plans.readPlan(
        otherPlanId,
      ))!.blocks.single.items.single.id;
      final sessionId = await env.sessions.recordSession(
        _sessionDraft(planId: planId),
      );

      Future<void> log(WorkoutSetDraft draft) => env.sessions.logSet(draft);

      await expectLater(
        log(_setDraft(sessionId: sessionId, exerciseId: 'Made_Up_Exercise')),
        _invariant('exercise_unknown'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            reps: null,
          ),
        ),
        _invariant('set_metric_required'),
      );
      await expectLater(
        log(
          _setDraft(sessionId: sessionId, exerciseId: 'Barbell_Curl', reps: -1),
        ),
        _invariant('set_reps_invalid'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            setIndex: -1,
          ),
        ),
        _invariant('set_index_invalid'),
      );
      await expectLater(
        log(
          _setDraft(sessionId: sessionId, exerciseId: 'Barbell_Curl', rpe: 7.3),
        ),
        _invariant('set_rpe_invalid'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            load: const WorkoutLoad.external(value: -5, unit: WeightUnit.kg),
          ),
        ),
        _invariant('set_load_invalid'),
      );
      await expectLater(
        log(_setDraft(sessionId: 9999, exerciseId: 'Barbell_Curl')),
        _invariant('session_not_found'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: otherItemId,
          ),
        ),
        _invariant('set_block_item_plan_mismatch'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Leg_Press',
            blockItemId: itemId,
          ),
        ),
        _invariant('set_exercise_mismatch'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: itemId,
            roundIndex: 0,
          ),
        ),
        _invariant('set_round_index_not_allowed'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            roundIndex: 0,
          ),
        ),
        _invariant('set_round_requires_block_item'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: 9999,
          ),
        ),
        _invariant('set_block_item_not_found'),
      );

      final noPlanSessionId = await env.sessions.recordSession(_sessionDraft());
      await expectLater(
        log(
          _setDraft(
            sessionId: noPlanSessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: itemId,
          ),
        ),
        _invariant('set_block_item_plan_mismatch'),
      );

      await expectLater(
        env.sessions.recordSession(_sessionDraft(planId: 9999)),
        _invariant('plan_not_found'),
      );
      await expectLater(
        env.sessions.recordSession(_sessionDraft(durationMin: -1)),
        _invariant('session_duration_invalid'),
      );
      await expectLater(
        env.sessions.recordSession(_sessionDraft(rpe: 7.25)),
        _invariant('session_rpe_invalid'),
      );
      await expectLater(
        env.sessions
            .logSet(_setDraft(sessionId: sessionId, exerciseId: 'Barbell_Curl'))
            .then(
              (_) => env.sessions.updateSet(
                9999,
                _setDraft(sessionId: sessionId, exerciseId: 'Barbell_Curl'),
              ),
            ),
        _invariant('set_not_found'),
      );
      await expectLater(
        env.sessions.markSetCompleted(9999, completedAtUtc: DateTime.utc(2026)),
        _invariant('set_not_found'),
      );
    },
  );
}

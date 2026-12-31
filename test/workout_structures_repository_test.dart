import 'package:flutter_test/flutter_test.dart';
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

WorkoutBlockItemDraft _item({
  required String exerciseId,
  required String equipmentSubtypeId,
  int targetSets = 3,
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

WorkoutPlanDraft _plan({
  String name = 'Structured plan',
  Set<String> groups = const {'biceps', 'quadriceps'},
  List<WorkoutBlockDraft>? blocks,
}) {
  return WorkoutPlanDraft(
    name: name,
    dayOfWeek: 1,
    targetFrequencyPerWeek: 2,
    targetMuscleGroupIds: groups,
    notes: 'Structured plan notes',
    active: true,
    blocks: blocks ?? const [],
  );
}

WorkoutSessionDraft _sessionDraft({required int planId}) {
  return WorkoutSessionDraft(
    planId: planId,
    kind: WorkoutKind.strength,
    localDate: LocalDate(2026, 12, 30),
    startedAtUtc: DateTime.utc(2026, 12, 30, 17),
    durationMin: 45,
    effortTier: EffortTier.steady,
    rpe: 8.5,
    notes: 'Structured session',
    origin: RecordOrigin.manual,
  );
}

WorkoutSetDraft _setDraft({
  required int sessionId,
  required String exerciseId,
  required int blockItemId,
  required int? roundIndex,
  required int setIndex,
  int? reps = 10,
  int? durationSeconds,
  WorkoutLoad load = const WorkoutLoad.external(
    value: 100,
    unit: WeightUnit.kg,
  ),
  double? rpe = 8.5,
  DateTime? completedAtUtc,
  bool incomplete = false,
}) {
  return WorkoutSetDraft(
    workoutLogId: sessionId,
    blockItemId: blockItemId,
    roundIndex: roundIndex,
    exerciseId: exerciseId,
    setIndex: setIndex,
    localDate: LocalDate(2026, 12, 30),
    reps: reps,
    durationSeconds: durationSeconds,
    load: load,
    rpe: rpe,
    completedAtUtc: incomplete
        ? null
        : (completedAtUtc ?? DateTime.utc(2026, 12, 30, 17, 20)),
    origin: RecordOrigin.manual,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(configureTestSqlite);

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
    'saves straight, superset, and circuit aggregates with ordered positions and separate class',
    () async {
      final env = await setup();
      final planId = await env.plans.savePlan(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.straight,
              rounds: null,
              notes: 'Straight note',
              items: [
                _item(
                  exerciseId: 'Barbell_Curl',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 4,
                  repsMin: 6,
                  repsMax: 10,
                  rpe: 8.5,
                  rest: 90,
                ),
              ],
            ),
            WorkoutBlockDraft(
              type: WorkoutBlockType.superset,
              rounds: 3,
              notes: 'Superset note',
              items: [
                _item(
                  exerciseId: 'Leg_Press',
                  equipmentSubtypeId: 'leg_press_machine',
                  targetSets: 3,
                  repsMin: null,
                  repsMax: null,
                  duration: 45,
                  load: const WorkoutLoad.external(
                    value: 100,
                    unit: WeightUnit.kg,
                  ),
                  rpe: 9,
                  rest: 60,
                ),
                _item(
                  exerciseId: 'Barbell_Curl',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 3,
                  repsMin: 10,
                  repsMax: 12,
                  load: const WorkoutLoad.bodyweight(),
                  rpe: 8,
                  rest: 30,
                ),
              ],
            ),
            WorkoutBlockDraft(
              type: WorkoutBlockType.circuit,
              rounds: 2,
              notes: 'Circuit note',
              items: [
                _item(
                  exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 2,
                  repsMin: 8,
                  repsMax: 8,
                  load: const WorkoutLoad.addedBodyweight(
                    value: 10,
                    unit: WeightUnit.lb,
                  ),
                  rpe: 7,
                  rest: 45,
                ),
                _item(
                  exerciseId: 'Leg_Press',
                  equipmentSubtypeId: 'leg_press_machine',
                  targetSets: 2,
                  repsMin: null,
                  repsMax: null,
                  duration: 60,
                  load: const WorkoutLoad.band(),
                  rpe: 7.5,
                  rest: 20,
                ),
              ],
            ),
          ],
        ),
      );

      final plan = await env.plans.readPlan(planId);
      expect(plan, isNotNull);
      expect(plan!.blocks.map((b) => b.type), [
        WorkoutBlockType.straight,
        WorkoutBlockType.superset,
        WorkoutBlockType.circuit,
      ]);
      expect(plan.blocks.map((b) => b.orderIndex), [0, 1, 2]);
      expect(plan.blocks.map((b) => b.rounds), [null, 3, 2]);
      expect(plan.blocks.map((b) => b.notes), [
        'Straight note',
        'Superset note',
        'Circuit note',
      ]);

      final straight = plan.blocks[0].items.single;
      expect(straight.exerciseId, 'Barbell_Curl');
      expect(straight.targetSets, 4);
      expect(straight.targetRepsMin, 6);
      expect(straight.targetRepsMax, 10);
      expect(straight.targetLoad.mode, LoadMode.external);
      expect(straight.targetLoad.value, 20);
      expect(straight.targetLoad.unit, WeightUnit.kg);
      expect(straight.targetRpe, 8.5);
      expect(straight.restSeconds, 90);

      final superset = plan.blocks[1];
      expect(superset.items.map((i) => i.exerciseId), [
        'Leg_Press',
        'Barbell_Curl',
      ]);
      expect(superset.items.map((i) => i.orderIndex), [0, 1]);
      expect(superset.items.map((i) => i.targetSets), [3, 3]);
      expect(superset.items.first.targetDurationSeconds, 45);
      expect(superset.items.first.targetLoad.value, 100);
      expect(superset.items.last.targetLoad.mode, LoadMode.bodyweight);
      expect(superset.items.last.targetLoad.value, isNull);
      expect(superset.items.last.restSeconds, 30);

      final circuit = plan.blocks[2];
      expect(circuit.items.map((i) => i.targetSets), [2, 2]);
      expect(circuit.items.first.targetLoad.mode, LoadMode.addedBodyweight);
      expect(circuit.items.first.targetLoad.value, 10);
      expect(circuit.items.first.targetLoad.unit, WeightUnit.lb);
      expect(circuit.items.last.targetLoad.mode, LoadMode.band);
      expect(circuit.items.last.targetDurationSeconds, 60);
      expect(circuit.items.last.restSeconds, 20);

      // Block structure is stored separately from exercise class.
      expect(WorkoutBlockType.values, [
        WorkoutBlockType.straight,
        WorkoutBlockType.superset,
        WorkoutBlockType.circuit,
      ]);
      final blockRows = await env.db.select(env.db.workoutBlocks).get();
      expect(blockRows.map((row) => row.blockType).toSet(), {
        'straight',
        'superset',
        'circuit',
      });
      expect(blockRows.any((row) => row.blockType == 'compound'), isFalse);
      final exercises = await env.db.select(env.db.exerciseEntries).get();
      final classes = {for (final row in exercises) row.id: row.exerciseClass};
      expect(classes['Barbell_Curl'], 'isolation');
      expect(classes['Leg_Press'], 'compound');
      expect(classes['Barbell_Bench_Press_-_Medium_Grip'], 'compound');
    },
  );

  test(
    'rejects invalid block shapes, duplicates, targets, and targets/loads',
    () async {
      final env = await setup();

      Future<void> expectBlocks(
        List<WorkoutBlockDraft> blocks,
        String code,
      ) async {
        await expectLater(
          env.plans.savePlan(_plan(blocks: blocks)),
          _invariant(code),
        );
      }

      final straightItem = _item(
        exerciseId: 'Barbell_Curl',
        equipmentSubtypeId: 'barbell',
      );

      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: 2,
          notes: null,
          items: [straightItem],
        ),
      ], 'block_straight_rounds_not_allowed');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: null,
          notes: null,
          items: [
            straightItem,
            _item(
              exerciseId: 'Leg_Press',
              equipmentSubtypeId: 'leg_press_machine',
            ),
          ],
        ),
      ], 'block_straight_item_count_invalid');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.superset,
          rounds: 2,
          notes: null,
          items: [straightItem],
        ),
      ], 'block_multiple_items_required');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.circuit,
          rounds: 0,
          notes: null,
          items: [
            straightItem,
            _item(
              exerciseId: 'Leg_Press',
              equipmentSubtypeId: 'leg_press_machine',
            ),
          ],
        ),
      ], 'block_rounds_required');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.superset,
          rounds: 2,
          notes: null,
          items: [
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              targetSets: 2,
            ),
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              targetSets: 2,
            ),
          ],
        ),
      ], 'block_duplicate_exercise');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.circuit,
          rounds: 2,
          notes: null,
          items: [
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              targetSets: 2,
            ),
            _item(
              exerciseId: 'Leg_Press',
              equipmentSubtypeId: 'leg_press_machine',
              targetSets: 3,
            ),
          ],
        ),
      ], 'plan_target_sets_rounds_mismatch');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: null,
          notes: null,
          items: [
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              rest: -1,
            ),
          ],
        ),
      ], 'plan_rest_invalid');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: null,
          notes: null,
          items: [
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              rpe: 8.25,
            ),
          ],
        ),
      ], 'plan_rpe_invalid');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: null,
          notes: null,
          items: [
            _item(
              exerciseId: 'Barbell_Curl',
              equipmentSubtypeId: 'barbell',
              load: const WorkoutLoad.external(value: -1, unit: WeightUnit.kg),
            ),
          ],
        ),
      ], 'plan_load_invalid');
      await expectBlocks([
        WorkoutBlockDraft(
          type: WorkoutBlockType.straight,
          rounds: null,
          notes: null,
          items: [
            _item(exerciseId: 'Barbell_Curl', equipmentSubtypeId: 'dumbbell'),
          ],
        ),
      ], 'plan_equipment_variant_invalid');
    },
  );

  test(
    'logs actual sets per position across rounds for superset and circuit sessions',
    () async {
      final env = await setup();
      final supersetPlanId = await env.plans.savePlan(
        _plan(
          name: 'Superset day',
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
      final superset = (await env.plans.readPlan(supersetPlanId))!;
      final block = superset.blocks.single;
      final legItem = block.items[0];
      final curlItem = block.items[1];
      expect(block.type, WorkoutBlockType.superset);
      expect(block.rounds, 2);
      expect(legItem.targetSets, 2);
      expect(curlItem.targetSets, 2);
      expect(legItem.restSeconds, 90);
      expect(curlItem.restSeconds, 45);

      final sessionId = await env.sessions.recordSession(
        _sessionDraft(planId: supersetPlanId),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Leg_Press',
          blockItemId: legItem.id,
          roundIndex: 0,
          setIndex: 0,
          reps: 10,
          load: const WorkoutLoad.external(value: 100, unit: WeightUnit.kg),
          rpe: 8.5,
          completedAtUtc: DateTime.utc(2026, 12, 30, 17, 10),
        ),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: curlItem.id,
          roundIndex: 0,
          setIndex: 0,
          reps: 12,
          load: const WorkoutLoad.bodyweight(),
          rpe: 7,
          completedAtUtc: DateTime.utc(2026, 12, 30, 17, 12),
        ),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Leg_Press',
          blockItemId: legItem.id,
          roundIndex: 1,
          setIndex: 1,
          reps: 8,
          load: const WorkoutLoad.external(value: 105, unit: WeightUnit.lb),
          rpe: 9,
          completedAtUtc: DateTime.utc(2026, 12, 30, 17, 20),
        ),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: curlItem.id,
          roundIndex: 1,
          setIndex: 1,
          reps: null,
          durationSeconds: 45,
          load: const WorkoutLoad.assisted(value: 20, unit: WeightUnit.kg),
          rpe: 8,
          completedAtUtc: DateTime.utc(2026, 12, 30, 17, 22),
        ),
      );

      final detail = (await env.sessions.readSession(sessionId))!;
      expect(detail.sets, hasLength(4));
      expect(
        detail.sets.map((s) => (s.blockItemId, s.roundIndex, s.setIndex)),
        [
          (legItem.id, 0, 0),
          (legItem.id, 1, 1),
          (curlItem.id, 0, 0),
          (curlItem.id, 1, 1),
        ],
      );
      expect(detail.sets.map((s) => s.exerciseId), [
        'Leg_Press',
        'Leg_Press',
        'Barbell_Curl',
        'Barbell_Curl',
      ]);
      final legRound1 = detail.sets[1];
      expect(legRound1.reps, 8);
      expect(legRound1.load.mode, LoadMode.external);
      expect(legRound1.load.value, 105);
      expect(legRound1.load.unit, WeightUnit.lb);
      expect(legRound1.rpe, 9);
      final curlRound1 = detail.sets[3];
      expect(curlRound1.reps, isNull);
      expect(curlRound1.durationSeconds, 45);
      expect(curlRound1.load.mode, LoadMode.assisted);
      expect(curlRound1.load.value, 20);
      expect(curlRound1.rpe, 8);
      expect(detail.session.planId, supersetPlanId);

      // Circuit rounds are logged with the same per-position/round path.
      final circuitPlanId = await env.plans.savePlan(
        _plan(
          name: 'Circuit day',
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.circuit,
              rounds: 2,
              notes: null,
              items: [
                _item(
                  exerciseId: 'Leg_Press',
                  equipmentSubtypeId: 'leg_press_machine',
                  targetSets: 2,
                ),
                _item(
                  exerciseId: 'Barbell_Curl',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 2,
                ),
              ],
            ),
          ],
        ),
      );
      final circuit = (await env.plans.readPlan(circuitPlanId))!;
      final circuitBlock = circuit.blocks.single;
      final circuitSessionId = await env.sessions.recordSession(
        _sessionDraft(planId: circuitPlanId),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: circuitSessionId,
          exerciseId: 'Leg_Press',
          blockItemId: circuitBlock.items[0].id,
          roundIndex: 1,
          setIndex: 1,
          reps: 15,
          load: const WorkoutLoad.band(),
          rpe: 6,
        ),
      );
      await env.sessions.logSet(
        _setDraft(
          sessionId: circuitSessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: circuitBlock.items[1].id,
          roundIndex: 1,
          setIndex: 1,
          reps: null,
          durationSeconds: 30,
          load: const WorkoutLoad.none(),
          rpe: 6.5,
        ),
      );
      final circuitDetail = (await env.sessions.readSession(circuitSessionId))!;
      expect(circuitDetail.sets, hasLength(2));
      expect(circuitDetail.sets.map((s) => s.roundIndex), [1, 1]);
      expect(circuitDetail.sets.first.load.mode, LoadMode.band);
      expect(circuitDetail.sets.last.durationSeconds, 30);
      expect(circuitDetail.sets.last.load.mode, LoadMode.none);
    },
  );

  test(
    'set placement enforces rounds, straight-set index rules, and load/RPE validation',
    () async {
      final env = await setup();
      final planId = await env.plans.savePlan(
        _plan(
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
                ),
                _item(
                  exerciseId: 'Barbell_Curl',
                  equipmentSubtypeId: 'barbell',
                  targetSets: 2,
                ),
              ],
            ),
          ],
        ),
      );
      final plan = (await env.plans.readPlan(planId))!;
      final block = plan.blocks.single;
      final legItem = block.items[0];
      final curlItem = block.items[1];
      final sessionId = await env.sessions.recordSession(
        _sessionDraft(planId: planId),
      );

      Future<int> log(WorkoutSetDraft draft) => env.sessions.logSet(draft);

      await expectLater(
        log(
          WorkoutSetDraft(
            workoutLogId: sessionId,
            blockItemId: legItem.id,
            roundIndex: null,
            exerciseId: 'Leg_Press',
            setIndex: 0,
            localDate: LocalDate(2026, 12, 30),
            reps: 10,
            durationSeconds: null,
            load: const WorkoutLoad.external(value: 100, unit: WeightUnit.kg),
            rpe: 8,
            completedAtUtc: DateTime.utc(2026, 12, 30, 17, 20),
            origin: RecordOrigin.manual,
          ),
        ),
        _invariant('set_round_required'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Leg_Press',
            blockItemId: legItem.id,
            roundIndex: 2,
            setIndex: 2,
          ),
        ),
        _invariant('set_round_index_invalid'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: legItem.id,
            roundIndex: 0,
            setIndex: 0,
          ),
        ),
        _invariant('set_exercise_mismatch'),
      );
      await expectLater(
        log(
          WorkoutSetDraft(
            workoutLogId: sessionId,
            blockItemId: null,
            roundIndex: 0,
            exerciseId: 'Leg_Press',
            setIndex: 0,
            localDate: LocalDate(2026, 12, 30),
            reps: 10,
            durationSeconds: null,
            load: const WorkoutLoad.bodyweight(),
            rpe: 8,
            completedAtUtc: DateTime.utc(2026, 12, 30, 17, 20),
            origin: RecordOrigin.manual,
          ),
        ),
        _invariant('set_round_requires_block_item'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Leg_Press',
            blockItemId: legItem.id,
            roundIndex: 0,
            setIndex: 0,
            rpe: 7.25,
          ),
        ),
        _invariant('set_rpe_invalid'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Leg_Press',
            blockItemId: legItem.id,
            roundIndex: 0,
            setIndex: 0,
            load: const WorkoutLoad.external(value: -5, unit: WeightUnit.kg),
          ),
        ),
        _invariant('set_load_invalid'),
      );
      await expectLater(
        log(
          _setDraft(
            sessionId: sessionId,
            exerciseId: 'Leg_Press',
            blockItemId: legItem.id,
            roundIndex: 0,
            setIndex: 0,
            reps: -1,
          ),
        ),
        _invariant('set_reps_invalid'),
      );
      final setId = await log(
        _setDraft(
          sessionId: sessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: curlItem.id,
          roundIndex: 1,
          setIndex: 1,
        ),
      );
      expect(setId, greaterThan(0));
      // The successful set above records actuals as entered.
      final details = (await env.sessions.readSession(sessionId))!;
      expect(details.sets.single.roundIndex, 1);
      expect(details.sets.single.reps, 10);

      // Straight blocks reject round indexes.
      final straightPlanId = await env.plans.savePlan(
        _plan(
          name: 'Straight day',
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
          ],
        ),
      );
      final straightPlan = (await env.plans.readPlan(straightPlanId))!;
      final straightItem = straightPlan.blocks.single.items.single;
      final straightSessionId = await env.sessions.recordSession(
        _sessionDraft(planId: straightPlanId),
      );
      await expectLater(
        env.sessions.logSet(
          _setDraft(
            sessionId: straightSessionId,
            exerciseId: 'Barbell_Curl',
            blockItemId: straightItem.id,
            roundIndex: 0,
            setIndex: 0,
          ),
        ),
        _invariant('set_round_index_not_allowed'),
      );
      // Straight planned sets remain valid without a round.
      await env.sessions.logSet(
        _setDraft(
          sessionId: straightSessionId,
          exerciseId: 'Barbell_Curl',
          blockItemId: straightItem.id,
          roundIndex: null,
          setIndex: 0,
        ),
      );
      expect(
        (await env.sessions.readSession(
          straightSessionId,
        ))!.sets.single.roundIndex,
        isNull,
      );
    },
  );
}

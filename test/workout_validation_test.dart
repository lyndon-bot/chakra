import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_mapping.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/workout/workout_validation.dart';

const _reference = WorkoutReferenceIndex(
  muscleGroupIds: {'biceps', 'chest', 'quadriceps'},
  exerciseEquipmentSubtypes: {
    'Barbell_Curl': {'barbell'},
    'Leg_Press': {'leg_press_machine'},
    'Push_Up': {'bodyweight'},
  },
);

Matcher _invariant(String code) => throwsA(
  isA<RepositoryInvariantException>().having(
    (error) => error.code,
    'code',
    code,
  ),
);

WorkoutBlockItemDraft _item({
  String exerciseId = 'Barbell_Curl',
  String? equipmentSubtypeId = 'barbell',
  int targetSets = 3,
  int? repsMin = 8,
  int? repsMax = 12,
  int? duration,
  WorkoutLoad load = const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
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
  String name = 'Plan',
  int? dayOfWeek = 1,
  int? frequency = 3,
  Set<String> groups = const {'biceps'},
  List<WorkoutBlockDraft>? blocks,
}) {
  return WorkoutPlanDraft(
    name: name,
    dayOfWeek: dayOfWeek,
    targetFrequencyPerWeek: frequency,
    targetMuscleGroupIds: groups,
    notes: null,
    active: true,
    blocks:
        blocks ??
        [
          WorkoutBlockDraft(
            type: WorkoutBlockType.straight,
            rounds: null,
            notes: null,
            items: [_item()],
          ),
        ],
  );
}

WorkoutSessionDraft _session({
  int? durationMin = 30,
  EffortTier? effortTier = EffortTier.steady,
  double? rpe = 7,
}) {
  return WorkoutSessionDraft(
    planId: null,
    kind: WorkoutKind.strength,
    localDate: LocalDate(2026, 12, 30),
    startedAtUtc: DateTime.utc(2026, 12, 30, 17),
    durationMin: durationMin,
    effortTier: effortTier,
    rpe: rpe,
    notes: null,
    origin: RecordOrigin.manual,
  );
}

WorkoutSetDraft _set({
  int sessionId = 1,
  int? blockItemId,
  int? roundIndex,
  String exerciseId = 'Barbell_Curl',
  int setIndex = 0,
  int? reps = 10,
  int? durationSeconds,
  WorkoutLoad load = const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
  double? rpe = 7.5,
  bool incomplete = false,
  int? timingActiveMs,
  List<WorkoutRepTimingDraft> repTimings = const [],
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
    completedAtUtc: incomplete ? null : DateTime.utc(2026, 12, 30, 17, 30),
    origin: RecordOrigin.manual,
    timingActiveMs: timingActiveMs,
    repTimings: repTimings,
  );
}

void main() {
  test('valid straight and non-straight plan drafts pass', () {
    validateWorkoutPlanDraft(_plan(), _reference);
    validateWorkoutPlanDraft(
      _plan(
        blocks: [
          WorkoutBlockDraft(
            type: WorkoutBlockType.superset,
            rounds: 3,
            notes: null,
            items: [
              _item(targetSets: 3),
              _item(
                exerciseId: 'Leg_Press',
                equipmentSubtypeId: 'leg_press_machine',
                targetSets: 3,
                repsMin: null,
                repsMax: null,
                duration: 45,
                load: const WorkoutLoad.bodyweight(),
              ),
            ],
          ),
        ],
      ),
      _reference,
    );
    // Empty plans and optional fields are allowed.
    validateWorkoutPlanDraft(
      _plan(dayOfWeek: null, frequency: null, groups: {}, blocks: []),
      _reference,
    );
  });

  test('plan field and target-muscle validation', () {
    expect(
      () => validateWorkoutPlanDraft(_plan(name: ' '), _reference),
      _invariant('plan_name_required'),
    );
    expect(
      () => validateWorkoutPlanDraft(_plan(dayOfWeek: 0), _reference),
      _invariant('plan_day_of_week_invalid'),
    );
    expect(
      () => validateWorkoutPlanDraft(_plan(dayOfWeek: 8), _reference),
      _invariant('plan_day_of_week_invalid'),
    );
    expect(
      () => validateWorkoutPlanDraft(_plan(frequency: -1), _reference),
      _invariant('plan_frequency_invalid'),
    );
    expect(
      () => validateWorkoutPlanDraft(
        _plan(groups: {'invented-group'}),
        _reference,
      ),
      _invariant('plan_target_group_unknown'),
    );
  });

  test('block shape rules keep exercise class separate from block format', () {
    expect(
      () => validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.straight,
              rounds: 2,
              notes: null,
              items: [_item()],
            ),
          ],
        ),
        _reference,
      ),
      _invariant('block_straight_rounds_not_allowed'),
    );
    expect(
      () => validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.straight,
              rounds: null,
              notes: null,
              items: [
                _item(),
                _item(exerciseId: 'Leg_Press'),
              ],
            ),
          ],
        ),
        _reference,
      ),
      _invariant('block_straight_item_count_invalid'),
    );
    expect(
      () => validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.circuit,
              rounds: null,
              notes: null,
              items: [
                _item(),
                _item(exerciseId: 'Leg_Press'),
              ],
            ),
          ],
        ),
        _reference,
      ),
      _invariant('block_rounds_required'),
    );
    expect(
      () => validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.circuit,
              rounds: 2,
              notes: null,
              items: [
                _item(targetSets: 2),
                _item(
                  exerciseId: 'Leg_Press',
                  equipmentSubtypeId: 'leg_press_machine',
                  targetSets: 3,
                ),
              ],
            ),
          ],
        ),
        _reference,
      ),
      _invariant('plan_target_sets_rounds_mismatch'),
    );
    expect(
      () => validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.superset,
              rounds: 2,
              notes: null,
              items: [_item(targetSets: 2), _item(targetSets: 2)],
            ),
          ],
        ),
        _reference,
      ),
      _invariant('block_duplicate_exercise'),
    );
  });

  test(
    'item validation covers canonical IDs, equipment, sets, reps, RPE, rest, load',
    () {
      void expectItem(WorkoutBlockItemDraft item, String code) {
        expect(
          () => validateWorkoutPlanDraft(
            _plan(
              blocks: [
                WorkoutBlockDraft(
                  type: WorkoutBlockType.straight,
                  rounds: null,
                  notes: null,
                  items: [item],
                ),
              ],
            ),
            _reference,
          ),
          _invariant(code),
        );
      }

      expectItem(_item(exerciseId: 'Invented'), 'plan_exercise_unknown');
      expectItem(
        _item(equipmentSubtypeId: 'dumbbell'),
        'plan_equipment_variant_invalid',
      );
      expectItem(_item(targetSets: 0), 'plan_target_sets_invalid');
      expectItem(_item(targetSets: 21), 'plan_target_sets_invalid');
      expectItem(_item(repsMin: null), 'plan_reps_range_incomplete');
      expectItem(_item(repsMin: 12, repsMax: 8), 'plan_reps_range_invalid');
      expectItem(_item(repsMin: -1, repsMax: 5), 'plan_reps_range_invalid');
      expectItem(
        _item(repsMin: null, repsMax: null, duration: 0),
        'plan_duration_invalid',
      );
      expectItem(
        _item(repsMin: null, repsMax: null, duration: null),
        'plan_target_required',
      );
      expectItem(_item(rest: -1), 'plan_rest_invalid');
      expectItem(_item(rpe: 0.5), 'plan_rpe_invalid');
      expectItem(_item(rpe: 10.5), 'plan_rpe_invalid');
      expectItem(_item(rpe: 8.25), 'plan_rpe_invalid');
      validateWorkoutPlanDraft(
        _plan(
          blocks: [
            WorkoutBlockDraft(
              type: WorkoutBlockType.straight,
              rounds: null,
              notes: null,
              items: [_item(rpe: 8.5)],
            ),
          ],
        ),
        _reference,
      );
    },
  );

  test('RPE accepts 1–10 in 0.5 increments and rejects non-finite values', () {
    validateWorkoutRpe(null, code: 'x', label: 'RPE');
    validateWorkoutRpe(1, code: 'x', label: 'RPE');
    validateWorkoutRpe(7.5, code: 'x', label: 'RPE');
    validateWorkoutRpe(10, code: 'x', label: 'RPE');
    expect(
      () => validateWorkoutRpe(0.9, code: 'rpe_bad', label: 'RPE'),
      _invariant('rpe_bad'),
    );
    expect(
      () => validateWorkoutRpe(double.nan, code: 'rpe_bad', label: 'RPE'),
      _invariant('rpe_bad'),
    );
  });

  test('load validation rejects invalid numeric combinations', () {
    expect(
      () => validateWorkoutLoad(
        const WorkoutLoad.external(value: -1, unit: WeightUnit.kg),
        code: 'load_bad',
      ),
      _invariant('load_bad'),
    );
    expect(
      () => validateWorkoutLoad(
        const WorkoutLoad.external(value: double.infinity, unit: WeightUnit.kg),
        code: 'load_bad',
      ),
      _invariant('load_bad'),
    );
    validateWorkoutLoad(const WorkoutLoad.bodyweight());
    validateWorkoutLoad(const WorkoutLoad.band());
    validateWorkoutLoad(const WorkoutLoad.none());
    validateWorkoutLoad(
      const WorkoutLoad.addedBodyweight(value: 0, unit: WeightUnit.lb),
    );
    validateWorkoutLoad(
      const WorkoutLoad.assisted(value: 5, unit: WeightUnit.kg),
    );
  });

  test('session and set draft validation', () {
    validateWorkoutSessionDraft(_session());
    expect(
      () => validateWorkoutSessionDraft(_session(durationMin: -1)),
      _invariant('session_duration_invalid'),
    );
    expect(
      () => validateWorkoutSessionDraft(_session(rpe: 7.25)),
      _invariant('session_rpe_invalid'),
    );

    validateWorkoutSetDraft(_set());
    validateWorkoutSetDraft(
      _set(reps: null, durationSeconds: 30, load: const WorkoutLoad.band()),
    );
    validateWorkoutSetDraft(_set(timingActiveMs: 60000));
    validateWorkoutSetDraft(_set(timingActiveMs: 0));
    validateWorkoutSetDraft(
      _set(
        reps: 2,
        timingActiveMs: 900,
        repTimings: const [
          WorkoutRepTimingDraft(repIndex: 0, activeMs: 500),
          WorkoutRepTimingDraft(repIndex: 1, activeMs: 300),
        ],
      ),
    );
    validateWorkoutSetDraft(
      _set(
        reps: 3,
        timingActiveMs: 900,
        repTimings: const [
          WorkoutRepTimingDraft(repIndex: 0, activeMs: 500),
          WorkoutRepTimingDraft(repIndex: 1, activeMs: 300),
        ],
      ),
    );
    validateWorkoutSetDraft(_set(incomplete: true));
    validateWorkoutSetDraft(
      _set(incomplete: true, timingActiveMs: null, repTimings: const []),
    );
    expect(
      () => validateWorkoutSetDraft(_set(exerciseId: '')),
      _invariant('set_exercise_required'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(sessionId: 0)),
      _invariant('set_session_required'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(setIndex: -1)),
      _invariant('set_index_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(roundIndex: -1)),
      _invariant('set_round_index_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(reps: -2)),
      _invariant('set_reps_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(reps: null)),
      _invariant('set_metric_required'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(reps: null, durationSeconds: -1)),
      _invariant('set_duration_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(rpe: 5.2)),
      _invariant('set_rpe_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(load: const WorkoutLoad.external(value: -5, unit: WeightUnit.kg)),
      ),
      _invariant('set_load_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(timingActiveMs: -1)),
      _invariant('set_timing_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(_set(incomplete: true, timingActiveMs: 12)),
      _invariant('set_timing_requires_completion'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          timingActiveMs: 500,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: -1, activeMs: 100),
          ],
        ),
      ),
      _invariant('set_rep_timing_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          timingActiveMs: 500,
          repTimings: const [WorkoutRepTimingDraft(repIndex: 0, activeMs: -1)],
        ),
      ),
      _invariant('set_rep_timing_invalid'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          incomplete: true,
          timingActiveMs: 500,
          repTimings: const [WorkoutRepTimingDraft(repIndex: 0, activeMs: 100)],
        ),
      ),
      _invariant('set_timing_requires_completion'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          incomplete: true,
          repTimings: const [WorkoutRepTimingDraft(repIndex: 0, activeMs: 100)],
        ),
      ),
      _invariant('set_rep_timing_requires_completion'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          repTimings: const [WorkoutRepTimingDraft(repIndex: 0, activeMs: 100)],
        ),
      ),
      _invariant('set_rep_timing_requires_timing'),
    );
    expect(
      () => validateWorkoutSetDraft(
        _set(
          timingActiveMs: 500,
          repTimings: const [
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 100),
            WorkoutRepTimingDraft(repIndex: 0, activeMs: 200),
          ],
        ),
      ),
      _invariant('set_rep_timing_duplicate'),
    );
  });

  test(
    'workout token/load mapping round-trips and rejects invalid stored tokens',
    () {
      for (final type in WorkoutBlockType.values) {
        expect(parseWorkoutBlockType(workoutBlockTypeToken(type)), type);
      }
      for (final mode in LoadMode.values) {
        expect(parseLoadMode(loadModeToken(mode)), mode);
      }
      for (final unit in WeightUnit.values) {
        expect(parseWeightUnit(weightUnitToken(unit)), unit);
      }
      for (final kind in WorkoutKind.values) {
        expect(parseWorkoutKind(workoutKindToken(kind)), kind);
      }
      for (final tier in EffortTier.values) {
        expect(parseEffortTier(effortTierToken(tier)), tier);
      }
      for (final origin in RecordOrigin.values) {
        expect(parseRecordOrigin(recordOriginToken(origin)), origin);
      }
      expect(workoutBlockTypeToken(WorkoutBlockType.superset), 'superset');
      expect(loadModeToken(LoadMode.addedBodyweight), 'added_bodyweight');
      expect(
        () => parseWorkoutBlockType('compound'),
        _invariant('invalid_stored_value'),
      );
      expect(() => parseLoadMode('oz'), _invariant('invalid_stored_value'));
      expect(
        () => loadFromColumns(mode: 'bodyweight', value: 5, unit: null),
        _invariant('invalid_stored_value'),
      );
      expect(
        () => loadFromColumns(mode: 'none', value: null, unit: 'kg'),
        _invariant('invalid_stored_value'),
      );

      const loads = [
        WorkoutLoad.external(value: 42.5, unit: WeightUnit.lb),
        WorkoutLoad.addedBodyweight(value: 10, unit: WeightUnit.kg),
        WorkoutLoad.assisted(value: 15, unit: WeightUnit.kg),
        WorkoutLoad.bodyweight(),
        WorkoutLoad.band(),
        WorkoutLoad.none(),
      ];
      for (final load in loads) {
        final columns = loadToColumns(load);
        final restored = loadFromColumns(
          mode: columns.mode,
          value: columns.value,
          unit: columns.unit,
        );
        expect(restored.mode, load.mode);
        expect(restored.value, load.value);
        expect(restored.unit, load.unit);
      }
    },
  );
}

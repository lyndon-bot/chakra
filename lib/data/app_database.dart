import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Local single-user profile. Targets are current values used by analytics and
/// the validation of future log entries.
class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get weightUnit => text().withDefault(const Constant('kg'))();
  IntColumn get heightCm => integer().nullable()();
  IntColumn get sleepTargetMin => integer().nullable()();
  IntColumn get sleepTargetMax => integer().nullable()();
  IntColumn get waterTargetCups => integer().nullable()();
  IntColumn get cupMl => integer().withDefault(const Constant(240))();

  /// IANA timezone or 'local' (device timezone). The v1.0 insight carries
  /// `timezone: local`; captured local dates remain authoritative.
  TextColumn get timeZone => text().withDefault(const Constant('local'))();
  BoolColumn get usageEventsOptIn =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    "CHECK (weight_unit IN ('kg','lb'))",
    'CHECK (sleep_target_min IS NULL OR sleep_target_max IS NULL OR sleep_target_min <= sleep_target_max)',
    'CHECK (water_target_cups IS NULL OR water_target_cups >= 0)',
    'CHECK (cup_ml > 0)',
    "CHECK (length(time_zone) > 0)",
  ];
}

/// Body weight is stored for local trend/range-band display only; it is never
/// treated as training load and is never shown as a decimal.
@TableIndex(name: 'idx_weight_logs_date', columns: {#localDate})
class WeightLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get localDate => text()();
  RealColumn get weightValue => real()();
  TextColumn get weightUnit => text().withDefault(const Constant('kg'))();

  /// Optional body-fat percentage (0-80). Self-entered; never a medical
  /// measurement or a prediction.
  RealColumn get bodyFatPct => real().nullable()();

  /// Optional self-rated muscle definition/density (1-5). This is a subjective
  /// local rating, not a scale or medical measurement.
  IntColumn get muscleDensityRating => integer().nullable()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (weight_value > 0)',
    "CHECK (weight_unit IN ('kg','lb'))",
    'CHECK (body_fat_pct IS NULL OR (body_fat_pct >= 0 AND body_fat_pct <= 80))',
    'CHECK (muscle_density_rating IS NULL OR (muscle_density_rating >= 1 AND muscle_density_rating <= 5))',
    "CHECK (origin IN ('manual','imported'))",
  ];
}

@TableIndex(name: 'idx_meal_logs_date', columns: {#localDate})
class MealLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mealType => text().nullable()();

  /// JSON array of the five approved color tokens. Validated by the domain.
  TextColumn get colorTagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get processingLevel => text().nullable()();
  RealColumn get wholeFoodRatio => real().nullable()();
  TextColumn get fiberRichness => text().nullable()();
  TextColumn get proteinSourceQuality => text().nullable()();
  TextColumn get waterContent => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get localDate => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    "CHECK (processing_level IS NULL OR processing_level IN ('whole','minimally_processed','ultra_processed'))",
    'CHECK (whole_food_ratio IS NULL OR (whole_food_ratio >= 0 AND whole_food_ratio <= 1))',
    "CHECK (fiber_richness IS NULL OR fiber_richness IN ('low','medium','high'))",
    "CHECK (protein_source_quality IS NULL OR protein_source_quality IN ('low','mixed','high'))",
    "CHECK (water_content IS NULL OR water_content IN ('low','medium','high'))",
    "CHECK (origin IN ('manual','imported'))",
  ];
}

@TableIndex(name: 'idx_sleep_logs_night', columns: {#localNightDate})
class SleepLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get sleepStart => dateTime()();
  DateTimeColumn get sleepEnd => dateTime()();

  /// The local wake date used by nightly analytics; crossing midnight stays
  /// one night.
  TextColumn get localNightDate => text()();
  IntColumn get durationMin => integer().nullable()();
  IntColumn get qualityScore => integer().nullable()();

  /// Optional user-reported recovery feeling, 1–5; null is unknown. This is a
  /// logging input to the D-08 recovery domain and is stored separately from
  /// the derived [recoveryScore].
  IntColumn get recoveryFeeling => integer().nullable()();
  RealColumn get recoveryScore => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (sleep_end > sleep_start)',
    'CHECK (duration_min IS NULL OR duration_min >= 0)',
    'CHECK (quality_score IS NULL OR (quality_score >= 1 AND quality_score <= 5))',
    'CHECK (recovery_feeling IS NULL OR (recovery_feeling >= 1 AND recovery_feeling <= 5))',
    'CHECK (recovery_score IS NULL OR (recovery_score >= 0 AND recovery_score <= 100))',
    "CHECK (origin IN ('manual','imported'))",
  ];
}

@TableIndex(name: 'idx_water_logs_date', columns: {#localDate})
class WaterLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cups => integer()();
  TextColumn get localDate => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (cups > 0)',
    "CHECK (origin IN ('manual','imported'))",
  ];
}

@TableIndex(name: 'idx_goals_active', columns: {#active, #goalType})
class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get goalType => text()();
  TextColumn get title => text().withDefault(const Constant(''))();

  /// Optional P1.10 metric ID or D-06 domain key binding the goal to a
  /// measurable target. Migrated v1 goals stay null until the goals domain
  /// validates and sets it.
  TextColumn get metricKey => text().nullable()();
  RealColumn get targetValue => real().nullable()();
  RealColumn get currentValue => real().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get period => text().nullable()();
  TextColumn get periodStart => text().nullable()();
  TextColumn get periodEnd => text().nullable()();

  /// D-08 goal recurrence and lifecycle. `active` remains a compatibility
  /// mirror of `status = 'active'` for the existing index/read paths.
  TextColumn get recurrence => text().withDefault(const Constant('once'))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get completedAt => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    "CHECK (goal_type IN ('habit','trend','balance'))",
    "CHECK (recurrence IN ('once','periodic'))",
    "CHECK (status IN ('active','completed','archived'))",
    'CHECK (completed_at IS NULL OR length(completed_at) = 10)',
    "CHECK ((active = 1 AND status = 'active') OR (active = 0 AND status IN ('completed','archived')))",
  ];
}

@TableIndex(name: 'idx_workout_plans_name', columns: {#name})
class WorkoutPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get dayOfWeek => integer().nullable()();
  IntColumn get targetFrequencyPerWeek => integer().nullable()();
  TextColumn get targetMuscleCoverageJson => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (day_of_week IS NULL OR (day_of_week >= 1 AND day_of_week <= 7))',
    'CHECK (target_frequency_per_week IS NULL OR target_frequency_per_week >= 0)',
  ];
}

@TableIndex(name: 'idx_workout_logs_date_kind', columns: {#localDate, #kind})
class WorkoutLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer().nullable().references(
    WorkoutPlans,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get kind => text()();
  TextColumn get localDate => text()();
  DateTimeColumn get startedAtUtc => dateTime().nullable()();
  IntColumn get durationMin => integer().nullable()();
  TextColumn get effortTier => text().nullable()();
  RealColumn get rpe => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    "CHECK (kind IN ('strength','cardio','mobility','other'))",
    'CHECK (duration_min IS NULL OR duration_min >= 0)',
    "CHECK (effort_tier IS NULL OR effort_tier IN ('light','steady','hard'))",
    'CHECK (rpe IS NULL OR (rpe >= 1 AND rpe <= 10))',
    "CHECK (origin IN ('manual','imported'))",
  ];
}

@TableIndex(
  name: 'idx_workout_blocks_plan_order',
  columns: {#planId, #orderIndex},
)
class WorkoutBlocks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId =>
      integer().references(WorkoutPlans, #id, onDelete: KeyAction.cascade)();
  TextColumn get blockType => text()();
  IntColumn get orderIndex => integer()();
  IntColumn get rounds => integer().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {planId, orderIndex},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK (block_type IN ('straight','superset','circuit'))",
    'CHECK ((block_type = \'straight\' AND rounds IS NULL) OR (block_type <> \'straight\' AND rounds IS NOT NULL AND rounds > 0))',
    'CHECK (order_index >= 0)',
  ];
}

@TableIndex(
  name: 'idx_workout_items_block_order',
  columns: {#blockId, #orderIndex},
)
class WorkoutBlockItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get blockId =>
      integer().references(WorkoutBlocks, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.restrict)();
  TextColumn get equipmentSubtypeId => text().nullable().references(
    EquipmentSubtypes,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get orderIndex => integer()();
  IntColumn get targetSets => integer()();
  IntColumn get targetRepsMin => integer().nullable()();
  IntColumn get targetRepsMax => integer().nullable()();
  IntColumn get targetDurationSeconds => integer().nullable()();
  TextColumn get targetLoadMode => text().withDefault(const Constant('none'))();
  RealColumn get targetLoadValue => real().nullable()();
  TextColumn get targetLoadUnit => text().nullable()();
  RealColumn get targetRpe => real().nullable()();
  IntColumn get restSeconds => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {blockId, orderIndex},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (order_index >= 0)',
    'CHECK (target_sets >= 1 AND target_sets <= 20)',
    'CHECK ((target_reps_min IS NULL) = (target_reps_max IS NULL))',
    'CHECK (target_reps_min IS NULL OR (target_reps_min >= 0 AND target_reps_max >= target_reps_min))',
    'CHECK (target_duration_seconds IS NULL OR target_duration_seconds > 0)',
    'CHECK (target_reps_min IS NOT NULL OR target_duration_seconds IS NOT NULL)',
    "CHECK (target_load_mode IN ('external','added_bodyweight','assisted','bodyweight','band','none'))",
    "CHECK ((target_load_mode IN ('external','added_bodyweight','assisted') AND target_load_value IS NOT NULL AND target_load_value >= 0 AND target_load_unit IN ('kg','lb')) OR (target_load_mode IN ('bodyweight','band','none') AND target_load_value IS NULL AND target_load_unit IS NULL))",
    'CHECK (target_rpe IS NULL OR (target_rpe >= 1 AND target_rpe <= 10))',
    'CHECK (rest_seconds IS NULL OR rest_seconds >= 0)',
  ];
}

@TableIndex(
  name: 'idx_set_logs_workout_completed',
  columns: {#workoutLogId, #completedAt},
)
@TableIndex(name: 'idx_set_logs_exercise', columns: {#exerciseId})
@TableIndex(name: 'idx_set_logs_date', columns: {#localDate})
class WorkoutSetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutLogId =>
      integer().references(WorkoutLogs, #id, onDelete: KeyAction.cascade)();
  IntColumn get blockItemId => integer().nullable().references(
    WorkoutBlockItems,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get roundIndex => integer().nullable()();

  /// Every completed set resolves directly to one canonical exercise. Planned
  /// sets also carry this value so ad-hoc logs and analytics use the same path.
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.restrict)();
  IntColumn get setIndex => integer()();

  /// Captured at logging time, like the parent session. Set-local analytics
  /// queries use these rather than re-projecting UTC.
  TextColumn get localDate => text()();
  IntColumn get reps => integer().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get loadMode => text().withDefault(const Constant('none'))();
  RealColumn get loadValue => real().nullable()();
  TextColumn get loadUnit => text().nullable()();
  RealColumn get rpe => real().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Optional active set time in milliseconds (F-027, schema v5). `NULL`
  /// means untimed (Start set was not tapped, or a pre-v5/imported row);
  /// `0` is a recorded zero-duration timed set. Time while the app was not
  /// resumed is excluded. Never reuses `duration_seconds`.
  IntColumn get timingActiveMs => integer().nullable()();
  TextColumn get origin => text().withDefault(const Constant('manual'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (set_index >= 0)',
    'CHECK (round_index IS NULL OR round_index >= 0)',
    'CHECK (reps IS NULL OR reps >= 0)',
    'CHECK (duration_seconds IS NULL OR duration_seconds >= 0)',
    'CHECK (reps IS NOT NULL OR duration_seconds IS NOT NULL)',
    "CHECK (load_mode IN ('external','added_bodyweight','assisted','bodyweight','band','none'))",
    "CHECK ((load_mode IN ('external','added_bodyweight','assisted') AND load_value IS NOT NULL AND load_value >= 0 AND load_unit IN ('kg','lb')) OR (load_mode IN ('bodyweight','band','none') AND load_value IS NULL AND load_unit IS NULL))",
    'CHECK (rpe IS NULL OR (rpe >= 1 AND rpe <= 10))',
    'CHECK (timing_active_ms IS NULL OR timing_active_ms >= 0)',
    'CHECK (completed_at IS NOT NULL OR timing_active_ms IS NULL)',
    "CHECK (origin IN ('manual','imported'))",
    'CHECK (length(local_date) = 10)',
  ];
}

/// Optional per-rep active intervals for a completed set (F-027, schema v5).
///
/// Rows are written only when the new set's Mark rep taps match its saved rep
/// count; marks are between-mark active intervals, not tempo or sensors.
/// Deleting the set (or its session) cascades to these rows. The composite
/// unique constraint rejects duplicate rep indexes for a set.
class WorkoutRepTimings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get setLogId =>
      integer().references(WorkoutSetLogs, #id, onDelete: KeyAction.cascade)();
  IntColumn get repIndex => integer()();
  IntColumn get activeMs => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {setLogId, repIndex},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (rep_index >= 0)',
    'CHECK (active_ms >= 0)',
  ];
}

/// Per-entry provenance for owner-authorized journal imports.
///
/// Source exercise names, the journal's source muscle groups, and the current
/// canonical mapping are kept locally so the session UI can show affected body
/// parts and the owner can remap a source name without re-reading the file.
/// Rows are populated only from an explicit owner import.
@TableIndex(name: 'idx_owner_import_entries_name_key', columns: {#nameKey})
class OwnerImportEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutLogId =>
      integer().references(WorkoutLogs, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get sourceName => text()();
  TextColumn get nameKey => text()();
  TextColumn get groupsJson => text().withDefault(const Constant('[]'))();
  TextColumn get canonicalExerciseId => text().nullable()();
  TextColumn get mappingMethod => text()();
  IntColumn get reportedSets => integer().nullable()();
  IntColumn get reps => integer().nullable()();
  RealColumn get loadKg => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {workoutLogId, orderIndex},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (order_index >= 0)',
    "CHECK (mapping_method IN ('canonical_id','normalized_name','similarity','manual','unresolved'))",
    'CHECK (reported_sets IS NULL OR reported_sets >= 0)',
    'CHECK (reps IS NULL OR reps >= 0)',
    'CHECK (load_kg IS NULL OR load_kg >= 0)',
  ];
}

@TableIndex(name: 'idx_zen_transactions_date', columns: {#localDate})
class ZenTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  IntColumn get amount => integer()();
  TextColumn get sourceEventId => text().unique()();
  TextColumn get exerciseId => text().nullable()();
  TextColumn get exerciseName => text().nullable()();
  TextColumn get effort => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get localDate => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get balanceAfter => integer()();

  @override
  List<String> get customConstraints => [
    "CHECK (kind IN ('workout','meal_colors','sleep_target','hydration_target','weekly_attendance','blind_spot_free_week','retroactive_log','philosophy_card','decoration','spend'))",
    'CHECK (amount <> 0)',
    "CHECK (effort IS NULL OR effort IN ('light','steady','hard'))",
    'CHECK (balance_after >= 0)',
  ];
}

@TableIndex(name: 'idx_milestones_triggered', columns: {#triggeredAt})
class Milestones extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get milestoneKey => text().unique().named('key')();
  DateTimeColumn get triggeredAt => dateTime()();
  TextColumn get quoteId =>
      text().nullable().references(Quotes, #id, onDelete: KeyAction.setNull)();
  BoolColumn get seen => boolean().withDefault(const Constant(false))();
}

class Quotes extends Table {
  TextColumn get id => text()();
  TextColumn get source => text()();
  TextColumn get attribution => text().nullable()();
  TextColumn get tradition => text().nullable()();
  TextColumn get originalText => text().nullable()();
  TextColumn get originalLanguage => text().nullable()();
  TextColumn get textEn => text()();
  TextColumn get textEs => text().nullable()();
  TextColumn get commentaryEn => text()();
  TextColumn get commentaryEs => text().nullable()();
  TextColumn get license => text()();
  TextColumn get provenanceUrl => text().nullable()();
  TextColumn get translationStatus => text().nullable()();
  TextColumn get themesJson => text().nullable()();
  BoolColumn get unlocked => boolean().withDefault(const Constant(false))();
  IntColumn get unlockCost => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (unlock_cost >= 0)'];
}

class MonkeyState extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get stage => integer().nullable()();
  TextColumn get muscleProfileJson => text().nullable()();

  /// Draft/domain fields until D-06/D-08 finalize the avatar contract. Values
  /// are domain outputs, never re-derived by widgets or analytics.
  RealColumn get coatQuality => real().nullable()();
  RealColumn get postureScore => real().nullable()();
  RealColumn get auraLevel => real().nullable()();
  RealColumn get zenStability => real().nullable()();
  TextColumn get dimensionStateJson => text().nullable()();
  DateTimeColumn get lastComputedAt => dateTime().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (stage IS NULL OR (stage >= 1 AND stage <= 5))',
  ];
}

class MuscleGroups extends Table {
  TextColumn get id => text()();
  TextColumn get displayNameKey => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class MuscleRegions extends Table {
  TextColumn get id => text()();
  TextColumn get tissueType => text()();
  TextColumn get canonicalNameKey => text()();
  TextColumn get shortNameKey => text()();
  TextColumn get primaryGroupId =>
      text().references(MuscleGroups, #id, onDelete: KeyAction.restrict)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (tissue_type IN ('muscle','tendon'))",
  ];
}

@TableIndex(name: 'idx_group_memberships_region', columns: {#regionId})
class MuscleGroupMemberships extends Table {
  TextColumn get groupId =>
      text().references(MuscleGroups, #id, onDelete: KeyAction.cascade)();
  TextColumn get regionId =>
      text().references(MuscleRegions, #id, onDelete: KeyAction.cascade)();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
  IntColumn get membershipOrder => integer()();

  @override
  Set<Column> get primaryKey => {groupId, regionId};
}

class BodyAreas extends Table {
  TextColumn get id => text()();
  TextColumn get displayNameKey => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class MuscleGroupBodyAreas extends Table {
  TextColumn get groupId =>
      text().references(MuscleGroups, #id, onDelete: KeyAction.cascade)();
  TextColumn get bodyAreaId =>
      text().references(BodyAreas, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {groupId, bodyAreaId};
}

class EquipmentFamilies extends Table {
  TextColumn get id => text()();
  TextColumn get displayNameKey => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class EquipmentSubtypes extends Table {
  TextColumn get id => text()();
  TextColumn get familyId =>
      text().references(EquipmentFamilies, #id, onDelete: KeyAction.restrict)();
  TextColumn get displayNameKey => text()();
  TextColumn get iconKey => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_exercise_entries_name', columns: {#canonicalNameKey})
@TableIndex(name: 'idx_exercise_entries_class', columns: {#exerciseClass})
@TableIndex(name: 'idx_exercise_entries_category', columns: {#trainingCategory})
@TableIndex(
  name: 'idx_exercise_entries_equipment',
  columns: {#primaryEquipmentSubtypeId},
)
class ExerciseEntries extends Table {
  TextColumn get id => text()();
  TextColumn get sourceId => text().unique()();
  TextColumn get sourceName => text()();
  TextColumn get sourceRef => text()();
  TextColumn get canonicalNameKey => text()();
  TextColumn get exerciseClass => text()();
  TextColumn get trainingCategory => text()();
  TextColumn get movementPattern => text()();
  TextColumn get jointAction => text().nullable()();
  TextColumn get primaryEquipmentSubtypeId =>
      text().references(EquipmentSubtypes, #id, onDelete: KeyAction.restrict)();
  TextColumn get summaryKey => text()();
  TextColumn get techniqueSummaryKey => text()();
  TextColumn get reviewState => text()();
  TextColumn get lastReviewed => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (exercise_class IN ('compound','isolation','cardio','mobility','balance'))",
    "CHECK (training_category IN ('strength','stretching','plyometrics','cardio','powerlifting','strongman','olympic_weightlifting'))",
    "CHECK (movement_pattern IN ('squat','lunge','hinge','horizontal_push','vertical_push','horizontal_pull','vertical_pull','carry','rotation','anti_rotation','anti_extension','anti_lateral_flexion','locomotion','jump','throw','stretch','balance','joint_action','other'))",
    "CHECK (movement_pattern = 'joint_action' OR joint_action IS NULL)",
    "CHECK (movement_pattern <> 'joint_action' OR joint_action IS NOT NULL)",
    "CHECK (exercise_class <> 'isolation' OR movement_pattern = 'joint_action')",
    "CHECK (joint_action IS NULL OR joint_action IN ('shoulder_flexion','shoulder_extension','shoulder_abduction','shoulder_adduction','shoulder_horizontal_abduction','shoulder_horizontal_adduction','shoulder_external_rotation','shoulder_internal_rotation','scapular_elevation','scapular_depression','scapular_protraction','scapular_retraction','elbow_flexion','elbow_extension','forearm_pronation','forearm_supination','wrist_flexion','wrist_extension','grip','neck_flexion','neck_extension','neck_rotation','neck_lateral_flexion','trunk_flexion','trunk_extension','trunk_lateral_flexion','trunk_rotation','hip_flexion','hip_extension','hip_abduction','hip_adduction','hip_external_rotation','hip_internal_rotation','knee_flexion','knee_extension','ankle_dorsiflexion','ankle_plantarflexion','ankle_inversion','ankle_eversion','toe_flexion','toe_extension','other'))",
    "CHECK (review_state IN ('draft','reviewed','approved','deprecated'))",
    "CHECK (review_state NOT IN ('reviewed','approved') OR last_reviewed IS NOT NULL)",
    'CHECK (last_reviewed IS NULL OR length(last_reviewed) = 10)',
  ];
}

@TableIndex(name: 'idx_exercise_contributions_region', columns: {#regionId})
class ExerciseMuscleContributions extends Table {
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get regionId =>
      text().references(MuscleRegions, #id, onDelete: KeyAction.cascade)();
  RealColumn get contribution => real()();

  @override
  Set<Column> get primaryKey => {exerciseId, regionId};

  @override
  List<String> get customConstraints => [
    'CHECK (contribution IN (0.3, 0.6, 1.0))',
  ];
}

@TableIndex.sql(
  'CREATE UNIQUE INDEX uq_exercise_variants_primary ON exercise_equipment_variants (exercise_id) WHERE is_primary = 1',
)
class ExerciseEquipmentVariants extends Table {
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get equipmentSubtypeId =>
      text().references(EquipmentSubtypes, #id, onDelete: KeyAction.cascade)();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
  TextColumn get sourceLabel => text().nullable()();

  @override
  Set<Column> get primaryKey => {exerciseId, equipmentSubtypeId};
}

@TableIndex(name: 'idx_exercise_body_areas_area', columns: {#bodyAreaId})
class ExerciseBodyAreas extends Table {
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get bodyAreaId =>
      text().references(BodyAreas, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {exerciseId, bodyAreaId};
}

class ExerciseSourceTokens extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get exerciseId =>
      text().references(ExerciseEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get sourceToken => text()();
  RealColumn get sourceTokenWeight => real().nullable()();
  IntColumn get ordinal => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {exerciseId, ordinal},
  ];
}

@TableIndex(
  name: 'idx_wiki_claims_subject',
  columns: {#subjectKind, #subjectId},
)
class WikiClaims extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get subjectKind => text()();
  TextColumn get subjectId => text()();
  TextColumn get claimType => text()();
  TextColumn get claimTextKey => text()();
  TextColumn get evidenceGrade => text()();
  TextColumn get caveatKey => text().nullable()();
  TextColumn get reviewState => text()();
  TextColumn get lastReviewed => text().nullable()();

  @override
  List<String> get customConstraints => [
    "CHECK (subject_kind IN ('exercise','muscle_region','muscle_group','equipment_family','equipment_subtype','glossary_term','workout_structure'))",
    "CHECK (claim_type IN ('definition','anatomy_function','classification','muscle_target','technique','equipment','training_effect','safety_consideration'))",
    "CHECK (evidence_grade IN ('E1','E2','E3','E4'))",
    "CHECK (review_state IN ('draft','reviewed','approved','deprecated'))",
    "CHECK (review_state NOT IN ('reviewed','approved') OR last_reviewed IS NOT NULL)",
    'CHECK (last_reviewed IS NULL OR length(last_reviewed) = 10)',
  ];
}

@TableIndex(name: 'idx_wiki_citations_year', columns: {#year})
class WikiCitations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get authorsOrOrg => text()();
  IntColumn get year => integer()();
  TextColumn get venue => text()();
  TextColumn get doiOrPmid => text().nullable()();
  TextColumn get url => text().nullable()();
  TextColumn get sourceKind => text()();
  TextColumn get language => text()();
  TextColumn get takeawayKey => text()();
  TextColumn get lastVerified => text()();
  TextColumn get reviewState => text()();

  @override
  List<String> get customConstraints => [
    "CHECK (source_kind IN ('journal','institutional_education','reference_work'))",
    'CHECK (length(last_verified) = 10)',
    "CHECK (review_state IN ('draft','reviewed','approved','deprecated'))",
  ];
}

@TableIndex(name: 'idx_claim_citations_citation', columns: {#citationId})
class WikiClaimCitations extends Table {
  IntColumn get claimId =>
      integer().references(WikiClaims, #id, onDelete: KeyAction.cascade)();
  IntColumn get citationId =>
      integer().references(WikiCitations, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {claimId, citationId};
}

class WikiTerms extends Table {
  TextColumn get id => text()();
  TextColumn get termType => text()();
  TextColumn get labelKey => text()();
  TextColumn get summaryKey => text()();
  TextColumn get reviewState => text()();
  TextColumn get lastReviewed => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (review_state IN ('draft','reviewed','approved','deprecated'))",
  ];
}

@TableIndex(
  name: 'idx_term_aliases_lookup',
  columns: {#locale, #normalizedAlias},
)
class WikiTermAliases extends Table {
  TextColumn get termId =>
      text().references(WikiTerms, #id, onDelete: KeyAction.cascade)();
  TextColumn get locale => text()();
  TextColumn get alias => text()();
  TextColumn get normalizedAlias => text()();
  BoolColumn get hotlinkEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {termId, locale, alias};

  @override
  List<Set<Column>> get uniqueKeys => [
    {locale, normalizedAlias},
  ];
}

class LocalizedText extends Table {
  TextColumn get key => text()();
  TextColumn get locale => text()();
  TextColumn get valueText => text().named('text')();
  TextColumn get reviewState => text()();
  TextColumn get lastReviewed => text().nullable()();

  @override
  Set<Column> get primaryKey => {key, locale};

  @override
  List<String> get customConstraints => [
    "CHECK (review_state IN ('draft','reviewed','approved','deprecated'))",
    "CHECK (review_state NOT IN ('reviewed','approved') OR last_reviewed IS NOT NULL)",
    'CHECK (last_reviewed IS NULL OR length(last_reviewed) = 10)',
  ];
}

@TableIndex(name: 'idx_usage_events_date', columns: {#localDate})
class UsageEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get eventType =>
      text().withDefault(const Constant('screen_view'))();
  TextColumn get screenId => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get localDate => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    "CHECK (event_type IN ('screen_view'))",
    'CHECK (length(screen_id) > 0)',
    'CHECK (length(local_date) = 10)',
  ];
}

@DriftDatabase(
  include: {'ledger_triggers.drift'},
  tables: [
    UserProfiles,
    WeightLogs,
    MealLogs,
    SleepLogs,
    WaterLogs,
    Goals,
    WorkoutPlans,
    WorkoutLogs,
    WorkoutBlocks,
    WorkoutBlockItems,
    WorkoutSetLogs,
    WorkoutRepTimings,
    OwnerImportEntries,
    ZenTransactions,
    Milestones,
    Quotes,
    MonkeyState,
    MuscleGroups,
    MuscleRegions,
    MuscleGroupMemberships,
    BodyAreas,
    MuscleGroupBodyAreas,
    EquipmentFamilies,
    EquipmentSubtypes,
    ExerciseEntries,
    ExerciseMuscleContributions,
    ExerciseEquipmentVariants,
    ExerciseBodyAreas,
    ExerciseSourceTokens,
    WikiClaims,
    WikiCitations,
    WikiClaimCitations,
    WikiTerms,
    WikiTermAliases,
    LocalizedText,
    UsageEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the production local database in the app-support directory. The
  /// review entrypoints continue to use their JSON review stores until P2.
  factory AppDatabase.open() => AppDatabase(_openProductionDatabase());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        // Ordered, explicit schema migrations. Each `from < N` step upgrades
        // to schema N; any transition without a registered step fails fast.
        if (from < 1 || from > to || to > schemaVersion) {
          throw StateError('No migration registered for schema $from -> $to.');
        }
        var version = from;
        if (version < 2) {
          await _migrateV1ToV2(m);
          version = 2;
        }
        if (version < 3) {
          await _migrateV2ToV3(m);
          version = 3;
        }
        if (version < 4) {
          await _migrateV3ToV4(m);
          version = 4;
        }
        if (version < 5) {
          await _migrateV4ToV5(m);
          version = 5;
        }
        if (version != to) {
          throw StateError('No migration registered for schema $from -> $to.');
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        await customStatement('PRAGMA recursive_triggers = ON');
      },
    );
  }

  /// Schema v1 -> v2 (P1.9 accepted migrations).
  ///
  /// Rebuilds only `sleep_logs` and `goals` with Drift's SQLite table-rebuild
  /// path so the new columns and CHECK constraints apply to existing rows.
  /// The ledger triggers are untouched and remain in place.
  Future<void> _migrateV1ToV2(Migrator m) async {
    // recovery_score is a D-08 domain cache. v1 had no range check, so clear
    // out-of-range cached values before adding the 0..100 CHECK; an invalid
    // cache is unknown and must be recomputed by the recovery domain.
    await customStatement(
      'UPDATE sleep_logs SET recovery_score = NULL '
      'WHERE recovery_score IS NOT NULL '
      'AND (recovery_score < 0 OR recovery_score > 100)',
    );
    await m.alterTable(
      // Drift's SQLite table-rebuild helper is experimental in drift 2.31.
      // ignore: experimental_member_use
      TableMigration(sleepLogs, newColumns: [sleepLogs.recoveryFeeling]),
    );

    // v1 `active = 0` rows are inactive goals with no completion timestamp;
    // migrate them to `archived` so the active/status mirror CHECK holds.
    // New columns keep their schema defaults (`once`, `active`, nulls).
    await m.alterTable(
      // Drift's SQLite table-rebuild helper is experimental in drift 2.31.
      // ignore: experimental_member_use
      TableMigration(
        goals,
        newColumns: [
          goals.metricKey,
          goals.recurrence,
          goals.status,
          goals.completedAt,
        ],
        columnTransformer: {
          goals.status: const CustomExpression<String>(
            "CASE WHEN active = 1 THEN 'active' ELSE 'archived' END",
          ),
        },
      ),
    );
  }

  /// Schema v2 -> v3: add per-entry owner-import provenance. Existing tables
  /// and ledger triggers are untouched; imported sessions can be populated by
  /// re-running the owner import.
  Future<void> _migrateV2ToV3(Migrator m) async {
    await m.createTable(ownerImportEntries);
    await m.createIndex(idxOwnerImportEntriesNameKey);
  }

  /// Schema v3 -> v4: add optional body-fat and self-rated muscle-density
  /// columns to the existing local weight trend table. Existing weight rows
  /// keep their values and the new fields start NULL (unknown).
  Future<void> _migrateV3ToV4(Migrator m) async {
    await m.alterTable(
      // Drift's SQLite table-rebuild helper is experimental in drift 2.31.
      // ignore: experimental_member_use
      TableMigration(
        weightLogs,
        newColumns: [weightLogs.bodyFatPct, weightLogs.muscleDensityRating],
      ),
    );
  }

  /// Schema v4 -> v5 (F-027): add optional active set timing (`timing_active_ms`)
  /// to `workout_set_logs` and create `workout_rep_timings` for optional
  /// per-rep mark intervals. Existing rows keep every value and timing starts
  /// NULL (no backfill); pre-v5 manual and imported rows remain untimed. The
  /// table rebuild applies the >= 0 and completed-only CHECK constraints, and
  /// the new rep table carries its own non-negative and composite unique
  /// constraints with a cascading set FK.
  Future<void> _migrateV4ToV5(Migrator m) async {
    await m.alterTable(
      // Drift's SQLite table-rebuild helper is experimental in drift 2.31.
      // ignore: experimental_member_use
      TableMigration(
        workoutSetLogs,
        newColumns: [workoutSetLogs.timingActiveMs],
      ),
    );
    await m.createTable(workoutRepTimings);
  }
}

LazyDatabase _openProductionDatabase() {
  return LazyDatabase(() async {
    final directory = await getApplicationSupportDirectory();
    final file = File('${directory.path}/zen_monkey.sqlite');
    return NativeDatabase.createInBackground(file);
  });
}

import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';

/// Synthetic profile fixture with optional positive targets.
UserProfile economyProfile({
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
}) {
  final timestamp = DateTime.utc(2026, 12, 30, 12);
  return UserProfile(
    id: 1,
    name: 'River',
    weightUnit: WeightUnit.kg,
    heightCm: null,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
    cupMl: 240,
    timeZone: 'local',
    usageEventsOptIn: false,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
  );
}

/// Synthetic workout session fixture.
WorkoutSession economySession({
  required int id,
  required LocalDate localDate,
  EffortTier? effortTier = EffortTier.steady,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  final timestamp = DateTime.utc(
    localDate.year,
    localDate.month,
    localDate.day,
    18,
  );
  return WorkoutSession(
    id: id,
    planId: null,
    kind: WorkoutKind.strength,
    localDate: localDate,
    startedAtUtc: timestamp,
    durationMin: 30,
    effortTier: effortTier,
    rpe: 7,
    notes: null,
    origin: origin,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
  );
}

/// Synthetic completed (or incomplete) workout set fixture.
WorkoutSet economySet({
  required int id,
  required int sessionId,
  required String exerciseId,
  required LocalDate localDate,
  bool completed = true,
  DateTime? completedAtUtc,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  final timestamp = DateTime.utc(
    localDate.year,
    localDate.month,
    localDate.day,
    17,
  );
  final completedAt = completed ? (completedAtUtc ?? timestamp) : null;
  return WorkoutSet(
    id: id,
    workoutLogId: sessionId,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: 0,
    localDate: localDate,
    reps: 10,
    durationSeconds: null,
    load: const WorkoutLoad.bodyweight(),
    rpe: null,
    completedAtUtc: completedAt,
    origin: origin,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
  );
}

/// Builds a session detail from a session and sets.
WorkoutSessionDetail economyDetail({
  required WorkoutSession session,
  List<WorkoutSet> sets = const [],
}) {
  return WorkoutSessionDetail(session: session, sets: sets);
}

/// Synthetic sleep log fixture.
SleepLog economySleepLog({
  required LocalDate night,
  int? durationMin,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? sleepStartUtc,
  DateTime? sleepEndUtc,
  DateTime? occurredAtUtc,
}) {
  final start =
      sleepStartUtc ?? DateTime.utc(night.year, night.month, night.day - 1, 23);
  final end =
      sleepEndUtc ?? DateTime.utc(night.year, night.month, night.day, 7);
  return SleepLog(
    id: 1,
    sleepStartUtc: start,
    sleepEndUtc: end,
    localNightDate: night,
    durationMin: durationMin,
    qualityScore: null,
    recoveryFeeling: null,
    recoveryScore: null,
    notes: null,
    origin: origin,
    occurredAtUtc: occurredAtUtc ?? end,
    createdAtUtc: end,
    updatedAtUtc: end,
  );
}

/// Synthetic water log fixture.
WaterLog economyWaterLog({
  required int id,
  required int cups,
  required LocalDate date,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? occurredAtUtc,
}) {
  final occurred =
      occurredAtUtc ?? DateTime.utc(date.year, date.month, date.day, 12);
  return WaterLog(
    id: id,
    cups: cups,
    localDate: date,
    occurredAtUtc: occurred,
    origin: origin,
    createdAtUtc: occurred,
    updatedAtUtc: occurred,
  );
}

/// Synthetic meal log fixture.
MealLog economyMealLog({
  required int id,
  required Set<MealColor> colors,
  required LocalDate date,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? occurredAtUtc,
}) {
  final occurred =
      occurredAtUtc ?? DateTime.utc(date.year, date.month, date.day, 12);
  return MealLog(
    id: id,
    mealType: null,
    colors: colors,
    processingLevel: null,
    wholeFoodRatio: null,
    fiberRichness: null,
    proteinSourceQuality: null,
    waterContent: null,
    notes: null,
    localDate: date,
    occurredAtUtc: occurred,
    origin: origin,
    createdAtUtc: occurred,
    updatedAtUtc: occurred,
  );
}

/// Minimal in-memory workout-session repository for economy tests.
///
/// Only the read methods used by the economy service/observer are populated;
/// write methods are out of scope for these tests.
final class FakeWorkoutSessionRepository implements WorkoutSessionRepository {
  /// Session details served by the fake, keyed by session ID.
  final Map<int, WorkoutSessionDetail> details = {};

  /// Replaces the fake's session details.
  void setDetails(Iterable<WorkoutSessionDetail> values) {
    details
      ..clear()
      ..addEntries(values.map((detail) => MapEntry(detail.session.id, detail)));
  }

  @override
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  }) {
    final sessions = <WorkoutSession>[];
    for (final detail in details.values) {
      final session = detail.session;
      if (!dateRange.contains(session.localDate)) continue;
      if (kind != null && session.kind != kind) continue;
      sessions.add(session);
    }
    sessions.sort((a, b) {
      final byDate = a.localDate.compareTo(b.localDate);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    return Stream.value(sessions);
  }

  @override
  Stream<WorkoutSessionDetail?> watchSession(int sessionId) =>
      Stream.value(details[sessionId]);

  @override
  Future<WorkoutSessionDetail?> readSession(int sessionId) async =>
      details[sessionId];

  @override
  Future<WorkoutSet?> latestCompletedSetForExercise({
    required String exerciseId,
    LoadMode? preferredLoadMode,
    int? excludeSessionId,
  }) async => null;

  @override
  Future<List<RecentCompletedExercise>> recentCompletedExercises({
    int limit = 3,
    int? excludeSessionId,
  }) async => const [];

  @override
  Future<int> recordSession(WorkoutSessionDraft draft) =>
      throw UnimplementedError('fake workout session repository');

  @override
  Future<void> updateSession(int sessionId, WorkoutSessionDraft draft) =>
      throw UnimplementedError('fake workout session repository');

  @override
  Future<void> deleteSession(int sessionId) =>
      throw UnimplementedError('fake workout session repository');

  @override
  Future<int> logSet(WorkoutSetDraft draft) =>
      throw UnimplementedError('fake workout session repository');

  @override
  Future<void> updateSet(int setId, WorkoutSetDraft draft) =>
      throw UnimplementedError('fake workout session repository');

  @override
  Future<void> markSetCompleted(
    int setId, {
    required DateTime completedAtUtc,
  }) => throw UnimplementedError('fake workout session repository');

  @override
  Future<void> deleteSet(int setId) =>
      throw UnimplementedError('fake workout session repository');
}

/// Minimal read-only taxonomy repository for blind-spot tests.
final class FakeExerciseTaxonomyRepository
    implements ExerciseTaxonomyRepository {
  /// Creates the fake with a canonical catalog and exercise mappings.
  FakeExerciseTaxonomyRepository({
    required this.catalog,
    required this.mappings,
  });

  /// Canonical 24-group catalog.
  final TaxonomyCatalog catalog;

  /// Exercise ID to canonical mapping.
  final Map<String, ExerciseTaxonomyMapping> mappings;

  /// Number of catalog reads for idempotency/caching assertions.
  int catalogReads = 0;

  @override
  Future<TaxonomyCatalog> readCatalog({required String locale}) async {
    catalogReads++;
    return catalog;
  }

  @override
  Future<ExerciseTaxonomyMapping?> readExerciseMapping(
    String exerciseId,
  ) async => mappings[exerciseId];
}

/// Builds a synthetic 24-group canonical catalog.
TaxonomyCatalog fakeTaxonomyCatalog() {
  final groups = <MuscleGroup>[
    for (var index = 1; index <= 24; index++)
      MuscleGroup(
        id: 'group_$index',
        displayName: LocalizedValue(
          key: 'group.$index',
          text: 'Group $index',
          locale: 'en',
          usedFallback: false,
        ),
        sortOrder: index,
      ),
  ];
  return TaxonomyCatalog(
    muscleGroups: groups,
    muscleRegions: const [],
    regionIdsByGroupId: const {},
    bodyAreas: const [],
    bodyAreaIdsByGroupId: const {},
    equipmentFamilies: const [],
    equipmentSubtypes: const [],
  );
}

/// Builds a canonical mapping with optional supporting groups.
ExerciseTaxonomyMapping fakeExerciseMapping(
  String exerciseId, {
  Iterable<String> targetGroupIds = const [],
  Iterable<String> supportingGroupIds = const [],
}) {
  return ExerciseTaxonomyMapping(
    exerciseId: exerciseId,
    regionContributions: const [],
    targetGroupIds: targetGroupIds.toSet(),
    supportingGroupIds: supportingGroupIds.toSet(),
    bodyAreaIds: const {},
  );
}

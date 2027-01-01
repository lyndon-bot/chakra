/// Read-only analytics source and provenance contract for P2.10.
///
/// This interface exposes source rows, stable IDs, captured local dates,
/// origin, and provenance hooks. It deliberately does not define metric
/// formulas, windows/baselines, coverage gates, or insight selection; P2.10's
/// analytics engine owns those. Domain outputs (D-07 scoreboard/streak,
/// D-06/D-08 avatar/recovery/goal state) are consumed from their domain/
/// repository read models, never recomputed here.
library;

import 'economy_repository.dart';
import 'goal_repository.dart';
import 'local_day.dart';
import 'meal_repository.dart';
import 'repository_types.dart';
import 'workout_types.dart';

/// Action/context row types used by analytics provenance.
enum AnalyticsRefType {
  workoutSession,
  workoutSet,
  meal,
  sleep,
  water,
  goal,
  zenTransaction,
  usageEvent,
}

/// Stable reference to one contributing source row.
final class AnalyticsSourceRef {
  /// Creates a source reference.
  const AnalyticsSourceRef({required this.type, required this.sourceId});

  /// Row type.
  final AnalyticsRefType type;

  /// Stable local row ID.
  final int sourceId;

  @override
  bool operator ==(Object other) =>
      other is AnalyticsSourceRef &&
      other.type == type &&
      other.sourceId == sourceId;

  @override
  int get hashCode => Object.hash(type, sourceId);
}

/// Analytics source row for `workout_logs` (notes intentionally omitted).
final class AnalyticsWorkoutSessionRow {
  /// Creates a workout-session source row.
  const AnalyticsWorkoutSessionRow({
    required this.id,
    required this.planId,
    required this.kind,
    required this.localDate,
    required this.startedAtUtc,
    required this.durationMin,
    required this.effortTier,
    required this.rpe,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// Optional plan ID.
  final int? planId;

  /// Session kind.
  final WorkoutKind kind;

  /// Captured local date.
  final LocalDate localDate;

  /// Optional UTC start.
  final DateTime? startedAtUtc;

  /// Optional duration in minutes.
  final int? durationMin;

  /// Optional effort tag.
  final EffortTier? effortTier;

  /// Optional RPE.
  final double? rpe;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for `workout_set_logs` (notes do not exist).
final class AnalyticsWorkoutSetRow {
  /// Creates a workout-set source row.
  const AnalyticsWorkoutSetRow({
    required this.id,
    required this.workoutLogId,
    required this.blockItemId,
    required this.roundIndex,
    required this.exerciseId,
    required this.setIndex,
    required this.localDate,
    required this.reps,
    required this.durationSeconds,
    required this.load,
    required this.rpe,
    required this.completedAtUtc,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    this.startedAtUtc,
    this.activeSeconds,
  });

  /// Stable row ID.
  final int id;

  /// Owning session ID.
  final int workoutLogId;

  /// Optional block item ID.
  final int? blockItemId;

  /// Optional round index.
  final int? roundIndex;

  /// Required canonical exercise ID.
  final String exerciseId;

  /// Set index.
  final int setIndex;

  /// Captured local date.
  final LocalDate localDate;

  /// Optional reps.
  final int? reps;

  /// Optional duration in seconds.
  final int? durationSeconds;

  /// Actual load mode/value/unit.
  final WorkoutLoad load;

  /// Optional RPE.
  final double? rpe;

  /// UTC completion timestamp; analytics uses completed sets only.
  final DateTime? completedAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;

  /// Optional automatic set-timing start (UTC), read-only. Existing/imported
  /// rows may be null. No analytics metric consumes this field yet; it is
  /// exposed as source data only.
  final DateTime? startedAtUtc;

  /// Optional automatic active set time in whole seconds, read-only. Null for
  /// imported/existing rows without automatic timing. Per-rep averages are
  /// derived later and never stored.
  final int? activeSeconds;
}

/// Analytics source row for `meal_logs` (notes and raw content omitted).
final class AnalyticsMealRow {
  /// Creates a meal source row.
  const AnalyticsMealRow({
    required this.id,
    required this.mealType,
    required this.colors,
    required this.processingLevel,
    required this.wholeFoodRatio,
    required this.fiberRichness,
    required this.proteinSourceQuality,
    required this.waterContent,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// Optional meal type.
  final String? mealType;

  /// Approved distinct color tokens.
  final Set<MealColor> colors;

  /// Optional processing level.
  final ProcessingLevel? processingLevel;

  /// Optional whole-food ratio.
  final double? wholeFoodRatio;

  /// Optional fiber-richness rating.
  final MealQualityRating? fiberRichness;

  /// Optional protein-source-quality rating.
  final ProteinSourceQuality? proteinSourceQuality;

  /// Optional water-content rating.
  final MealQualityRating? waterContent;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for `sleep_logs` (notes omitted).
final class AnalyticsSleepRow {
  /// Creates a sleep source row.
  const AnalyticsSleepRow({
    required this.id,
    required this.sleepStartUtc,
    required this.sleepEndUtc,
    required this.localNightDate,
    required this.durationMin,
    required this.qualityScore,
    required this.recoveryFeeling,
    required this.recoveryScore,
    required this.origin,
    required this.occurredAtUtc,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// UTC sleep start.
  final DateTime sleepStartUtc;

  /// UTC sleep end.
  final DateTime sleepEndUtc;

  /// Local wake date (one night across midnight).
  final LocalDate localNightDate;

  /// Optional duration in minutes.
  final int? durationMin;

  /// Optional user quality 1–5.
  final int? qualityScore;

  /// Optional user recovery feeling 1–5; a recovery-domain input. Analytics
  /// consumes the derived recovery output and must not recompute it.
  final int? recoveryFeeling;

  /// Optional D-08 domain recovery output; consume, never recompute.
  final double? recoveryScore;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for `water_logs`.
final class AnalyticsWaterRow {
  /// Creates a water source row.
  const AnalyticsWaterRow({
    required this.id,
    required this.cups,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// Cups logged.
  final int cups;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for `goals`.
final class AnalyticsGoalRow {
  /// Creates a goal source row.
  const AnalyticsGoalRow({
    required this.id,
    required this.type,
    required this.metricKey,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.recurrence,
    required this.status,
    required this.completedAt,
    required this.active,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// Goal type.
  final GoalType type;

  /// Optional P1.10 metric ID or D-06 domain key.
  final String? metricKey;

  /// Optional target value.
  final double? targetValue;

  /// Optional current value from the goals domain.
  final double? currentValue;

  /// Optional unit.
  final String? unit;

  /// Optional period token.
  final String? period;

  /// Optional local period start.
  final LocalDate? periodStart;

  /// Optional local period end.
  final LocalDate? periodEnd;

  /// Whether the goal repeats across natural periods.
  final GoalRecurrence recurrence;

  /// Lifecycle state owned by the D-08 goals domain.
  final GoalStatus status;

  /// Optional local completion date.
  final LocalDate? completedAt;

  /// Compatibility mirror of `status == GoalStatus.active`.
  final bool active;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for `zen_transactions` (ledger note omitted).
final class AnalyticsLedgerRow {
  /// Creates a ledger source row.
  const AnalyticsLedgerRow({
    required this.id,
    required this.kind,
    required this.amount,
    required this.sourceEventId,
    required this.exerciseId,
    required this.exerciseName,
    required this.effort,
    required this.localDate,
    required this.createdAtUtc,
    required this.balanceAfter,
  });

  /// Stable row ID.
  final int id;

  /// Transaction kind.
  final ZenTransactionKind kind;

  /// Signed amount.
  final int amount;

  /// Idempotency/source-event key.
  final String sourceEventId;

  /// Optional exercise context.
  final String? exerciseId;

  /// Optional exercise-name context.
  final String? exerciseName;

  /// Optional effort context.
  final EffortTier? effort;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime createdAtUtc;

  /// Stored audit balance; not authoritative.
  final int balanceAfter;
}

/// Current profile/target snapshot for analytics (no name/height needed).
final class AnalyticsProfileSnapshot {
  /// Creates a profile snapshot.
  const AnalyticsProfileSnapshot({
    required this.id,
    required this.sleepTargetMin,
    required this.sleepTargetMax,
    required this.waterTargetCups,
    required this.cupMl,
    required this.weightUnit,
    required this.timeZone,
    required this.usageEventsOptIn,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable profile ID.
  final int id;

  /// Current sleep target minimum (minutes).
  final int? sleepTargetMin;

  /// Current sleep target maximum (minutes).
  final int? sleepTargetMax;

  /// Current daily water target (cups).
  final int? waterTargetCups;

  /// Millilitres per cup.
  final int cupMl;

  /// Weight unit (no body-weight metric uses it).
  final WeightUnit weightUnit;

  /// `'local'` or IANA timezone.
  final String timeZone;

  /// Current usage-event consent.
  final bool usageEventsOptIn;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC update timestamp.
  final DateTime updatedAtUtc;
}

/// Analytics source row for opt-in `usage_events` (context refs only).
final class AnalyticsUsageContextRow {
  /// Creates a usage context row.
  const AnalyticsUsageContextRow({
    required this.id,
    required this.screenId,
    required this.occurredAtUtc,
    required this.localDate,
    required this.createdAtUtc,
  });

  /// Stable row ID.
  final int id;

  /// Allowlisted screen ID.
  final String screenId;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;
}

/// Resolved provenance record for a still-present source row.
final class AnalyticsProvenanceRecord {
  /// Creates a provenance record.
  const AnalyticsProvenanceRecord({
    required this.ref,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
    required this.updatedAtUtc,
  });

  /// Source reference.
  final AnalyticsSourceRef ref;

  /// Captured local date of the source row.
  final LocalDate localDate;

  /// UTC event timestamp (or creation time for rows without a separate event).
  final DateTime occurredAtUtc;

  /// Origin when the source table carries one; null for domain tables.
  final RecordOrigin? origin;

  /// UTC update timestamp when present.
  final DateTime? updatedAtUtc;
}

/// Batch provenance resolution with missing/deleted references separated.
final class AnalyticsProvenanceBatch {
  /// Creates a provenance batch.
  const AnalyticsProvenanceBatch({
    required this.records,
    required this.missingRefs,
  });

  /// Resolved records for rows that still exist.
  final List<AnalyticsProvenanceRecord> records;

  /// References whose source rows no longer exist; insights must drop them.
  final List<AnalyticsSourceRef> missingRefs;
}

/// Tables whose changes invalidate derived analytics caches.
enum AnalyticsInvalidationTable {
  profile,
  workoutSession,
  workoutSet,
  meal,
  sleep,
  water,
  goal,
  zenTransaction,
  usageEvent,
  exerciseTaxonomy,
  avatarState,
}

/// Change operation that triggered an invalidation.
enum AnalyticsInvalidationKind { inserted, updated, deleted, purged }

/// Source-change hook for derived analytics/insight caches.
final class AnalyticsSourceInvalidation {
  /// Creates an invalidation event.
  const AnalyticsSourceInvalidation({
    required this.table,
    required this.kind,
    required this.sourceIds,
    required this.affectedRange,
    required this.observedAtUtc,
  });

  /// Changed source table/domain.
  final AnalyticsInvalidationTable table;

  /// Kind of change.
  final AnalyticsInvalidationKind kind;

  /// Specific changed row IDs; empty means a broad invalidation (for example
  /// profile target change, usage-event purge, or taxonomy refresh).
  final Set<int> sourceIds;

  /// Optional local-date range hint for window-scoped caches.
  final LocalDateRange? affectedRange;

  /// UTC time the invalidation was observed (from injectable time source).
  final DateTime observedAtUtc;
}

/// Read-only analytics source/provenance repository for P2.10.
///
/// Deliberately contains no metric formulas, coverage math, baseline windows,
/// or insight generation. It exposes raw action rows with stable IDs, local
/// dates, origin, and timestamps; source rows are authoritative. Notes and
/// personal content are omitted from analytics reads; body weight is not an
/// analytics source at all (no body-weight metric/display API).
///
/// Domain outputs are consumed through their own contracts:
/// - D-07 balance/streak/scoreboard via [EconomyRepository];
/// - D-06/D-08 avatar state via `AvatarStateRepository`;
/// - D-08 recovery score is already stored on sleep rows; goals via goal rows;
/// - canonical exercise→group mapping via `ExerciseTaxonomyRepository`;
/// - current profile targets via [readProfileSnapshot].
///
/// Usage context is returned only while opt-in is enabled; disabling/purging
/// removes rows and emits an invalidation. Source edits/deletes invalidate
/// caches and [resolveProvenance] reports deleted refs as missing.
abstract interface class AnalyticsSourceRepository {
  /// Reads workout sessions whose local date is in [range].
  Future<List<AnalyticsWorkoutSessionRow>> readWorkoutSessions({
    required LocalDateRange range,
  });

  /// Reads workout sets whose local date is in [range].
  ///
  /// Incomplete sets are excluded by default because P1.10 analytics uses
  /// completed sets only; callers may request them explicitly for other reads.
  Future<List<AnalyticsWorkoutSetRow>> readWorkoutSets({
    required LocalDateRange range,
    bool includeIncomplete = false,
  });

  /// Reads the earliest captured local date of any completed set belonging to
  /// a strength session, or `null` when no such set exists.
  ///
  /// This small read-only query supports the F-023 all-time month range
  /// without a schema change. It includes imported history and sets whose
  /// exercise mapping is unresolved; callers filter future dates against the
  /// shared local-day service.
  Future<LocalDate?> readEarliestCompletedStrengthSetLocalDate();

  /// Reads meals whose local date is in [range].
  Future<List<AnalyticsMealRow>> readMeals({required LocalDateRange range});

  /// Reads sleep nights whose local wake date is in [range].
  Future<List<AnalyticsSleepRow>> readSleepNights({
    required LocalDateRange range,
  });

  /// Reads water logs whose local date is in [range].
  Future<List<AnalyticsWaterRow>> readWaterLogs({
    required LocalDateRange range,
  });

  /// Reads goal rows, optionally restricted to active goals.
  Future<List<AnalyticsGoalRow>> readGoalRows({bool? activeOnly});

  /// Reads ledger rows whose local date is in [range].
  ///
  /// Balance-at-window-end is consumed from [EconomyRepository.readBalance]
  /// (the D-07 sum rule), not recomputed from these rows.
  Future<List<AnalyticsLedgerRow>> readLedgerEntries({
    required LocalDateRange range,
  });

  /// Reads the current profile/target snapshot, or `null` if not onboarded.
  Future<AnalyticsProfileSnapshot?> readProfileSnapshot();

  /// Reads opt-in local usage context in [range].
  ///
  /// Returns an empty list when consent is off; context refs are never health
  /// metric evidence.
  Future<List<AnalyticsUsageContextRow>> readUsageContext({
    required LocalDateRange range,
  });

  /// Resolves source refs for contributor views; deleted rows and usage-event
  /// refs while consent is off are reported as missing and must never be
  /// rendered as valid provenance.
  Future<AnalyticsProvenanceBatch> resolveProvenance(
    Iterable<AnalyticsSourceRef> refs,
  );

  /// Source edits/deletes/target changes/purges that invalidate caches.
  Stream<AnalyticsSourceInvalidation> get invalidations;
}

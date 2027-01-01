/// Workout session and completed-set logging contract.
///
/// Sessions and sets are explicit user actions. A completed set always resolves
/// to one canonical exercise (including ad-hoc sets), records reps and/or
/// duration, and carries a valid load mode/value/unit. A set for a planned
/// straight-block position carries no round; a set for a planned superset or
/// circuit position must carry a round index within the block rounds. The
/// repository never reconstructs actuals from plan targets, never converts load
/// to calories, and never awards coins/milestones/streaks; imported rows are
/// excluded from those effects by the domain.
library;

import 'local_day.dart';
import 'repository_types.dart';
import 'workout_types.dart';

/// A workout session row.
final class WorkoutSession {
  /// Creates a session read model.
  const WorkoutSession({
    required this.id,
    required this.planId,
    required this.kind,
    required this.localDate,
    required this.startedAtUtc,
    required this.durationMin,
    required this.effortTier,
    required this.rpe,
    required this.notes,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local session ID.
  final int id;

  /// Optional source plan ID; becomes null if the plan is deleted.
  final int? planId;

  /// Strength, cardio, mobility, or other.
  final WorkoutKind kind;

  /// Captured local date.
  final LocalDate localDate;

  /// Optional UTC start timestamp.
  final DateTime? startedAtUtc;

  /// Optional duration in minutes, non-negative.
  final int? durationMin;

  /// Optional D-07 effort tag; null is unknown, never invented.
  final EffortTier? effortTier;

  /// Optional RPE, 1–10 in 0.5 increments.
  final double? rpe;

  /// Optional user note.
  final String? notes;

  /// Manual or imported origin; imported sessions never earn rewards/streaks.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// An actual or planned set row linked to a session and canonical exercise.
final class WorkoutSet {
  /// Creates a set read model.
  const WorkoutSet({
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

  /// Stable local set ID.
  final int id;

  /// Owning session ID.
  final int workoutLogId;

  /// Optional block item for planned sets; null for ad-hoc sets.
  final int? blockItemId;

  /// Optional round index for superset/circuit positions.
  final int? roundIndex;

  /// Canonical exercise ID; required for every set.
  final String exerciseId;

  /// Zero-based set index within the session/block position.
  final int setIndex;

  /// Captured local date of the set.
  final LocalDate localDate;

  /// Optional reps, non-negative when present; reps or duration is required.
  final int? reps;

  /// Optional duration in seconds, non-negative.
  final int? durationSeconds;

  /// Actual load mode/value/unit.
  final WorkoutLoad load;

  /// Optional RPE, 1–10 in 0.5 increments.
  final double? rpe;

  /// UTC completion timestamp; `null` means not completed.
  final DateTime? completedAtUtc;

  /// Manual or imported origin; imported sets never earn rewards/streaks.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;

  /// Optional automatic set-timing start (UTC). Captured when the set editor
  /// opens for a new or incomplete set and persisted only for completed sets.
  /// Existing/imported rows may legitimately have no automatic timing.
  final DateTime? startedAtUtc;

  /// Optional automatic active set time in whole seconds, excluding time while
  /// the app was not resumed. It is `>= 0` when present and is persisted only
  /// together with [startedAtUtc] for completed sets. A per-rep average is
  /// derived later and never stored here.
  final int? activeSeconds;

  /// Whether this set counts as a completed actual set.
  bool get isCompleted => completedAtUtc != null;
}

/// A recently completed canonical exercise for the set editor's suggestions.
final class RecentCompletedExercise {
  /// Creates a recent-exercise read model.
  const RecentCompletedExercise({
    required this.exerciseId,
    required this.lastLocalDate,
    required this.lastCompletedAtUtc,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Captured local date of the most recent completed set.
  final LocalDate lastLocalDate;

  /// UTC completion timestamp of the most recent completed set.
  final DateTime lastCompletedAtUtc;
}

/// A session with its sets.
final class WorkoutSessionDetail {
  /// Creates a session detail.
  const WorkoutSessionDetail({required this.session, required this.sets});

  /// Session row.
  final WorkoutSession session;

  /// Sets belonging to the session in persisted display order (block item,
  /// round, set index).
  final List<WorkoutSet> sets;
}

/// Input for creating or replacing a session.
final class WorkoutSessionDraft {
  /// Creates a session draft.
  const WorkoutSessionDraft({
    required this.planId,
    required this.kind,
    required this.localDate,
    required this.startedAtUtc,
    required this.durationMin,
    required this.effortTier,
    required this.rpe,
    required this.notes,
    required this.origin,
  });

  /// Optional source plan ID.
  final int? planId;

  /// Strength, cardio, mobility, or other.
  final WorkoutKind kind;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// Optional UTC start timestamp.
  final DateTime? startedAtUtc;

  /// Optional duration in minutes, non-negative.
  final int? durationMin;

  /// Optional effort tag.
  final EffortTier? effortTier;

  /// Optional RPE, 1–10.
  final double? rpe;

  /// Optional notes.
  final String? notes;

  /// Manual or imported origin.
  final RecordOrigin origin;
}

/// Input for creating or replacing an actual/planned set.
final class WorkoutSetDraft {
  /// Creates a set draft.
  const WorkoutSetDraft({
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
    this.startedAtUtc,
    this.activeSeconds,
  });

  /// Owning session ID.
  final int workoutLogId;

  /// Optional planned block item; ad-hoc sets use null.
  final int? blockItemId;

  /// Optional round index.
  final int? roundIndex;

  /// Required canonical exercise ID.
  final String exerciseId;

  /// Zero-based set index, non-negative.
  final int setIndex;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// Optional reps, non-negative; reps or duration is required.
  final int? reps;

  /// Optional duration in seconds, non-negative.
  final int? durationSeconds;

  /// Actual load; body weight is never a set load.
  final WorkoutLoad load;

  /// Optional RPE.
  final double? rpe;

  /// UTC completion timestamp; null leaves the set incomplete.
  final DateTime? completedAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// Optional automatic set-timing start (UTC). New and incomplete set editor
  /// sessions capture this when opened; completed saves persist it with
  /// [activeSeconds]. Both fields are saved only when [completedAtUtc] is not
  /// null, and imported rows leave both null.
  final DateTime? startedAtUtc;

  /// Optional automatic active set time in whole seconds (`>= 0`), persisted
  /// only alongside [startedAtUtc] and only for completed sets. Reps remain a
  /// logged value; any per-rep average is derived later, never stored.
  final int? activeSeconds;
}

/// Workout session repository (aggregate root: `workout_logs` + sets).
///
/// Validation covers session kind/duration/effort/RPE, set reps-or-duration,
/// canonical exercise reference, load-mode/value/unit combinations, round/set
/// indexes, local dates, and origin. Imported rows are stored with
/// [RecordOrigin.imported] and excluded from D-07 reward/streak effects. The
/// repository never triggers rewards; the economy domain consumes explicit
/// events separately.
abstract interface class WorkoutSessionRepository {
  /// Watches sessions whose local date is inside [dateRange], optionally by kind.
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  });

  /// Watches one session with its sets.
  Stream<WorkoutSessionDetail?> watchSession(int sessionId);

  /// Reads one session with its sets.
  Future<WorkoutSessionDetail?> readSession(int sessionId);

  /// Reads the most recent completed set for [exerciseId], if any.
  ///
  /// Incomplete sets are always excluded. When [preferredLoadMode] is given,
  /// the latest completed set in that load mode is preferred; if none exists,
  /// the latest completed set for the exercise in any load mode is returned.
  /// Rows belonging to [excludeSessionId] are excluded so "last time" refers
  /// to a previous session. Imported completed rows are included and keep
  /// their [WorkoutSet.origin]. Ordering is deterministic: captured local date
  /// descending, completion timestamp descending, then set ID descending.
  Future<WorkoutSet?> latestCompletedSetForExercise({
    required String exerciseId,
    LoadMode? preferredLoadMode,
    int? excludeSessionId,
  });

  /// Reads up to [limit] distinct canonical exercises with completed sets,
  /// most recently completed first.
  ///
  /// Incomplete sets and rows belonging to [excludeSessionId] are excluded.
  /// Imported completed sets are included. Ordering uses the same
  /// deterministic recency rule as [latestCompletedSetForExercise].
  Future<List<RecentCompletedExercise>> recentCompletedExercises({
    int limit = 3,
    int? excludeSessionId,
  });

  /// Creates a session and returns its ID.
  Future<int> recordSession(WorkoutSessionDraft draft);

  /// Replaces a session's own fields (sets are managed separately).
  Future<void> updateSession(int sessionId, WorkoutSessionDraft draft);

  /// Deletes a session and its sets; analytics provenance becomes invalid.
  Future<void> deleteSession(int sessionId);

  /// Creates an actual/planned set for a session.
  Future<int> logSet(WorkoutSetDraft draft);

  /// Replaces a set's fields.
  Future<void> updateSet(int setId, WorkoutSetDraft draft);

  /// Marks a set completed at [completedAtUtc] (UTC).
  Future<void> markSetCompleted(int setId, {required DateTime completedAtUtc});

  /// Deletes a set; analytics provenance becomes invalid.
  Future<void> deleteSet(int setId);
}

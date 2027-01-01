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
    this.timingActiveMs,
    this.repTimings = const <WorkoutSetRepTiming>[],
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

  /// Optional active set time in milliseconds for a timed completed set.
  /// `null` means untimed (Start set was not tapped, or the set predates v5);
  /// `0` is a recorded zero-duration timed set. Time spent while the app was
  /// not resumed is excluded.
  final int? timingActiveMs;

  /// Optional rep-mark intervals for this set, ordered by [repIndex]. Only
  /// completed sets with matching marks can carry rows; empty for untimed or
  /// imported/pre-v5 sets. Rep intervals are between-mark active intervals,
  /// never a tempo or sensor inference.
  final List<WorkoutSetRepTiming> repTimings;

  /// Whether this set counts as a completed actual set.
  bool get isCompleted => completedAtUtc != null;
}

/// One persisted per-rep active interval for a completed set.
final class WorkoutSetRepTiming {
  /// Creates a rep timing row.
  const WorkoutSetRepTiming({
    required this.id,
    required this.setLogId,
    required this.repIndex,
    required this.activeMs,
  });

  /// Stable row ID.
  final int id;

  /// Owning completed set ID.
  final int setLogId;

  /// Zero-based rep index within the set.
  final int repIndex;

  /// Active milliseconds between the previous mark (or Start) and this mark.
  final int activeMs;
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
    this.timingActiveMs,
    this.repTimings = const <WorkoutRepTimingDraft>[],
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

  /// Optional active set time in milliseconds (`>= 0`) captured after an
  /// explicit Start set tap. `null` is untimed; `0` is a recorded zero value.
  /// Only completed new sets persist timing. Updates to existing sets never
  /// create or replace timing; changing a completed set to incomplete clears
  /// it.
  final int? timingActiveMs;

  /// Optional per-rep mark intervals captured after Start. The repository
  /// persists these rows only when the set is completed, [timingActiveMs] is
  /// present, [reps] is positive, and the mark count equals [reps]; otherwise
  /// all rep rows for the set are omitted while set timing is still saved.
  /// Marks are between-mark active intervals, not tempo.
  final List<WorkoutRepTimingDraft> repTimings;
}

/// Input for one optional rep-timing mark.
final class WorkoutRepTimingDraft {
  /// Creates a rep-timing input.
  const WorkoutRepTimingDraft({required this.repIndex, required this.activeMs});

  /// Zero-based rep index in tap order.
  final int repIndex;

  /// Active milliseconds since the previous mark (or Start).
  final int activeMs;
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
  ///
  /// For a completed new set, [WorkoutSetDraft.timingActiveMs] and the
  /// matching rep timings are persisted. Incomplete new sets persist neither.
  /// Rep rows are stored only when the mark count equals [reps] and `reps > 0`;
  /// a mismatch or missing reps keeps set timing and omits all rep rows.
  Future<int> logSet(WorkoutSetDraft draft);

  /// Replaces a set's fields.
  ///
  /// Automatic timing is never created or replaced by an update. An existing
  /// completed set keeps its stored [WorkoutSet.timingActiveMs]; stored rep
  /// rows survive only while the saved rep count still matches their count.
  /// Changing reps preserves timing but clears mismatched rep rows; changing
  /// the set to incomplete clears both. Existing incomplete sets stay untimed
  /// when completed by an edit.
  Future<void> updateSet(int setId, WorkoutSetDraft draft);

  /// Marks a set completed at [completedAtUtc] (UTC).
  Future<void> markSetCompleted(int setId, {required DateTime completedAtUtc});

  /// Deletes a set; analytics provenance becomes invalid.
  Future<void> deleteSet(int setId);
}

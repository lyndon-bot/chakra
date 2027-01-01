/// F-023 muscle-group training-volume decomposition of M-WRK-04.
///
/// This is a read-only decomposition of the approved analytics domain, not a
/// second metric engine: it consumes completed strength sets selected with the
/// same rules as M-WRK-03/M-WRK-04, uses the same load/volume helpers, and
/// reuses the shared records-coverage gate. It never mutates logs or invents a
/// body-weight, activation, muscle-size, recovery, or medical metric.
library;

import '../data/repositories/analytics_source_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/repository_types.dart';
import '../data/repositories/workout_types.dart';
import 'analytics_types.dart';
import 'analytics_windows.dart';
import 'metric_registry.dart';

/// Visible month-bucket count selected by the F-023 range control.
///
/// The selector changes how many calendar-month buckets are visible. It is
/// never a trailing multi-month aggregate; [all] starts at the earliest month
/// containing a completed strength set and has no all-time delta.
enum MuscleProgressRange { oneMonth, threeMonths, sixMonths, twelveMonths, all }

/// Stable range tokens and month counts.
extension MuscleProgressRangeInfo on MuscleProgressRange {
  /// Number of calendar-month buckets, or `null` for all-time.
  int? get monthCount => switch (this) {
    MuscleProgressRange.oneMonth => 1,
    MuscleProgressRange.threeMonths => 3,
    MuscleProgressRange.sixMonths => 6,
    MuscleProgressRange.twelveMonths => 12,
    MuscleProgressRange.all => null,
  };

  /// Stable token for tests and copy keys.
  String get token => switch (this) {
    MuscleProgressRange.oneMonth => '1m',
    MuscleProgressRange.threeMonths => '3m',
    MuscleProgressRange.sixMonths => '6m',
    MuscleProgressRange.twelveMonths => '12m',
    MuscleProgressRange.all => 'all',
  };
}

/// View-level state for the muscle progress report.
enum MuscleProgressViewState {
  ready,
  empty,
  noBaseline,
  noVolume,
  insufficientMapping,
  insufficientVolume,
  sourceUnreadable,
}

/// Stable state tokens.
extension MuscleProgressViewStateToken on MuscleProgressViewState {
  /// Stable machine-readable token.
  String get token => switch (this) {
    MuscleProgressViewState.ready => 'ready',
    MuscleProgressViewState.empty => 'empty',
    MuscleProgressViewState.noBaseline => 'no_baseline',
    MuscleProgressViewState.noVolume => 'no_volume',
    MuscleProgressViewState.insufficientMapping => 'insufficient_mapping',
    MuscleProgressViewState.insufficientVolume => 'insufficient_volume',
    MuscleProgressViewState.sourceUnreadable => 'source_unreadable',
  };
}

// ---------------------------------------------------------------------------
// Shared volume, selection, coverage, and rounding helpers
// ---------------------------------------------------------------------------

/// Whether [load] is a volume-bearing load mode (external or added bodyweight).
///
/// Assisted, bodyweight, band, and none loads never contribute volume.
bool isVolumeBearingStrengthLoad(WorkoutLoad load) =>
    load.mode == LoadMode.external || load.mode == LoadMode.addedBodyweight;

/// Whether [load] carries a valid numeric load for volume calculation.
bool isValidStrengthLoad(WorkoutLoad load) {
  if (!isVolumeBearingStrengthLoad(load)) return false;
  final value = load.value;
  final unit = load.unit;
  return value != null &&
      value >= 0 &&
      (unit == WeightUnit.kg || unit == WeightUnit.lb);
}

/// Effective load in kilograms; `lb` uses the approved 0.45359237 factor.
///
/// Body mass is never inferred or added for `addedBodyweight`.
double effectiveStrengthLoadKg(WorkoutLoad load) {
  final value = load.value ?? 0;
  return load.unit == WeightUnit.lb ? value * 0.45359237 : value;
}

/// Whether [reps] is a valid recorded rep count (zero is an explicit zero).
bool isValidStrengthReps(int? reps) => reps != null && reps >= 0;

/// Whether a set has both a valid load and a recorded rep count.
bool hasValidStrengthVolume({required int? reps, required WorkoutLoad load}) =>
    isValidStrengthLoad(load) && isValidStrengthReps(reps);

/// Volume in kilograms for one set, or `null` when volume is unknown.
double? strengthSetVolumeKg({required int? reps, required WorkoutLoad load}) {
  if (!hasValidStrengthVolume(reps: reps, load: load)) return null;
  return reps! * effectiveStrengthLoadKg(load);
}

/// Whether a completed set belongs to a strength session.
///
/// Incomplete/planned sets and non-strength sessions are never eligible.
bool isCompletedStrengthSet({
  required AnalyticsWorkoutSetRow set,
  required AnalyticsWorkoutSessionRow? parent,
}) => set.completedAtUtc != null && parent?.kind == WorkoutKind.strength;

/// Shared records coverage calculation used by the engine and this
/// decomposition (same ratio/status/gate rules as P2.10).
AnalyticsCoverage buildRecordsCoverage({
  required int expected,
  required int observed,
  required bool minimumEvidenceMet,
}) {
  if (expected == 0) {
    return const AnalyticsCoverage(
      mode: AnalyticsCoverageMode.records,
      observed: 0,
      expected: 0,
      ratio: null,
      status: AnalyticsCoverageStatus.empty,
      minimumMet: false,
    );
  }
  final ratio = observed / expected;
  final status = observed == expected
      ? AnalyticsCoverageStatus.complete
      : ratio >= 0.8
      ? AnalyticsCoverageStatus.partial
      : AnalyticsCoverageStatus.insufficient;
  return AnalyticsCoverage(
    mode: AnalyticsCoverageMode.records,
    observed: observed,
    expected: expected,
    ratio: ratio,
    status: status,
    minimumMet: ratio >= 0.8 && minimumEvidenceMet,
  );
}

/// Half-up integer rounding used by the M-WRK-04 headline (nearest whole kg).
int roundHalfUpInt(num value) {
  if (value >= 0) {
    return (value + 0.5).floor();
  }
  return -((-value + 0.5).floor());
}

// ---------------------------------------------------------------------------
// Public data model
// ---------------------------------------------------------------------------

/// One completed strength set with its approved taxonomy attribution.
///
/// Mapping IDs are already resolved by the engine from
/// `AnalyticsDomainOutputs.readExerciseMapping`; analytics never derives
/// groups from names or owner-journal source groups.
final class MuscleProgressSet {
  /// Creates a muscle-progress set sample.
  const MuscleProgressSet({
    required this.id,
    required this.workoutLogId,
    required this.localDate,
    required this.exerciseId,
    required this.reps,
    required this.load,
    required this.targetGroupIds,
    required this.supportingGroupIds,
    required this.origin,
    required this.completedAtUtc,
    required this.sessionKind,
  });

  /// Stable set row ID.
  final int id;

  /// Owning session ID.
  final int workoutLogId;

  /// Captured local date used for month bucketing.
  final LocalDate localDate;

  /// Canonical exercise ID.
  final String exerciseId;

  /// Recorded reps, or `null` when unknown (duration-only sets).
  final int? reps;

  /// Actual load mode/value/unit.
  final WorkoutLoad load;

  /// Canonical target group IDs (equal volume split across these).
  final Set<String> targetGroupIds;

  /// Canonical supporting group IDs (set counts only, never volume).
  final Set<String> supportingGroupIds;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC completion timestamp; `null` excludes the set.
  final DateTime? completedAtUtc;

  /// Parent session kind; only [WorkoutKind.strength] is eligible.
  final WorkoutKind sessionKind;
}

/// Stats for one inclusive local-date window.
final class MuscleProgressPeriodStats {
  /// Creates period stats.
  const MuscleProgressPeriodStats({
    required this.start,
    required this.end,
    required this.partial,
    required this.completedSetCount,
    required this.mappedSetCount,
    required this.loadBearingSetCount,
    required this.observedVolumeSetCount,
    required this.mappingValidSessionCount,
    required this.volumeValidSessionCount,
    required this.importedSetCount,
    required this.totalVolumeKg,
    required this.mappingCoverage,
    required this.volumeCoverage,
  });

  /// Inclusive first local date.
  final LocalDate start;

  /// Inclusive last local date.
  final LocalDate end;

  /// Whether this window is a partial current calendar period.
  final bool partial;

  /// All completed strength sets in the window (mapped or not).
  final int completedSetCount;

  /// Completed strength sets resolving to at least one canonical group.
  final int mappedSetCount;

  /// Completed load-bearing sets (external or added bodyweight mode).
  final int loadBearingSetCount;

  /// Load-bearing sets with a valid load and recorded reps.
  final int observedVolumeSetCount;

  /// Distinct sessions with at least one mapped set.
  final int mappingValidSessionCount;

  /// Distinct sessions with at least one valid volume set.
  final int volumeValidSessionCount;

  /// Completed strength sets with imported origin.
  final int importedSetCount;

  /// Raw total volume in kilograms (including unmapped sets), or `null` when
  /// no valid volume set exists. Explicit zero is `0.0`, not `null`.
  final double? totalVolumeKg;

  /// M-WRK-03 mapping coverage for completed strength sets.
  final AnalyticsCoverage mappingCoverage;

  /// M-WRK-04 volume coverage for load-bearing sets.
  final AnalyticsCoverage volumeCoverage;

  /// Completed sets that did not resolve to a canonical group.
  int get unmappedSetCount => completedSetCount - mappedSetCount;

  /// Headline volume rounded once (nearest whole kg), or `null`.
  int? get roundedVolumeKg =>
      totalVolumeKg == null ? null : roundHalfUpInt(totalVolumeKg!);
}

/// One visible calendar-month bucket.
final class MuscleProgressMonth {
  /// Creates a month bucket.
  const MuscleProgressMonth({
    required this.monthStart,
    required this.isCurrentMonth,
    required this.stats,
  });

  /// First day of the calendar month.
  final LocalDate monthStart;

  /// Whether this bucket contains [MuscleProgressReport.today].
  final bool isCurrentMonth;

  /// Window stats for this month (current month ends at today).
  final MuscleProgressPeriodStats stats;

  /// Inclusive first local date.
  LocalDate get start => stats.start;

  /// Inclusive last local date.
  LocalDate get end => stats.end;

  /// Whether the current month is partial.
  bool get partial => stats.partial;
}

/// Attributed set counts and volume for one group or exercise slice.
final class MuscleProgressSlice {
  /// Creates a slice.
  const MuscleProgressSlice({
    this.setCount = 0,
    this.targetSetCount = 0,
    this.volumeKg,
  });

  /// Empty/unknown slice (no mapped sets).
  static const MuscleProgressSlice empty = MuscleProgressSlice();

  /// Completed sets attributed to this group/exercise (T ∪ S for groups, or
  /// sets of this exercise where the group is in T ∪ S).
  final int setCount;

  /// Completed sets where this group is a target group.
  final int targetSetCount;

  /// Raw attributed volume in kilograms; `null` when volume is not recorded,
  /// `0.0` for an explicit recorded zero.
  final double? volumeKg;

  /// Whether any mapped set contributed to this slice.
  bool get hasMappedSets => setCount > 0;

  /// Whether volume was recorded (including an explicit zero).
  bool get hasRecordedVolume => volumeKg != null;

  /// Whether this group only appeared as a supporting group (no target
  /// attribution) in the window.
  bool get isSupportingOnly => setCount > 0 && targetSetCount == 0;

  /// Rounded attributed volume (nearest whole kg).
  int? get roundedVolumeKg =>
      volumeKg == null ? null : roundHalfUpInt(volumeKg!);
}

/// Observed month-over-month direction for a volume series.
final class MuscleProgressTrend {
  /// Creates a trend.
  const MuscleProgressTrend({
    required this.currentVolumeKg,
    required this.baselineVolumeKg,
    required this.deltaKg,
    required this.deltaPercent,
    required this.direction,
  });

  /// Current raw volume.
  final double currentVolumeKg;

  /// Baseline raw volume.
  final double baselineVolumeKg;

  /// `current - baseline` in kilograms.
  final double deltaKg;

  /// Percent change when the baseline is non-zero.
  final double? deltaPercent;

  /// Observed direction; not automatically "better".
  final AnalyticsDirection direction;

  /// Rounded delta in kilograms.
  int get roundedDeltaKg => roundHalfUpInt(deltaKg);
}

/// One exercise attributed to a group, with current and monthly slices.
final class MuscleProgressExercise {
  /// Creates a group exercise entry.
  const MuscleProgressExercise({
    required this.exerciseId,
    required this.currentMonth,
    required this.months,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Current-month slice for this exercise under its group.
  final MuscleProgressSlice currentMonth;

  /// Monthly slices aligned with [MuscleProgressReport.months].
  final List<MuscleProgressSlice> months;
}

/// One canonical muscle group with current-month, monthly, and exercise data.
final class MuscleProgressGroup {
  /// Creates a group entry.
  const MuscleProgressGroup({
    required this.groupId,
    required this.canonicalOrder,
    required this.currentMonth,
    required this.baselineMonth,
    required this.months,
    required this.exercises,
    required this.trend,
  });

  /// Canonical 24-group ID.
  final String groupId;

  /// Canonical order index (0-based).
  final int canonicalOrder;

  /// Current-month slice.
  final MuscleProgressSlice currentMonth;

  /// Previous-month baseline slice, or `null` for all-time.
  final MuscleProgressSlice? baselineMonth;

  /// Monthly slices aligned with [MuscleProgressReport.months].
  final List<MuscleProgressSlice> months;

  /// Exercises attributed to this group in the visible range.
  final List<MuscleProgressExercise> exercises;

  /// Gated current-vs-baseline trend, when available.
  final MuscleProgressTrend? trend;

  /// Whether any mapped set contributed this month.
  bool get hasMappedSetsThisMonth => currentMonth.hasMappedSets;

  /// Whether this group only received supporting sets this month.
  bool get isSupportingOnlyThisMonth => currentMonth.isSupportingOnly;
}

/// One exercise with completed sets that resolved to no canonical group.
final class MuscleProgressUnmappedExercise {
  /// Creates an unmapped exercise entry.
  const MuscleProgressUnmappedExercise({
    required this.exerciseId,
    required this.setCount,
    required this.volumeKg,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Completed strength sets in the current month.
  final int setCount;

  /// Recorded load-bearing volume that stayed unattributed; `null` when none.
  final double? volumeKg;

  /// Rounded recorded volume.
  int? get roundedVolumeKg =>
      volumeKg == null ? null : roundHalfUpInt(volumeKg!);
}

/// F-023 muscle-progress report for one range and one local "today".
final class MuscleProgressReport {
  /// Creates a report.
  const MuscleProgressReport({
    required this.today,
    required this.range,
    required this.state,
    required this.currentMonthState,
    required this.months,
    required this.currentMonth,
    required this.previousMonth,
    required this.visibleWindow,
    required this.monthTrend,
    required this.groups,
    required this.unmappedExercises,
    required this.earliestCompletedStrengthSetDate,
    required this.generatedAtUtc,
  });

  /// Local date used as "today".
  final LocalDate today;

  /// Selected range.
  final MuscleProgressRange range;

  /// Focus state: current month for 1/3/6/12, all visible months for all.
  final MuscleProgressViewState state;

  /// Current-month state (without baseline comparison).
  final MuscleProgressViewState currentMonthState;

  /// Visible month buckets in chronological order.
  final List<MuscleProgressMonth> months;

  /// Current calendar month through today.
  final MuscleProgressPeriodStats currentMonth;

  /// Previous-month same-prefix baseline, or `null` for all-time.
  final MuscleProgressPeriodStats? previousMonth;

  /// All visible months from the first visible month through today.
  final MuscleProgressPeriodStats visibleWindow;

  /// Current-month vs previous-month-prefix trend, or `null`.
  final MuscleProgressTrend? monthTrend;

  /// Canonical 24 groups sorted for the current month.
  final List<MuscleProgressGroup> groups;

  /// Current-month sets with no canonical group attribution.
  final List<MuscleProgressUnmappedExercise> unmappedExercises;

  /// Earliest completed strength-set local date (all-time only), if any.
  final LocalDate? earliestCompletedStrengthSetDate;

  /// Local generation timestamp in UTC from the injected time source.
  final DateTime generatedAtUtc;

  /// Whether any visible month includes an imported completed strength set.
  bool get hasImportedHistory => visibleWindow.importedSetCount > 0;

  /// Whether any visible month has a completed strength set.
  bool get hasVisibleData => visibleWindow.completedSetCount > 0;

  /// Whether the current month has a completed strength set.
  bool get hasCurrentMonthData => currentMonth.completedSetCount > 0;

  /// Focus stats: current month for finite ranges, visible window for all.
  MuscleProgressPeriodStats get focus =>
      range == MuscleProgressRange.all ? visibleWindow : currentMonth;

  /// Focus baseline: previous month for finite ranges, `null` for all.
  MuscleProgressPeriodStats? get focusBaseline =>
      range == MuscleProgressRange.all ? null : previousMonth;

  /// Focus trend: month trend for finite ranges, `null` for all.
  MuscleProgressTrend? get focusTrend =>
      range == MuscleProgressRange.all ? null : monthTrend;

  /// Looks up one group by canonical ID.
  MuscleProgressGroup? groupById(String groupId) {
    for (final group in groups) {
      if (group.groupId == groupId) return group;
    }
    return null;
  }

  /// Source-unreadable report with explicit empty state and no invented data.
  factory MuscleProgressReport.unreadable({
    required LocalDate today,
    required MuscleProgressRange range,
    required DateTime generatedAtUtc,
  }) {
    final currentWindow = AnalyticsWindows.month(today).current;
    final currentStats = _emptyPeriodStats(
      start: currentWindow.start,
      end: currentWindow.end,
      partial: currentWindow.partial,
    );
    final visibleStart = firstDayOfLocalMonth(today);
    final visibleStats = _emptyPeriodStats(
      start: visibleStart,
      end: today,
      partial: false,
    );
    return MuscleProgressReport(
      today: today,
      range: range,
      state: MuscleProgressViewState.sourceUnreadable,
      currentMonthState: MuscleProgressViewState.sourceUnreadable,
      months: const [],
      currentMonth: currentStats,
      previousMonth: null,
      visibleWindow: visibleStats,
      monthTrend: null,
      groups: const [],
      unmappedExercises: const [],
      earliestCompletedStrengthSetDate: null,
      generatedAtUtc: generatedAtUtc,
    );
  }
}

// ---------------------------------------------------------------------------
// Pure decomposition builder
// ---------------------------------------------------------------------------

/// Builds the F-023 decomposition from engine-selected completed strength sets.
///
/// The engine performs the source reads and canonical mapping resolution; this
/// function is pure and deterministic. It applies the same M-WRK-03/M-WRK-04
/// gates for the focus window, splits target-group volume equally, counts
/// supporting groups as sets only, and leaves missing mapping/volume unknown.
MuscleProgressReport buildMuscleProgressReport({
  required List<MuscleProgressSet> sets,
  required LocalDate today,
  required MuscleProgressRange range,
  required DateTime generatedAtUtc,
  LocalDate? earliestCompletedStrengthSetDate,
}) {
  final windows = AnalyticsWindows.month(today);
  final currentWindow = windows.current;
  final currentMonthStart = firstDayOfLocalMonth(today);
  final validEarliest =
      earliestCompletedStrengthSetDate != null &&
          !earliestCompletedStrengthSetDate.isAfter(today)
      ? earliestCompletedStrengthSetDate
      : null;

  LocalDate? visibleStart;
  final monthStarts = <LocalDate>[];
  if (range == MuscleProgressRange.all) {
    if (validEarliest != null) {
      visibleStart = firstDayOfLocalMonth(validEarliest);
      var cursor = visibleStart;
      while (!cursor.isAfter(currentMonthStart)) {
        monthStarts.add(cursor);
        cursor = firstDayOfLocalMonthOffset(cursor, 1);
      }
    }
  } else {
    final count = range.monthCount!;
    for (var i = count - 1; i >= 0; i--) {
      monthStarts.add(firstDayOfLocalMonthOffset(currentMonthStart, -i));
    }
    visibleStart = monthStarts.first;
  }

  final prepared = _prepareSets(sets, today);

  final currentStats = _buildPeriodStats(
    prepared: prepared,
    start: currentWindow.start,
    end: currentWindow.end,
    partial: currentWindow.partial,
  );
  final previousStats = range == MuscleProgressRange.all
      ? null
      : _buildPeriodStats(
          prepared: prepared,
          start: windows.baseline.start,
          end: windows.baseline.end,
          partial: windows.baseline.partial,
        );
  final visibleWindowStart = visibleStart ?? currentMonthStart;
  final visibleStats = _buildPeriodStats(
    prepared: prepared,
    start: visibleWindowStart,
    end: today,
    partial: false,
  );

  final currentMonthState = _stateWithoutBaseline(currentStats);
  final state = range == MuscleProgressRange.all
      ? _stateWithoutBaseline(visibleStats)
      : _focusedState(currentStats, previousStats);

  final months = <MuscleProgressMonth>[];
  final monthAggs = <_WindowAgg>[];
  for (final monthStart in monthStarts) {
    final isCurrent = monthStart == currentMonthStart;
    final monthEnd = isCurrent ? today : lastDayOfLocalMonth(monthStart);
    final partial =
        isCurrent && today.isBefore(lastDayOfLocalMonth(monthStart));
    final stats = isCurrent
        ? currentStats
        : _buildPeriodStats(
            prepared: prepared,
            start: monthStart,
            end: monthEnd,
            partial: partial,
          );
    months.add(
      MuscleProgressMonth(
        monthStart: monthStart,
        isCurrentMonth: isCurrent,
        stats: stats,
      ),
    );
    monthAggs.add(_aggregateWindow(prepared, monthStart, monthEnd));
  }

  final currentAgg = _aggregateWindow(
    prepared,
    currentWindow.start,
    currentWindow.end,
  );
  final baselineAgg = range == MuscleProgressRange.all
      ? null
      : _aggregateWindow(
          prepared,
          windows.baseline.start,
          windows.baseline.end,
        );

  MuscleProgressTrend? monthTrend;
  if (range != MuscleProgressRange.all &&
      state == MuscleProgressViewState.ready &&
      currentStats.totalVolumeKg != null &&
      previousStats?.totalVolumeKg != null) {
    monthTrend = _makeTrend(
      currentStats.totalVolumeKg!,
      previousStats!.totalVolumeKg!,
    );
  }

  final canonicalIds = AnalyticsMetricRegistry.canonicalMuscleGroupIds;
  final groups = <MuscleProgressGroup>[];
  for (var order = 0; order < canonicalIds.length; order++) {
    final groupId = canonicalIds[order];
    final currentSlice =
        currentAgg.groups[groupId]?.freeze() ?? MuscleProgressSlice.empty;
    final baselineSlice = range == MuscleProgressRange.all
        ? null
        : (baselineAgg?.groups[groupId]?.freeze() ?? MuscleProgressSlice.empty);
    final monthSlices = <MuscleProgressSlice>[
      for (final agg in monthAggs)
        agg.groups[groupId]?.freeze() ?? MuscleProgressSlice.empty,
    ];

    final exerciseIds = <String>{};
    for (final agg in monthAggs) {
      final map = agg.exercises[groupId];
      if (map != null) exerciseIds.addAll(map.keys);
    }
    final exercises = <MuscleProgressExercise>[
      for (final exerciseId in exerciseIds)
        MuscleProgressExercise(
          exerciseId: exerciseId,
          currentMonth:
              currentAgg.exercises[groupId]?[exerciseId]?.freeze() ??
              MuscleProgressSlice.empty,
          months: [
            for (final agg in monthAggs)
              agg.exercises[groupId]?[exerciseId]?.freeze() ??
                  MuscleProgressSlice.empty,
          ],
        ),
    ];
    exercises.sort(_compareExercises);

    MuscleProgressTrend? groupTrend;
    if (range != MuscleProgressRange.all &&
        state == MuscleProgressViewState.ready &&
        baselineSlice != null &&
        currentSlice.targetSetCount >= 1 &&
        baselineSlice.targetSetCount >= 1 &&
        currentSlice.volumeKg != null &&
        baselineSlice.volumeKg != null) {
      groupTrend = _makeTrend(currentSlice.volumeKg!, baselineSlice.volumeKg!);
    }

    groups.add(
      MuscleProgressGroup(
        groupId: groupId,
        canonicalOrder: order,
        currentMonth: currentSlice,
        baselineMonth: baselineSlice,
        months: monthSlices,
        exercises: exercises,
        trend: groupTrend,
      ),
    );
  }
  groups.sort(_compareGroups);

  final unmappedExercises = _unmappedExercises(
    prepared,
    currentWindow.start,
    currentWindow.end,
  );

  return MuscleProgressReport(
    today: today,
    range: range,
    state: state,
    currentMonthState: currentMonthState,
    months: months,
    currentMonth: currentStats,
    previousMonth: previousStats,
    visibleWindow: visibleStats,
    monthTrend: monthTrend,
    groups: groups,
    unmappedExercises: unmappedExercises,
    earliestCompletedStrengthSetDate: validEarliest,
    generatedAtUtc: generatedAtUtc,
  );
}

// ---------------------------------------------------------------------------
// Builder internals
// ---------------------------------------------------------------------------

MuscleProgressViewState _stateWithoutBaseline(MuscleProgressPeriodStats stats) {
  if (stats.completedSetCount == 0) {
    return MuscleProgressViewState.empty;
  }
  if (!stats.mappingCoverage.minimumMet) {
    return MuscleProgressViewState.insufficientMapping;
  }
  if (stats.loadBearingSetCount == 0) {
    return MuscleProgressViewState.noVolume;
  }
  if (!stats.volumeCoverage.minimumMet) {
    return MuscleProgressViewState.insufficientVolume;
  }
  return MuscleProgressViewState.ready;
}

MuscleProgressViewState _focusedState(
  MuscleProgressPeriodStats current,
  MuscleProgressPeriodStats? baseline,
) {
  final currentState = _stateWithoutBaseline(current);
  if (currentState != MuscleProgressViewState.ready) return currentState;
  if (baseline == null ||
      baseline.completedSetCount == 0 ||
      !baseline.mappingCoverage.minimumMet ||
      baseline.loadBearingSetCount == 0 ||
      !baseline.volumeCoverage.minimumMet) {
    return MuscleProgressViewState.noBaseline;
  }
  return MuscleProgressViewState.ready;
}

AnalyticsDirection _directionForValue(double delta) {
  if (delta.abs() < 1e-9) return AnalyticsDirection.stable;
  return delta > 0 ? AnalyticsDirection.up : AnalyticsDirection.down;
}

MuscleProgressTrend _makeTrend(double current, double baseline) {
  final delta = current - baseline;
  return MuscleProgressTrend(
    currentVolumeKg: current,
    baselineVolumeKg: baseline,
    deltaKg: delta,
    deltaPercent: baseline == 0 ? null : delta / baseline * 100,
    direction: _directionForValue(delta),
  );
}

List<_PreparedSet> _prepareSets(List<MuscleProgressSet> sets, LocalDate today) {
  final prepared = <_PreparedSet>[];
  final canonical = AnalyticsMetricRegistry.canonicalMuscleGroupIdSet;
  for (final set in sets) {
    if (set.completedAtUtc == null ||
        set.sessionKind != WorkoutKind.strength ||
        set.localDate.isAfter(today)) {
      continue;
    }
    final target = set.targetGroupIds.where(canonical.contains).toSet();
    final supporting = set.supportingGroupIds.where(canonical.contains).toSet()
      ..removeAll(target);
    final groups = <String>{...target, ...supporting};
    final volume = strengthSetVolumeKg(reps: set.reps, load: set.load);
    final shares = <String, double>{};
    if (volume != null && target.isNotEmpty) {
      final share = volume / target.length;
      for (final groupId in target) {
        shares[groupId] = share;
      }
    }
    prepared.add(
      _PreparedSet(
        set: set,
        target: target,
        groups: groups,
        mapped: groups.isNotEmpty,
        volumeShares: shares,
        totalVolumeKg: volume,
      ),
    );
  }
  return prepared;
}

MuscleProgressPeriodStats _buildPeriodStats({
  required List<_PreparedSet> prepared,
  required LocalDate start,
  required LocalDate end,
  required bool partial,
}) {
  var completed = 0;
  var mapped = 0;
  var loadBearing = 0;
  var observedVolume = 0;
  var imported = 0;
  var hasVolume = false;
  var volumeKg = 0.0;
  final mappingSessions = <int>{};
  final volumeSessions = <int>{};
  for (final item in prepared) {
    final date = item.set.localDate;
    if (date.isBefore(start) || date.isAfter(end)) continue;
    completed++;
    if (item.mapped) {
      mapped++;
      mappingSessions.add(item.set.workoutLogId);
    }
    if (isVolumeBearingStrengthLoad(item.set.load)) {
      loadBearing++;
    }
    if (item.totalVolumeKg != null) {
      observedVolume++;
      hasVolume = true;
      volumeKg += item.totalVolumeKg!;
      volumeSessions.add(item.set.workoutLogId);
    }
    if (item.set.origin == RecordOrigin.imported) {
      imported++;
    }
  }
  final mappingCoverage = buildRecordsCoverage(
    expected: completed,
    observed: mapped,
    minimumEvidenceMet: mappingSessions.length >= 2,
  );
  final volumeCoverage = buildRecordsCoverage(
    expected: loadBearing,
    observed: observedVolume,
    minimumEvidenceMet: volumeSessions.length >= 2 && observedVolume > 0,
  );
  return MuscleProgressPeriodStats(
    start: start,
    end: end,
    partial: partial,
    completedSetCount: completed,
    mappedSetCount: mapped,
    loadBearingSetCount: loadBearing,
    observedVolumeSetCount: observedVolume,
    mappingValidSessionCount: mappingSessions.length,
    volumeValidSessionCount: volumeSessions.length,
    importedSetCount: imported,
    totalVolumeKg: hasVolume ? volumeKg : null,
    mappingCoverage: mappingCoverage,
    volumeCoverage: volumeCoverage,
  );
}

MuscleProgressPeriodStats _emptyPeriodStats({
  required LocalDate start,
  required LocalDate end,
  required bool partial,
}) {
  const coverage = AnalyticsCoverage(
    mode: AnalyticsCoverageMode.records,
    observed: 0,
    expected: 0,
    ratio: null,
    status: AnalyticsCoverageStatus.empty,
    minimumMet: false,
  );
  return MuscleProgressPeriodStats(
    start: start,
    end: end,
    partial: partial,
    completedSetCount: 0,
    mappedSetCount: 0,
    loadBearingSetCount: 0,
    observedVolumeSetCount: 0,
    mappingValidSessionCount: 0,
    volumeValidSessionCount: 0,
    importedSetCount: 0,
    totalVolumeKg: null,
    mappingCoverage: coverage,
    volumeCoverage: coverage,
  );
}

_WindowAgg _aggregateWindow(
  List<_PreparedSet> prepared,
  LocalDate start,
  LocalDate end,
) {
  final agg = _WindowAgg();
  for (final item in prepared) {
    if (item.set.localDate.isBefore(start) || item.set.localDate.isAfter(end)) {
      continue;
    }
    for (final groupId in item.groups) {
      final isTarget = item.target.contains(groupId);
      final share = item.volumeShares[groupId];
      final hasShare = item.volumeShares.containsKey(groupId);
      agg.groups
          .putIfAbsent(groupId, _SliceAcc.new)
          .add(
            isTarget: isTarget,
            volumeShare: share,
            hasVolumeShare: hasShare,
          );
      final exercises = agg.exercises.putIfAbsent(groupId, () => {});
      exercises
          .putIfAbsent(item.set.exerciseId, _SliceAcc.new)
          .add(
            isTarget: isTarget,
            volumeShare: share,
            hasVolumeShare: hasShare,
          );
    }
  }
  return agg;
}

List<MuscleProgressUnmappedExercise> _unmappedExercises(
  List<_PreparedSet> prepared,
  LocalDate start,
  LocalDate end,
) {
  final counts = <String, int>{};
  final volumes = <String, double>{};
  for (final item in prepared) {
    if (item.mapped) continue;
    final date = item.set.localDate;
    if (date.isBefore(start) || date.isAfter(end)) continue;
    final id = item.set.exerciseId;
    counts[id] = (counts[id] ?? 0) + 1;
    if (item.totalVolumeKg != null) {
      volumes[id] = (volumes[id] ?? 0) + item.totalVolumeKg!;
    }
  }
  final result = <MuscleProgressUnmappedExercise>[
    for (final entry in counts.entries)
      MuscleProgressUnmappedExercise(
        exerciseId: entry.key,
        setCount: entry.value,
        volumeKg: volumes[entry.key],
      ),
  ];
  result.sort((a, b) {
    final byCount = b.setCount.compareTo(a.setCount);
    if (byCount != 0) return byCount;
    return a.exerciseId.compareTo(b.exerciseId);
  });
  return result;
}

int _compareVolume(double? a, double? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return b.compareTo(a);
}

int _compareExercises(MuscleProgressExercise a, MuscleProgressExercise b) {
  final byVolume = _compareVolume(
    a.currentMonth.volumeKg,
    b.currentMonth.volumeKg,
  );
  if (byVolume != 0) return byVolume;
  final bySets = b.currentMonth.setCount.compareTo(a.currentMonth.setCount);
  if (bySets != 0) return bySets;
  return a.exerciseId.compareTo(b.exerciseId);
}

int _compareGroups(MuscleProgressGroup a, MuscleProgressGroup b) {
  final byVolume = _compareVolume(
    a.currentMonth.volumeKg,
    b.currentMonth.volumeKg,
  );
  if (byVolume != 0) return byVolume;
  final bySets = b.currentMonth.setCount.compareTo(a.currentMonth.setCount);
  if (bySets != 0) return bySets;
  return a.canonicalOrder.compareTo(b.canonicalOrder);
}

final class _PreparedSet {
  const _PreparedSet({
    required this.set,
    required this.target,
    required this.groups,
    required this.mapped,
    required this.volumeShares,
    required this.totalVolumeKg,
  });

  final MuscleProgressSet set;
  final Set<String> target;
  final Set<String> groups;
  final bool mapped;
  final Map<String, double> volumeShares;
  final double? totalVolumeKg;
}

final class _SliceAcc {
  int setCount = 0;
  int targetSetCount = 0;
  double? volumeKg;

  void add({
    required bool isTarget,
    required double? volumeShare,
    required bool hasVolumeShare,
  }) {
    setCount++;
    if (isTarget) targetSetCount++;
    if (hasVolumeShare) {
      volumeKg = (volumeKg ?? 0) + (volumeShare ?? 0);
    }
  }

  MuscleProgressSlice freeze() => MuscleProgressSlice(
    setCount: setCount,
    targetSetCount: targetSetCount,
    volumeKg: volumeKg,
  );
}

final class _WindowAgg {
  final Map<String, _SliceAcc> groups = {};
  final Map<String, Map<String, _SliceAcc>> exercises = {};
}

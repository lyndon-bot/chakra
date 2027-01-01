/// F-028 neutral non-medical training-load/pace caution selector.
///
/// This is a read-only derived selector over the existing M-WRK-04 strength
/// volume metric at week grain. It adds no metric ID/family/schema/registry or
/// weekly-recap entry and never mutates logs, economy, avatar, streak, or usage
/// state.
///
/// Windows and gates follow the adopted F-028 Data Analyst contract:
/// - the current window is local Monday through today;
/// - each baseline window is the same Monday-to-same-weekday prefix of each of
///   the previous four local weeks;
/// - all five windows must independently pass M-WRK-04 gates (records coverage
///   ratio >= 0.8, at least two valid sessions contributing at least one valid
///   load-bearing set, and at least one valid load-bearing set); any failed or
///   missing window yields `insufficientData` with no interpolation;
/// - the caution triggers only when the sum of the four baseline M-WRK-04
///   outputs is greater than zero and the current output is at least 1.25 times
///   their mean (equality triggers).
///
/// Implementation defaults pending owner approval and legal/Exercise
/// Scientist copy review: the 1.25 threshold and the one-surface/dismiss
/// behavior. Imported history counts under D-53 and is labelled; origin is
/// derived here because M-WRK-04's `importedSourceRowCount` is not used.
library;

import '../data/repositories/local_day.dart';
import '../data/repositories/repository_types.dart';
import 'analytics_engine.dart';
import 'analytics_types.dart';
import 'analytics_windows.dart';
import 'muscle_progress.dart';

/// Neutral state of the F-028 training-load check.
enum TrainingLoadCautionState { caution, insufficientData, notTriggered }

/// Stable state tokens for tests and future copy keys.
extension TrainingLoadCautionStateToken on TrainingLoadCautionState {
  /// Machine-readable token.
  String get token => switch (this) {
    TrainingLoadCautionState.caution => 'caution',
    TrainingLoadCautionState.insufficientData => 'insufficient_data',
    TrainingLoadCautionState.notTriggered => 'not_triggered',
  };
}

/// Imported-history label category derived from the contributing sets.
enum TrainingLoadHistoryOrigin { none, includesImported, basedOnImported }

/// One of the five M-WRK-04 weekly windows considered by the selector.
final class TrainingLoadCautionWindow {
  /// Creates a window snapshot.
  const TrainingLoadCautionWindow({
    required this.weeksAgo,
    required this.start,
    required this.end,
    required this.partial,
    required this.passed,
    required this.valueKg,
    required this.coverage,
    required this.displayState,
    required this.reasonCode,
    required this.importedSetCount,
    required this.manualSetCount,
  });

  /// `0` for the current week, `1`–`4` for the previous four weeks.
  final int weeksAgo;

  /// Inclusive local start date (Monday).
  final LocalDate start;

  /// Inclusive local end date (today or the same weekday prefix end).
  final LocalDate end;

  /// Whether the engine marked this window as a partial/prefix window.
  final bool partial;

  /// Whether this window independently passed the M-WRK-04 gates.
  final bool passed;

  /// M-WRK-04 whole-kilogram output when available; null otherwise.
  final int? valueKg;

  /// M-WRK-04 records coverage for this window.
  final AnalyticsCoverage? coverage;

  /// M-WRK-04 display state for the anchored week.
  final AnalyticsDisplayState? displayState;

  /// Optional engine reason code (for example `no_loaded_sets`).
  final String? reasonCode;

  /// Valid load-bearing contributing sets whose captured origin is imported.
  final int importedSetCount;

  /// Valid load-bearing contributing sets whose captured origin is manual.
  final int manualSetCount;
}

/// Result of the F-028 training-load caution selector.
final class TrainingLoadCautionResult {
  /// Creates a result.
  const TrainingLoadCautionResult({
    required this.state,
    required this.today,
    required this.weekStart,
    required this.partial,
    required this.windows,
    required this.currentKg,
    required this.baselineValuesKg,
    required this.baselineSumKg,
    required this.baselineAverageKg,
    required this.origin,
    required this.reasonCode,
  });

  /// Builds an explicit insufficient-data result (unreadable source fallback).
  factory TrainingLoadCautionResult.insufficientFor(
    LocalDate today, {
    String? reasonCode,
  }) {
    final window = AnalyticsWindows.week(today).current;
    return TrainingLoadCautionResult(
      state: TrainingLoadCautionState.insufficientData,
      today: today,
      weekStart: window.start,
      partial: window.partial,
      windows: const [],
      currentKg: null,
      baselineValuesKg: const [],
      baselineSumKg: null,
      baselineAverageKg: null,
      origin: TrainingLoadHistoryOrigin.none,
      reasonCode: reasonCode,
    );
  }

  /// Neutral state.
  final TrainingLoadCautionState state;

  /// Anchor local date used for the current window.
  final LocalDate today;

  /// Monday of the current local week.
  final LocalDate weekStart;

  /// Whether the current week-to-date window is partial (before Sunday).
  final bool partial;

  /// Five window snapshots in order: current, then previous weeks 1–4.
  final List<TrainingLoadCautionWindow> windows;

  /// Current M-WRK-04 whole-kilogram output when all gates pass.
  final int? currentKg;

  /// Four baseline M-WRK-04 whole-kilogram outputs (nearest week first).
  final List<int> baselineValuesKg;

  /// Sum of the four baseline outputs.
  final int? baselineSumKg;

  /// Mean of the four baseline outputs (unrounded).
  final double? baselineAverageKg;

  /// Imported/manual origin category of the contributing load-bearing sets.
  final TrainingLoadHistoryOrigin origin;

  /// Optional reason token (for example `window_insufficient`).
  final String? reasonCode;

  /// Baseline mean rounded half-up to whole kilograms for display.
  ///
  /// M-WRK-04 uses nearest-whole-kilogram display precision; the unrounded
  /// [baselineAverageKg] remains available for structure/tests.
  int? get baselineAverageDisplayKg {
    final average = baselineAverageKg;
    if (average == null) return null;
    return roundHalfUpInt(average);
  }
}

/// Read-only F-028 selector over the existing [AnalyticsEngine].
///
/// Implementation defaults pending owner approval + legal/Exercise Scientist
/// copy review: the proposed 25% threshold and dismissal behavior are
/// represented here and in the UI/card copy, not in the metric registry.
final class TrainingLoadCautionSelector {
  /// Creates a selector backed by [engine].
  const TrainingLoadCautionSelector({required this.engine});

  /// Existing analytics engine whose M-WRK-04 outputs are consumed.
  final AnalyticsEngine engine;

  /// Number of previous local weeks in the baseline.
  static const int baselineWeeks = 4;

  /// Percentage above the four-baseline average that triggers the check.
  ///
  /// The owner accepted the current F-028 scoped 25% week-prefix threshold.
  static const int thresholdPercentAboveBaseline = 25;

  /// Exact integer form of `current >= (1 + threshold / 100) * mean(...)`.
  ///
  /// With four baselines, `(1 + 25/100) * (sum / 4) = 5 * sum / 16`, so
  /// equality triggers without floating-point rounding error.
  static const int _thresholdNumerator = 100 + thresholdPercentAboveBaseline;
  static const int _thresholdDenominator = 100 * baselineWeeks;

  /// Evaluates the caution for [today] using five anchored M-WRK-04 weeks.
  ///
  /// Returns `insufficientData` when any window fails M-WRK-04 gates or when
  /// the local source cannot be read; no value is interpolated or zero-filled.
  Future<TrainingLoadCautionResult> evaluate({required LocalDate today}) async {
    final currentWindow = AnalyticsWindows.week(today).current;
    final windows = <TrainingLoadCautionWindow>[];
    var importedSets = 0;
    var manualSets = 0;
    try {
      for (var weeksAgo = 0; weeksAgo <= baselineWeeks; weeksAgo++) {
        final anchor = weeksAgo == 0
            ? today
            : addLocalDays(today, -7 * weeksAgo);
        final insight = await engine.queryMetric(
          metricId: 'M-WRK-04',
          grain: AnalyticsGrain.week,
          today: anchor,
        );
        final expectedWindow = AnalyticsWindows.week(anchor).current;
        final origins = await _contributingSetOrigins(
          expectedWindow.start,
          expectedWindow.end,
        );
        final windowMatches =
            insight.window.grain == AnalyticsGrain.week &&
            insight.window.start == expectedWindow.start &&
            insight.window.end == expectedWindow.end &&
            insight.window.partial == expectedWindow.partial;
        final passed = windowMatches && _windowPassed(insight);
        final value = insight.value;
        windows.add(
          TrainingLoadCautionWindow(
            weeksAgo: weeksAgo,
            start: expectedWindow.start,
            end: expectedWindow.end,
            partial: expectedWindow.partial,
            passed: passed,
            valueKg: value?.round(),
            coverage: insight.coverage,
            displayState: insight.displayState,
            reasonCode: insight.reasonCode,
            importedSetCount: origins.imported,
            manualSetCount: origins.manual,
          ),
        );
        importedSets += origins.imported;
        manualSets += origins.manual;
      }
    } catch (_) {
      return TrainingLoadCautionResult.insufficientFor(
        today,
        reasonCode: 'source_unreadable',
      );
    }

    final allPassed =
        windows.length == baselineWeeks + 1 &&
        windows.every((window) => window.passed);
    final origin = _originFor(importedSets, manualSets);
    if (!allPassed) {
      return TrainingLoadCautionResult(
        state: TrainingLoadCautionState.insufficientData,
        today: today,
        weekStart: currentWindow.start,
        partial: currentWindow.partial,
        windows: List.unmodifiable(windows),
        currentKg: null,
        baselineValuesKg: const [],
        baselineSumKg: null,
        baselineAverageKg: null,
        origin: origin,
        reasonCode: 'window_insufficient',
      );
    }

    final currentKg = windows.first.valueKg!;
    final baselineValues = <int>[
      for (final window in windows.skip(1)) window.valueKg!,
    ];
    final baselineSum = baselineValues.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final baselineAverage = baselineSum / baselineWeeks;
    final triggered =
        baselineSum > 0 &&
        currentKg * _thresholdDenominator >= baselineSum * _thresholdNumerator;
    return TrainingLoadCautionResult(
      state: triggered
          ? TrainingLoadCautionState.caution
          : TrainingLoadCautionState.notTriggered,
      today: today,
      weekStart: currentWindow.start,
      partial: currentWindow.partial,
      windows: List.unmodifiable(windows),
      currentKg: currentKg,
      baselineValuesKg: List.unmodifiable(baselineValues),
      baselineSumKg: baselineSum,
      baselineAverageKg: baselineAverage,
      origin: origin,
      reasonCode: null,
    );
  }

  bool _windowPassed(AnalyticsInsight insight) {
    final displayOk =
        insight.displayState == AnalyticsDisplayState.ready ||
        insight.displayState == AnalyticsDisplayState.noBaseline;
    final coverage = insight.coverage;
    final value = insight.value;
    return displayOk &&
        insight.reasonCode == null &&
        coverage.mode == AnalyticsCoverageMode.records &&
        coverage.minimumMet &&
        coverage.ratio != null &&
        coverage.ratio! >= 0.8 &&
        value != null &&
        value >= 0;
  }

  TrainingLoadHistoryOrigin _originFor(int imported, int manual) {
    if (imported == 0) return TrainingLoadHistoryOrigin.none;
    if (manual == 0) return TrainingLoadHistoryOrigin.basedOnImported;
    return TrainingLoadHistoryOrigin.includesImported;
  }

  /// Mirrors M-WRK-04's contributing load-bearing set selection for origin.
  ///
  /// Uses the same completed-strength-set, load-mode, load-validation, and
  /// reps-validation helpers as the engine; counts only sets that contribute
  /// to the M-WRK-04 volume numerator. Missing/invalid sets are not counted.
  Future<({int imported, int manual})> _contributingSetOrigins(
    LocalDate start,
    LocalDate end,
  ) async {
    final range = LocalDateRange(start: start, end: end);
    final sessions = await engine.source.readWorkoutSessions(range: range);
    final sessionById = {for (final session in sessions) session.id: session};
    final sets = await engine.source.readWorkoutSets(range: range);
    var imported = 0;
    var manual = 0;
    for (final set in sets) {
      if (!range.contains(set.localDate) || set.completedAtUtc == null) {
        continue;
      }
      final parent = sessionById[set.workoutLogId];
      if (!isCompletedStrengthSet(set: set, parent: parent)) continue;
      if (!isVolumeBearingStrengthLoad(set.load)) continue;
      if (!isValidStrengthLoad(set.load) || !isValidStrengthReps(set.reps)) {
        continue;
      }
      if (set.origin == RecordOrigin.imported) {
        imported++;
      } else {
        manual++;
      }
    }
    return (imported: imported, manual: manual);
  }
}

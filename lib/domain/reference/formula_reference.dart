/// Read-only F-034 formula reference model.
///
/// This module is a presentation-neutral descriptor, not a second rules
/// implementation. Amounts, thresholds, week helpers, cardio factors, volume
/// gates, and quote selection are read from the approved domain/analytics
/// sources when the reference is built, so the explanation follows those
/// sources instead of copying their values into widgets.
library;

import '../../analytics/metric_registry.dart';
import '../../analytics/muscle_progress.dart' show effectiveStrengthLoadKg;
import '../../analytics/training_load_caution.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_types.dart';
import '../cardio/cardio_points.dart';
import '../economy/zen_coin_rules.dart';
import '../milestones/quote_day_index.dart';

/// App-bar title for the read-only formula reference.
const String formulaReferencePageTitle = 'Formula reference';

/// Page heading.
const String formulaReferenceHeading = 'How Zen Monkey calculates things';

/// Introductory sentence for the reference.
const String formulaReferenceIntro =
    'A plain-language map of the approved rules the app uses. Values come '
    'from the same domain code that runs the features.';

/// Read-only banner title.
const String formulaReferenceReadOnlyTitle = 'Read-only reference';

/// Read-only banner message.
const String formulaReferenceReadOnlyMessage =
    'Nothing on this page can be edited. There are no editable rates, raw '
    'data dumps, debug switches, or cheat controls, and opening it does not '
    'change your data.';

/// Approved non-medical disclaimer used by the training-load check.
const String formulaReferenceLoadDisclaimer =
    'General activity information, not medical advice.';

/// One explanation row inside a reference section.
final class FormulaReferenceItem {
  /// Creates a reference row.
  const FormulaReferenceItem({
    required this.id,
    required this.label,
    required this.detail,
  });

  /// Stable row ID, unique within its section.
  final String id;

  /// Short visible label.
  final String label;

  /// Current rule explanation.
  final String detail;
}

/// One read-only reference section.
final class FormulaReferenceSection {
  /// Creates a reference section.
  const FormulaReferenceSection({
    required this.id,
    required this.title,
    required this.summary,
    required this.items,
    required this.source,
  });

  /// Stable section ID.
  final String id;

  /// Visible section title.
  final String title;

  /// Short introduction to the section.
  final String summary;

  /// Explanation rows.
  final List<FormulaReferenceItem> items;

  /// Code and document references for the section.
  final String source;
}

/// Builds the approved D-64 field list from the live domain values.
List<FormulaReferenceSection> formulaReferenceSections() {
  final wrk04 = AnalyticsMetricRegistry.requireMetric('M-WRK-04');
  final coveragePercent = _formatNumber((wrk04.coverageRatioGate ?? 0) * 100);
  final minimumSessions = wrk04.minimumValidSessions ?? 0;
  final minimumRecords = wrk04.minimumValidRecords ?? 0;
  final recordNoun = minimumRecords == 1 ? 'set' : 'sets';
  final baselineWeeks = TrainingLoadCautionSelector.baselineWeeks;
  final thresholdPercent =
      TrainingLoadCautionSelector.thresholdPercentAboveBaseline;
  final thresholdMultiplier = 1 + thresholdPercent / 100;
  final onePoundKg = effectiveStrengthLoadKg(
    const WorkoutLoad.external(value: 1, unit: WeightUnit.lb),
  );
  final sampleDayIndex = localCalendarDayIndex(DateTime(2027, 1, 1));
  final lightFactor = _formatNumber(cardioPointMultiplier(EffortTier.light));
  final steadyFactor = _formatNumber(cardioPointMultiplier(EffortTier.steady));
  final hardFactor = _formatNumber(cardioPointMultiplier(EffortTier.hard));
  final unknownFactor = _formatNumber(cardioPointMultiplier(null));

  return List<FormulaReferenceSection>.unmodifiable([
    FormulaReferenceSection(
      id: 'zen-coins',
      title: 'Zen Coin rewards and caps',
      summary:
          'Zen Coins are local, append-only points. Rewards come from '
          'explicit app actions and spending is recorded as negative entries.',
      items: [
        FormulaReferenceItem(
          id: 'workout-reward',
          label: 'Workout reward',
          detail:
              'Light +${zenWorkoutReward(EffortTier.light)} · Steady '
              '+${zenWorkoutReward(EffortTier.steady)} · Hard '
              '+${zenWorkoutReward(EffortTier.hard)}. The amount follows the '
              'Light/Steady/Hard effort tag selected for the completion.',
        ),
        FormulaReferenceItem(
          id: 'meal-sleep-hydration',
          label: 'Meal, sleep, and hydration rewards',
          detail:
              'Meal with at least $zenMealMinimumColors approved colors: '
              '+$zenMealReward once per meal. Sleep inside your current '
              'two-bound target range: +$zenSleepTargetReward once per local '
              'night. Manual cups meeting your current daily target: '
              '+$zenHydrationTargetReward once per local day.',
        ),
        FormulaReferenceItem(
          id: 'weekly-attendance',
          label: 'Weekly attendance bonus',
          detail:
              '+$zenWeeklyAttendanceReward once per local week when at least '
              '$zenWeeklyAttendanceMinimumDays distinct local dates contain a '
              'completed manual set, counted from Monday through Sunday.',
        ),
        FormulaReferenceItem(
          id: 'blind-spot-week',
          label: 'Blind-spot-free week bonus',
          detail:
              '+$zenBlindSpotWeekReward once per local week when completed '
              'manual sets cover all $zenCanonicalMuscleGroupCount canonical '
              'muscle groups. Target and supporting groups both count toward '
              'coverage.',
        ),
        FormulaReferenceItem(
          id: 'spending-caps',
          label: 'Spending and caps',
          detail:
              'Retroactive log: $zenRetroactiveLogCost Zen Coins, at most '
              '$zenMaxRetroactiveLogsPerWeek per local Monday–Sunday week. '
              'Philosophy Cards: $zenPhilosophyCardMinCost–'
              '$zenPhilosophyCardMaxCost Zen Coins. A spend that would make '
              'the balance negative is rejected.',
        ),
        FormulaReferenceItem(
          id: 'source-event-dedupe',
          label: 'One entry per source event',
          detail:
              'Each source event creates at most one ledger entry. Weekly '
              'bonuses use a local-week and bonus-type key, so re-evaluating '
              'the week cannot create a second entry.',
        ),
        FormulaReferenceItem(
          id: 'imported-history',
          label: 'Imported history and owner import',
          detail:
              'Ordinary imported or starter history never earns Zen Coins. '
              'The explicit owner-authorized journal import (D-50) may award '
              'the workout reward for each confirmed dated session, using the '
              'effort tier chosen in the import; those workout entries also '
              'count toward the displayed streak. Weekly attendance and '
              'blind-spot bonuses stay manual-only.',
        ),
        FormulaReferenceItem(
          id: 'streak-role',
          label: 'Streak role',
          detail:
              'The workout streak is display-only and never adds Zen Coins.',
        ),
      ],
      source:
          'Sources: D-07 and D-50 · docs/ECONOMY.md · '
          'lib/domain/economy/zen_coin_rules.dart · '
          'lib/domain/economy/zen_economy_service.dart',
    ),
    FormulaReferenceSection(
      id: 'cardio-points',
      title: 'Cardio points',
      summary:
          'Local movement points based on cardio minutes and effort. They are '
          'not Zen Coins, calories, or a medical measure.',
      items: [
        FormulaReferenceItem(
          id: 'points-formula',
          label: 'Points formula',
          detail:
              'Cardio minutes × effort multiplier: Light ×$lightFactor, '
              'Steady ×$steadyFactor, Hard ×$hardFactor, no effort tag '
              '×$unknownFactor. Only cardio sessions with a recorded duration '
              'above zero contribute.',
        ),
        FormulaReferenceItem(
          id: 'daily-weekly-buckets',
          label: 'Daily and weekly totals',
          detail:
              'Daily buckets use the captured local date. Weekly buckets use '
              'Monday–Sunday local weeks. Progress compares the last 7 local '
              'days with the 7 days immediately before them.',
        ),
        FormulaReferenceItem(
          id: 'imported-cardio',
          label: 'Imported cardio',
          detail:
              'Owner-imported cardio sessions with a duration are included '
              'under D-53. Missing durations are ignored, never invented.',
        ),
        FormulaReferenceItem(
          id: 'improvement',
          label: '7-day improvement',
          detail:
              '(last 7 points − previous 7 points) ÷ previous 7 points. With '
              'zero previous points, no improvement percentage is shown.',
        ),
      ],
      source: 'Source: D-55 · lib/domain/cardio/cardio_points.dart',
    ),
    FormulaReferenceSection(
      id: 'strength-volume',
      title: 'Strength volume',
      summary:
          'M-WRK-04 measures strength training volume from completed, '
          'load-bearing sets.',
      items: [
        FormulaReferenceItem(
          id: 'volume-formula',
          label: 'Volume formula',
          detail:
              'Volume = reps × effective load in kilograms. Pounds convert '
              'using 1 lb = ${_formatNumber(onePoundKg)} kg.',
        ),
        FormulaReferenceItem(
          id: 'eligible-sets',
          label: 'Completed sets only',
          detail:
              'Only completed sets in strength sessions count. Planned or '
              'incomplete sets add no volume.',
        ),
        FormulaReferenceItem(
          id: 'load-modes',
          label: 'Which loads count',
          detail:
              'External and added-bodyweight loads count. Assisted, '
              'bodyweight-only, band, and none loads add no volume. Added '
              'bodyweight counts only the added load; body mass is never '
              'guessed or added.',
        ),
        FormulaReferenceItem(
          id: 'coverage-gate',
          label: 'When volume is shown',
          detail:
              'M-WRK-04 requires at least $coveragePercent% records coverage, '
              'at least $minimumSessions valid sessions, and at least '
              '$minimumRecords valid load-bearing $recordNoun. Missing load '
              'or reps is unknown, not zero.',
        ),
        FormulaReferenceItem(
          id: 'precision-and-display',
          label: 'Precision and display',
          detail:
              'Volume is rounded half-up to the nearest whole kilogram for '
              'display. The app does not convert volume to calories, and '
              'analytics never displays body weight as a decimal.',
        ),
      ],
      source:
          'Sources: M-WRK-04 · docs/ANALYTICS.md · '
          'lib/analytics/analytics_engine.dart · '
          'lib/analytics/muscle_progress.dart',
    ),
    FormulaReferenceSection(
      id: 'muscle-attribution',
      title: 'Muscle attribution',
      summary:
          'Muscle progress splits strength volume across canonical muscle '
          'groups. It is training-volume information, not a measure of muscle '
          'size or recovery.',
      items: [
        FormulaReferenceItem(
          id: 'target-split',
          label: 'Target groups share the volume',
          detail:
              'Each set\'s volume is split once, equally across its target '
              'groups (1 ÷ target-group count each). Supporting groups '
              'receive no volume. A set with no target group stays '
              'unattributed.',
        ),
        FormulaReferenceItem(
          id: 'supporting-groups',
          label: 'Supporting groups count as sets only',
          detail:
              'A set counts once in the completed-set count for every group '
              'in its target and supporting groups. Supporting groups show '
              'set counts only, never volume.',
        ),
        FormulaReferenceItem(
          id: 'unmapped-sets',
          label: 'Unmapped sets',
          detail:
              'A set without a canonical mapping stays in total volume and '
              'coverage denominators but is not attributed to any group.',
        ),
        FormulaReferenceItem(
          id: 'mapping-source',
          label: 'Where groups come from',
          detail:
              'Groups come from the approved exercise taxonomy repository, '
              'never from free text, exercise names, or owner-import source '
              'groups.',
        ),
        FormulaReferenceItem(
          id: 'not-muscle-size',
          label: 'What the measure does not claim',
          detail:
              'Training volume by muscle group is not a measure of muscle '
              'size, activation, or recovery. No population norms, 1RM '
              'estimates, body-weight scaling, or calorie conversion are '
              'used.',
        ),
        FormulaReferenceItem(
          id: 'body-weight',
          label: 'Body weight',
          detail:
              'Body weight is never used as a set load, and neither analytics '
              'nor this reference displays body weight as a decimal.',
        ),
      ],
      source:
          'Sources: F-023 · docs/F023_MUSCLE_PROGRESS_CONTRACT.md · '
          'lib/analytics/muscle_progress.dart · '
          'lib/features/progress/muscle_progress_copy.dart',
    ),
    FormulaReferenceSection(
      id: 'load-check',
      title: 'Training load check',
      summary:
          'A neutral check that compares this week\'s strength volume with '
          'the same days of the previous four weeks.',
      items: [
        FormulaReferenceItem(
          id: 'windows',
          label: 'Windows compared',
          detail:
              'The current window is local Monday through today. Each '
              'baseline window is the same Monday-to-same-weekday prefix of '
              'one of the previous $baselineWeeks local weeks.',
        ),
        FormulaReferenceItem(
          id: 'threshold',
          label: 'Caution threshold',
          detail:
              'The check triggers when current week-to-date volume is at '
              'least ${_formatNumber(thresholdMultiplier)}× the average of '
              'the $baselineWeeks baseline windows ($thresholdPercent% above) '
              'and the baseline sum is greater than zero. Equality triggers '
              'the check.',
        ),
        FormulaReferenceItem(
          id: 'data-gates',
          label: 'Insufficient data',
          detail:
              'All ${baselineWeeks + 1} windows must pass the M-WRK-04 '
              'gates. If any window fails, is missing, or cannot be read, the '
              'check reports insufficient data and shows no comparison. '
              'Nothing is interpolated or zero-filled.',
        ),
        FormulaReferenceItem(
          id: 'imported-history',
          label: 'Imported history',
          detail:
              'Owner-imported workout history counts under D-53 and is '
              'labelled when it contributes. The check changes no logs, '
              'points, streak, or avatar.',
        ),
        FormulaReferenceItem(
          id: 'scope',
          label: 'Scope',
          detail:
              '$formulaReferenceLoadDisclaimer It is neutral training-load '
              'information and is read-only.',
        ),
      ],
      source:
          'Sources: F-028 · lib/analytics/training_load_caution.dart · '
          'lib/features/progress/training_load_caution_copy.dart · '
          'docs/CROSS_MODULE_CONSISTENCY.md',
    ),
    FormulaReferenceSection(
      id: 'weekly-streak',
      title: 'Weekly and streak bonuses',
      summary:
          'Weekly bonuses are evaluated from manual workout activity in the '
          'Monday–Sunday local week. The streak is a display metric.',
      items: [
        FormulaReferenceItem(
          id: 'local-week',
          label: 'Local week',
          detail:
              'Weeks run Monday through Sunday in the device\'s local '
              'calendar. A weekly ledger key uses that week\'s Monday date.',
        ),
        FormulaReferenceItem(
          id: 'weekly-attendance',
          label: 'Weekly attendance bonus',
          detail:
              '+$zenWeeklyAttendanceReward once per local week when at least '
              '$zenWeeklyAttendanceMinimumDays distinct local dates contain a '
              'completed manual set.',
        ),
        FormulaReferenceItem(
          id: 'blind-spot-week',
          label: 'Blind-spot-free week bonus',
          detail:
              '+$zenBlindSpotWeekReward once per local week when completed '
              'manual sets cover all $zenCanonicalMuscleGroupCount canonical '
              'muscle groups. Target and supporting groups both count toward '
              'coverage.',
        ),
        FormulaReferenceItem(
          id: 'weekly-dedupe',
          label: 'Weekly dedupe',
          detail:
              'Each weekly bonus is paid at most once per local week. Weekly '
              'attendance and blind-spot-free week bonuses are manual-only; '
              'ordinary imported history and owner-imported history do not '
              'earn them.',
        ),
        FormulaReferenceItem(
          id: 'streak-definition',
          label: 'Workout streak',
          detail:
              'The workout streak counts consecutive local calendar dates '
              'ending today or yesterday with a positive workout ledger '
              'entry. A missed day ends the streak; if today has no workout '
              'yet, a streak ending yesterday still counts.',
        ),
        FormulaReferenceItem(
          id: 'streak-role',
          label: 'Streak role',
          detail:
              'The streak is display-only and never adds Zen Coins. '
              'Owner-import workout entries under D-50 count toward the '
              'streak; ordinary imported history does not.',
        ),
      ],
      source:
          'Sources: D-07 and D-50 · docs/ECONOMY.md · '
          'lib/domain/economy/zen_coin_rules.dart · '
          'lib/domain/economy/zen_scoreboard_calculator.dart',
    ),
    FormulaReferenceSection(
      id: 'daily-quote',
      title: 'Daily quote index',
      summary:
          'The daily reflection and the optional daily-wisdom reminder select '
          'a local quote deterministically from the local calendar date.',
      items: [
        FormulaReferenceItem(
          id: 'day-index',
          label: 'Local-date day index',
          detail:
              'Read the local date\'s year, month, and day as UTC midnight, '
              'then count whole days since 1970-01-01. Example: 2027-01-01 '
              'has day index $sampleDayIndex.',
        ),
        FormulaReferenceItem(
          id: 'quote-selection',
          label: 'Quote selection',
          detail:
              'With N accepted local quotes, the chosen index is the '
              'non-negative remainder of day index ÷ N. On Home, "Show '
              'another" adds 1 to the offset before taking the remainder. '
              'The reminder uses the unmodified day index.',
        ),
        FormulaReferenceItem(
          id: 'empty-library',
          label: 'Empty library',
          detail:
              'If the local quote library is empty, Home shows its empty '
              'state and the local reminder uses the generic reflection '
              'fallback.',
        ),
        FormulaReferenceItem(
          id: 'local-only',
          label: 'Local only',
          detail:
              'Daily reflection and daily-wisdom reminders are deterministic '
              'from the local date. Reminders are opt-in and device-local; no '
              'server push, network call, or remote quote selection is '
              'involved.',
        ),
      ],
      source:
          'Sources: lib/features/milestones/daily_quote_card.dart · '
          'lib/features/notifications/daily_wisdom_schedule_planner.dart · '
          'lib/domain/milestones/quote_day_index.dart',
    ),
  ]);
}

String _formatNumber(num value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toString();
}

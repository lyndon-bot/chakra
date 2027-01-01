import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/metric_registry.dart';
import 'package:zen_monkey/analytics/muscle_progress.dart';
import 'package:zen_monkey/analytics/training_load_caution.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/cardio/cardio_points.dart';
import 'package:zen_monkey/domain/economy/zen_coin_rules.dart';
import 'package:zen_monkey/domain/milestones/quote_day_index.dart';
import 'package:zen_monkey/domain/reference/formula_reference.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_schedule_planner.dart';
import 'package:zen_monkey/features/progress/training_load_caution_copy.dart';

FormulaReferenceSection _section(String id) =>
    formulaReferenceSections().firstWhere((section) => section.id == id);

String _textFor(FormulaReferenceSection section) {
  return [
    section.title,
    section.summary,
    for (final item in section.items) ...[item.label, item.detail],
    section.source,
  ].join('\n');
}

void main() {
  group('F-034 formula reference descriptor', () {
    test('covers the approved D-64 field list in order with unique IDs', () {
      final sections = formulaReferenceSections();
      expect(sections.map((section) => section.id).toList(), [
        'zen-coins',
        'cardio-points',
        'strength-volume',
        'muscle-attribution',
        'load-check',
        'weekly-streak',
        'daily-quote',
      ]);
      expect(sections.map((section) => section.id).toSet(), hasLength(7));
      for (final section in sections) {
        expect(section.title, isNotEmpty, reason: section.id);
        expect(section.summary, isNotEmpty, reason: section.id);
        expect(section.items, isNotEmpty, reason: section.id);
        expect(section.source, contains('lib/'), reason: section.id);
        final itemIds = section.items.map((item) => item.id).toList();
        expect(
          itemIds.toSet(),
          hasLength(itemIds.length),
          reason: 'duplicate item ID in ${section.id}',
        );
      }
    });

    test('Zen Coin section mirrors the approved D-07 constants', () {
      expect(zenWorkoutLightReward, 10);
      expect(zenWorkoutSteadyReward, 20);
      expect(zenWorkoutHardReward, 30);
      expect(zenWorkoutReward(EffortTier.light), 10);
      expect(zenWorkoutReward(EffortTier.steady), 20);
      expect(zenWorkoutReward(EffortTier.hard), 30);
      expect(zenMealReward, 5);
      expect(zenMealMinimumColors, 3);
      expect(zenSleepTargetReward, 10);
      expect(zenHydrationTargetReward, 5);
      expect(zenWeeklyAttendanceReward, 50);
      expect(zenWeeklyAttendanceMinimumDays, 3);
      expect(zenBlindSpotWeekReward, 30);
      expect(zenCanonicalMuscleGroupCount, 24);
      expect(zenRetroactiveLogCost, 10);
      expect(zenMaxRetroactiveLogsPerWeek, 2);
      expect(zenPhilosophyCardMinCost, 20);
      expect(zenPhilosophyCardMaxCost, 50);

      final text = _textFor(_section('zen-coins'));
      expect(text, contains('Light +10 · Steady +20 · Hard +30'));
      expect(text, contains('Meal with at least 3 approved colors: +5'));
      expect(text, contains('+10 once per local night'));
      expect(text, contains('+5 once per local day'));
      expect(text, contains('+50 once per local week'));
      expect(text, contains('at least 3 distinct local dates'));
      expect(text, contains('+30 once per local week'));
      expect(text, contains('all 24 canonical muscle groups'));
      expect(text, contains('Retroactive log: 10 Zen Coins'));
      expect(text, contains('at most 2 per local Monday–Sunday week'));
      expect(text, contains('Philosophy Cards: 20–50 Zen Coins'));
      expect(text, contains('at most one ledger entry'));
      expect(text, contains('owner-authorized journal import (D-50)'));
      expect(text, contains('display-only and never adds Zen Coins'));
      expect(
        _section('zen-coins').source,
        contains('lib/domain/economy/zen_coin_rules.dart'),
      );
      expect(_section('zen-coins').source, contains('docs/ECONOMY.md'));
    });

    test('cardio section mirrors the point multiplier helpers', () {
      expect(cardioPointMultiplier(EffortTier.light), 1.0);
      expect(cardioPointMultiplier(EffortTier.steady), 1.5);
      expect(cardioPointMultiplier(EffortTier.hard), 2.0);
      expect(cardioPointMultiplier(null), 1.0);

      final text = _textFor(_section('cardio-points'));
      expect(
        text,
        contains(
          'Cardio minutes × effort multiplier: Light ×1, Steady ×1.5, '
          'Hard ×2, no effort tag ×1.',
        ),
      );
      expect(
        text,
        contains(
          'Only cardio sessions with a recorded duration above zero contribute.',
        ),
      );
      expect(text, contains('Monday–Sunday local weeks'));
      expect(
        text,
        contains('Owner-imported cardio sessions with a duration are included'),
      );
      expect(
        text,
        contains('(last 7 points − previous 7 points) ÷ previous 7 points'),
      );
      expect(
        text,
        contains(
          'With zero previous points, no improvement percentage is shown.',
        ),
      );
      expect(_section('cardio-points').source, contains('cardio_points.dart'));
    });

    test('strength section mirrors M-WRK-04 load, gate, and precision rules', () {
      final wrk04 = AnalyticsMetricRegistry.requireMetric('M-WRK-04');
      expect(wrk04.coverageRatioGate, 0.8);
      expect(wrk04.minimumValidSessions, 2);
      expect(wrk04.minimumValidRecords, 1);
      final onePoundKg = effectiveStrengthLoadKg(
        const WorkoutLoad.external(value: 1, unit: WeightUnit.lb),
      );
      expect(onePoundKg, closeTo(0.45359237, 1e-12));
      expect(
        strengthSetVolumeKg(
          reps: 10,
          load: const WorkoutLoad.external(value: 1, unit: WeightUnit.lb),
        ),
        closeTo(4.5359237, 1e-12),
      );

      final text = _textFor(_section('strength-volume'));
      expect(
        text,
        contains(
          'Volume = reps × effective load in kilograms. Pounds convert using 1 lb = 0.45359237 kg.',
        ),
      );
      expect(text, contains('Only completed sets in strength sessions count.'));
      expect(text, contains('External and added-bodyweight loads count.'));
      expect(
        text,
        contains(
          'Assisted, bodyweight-only, band, and none loads add no volume.',
        ),
      );
      expect(text, contains('body mass is never guessed or added'));
      expect(
        text,
        contains(
          'M-WRK-04 requires at least 80% records coverage, at least 2 valid '
          'sessions, and at least 1 valid load-bearing set.',
        ),
      );
      expect(text, contains('Missing load or reps is unknown, not zero.'));
      expect(text, contains('rounded half-up to the nearest whole kilogram'));
      expect(text, contains('does not convert volume to calories'));
      expect(text, contains('never displays body weight as a decimal'));
      expect(_section('strength-volume').source, contains('M-WRK-04'));
    });

    test(
      'muscle section keeps the approved attribution and no-size claims',
      () {
        expect(
          AnalyticsMetricRegistry.canonicalMuscleGroupIds,
          hasLength(zenCanonicalMuscleGroupCount),
        );
        final text = _textFor(_section('muscle-attribution'));
        expect(text, contains('split once, equally across its target groups'));
        expect(text, contains('Supporting groups receive no volume.'));
        expect(
          text,
          contains('A set with no target group stays unattributed.'),
        );
        expect(
          text,
          contains('Supporting groups show set counts only, never volume.'),
        );
        expect(
          text,
          contains(
            'stays in total volume and coverage denominators but is not '
            'attributed to any group.',
          ),
        );
        expect(
          text,
          contains(
            'approved exercise taxonomy repository, never from free text',
          ),
        );
        expect(
          text,
          contains('not a measure of muscle size, activation, or recovery'),
        );
        expect(
          text,
          contains(
            'No population norms, 1RM estimates, body-weight scaling, or '
            'calorie conversion are used.',
          ),
        );
        expect(text, contains('never used as a set load'));
        expect(text, contains('displays body weight as a decimal'));
        expect(
          _section('muscle-attribution').source,
          contains('F023_MUSCLE_PROGRESS_CONTRACT.md'),
        );
      },
    );

    test(
      'load-check section mirrors the 25% threshold and approved wording',
      () {
        expect(TrainingLoadCautionSelector.baselineWeeks, 4);
        expect(TrainingLoadCautionSelector.thresholdPercentAboveBaseline, 25);
        final text = _textFor(_section('load-check'));
        expect(
          text,
          contains(
            'at least 1.25× the average of the 4 baseline windows (25% above)',
          ),
        );
        expect(text, contains('All 5 windows must pass the M-WRK-04 gates.'));
        expect(
          text,
          contains('Owner-imported workout history counts under D-53'),
        );
        expect(text, contains('Nothing is interpolated or zero-filled.'));
        expect(text, contains(formulaReferenceLoadDisclaimer));
        expect(
          trainingLoadCautionBody,
          contains(formulaReferenceLoadDisclaimer),
        );
        expect('medical advice'.allMatches(text.toLowerCase()), hasLength(1));
        final forbidden = RegExp(
          r'\b(diagnos\w*|treatment|injury\w*|severity|risk\w*|warning\w*|'
          r'monitor\w*|safe\w*)\b',
          caseSensitive: false,
          unicode: true,
        );
        expect(forbidden.hasMatch(text), isFalse, reason: text);
      },
    );

    test('weekly and streak section mirrors D-07/D-50 values and roles', () {
      final text = _textFor(_section('weekly-streak'));
      expect(
        text,
        contains(
          '+50 once per local week when at least 3 distinct local dates '
          'contain a completed manual set.',
        ),
      );
      expect(
        text,
        contains(
          '+30 once per local week when completed manual sets cover all 24 '
          'canonical muscle groups.',
        ),
      );
      expect(
        text,
        contains('Each weekly bonus is paid at most once per local week.'),
      );
      expect(
        text,
        contains(
          'ordinary imported history and owner-imported history do not earn '
          'them.',
        ),
      );
      expect(
        text,
        contains(
          'consecutive local calendar dates ending today or yesterday with a '
          'positive workout ledger entry.',
        ),
      );
      expect(
        text,
        contains('The streak is display-only and never adds Zen Coins.'),
      );
      expect(
        text,
        contains(
          'Owner-import workout entries under D-50 count toward the streak',
        ),
      );
      expect(
        _section('weekly-streak').source,
        contains('zen_scoreboard_calculator.dart'),
      );
    });

    test(
      'daily quote section mirrors the day-index and quote-selection helpers',
      () {
        for (final date in [
          DateTime(1970, 1, 1),
          DateTime(2024, 2, 29),
          DateTime(2026, 12, 31),
          DateTime(2027, 1, 1),
        ]) {
          final expected =
              DateTime.utc(
                date.year,
                date.month,
                date.day,
              ).millisecondsSinceEpoch ~/
              Duration.millisecondsPerDay;
          expect(
            localCalendarDayIndex(date),
            expected,
            reason: date.toString(),
          );
          expect(dailyWisdomDayIndex(date), expected, reason: date.toString());
        }
        expect(
          dailyQuoteIndexForDay(dayIndex: 20819, quoteCount: 62),
          20819 % 62,
        );
        expect(dailyQuoteIndexForDay(dayIndex: -1, quoteCount: 5), 4);
        expect(
          () => dailyQuoteIndexForDay(dayIndex: 0, quoteCount: 0),
          throwsArgumentError,
        );
        final planned = planDailyWisdomSchedule(
          nowLocal: DateTime(2027, 1, 1, 7),
          quoteCount: 62,
        );
        for (final day in planned) {
          expect(
            day.quoteIndex,
            dailyQuoteIndexForDay(dayIndex: day.dayIndex, quoteCount: 62),
          );
        }

        final text = _textFor(_section('daily-quote'));
        expect(text, contains('Example: 2027-01-01 has day index 20819.'));
        expect(text, contains('non-negative remainder of day index ÷ N'));
        expect(text, contains('The reminder uses the unmodified day index.'));
        expect(text, contains('Home shows its empty state'));
        expect(
          text,
          contains(
            'no server push, network call, or remote quote selection is '
            'involved.',
          ),
        );
      },
    );

    test('Home quote card and reminder planner share the day-index helper', () {
      final quoteCard = File(
        'lib/features/milestones/daily_quote_card.dart',
      ).readAsStringSync();
      expect(quoteCard, contains('localCalendarDayIndex'));
      expect(quoteCard, contains('dailyQuoteIndexForDay'));
      final planner = File(
        'lib/features/notifications/daily_wisdom_schedule_planner.dart',
      ).readAsStringSync();
      expect(planner, contains('localCalendarDayIndex'));
      expect(planner, contains('dailyQuoteIndexForDay'));
    });
  });
}

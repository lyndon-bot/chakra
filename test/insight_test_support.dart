import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';
import 'package:zen_monkey/features/insights/insights.dart';

import 'analytics_test_support.dart';

/// Seeds current/baseline fixtures for every implemented metric family.
///
/// Anchor date is 2026-12-30 (Wednesday):
/// - calendar week current 2026-12-28..30, baseline prefix 2026-12-21..23;
/// - rolling-7 current 2026-12-24..30, baseline 2026-12-17..23.
void seedInsightFixtures(
  FakeAnalyticsSource source,
  FakeDomainOutputs domain, {
  bool usageEventsOptIn = false,
}) {
  source.profile = profileSnapshot(usageEventsOptIn: usageEventsOptIn);

  source.workoutSessions = [
    workoutSession(id: 1, localDate: LocalDate(2026, 12, 28)),
    workoutSession(id: 2, localDate: LocalDate(2026, 12, 29)),
    workoutSession(id: 11, localDate: LocalDate(2026, 12, 21)),
    workoutSession(id: 12, localDate: LocalDate(2026, 12, 22)),
  ];
  source.workoutSets = [
    workoutSet(
      id: 101,
      workoutLogId: 1,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 28),
    ),
    workoutSet(
      id: 102,
      workoutLogId: 2,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 29),
    ),
    workoutSet(
      id: 111,
      workoutLogId: 11,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 21),
    ),
    workoutSet(
      id: 112,
      workoutLogId: 12,
      exerciseId: 'ex-chest',
      localDate: LocalDate(2026, 12, 22),
    ),
  ];
  domain.exerciseMappings = {
    'ex-chest': const AnalyticsExerciseMapping(
      exerciseId: 'ex-chest',
      targetGroupIds: {'chest'},
      supportingGroupIds: {'triceps'},
    ),
  };

  final sleepDates = <LocalDate>[
    for (var day = 17; day <= 23; day++) LocalDate(2026, 12, day),
    for (var day = 24; day <= 30; day++) LocalDate(2026, 12, day),
  ];
  source.sleepNights = [
    for (var index = 0; index < sleepDates.length; index++)
      sleepNight(
        id: 200 + index,
        localNightDate: sleepDates[index],
        recoveryScore: 70,
      ),
  ];

  final mealDates = sleepDates;
  source.meals = [
    for (var index = 0; index < mealDates.length; index++)
      meal(
        id: 300 + index,
        localDate: mealDates[index],
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        processingLevel: ProcessingLevel.whole,
        fiberRichness: MealQualityRating.high,
        proteinSourceQuality: ProteinSourceQuality.high,
        waterContent: MealQualityRating.high,
      ),
  ];

  source.waterLogs = [
    for (var index = 0; index < mealDates.length; index++)
      waterLog(id: 400 + index, localDate: mealDates[index], cups: 8),
  ];

  source.ledgerEntries = [
    ledgerRow(id: 500, localDate: LocalDate(2026, 12, 28), balanceAfter: 110),
    ledgerRow(id: 501, localDate: LocalDate(2026, 12, 29), balanceAfter: 120),
    ledgerRow(id: 510, localDate: LocalDate(2026, 12, 21), balanceAfter: 100),
  ];
  domain.balances['2026-12-30'] = ledgerBalance(
    balance: 120,
    totalEarned: 120,
    through: LocalDate(2026, 12, 30),
  );
  domain.balances['2026-12-23'] = ledgerBalance(
    balance: 100,
    totalEarned: 100,
    through: LocalDate(2026, 12, 23),
  );
  domain.scoreboards['2026-12-30'] = scoreboard(
    balance: 120,
    totalEarned: 120,
    completedPracticeCount: 2,
    currentWorkoutStreak: 3,
    lastWorkoutLocalDate: LocalDate(2026, 12, 29),
  );
  domain.scoreboards['2026-12-23'] = scoreboard(
    balance: 100,
    totalEarned: 100,
    completedPracticeCount: 2,
    currentWorkoutStreak: 2,
    lastWorkoutLocalDate: LocalDate(2026, 12, 22),
  );
  domain.avatarState = AnalyticsAvatarState(
    zenStability: const AnalyticsAvatarScore.known(63.4),
    muscleDefinition: const AnalyticsAvatarScore.known(80),
    postureLightness: const AnalyticsAvatarScore.known(70),
    coatLuster: const AnalyticsAvatarScore.known(60),
    mentalVitality: const AnalyticsAvatarScore.known(50),
    zenAura: const AnalyticsAvatarScore.known(65),
    stage: 3,
    fourDimensionBalance: const AnalyticsAvatarScore.known(65),
    hydration: const AnalyticsAvatarScore.known(75),
    asOfLocalDate: analyticsAnchor,
  );
  source.goalRows = [
    goalRow(
      id: 600,
      metricKey: 'M-HYD-01',
      targetValue: 7,
      currentValue: 7,
      periodStart: LocalDate(2026, 12, 28),
      periodEnd: LocalDate(2027, 1, 3),
    ),
  ];
  domain.activeGoal = goalProgress(
    goalId: 600,
    progress: 1,
    currentValue: 7,
    targetValue: 7,
    periodStart: LocalDate(2026, 12, 28),
    periodEnd: LocalDate(2027, 1, 3),
  );

  source.usageEvents = [
    usageContextRow(
      id: 1,
      screenId: 'home',
      localDate: LocalDate(2026, 12, 28),
    ),
    usageContextRow(
      id: 2,
      screenId: 'training',
      localDate: LocalDate(2026, 12, 29),
    ),
    usageContextRow(
      id: 3,
      screenId: 'nutrition',
      localDate: LocalDate(2026, 12, 30),
    ),
    usageContextRow(
      id: 4,
      screenId: 'profile',
      localDate: LocalDate(2026, 12, 29),
    ),
    // Out-of-window and non-allowlisted rows must be filtered by presentation.
    usageContextRow(id: 5, screenId: 'home', localDate: LocalDate(2026, 12, 1)),
    usageContextRow(
      id: 6,
      screenId: 'secret-screen',
      localDate: LocalDate(2026, 12, 29),
    ),
  ];
}

AnalyticsWindow insightWeekWindow({bool partial = true}) => AnalyticsWindow(
  grain: AnalyticsGrain.week,
  start: LocalDate(2026, 12, 28),
  end: LocalDate(2026, 12, 30),
  partial: partial,
);

AnalyticsWindow insightRolling7Window() => AnalyticsWindow(
  grain: AnalyticsGrain.rolling7,
  start: LocalDate(2026, 12, 24),
  end: LocalDate(2026, 12, 30),
  partial: false,
);

AnalyticsBaseline insightBaseline({
  num value = 2,
  AnalyticsWindow? window,
  AnalyticsTarget? target,
}) {
  return AnalyticsBaseline(
    kind: 'previous_equal_length',
    value: value,
    window:
        window ??
        AnalyticsWindow(
          grain: AnalyticsGrain.week,
          start: LocalDate(2026, 12, 21),
          end: LocalDate(2026, 12, 23),
          partial: true,
        ),
    target: target,
  );
}

String insightCopyKey(
  String metricId,
  AnalyticsDisplayState state, {
  AnalyticsBaseline? baseline,
}) {
  return switch (state) {
    AnalyticsDisplayState.ready =>
      baseline != null
          ? 'insight.$metricId.vs_previous'
          : 'insight.$metricId.current',
    AnalyticsDisplayState.insufficientData =>
      'insight.$metricId.insufficient_data',
    AnalyticsDisplayState.noBaseline => 'insight.$metricId.no_baseline',
    AnalyticsDisplayState.empty => 'insight.$metricId.empty',
  };
}

/// Builds synthetic card data for pure mapping/widget tests.
InsightCardData insightCardData({
  String metricId = 'M-WRK-01',
  String? insightId,
  AnalyticsWindow? window,
  num? value = 3,
  String? unit,
  Map<String, Object?>? valueComponents,
  AnalyticsBaseline? baseline,
  bool withBaseline = true,
  AnalyticsTarget? target,
  num? delta,
  double? deltaPercent,
  AnalyticsDirection? direction,
  AnalyticsCoverage? coverage,
  List<AnalyticsSourceRef> actionRefs = const [],
  int? actionRefCount,
  List<AnalyticsContextRef> contextRefs = const [],
  bool contextConsentEnabled = false,
  AnalyticsDisplayState displayState = AnalyticsDisplayState.ready,
  String? reasonCode,
  int importedSourceRowCount = 0,
  String? copyKey,
}) {
  final spec = AnalyticsMetricRegistry.byId[metricId];
  final resolvedWindow =
      window ??
      AnalyticsWindow(
        grain: spec?.defaultGrain ?? AnalyticsGrain.rolling7,
        start: LocalDate(2026, 12, 24),
        end: LocalDate(2026, 12, 30),
        partial: false,
      );
  final resolvedBaseline = withBaseline
      ? (baseline ??
            (displayState == AnalyticsDisplayState.ready ||
                    displayState == AnalyticsDisplayState.noBaseline
                ? insightBaseline(value: 2)
                : null))
      : null;
  final resolvedDelta =
      delta ?? (resolvedBaseline != null && value != null ? value - 2 : null);
  final resolvedDirection =
      direction ??
      (resolvedDelta == null
          ? null
          : resolvedDelta > 0
          ? AnalyticsDirection.up
          : resolvedDelta < 0
          ? AnalyticsDirection.down
          : AnalyticsDirection.stable);
  final insight = AnalyticsInsight(
    schemaVersion: analyticsInsightSchemaVersion,
    insightId: insightId ?? 'sha1:test-$metricId',
    metricId: metricId,
    window: resolvedWindow,
    value: value,
    unit: unit ?? spec?.unit ?? 'sessions',
    valueComponents: valueComponents,
    baseline: resolvedBaseline,
    target: target,
    delta: resolvedDelta,
    deltaPercent: deltaPercent ?? (resolvedDelta != null ? 50 : null),
    direction: resolvedDirection,
    improvementSign: spec?.improvementSign ?? AnalyticsImprovementSign.up,
    coverage:
        coverage ??
        const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.records,
          observed: 3,
          expected: 3,
          ratio: 1,
          status: AnalyticsCoverageStatus.complete,
          minimumMet: true,
        ),
    actionRefs: actionRefs,
    actionRefCount: actionRefCount ?? actionRefs.length,
    contextRefs: contextRefs,
    copyKey:
        copyKey ??
        insightCopyKey(metricId, displayState, baseline: resolvedBaseline),
    displayState: displayState,
    reasonCode: reasonCode,
    generatedAt: analyticsNowUtc,
    primaryOrigin: RecordOrigin.manual,
    importedSourceRowCount: importedSourceRowCount,
  );
  return InsightCardData.fromInsight(
    insight,
    contextConsentEnabled: contextConsentEnabled,
    contextRefs: contextConsentEnabled
        ? contextRefs
        : const <AnalyticsContextRef>[],
  );
}

AnalyticsContextRef insightContextRef({
  required int eventId,
  String screenId = 'home',
  LocalDate? localDate,
}) {
  return AnalyticsContextRef(
    eventId: eventId,
    screenId: screenId,
    localDate: localDate ?? LocalDate(2026, 12, 28),
  );
}

import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

final LocalDate analyticsAnchor = LocalDate(2026, 12, 30);
final DateTime analyticsNowUtc = DateTime.utc(2026, 12, 30, 18);
final DateTime analyticsBaseUtc = DateTime.utc(2026, 12, 30, 12);

class FixedLocalDayService implements LocalDayService {
  FixedLocalDayService({required this.instantUtc, required this.localDate});

  final DateTime instantUtc;
  final LocalDate localDate;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => localDate;
}

class FakeAnalyticsSource implements AnalyticsSourceRepository {
  List<AnalyticsWorkoutSessionRow> workoutSessions = [];
  List<AnalyticsWorkoutSetRow> workoutSets = [];
  List<AnalyticsMealRow> meals = [];
  List<AnalyticsSleepRow> sleepNights = [];
  List<AnalyticsWaterRow> waterLogs = [];
  List<AnalyticsGoalRow> goalRows = [];
  List<AnalyticsLedgerRow> ledgerEntries = [];
  List<AnalyticsUsageContextRow> usageEvents = [];
  AnalyticsProfileSnapshot? profile;

  Set<AnalyticsSourceRef> missingRefs = {};
  int totalReads = 0;
  int resolveCalls = 0;
  int invalidationsListenCount = 0;
  final List<String> calls = [];

  @override
  Future<List<AnalyticsWorkoutSessionRow>> readWorkoutSessions({
    required LocalDateRange range,
  }) async {
    _record('sessions', range);
    return _inRange(workoutSessions, range, (row) => row.localDate);
  }

  @override
  Future<List<AnalyticsWorkoutSetRow>> readWorkoutSets({
    required LocalDateRange range,
    bool includeIncomplete = false,
  }) async {
    _record('sets', range);
    return _inRange(
      workoutSets.where(
        (row) => includeIncomplete || row.completedAtUtc != null,
      ),
      range,
      (row) => row.localDate,
    );
  }

  @override
  Future<LocalDate?> readEarliestCompletedStrengthSetLocalDate() async {
    totalReads++;
    calls.add('earliest');
    final strengthSessionIds = workoutSessions
        .where((row) => row.kind == WorkoutKind.strength)
        .map((row) => row.id)
        .toSet();
    final dates =
        workoutSets
            .where(
              (row) =>
                  row.completedAtUtc != null &&
                  strengthSessionIds.contains(row.workoutLogId),
            )
            .map((row) => row.localDate)
            .toList()
          ..sort();
    return dates.isEmpty ? null : dates.first;
  }

  @override
  Future<List<AnalyticsMealRow>> readMeals({
    required LocalDateRange range,
  }) async {
    _record('meals', range);
    return _inRange(meals, range, (row) => row.localDate);
  }

  @override
  Future<List<AnalyticsSleepRow>> readSleepNights({
    required LocalDateRange range,
  }) async {
    _record('sleep', range);
    return _inRange(sleepNights, range, (row) => row.localNightDate);
  }

  @override
  Future<List<AnalyticsWaterRow>> readWaterLogs({
    required LocalDateRange range,
  }) async {
    _record('water', range);
    return _inRange(waterLogs, range, (row) => row.localDate);
  }

  @override
  Future<List<AnalyticsGoalRow>> readGoalRows({bool? activeOnly}) async {
    totalReads++;
    calls.add('goals:${activeOnly ?? 'all'}');
    if (activeOnly == true) {
      return goalRows.where((row) => row.active).toList();
    }
    return List.of(goalRows);
  }

  @override
  Future<List<AnalyticsLedgerRow>> readLedgerEntries({
    required LocalDateRange range,
  }) async {
    _record('ledger', range);
    return _inRange(ledgerEntries, range, (row) => row.localDate);
  }

  @override
  Future<AnalyticsProfileSnapshot?> readProfileSnapshot() async {
    totalReads++;
    calls.add('profile');
    return profile;
  }

  @override
  Future<List<AnalyticsUsageContextRow>> readUsageContext({
    required LocalDateRange range,
  }) async {
    _record('usage', range);
    return _inRange(usageEvents, range, (row) => row.localDate);
  }

  @override
  Future<AnalyticsProvenanceBatch> resolveProvenance(
    Iterable<AnalyticsSourceRef> refs,
  ) async {
    totalReads++;
    resolveCalls++;
    final records = <AnalyticsProvenanceRecord>[];
    final missing = <AnalyticsSourceRef>[];
    for (final ref in refs) {
      if (missingRefs.contains(ref)) {
        missing.add(ref);
      } else {
        records.add(
          AnalyticsProvenanceRecord(
            ref: ref,
            localDate: analyticsAnchor,
            occurredAtUtc: analyticsBaseUtc,
            origin: RecordOrigin.manual,
            updatedAtUtc: analyticsBaseUtc,
          ),
        );
      }
    }
    return AnalyticsProvenanceBatch(records: records, missingRefs: missing);
  }

  @override
  Stream<AnalyticsSourceInvalidation> get invalidations =>
      Stream<AnalyticsSourceInvalidation>.multi((controller) {
        invalidationsListenCount++;
        controller.close();
      });

  void _record(String name, LocalDateRange range) {
    totalReads++;
    calls.add('$name:$range');
  }

  List<T> _inRange<T>(
    Iterable<T> rows,
    LocalDateRange range,
    LocalDate Function(T row) dateOf,
  ) => rows.where((row) => range.contains(dateOf(row))).toList();
}

class FakeDomainOutputs extends AnalyticsDomainOutputs {
  FakeDomainOutputs();

  final Map<String, ZenLedgerBalance?> balances = {};
  final Map<String, ZenScoreboard?> scoreboards = {};
  final Map<int, double?> recoveryScores = {};
  Map<String, AnalyticsExerciseMapping> exerciseMappings = {};
  final List<String> calls = [];
  AnalyticsAvatarState? avatarState;
  AnalyticsGoalProgress? activeGoal;

  @override
  Future<ZenLedgerBalance?> readBalance({required LocalDate through}) async {
    calls.add('balance:${through.iso8601}');
    return balances[through.iso8601];
  }

  @override
  Future<ZenScoreboard?> readScoreboard({required LocalDate today}) async {
    calls.add('scoreboard:${today.iso8601}');
    return scoreboards[today.iso8601];
  }

  @override
  Future<AnalyticsAvatarState?> readAvatarState({
    required LocalDate asOf,
  }) async {
    calls.add('avatar:${asOf.iso8601}');
    return avatarState;
  }

  @override
  Future<AnalyticsGoalProgress?> readActiveGoal({
    required LocalDate today,
  }) async {
    calls.add('goal:${today.iso8601}');
    return activeGoal;
  }

  @override
  double? recoveryScoreFor(AnalyticsSleepRow night) {
    calls.add('recovery:${night.id}');
    if (recoveryScores.containsKey(night.id)) {
      return recoveryScores[night.id];
    }
    return night.recoveryScore;
  }

  @override
  Future<AnalyticsExerciseMapping?> readExerciseMapping(
    String exerciseId,
  ) async {
    calls.add('mapping:$exerciseId');
    return exerciseMappings[exerciseId];
  }
}

AnalyticsEngine buildAnalyticsEngine(
  FakeAnalyticsSource source, {
  AnalyticsDomainOutputs? domain,
  LocalDate? today,
  DateTime? nowUtc,
}) {
  final localDate = today ?? analyticsAnchor;
  return AnalyticsEngine(
    source: source,
    localDayService: FixedLocalDayService(
      instantUtc: nowUtc ?? analyticsNowUtc,
      localDate: localDate,
    ),
    domainOutputs: domain ?? FakeDomainOutputs(),
  );
}

AnalyticsWorkoutSessionRow workoutSession({
  required int id,
  LocalDate? localDate,
  WorkoutKind kind = WorkoutKind.strength,
  int? durationMin,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? updatedAtUtc,
}) {
  return AnalyticsWorkoutSessionRow(
    id: id,
    planId: null,
    kind: kind,
    localDate: localDate ?? analyticsAnchor,
    startedAtUtc: null,
    durationMin: durationMin,
    effortTier: null,
    rpe: null,
    origin: origin,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: updatedAtUtc ?? analyticsBaseUtc,
  );
}

AnalyticsWorkoutSetRow workoutSet({
  required int id,
  required int workoutLogId,
  String exerciseId = 'exercise-1',
  int? reps = 10,
  int? durationSeconds,
  WorkoutLoad load = const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
  LocalDate? localDate,
  RecordOrigin origin = RecordOrigin.manual,
  bool completed = true,
  DateTime? completedAtUtc,
  DateTime? updatedAtUtc,
  DateTime? startedAtUtc,
  int? activeSeconds,
}) {
  return AnalyticsWorkoutSetRow(
    id: id,
    workoutLogId: workoutLogId,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: id,
    localDate: localDate ?? analyticsAnchor,
    reps: reps,
    durationSeconds: durationSeconds,
    load: load,
    rpe: null,
    completedAtUtc: completed ? (completedAtUtc ?? analyticsBaseUtc) : null,
    origin: origin,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: updatedAtUtc ?? analyticsBaseUtc,
    startedAtUtc: startedAtUtc,
    activeSeconds: activeSeconds,
  );
}

AnalyticsMealRow meal({
  required int id,
  LocalDate? localDate,
  Set<MealColor> colors = const {},
  ProcessingLevel? processingLevel,
  MealQualityRating? fiberRichness,
  ProteinSourceQuality? proteinSourceQuality,
  MealQualityRating? waterContent,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return AnalyticsMealRow(
    id: id,
    mealType: null,
    colors: colors,
    processingLevel: processingLevel,
    wholeFoodRatio: null,
    fiberRichness: fiberRichness,
    proteinSourceQuality: proteinSourceQuality,
    waterContent: waterContent,
    localDate: localDate ?? analyticsAnchor,
    occurredAtUtc: analyticsBaseUtc,
    origin: origin,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: analyticsBaseUtc,
  );
}

AnalyticsSleepRow sleepNight({
  required int id,
  LocalDate? localNightDate,
  int? durationMin = 480,
  int? qualityScore = 4,
  int? recoveryFeeling = 3,
  double? recoveryScore,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? updatedAtUtc,
}) {
  return AnalyticsSleepRow(
    id: id,
    sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
    sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
    localNightDate: localNightDate ?? analyticsAnchor,
    durationMin: durationMin,
    qualityScore: qualityScore,
    recoveryFeeling: recoveryFeeling,
    recoveryScore: recoveryScore,
    origin: origin,
    occurredAtUtc: analyticsBaseUtc,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: updatedAtUtc ?? analyticsBaseUtc,
  );
}

AnalyticsWaterRow waterLog({
  required int id,
  int cups = 2,
  LocalDate? localDate,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return AnalyticsWaterRow(
    id: id,
    cups: cups,
    localDate: localDate ?? analyticsAnchor,
    occurredAtUtc: analyticsBaseUtc,
    origin: origin,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: analyticsBaseUtc,
  );
}

AnalyticsGoalRow goalRow({
  required int id,
  GoalType type = GoalType.habit,
  String? metricKey = 'M-HYD-01',
  double? targetValue = 5,
  double? currentValue = 3,
  String? unit = 'days',
  String? period = 'week',
  LocalDate? periodStart,
  LocalDate? periodEnd,
  GoalRecurrence recurrence = GoalRecurrence.periodic,
  GoalStatus status = GoalStatus.active,
  LocalDate? completedAt,
  bool? active,
}) {
  final computedActive = active ?? status == GoalStatus.active;
  return AnalyticsGoalRow(
    id: id,
    type: type,
    metricKey: metricKey,
    targetValue: targetValue,
    currentValue: currentValue,
    unit: unit,
    period: period,
    periodStart: periodStart ?? LocalDate(2026, 12, 28),
    periodEnd: periodEnd ?? LocalDate(2027, 1, 3),
    recurrence: recurrence,
    status: status,
    completedAt: completedAt,
    active: computedActive,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: analyticsBaseUtc,
  );
}

AnalyticsLedgerRow ledgerRow({
  required int id,
  int amount = 10,
  ZenTransactionKind kind = ZenTransactionKind.workout,
  LocalDate? localDate,
  int balanceAfter = 10,
}) {
  return AnalyticsLedgerRow(
    id: id,
    kind: kind,
    amount: amount,
    sourceEventId: 'source-$id',
    exerciseId: null,
    exerciseName: null,
    effort: null,
    localDate: localDate ?? analyticsAnchor,
    createdAtUtc: analyticsBaseUtc,
    balanceAfter: balanceAfter,
  );
}

AnalyticsUsageContextRow usageContextRow({
  required int id,
  String screenId = 'home',
  LocalDate? localDate,
}) {
  return AnalyticsUsageContextRow(
    id: id,
    screenId: screenId,
    occurredAtUtc: analyticsBaseUtc,
    localDate: localDate ?? analyticsAnchor,
    createdAtUtc: analyticsBaseUtc,
  );
}

AnalyticsProfileSnapshot profileSnapshot({
  int id = 1,
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
  bool usageEventsOptIn = false,
}) {
  return AnalyticsProfileSnapshot(
    id: id,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
    cupMl: 240,
    weightUnit: WeightUnit.kg,
    timeZone: 'local',
    usageEventsOptIn: usageEventsOptIn,
    createdAtUtc: analyticsBaseUtc,
    updatedAtUtc: analyticsBaseUtc,
  );
}

ZenLedgerBalance ledgerBalance({
  required int balance,
  int totalEarned = 0,
  int totalSpent = 0,
  LocalDate? through,
}) {
  return ZenLedgerBalance(
    balance: balance,
    totalEarned: totalEarned,
    totalSpent: totalSpent,
    through: through,
  );
}

ZenScoreboard scoreboard({
  int balance = 0,
  int totalEarned = 0,
  int totalSpent = 0,
  int completedPracticeCount = 0,
  int currentWorkoutStreak = 0,
  LocalDate? lastWorkoutLocalDate,
}) {
  return ZenScoreboard(
    balance: balance,
    totalEarned: totalEarned,
    totalSpent: totalSpent,
    completedPracticeCount: completedPracticeCount,
    currentWorkoutStreak: currentWorkoutStreak,
    lastWorkoutLocalDate: lastWorkoutLocalDate,
  );
}

AnalyticsGoalProgress goalProgress({
  required int goalId,
  double? progress = 0.6,
  double? currentValue = 3,
  double? targetValue = 5,
  String? period = 'week',
  LocalDate? periodStart,
  LocalDate? periodEnd,
  String? metricKey = 'M-HYD-01',
  String? unit = 'days',
  GoalStatus status = GoalStatus.active,
  String? reasonCode,
}) {
  return AnalyticsGoalProgress(
    goalId: goalId,
    progress: progress,
    currentValue: currentValue,
    targetValue: targetValue,
    period: period,
    periodStart: periodStart ?? LocalDate(2026, 12, 28),
    periodEnd: periodEnd ?? LocalDate(2027, 1, 3),
    metricKey: metricKey,
    unit: unit,
    status: status,
    reasonCode: reasonCode,
  );
}

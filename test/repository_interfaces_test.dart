import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

/// No-op compile fake: proves every public repository interface can be
/// implemented together without leaking Drift/SQL or widget types. It carries
/// no production data and does not exercise behavior.
class _NoopRepositories
    implements
        ProfileRepository,
        WeightTrendRepository,
        MealRepository,
        SleepRepository,
        HydrationRepository,
        GoalRepository,
        WorkoutPlanRepository,
        WorkoutSessionRepository,
        ExerciseLibraryRepository,
        ExerciseTaxonomyRepository,
        ExerciseWikiRepository,
        LocalizationRepository,
        EconomyRepository,
        MilestoneRepository,
        QuoteRepository,
        AvatarStateRepository,
        UsageEventRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('No-op repository fake');
  }
}

class _NoopAnalyticsSourceRepository implements AnalyticsSourceRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('No-op analytics source fake');
  }
}

class _FixedLocalDayService implements LocalDayService {
  _FixedLocalDayService({required this.instantUtc, required this.localDate});

  final DateTime instantUtc;
  final LocalDate localDate;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => localDate;
}

void main() {
  test('local dates validate, serialize, and order as civil dates', () {
    final date = LocalDate.parse('2026-12-30');
    expect(date.iso8601, '2026-12-30');
    expect(date, LocalDate(2026, 12, 30));
    expect(LocalDate.tryParse('2026-02-30'), isNull);
    expect(LocalDate.tryParse('30-12-2026'), isNull);
    expect(LocalDate(2026, 1, 1).isBefore(date), isTrue);
    expect(date.isAfter(LocalDate(2026, 1, 1)), isTrue);
  });

  test('local date ranges are inclusive and reject inverted bounds', () {
    final range = LocalDateRange(
      start: LocalDate(2026, 12, 1),
      end: LocalDate(2026, 12, 31),
    );
    expect(range.contains(LocalDate(2026, 12, 1)), isTrue);
    expect(range.contains(LocalDate(2026, 12, 31)), isTrue);
    expect(range.contains(LocalDate(2027, 1, 1)), isFalse);
    expect(
      () => LocalDateRange(
        start: LocalDate(2026, 12, 31),
        end: LocalDate(2026, 12, 1),
      ),
      throwsArgumentError,
    );
  });

  test('shared local-day service can be injected with a fixed clock', () {
    final service = _FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    expect(service.nowUtc(), DateTime.utc(2026, 12, 30, 18));
    expect(
      service.localDateAt(DateTime.utc(2026, 12, 31, 3)),
      LocalDate(2026, 12, 30),
    );
  });

  test('workout load factories express valid mode/value combinations', () {
    const external = WorkoutLoad.external(value: 50, unit: WeightUnit.kg);
    expect(external.mode, LoadMode.external);
    expect(external.isNumeric, isTrue);
    expect(external.value, 50);
    expect(external.unit, WeightUnit.kg);

    const bodyweight = WorkoutLoad.bodyweight();
    expect(bodyweight.mode, LoadMode.bodyweight);
    expect(bodyweight.isNumeric, isFalse);
    expect(bodyweight.value, isNull);
    expect(bodyweight.unit, isNull);
  });

  test('P1.9 sleep and goal contracts carry the new fields', () {
    final sleep = SleepLog(
      id: 1,
      sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
      sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
      localNightDate: LocalDate(2026, 12, 30),
      durationMin: 480,
      qualityScore: 4,
      recoveryFeeling: 3,
      recoveryScore: 76,
      notes: null,
      origin: RecordOrigin.manual,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
      createdAtUtc: DateTime.utc(2026, 12, 30, 7),
      updatedAtUtc: DateTime.utc(2026, 12, 30, 7),
    );
    expect(sleep.recoveryFeeling, 3);
    expect(sleep.recoveryScore, 76);

    final draft = SleepLogDraft(
      sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
      sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
      localNightDate: LocalDate(2026, 12, 30),
      durationMin: 480,
      qualityScore: 4,
      recoveryFeeling: null,
      recoveryScore: null,
      notes: null,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
      origin: RecordOrigin.manual,
    );
    expect(draft.recoveryFeeling, isNull);
    expect(draft.recoveryScore, isNull);

    final goal = Goal(
      id: 1,
      type: GoalType.habit,
      title: 'Hydration target days',
      metricKey: 'M-HYD-01',
      targetValue: 5,
      currentValue: 3,
      unit: null,
      period: 'week',
      periodStart: LocalDate(2026, 12, 28),
      periodEnd: LocalDate(2027, 1, 3),
      recurrence: GoalRecurrence.periodic,
      status: GoalStatus.active,
      completedAt: null,
      createdAtUtc: DateTime.utc(2026, 12, 28),
      updatedAtUtc: DateTime.utc(2026, 12, 30),
    );
    expect(goal.metricKey, 'M-HYD-01');
    expect(goal.recurrence, GoalRecurrence.periodic);
    expect(goal.status, GoalStatus.active);
    expect(goal.completedAt, isNull);
    expect(goal.active, isTrue);

    final completed = Goal(
      id: 2,
      type: GoalType.trend,
      title: 'Stability level',
      metricKey: 'zen_stability',
      targetValue: 60,
      currentValue: 60,
      unit: null,
      period: 'month',
      periodStart: LocalDate(2026, 12, 1),
      periodEnd: LocalDate(2026, 12, 31),
      recurrence: GoalRecurrence.once,
      status: GoalStatus.completed,
      completedAt: LocalDate(2026, 12, 30),
      createdAtUtc: DateTime.utc(2026, 12, 1),
      updatedAtUtc: DateTime.utc(2026, 12, 30),
    );
    expect(completed.completedAt, LocalDate(2026, 12, 30));
    expect(completed.active, isFalse);

    final archivedDraft = GoalDraft(
      type: GoalType.balance,
      title: 'Balance goal',
      metricKey: 'zen_stability',
      targetValue: 50,
      currentValue: null,
      unit: null,
      period: 'day',
      periodStart: LocalDate(2026, 12, 30),
      periodEnd: LocalDate(2026, 12, 30),
      recurrence: GoalRecurrence.once,
      status: GoalStatus.archived,
      completedAt: null,
    );
    expect(archivedDraft.metricKey, 'zen_stability');
    expect(archivedDraft.recurrence, GoalRecurrence.once);
    expect(archivedDraft.status, GoalStatus.archived);
    expect(archivedDraft.completedAt, isNull);
    expect(archivedDraft.active, isFalse);
  });

  test('all repository contracts compile and can be implemented', () {
    final fake = _NoopRepositories();

    final ProfileRepository profile = fake;
    final WeightTrendRepository weightTrend = fake;
    final MealRepository meals = fake;
    final SleepRepository sleep = fake;
    final HydrationRepository hydration = fake;
    final GoalRepository goals = fake;
    final WorkoutPlanRepository workoutPlans = fake;
    final WorkoutSessionRepository workoutSessions = fake;
    final ExerciseLibraryRepository exerciseLibrary = fake;
    final ExerciseTaxonomyRepository exerciseTaxonomy = fake;
    final ExerciseWikiRepository exerciseWiki = fake;
    final LocalizationRepository localization = fake;
    final EconomyRepository economy = fake;
    final MilestoneRepository milestones = fake;
    final QuoteRepository quotes = fake;
    final AvatarStateRepository avatarState = fake;
    final UsageEventRepository usageEvents = fake;
    final AnalyticsSourceRepository analyticsSource =
        _NoopAnalyticsSourceRepository();

    expect(<Object>[
      profile,
      weightTrend,
      meals,
      sleep,
      hydration,
      goals,
      workoutPlans,
      workoutSessions,
      exerciseLibrary,
      exerciseTaxonomy,
      exerciseWiki,
      localization,
      economy,
      milestones,
      quotes,
      avatarState,
      usageEvents,
      analyticsSource,
    ], hasLength(18));
  });
}

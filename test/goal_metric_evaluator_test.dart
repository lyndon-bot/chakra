import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/drift_goal_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/goals/goals.dart';

import 'analytics_test_support.dart' hide FixedLocalDayService;
import 'support/goal_test_support.dart';
import 'support/test_database.dart';

class _GoalAwareDomainOutputs extends AnalyticsDomainOutputs {
  _GoalAwareDomainOutputs({
    required this.avatarOutputs,
    required this.goalOutputs,
  });

  final FakeDomainOutputs avatarOutputs;
  final GoalAnalyticsOutputs goalOutputs;

  @override
  Future<AnalyticsAvatarState?> readAvatarState({required LocalDate asOf}) =>
      avatarOutputs.readAvatarState(asOf: asOf);

  @override
  Future<AnalyticsGoalProgress?> readActiveGoal({required LocalDate today}) =>
      goalOutputs.readActiveGoal(today: today);
}

AnalyticsAvatarState _avatarState({
  double? stability = 72.5,
  double? mentalVitality = 68,
  LocalDate? asOf,
}) {
  final stateDate = asOf ?? LocalDate(2026, 12, 30);
  return AnalyticsAvatarState(
    zenStability: stability == null
        ? const AnalyticsAvatarScore.unknown(reason: 'incomplete_dimensions')
        : AnalyticsAvatarScore.known(stability),
    muscleDefinition: const AnalyticsAvatarScore.known(75),
    postureLightness: const AnalyticsAvatarScore.known(70),
    coatLuster: const AnalyticsAvatarScore.known(80),
    mentalVitality: mentalVitality == null
        ? const AnalyticsAvatarScore.unknown(reason: 'incomplete_dimensions')
        : AnalyticsAvatarScore.known(mentalVitality),
    zenAura: const AnalyticsAvatarScore.known(74),
    stage: 3,
    fourDimensionBalance: const AnalyticsAvatarScore.known(74),
    hydration: const AnalyticsAvatarScore.known(72),
    asOfLocalDate: stateDate,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAnalyticsSource source;
  late FakeDomainOutputs domain;
  late AnalyticsEngine engine;
  late AnalyticsGoalMetricEvaluator evaluator;

  setUp(() {
    configureTestSqlite();
    source = FakeAnalyticsSource();
    domain = FakeDomainOutputs();
    source.profile = profileSnapshot(waterTargetCups: 8);
    engine = buildAnalyticsEngine(source, domain: domain);
    evaluator = AnalyticsGoalMetricEvaluator(engine: engine);
  });

  test('habit goals use the natural goal period as the metric grain', () async {
    source.waterLogs = [
      waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 28)),
      waterLog(id: 2, cups: 8, localDate: LocalDate(2026, 12, 29)),
      waterLog(id: 3, cups: 8, localDate: LocalDate(2026, 12, 30)),
      waterLog(id: 4, cups: 8, localDate: LocalDate(2026, 12, 31)),
    ];

    final day = await evaluator.evaluate(
      GoalMetricRequest(
        type: GoalType.habit,
        metricKey: 'M-HYD-01',
        period: GoalPeriodType.day,
        evaluationDate: LocalDate(2026, 12, 30),
      ),
    );
    expect(day.value, 1);
    expect(day.reason, isNull);
    expect(source.calls, contains('water:2026-12-30..2026-12-30'));

    source.calls.clear();
    final weekPartial = await evaluator.evaluate(
      GoalMetricRequest(
        type: GoalType.habit,
        metricKey: 'M-HYD-01',
        period: GoalPeriodType.week,
        evaluationDate: LocalDate(2026, 12, 30),
      ),
    );
    expect(weekPartial.value, 3);
    expect(source.calls, contains('water:2026-12-28..2026-12-30'));

    source.calls.clear();
    final weekEnded = await evaluator.evaluate(
      GoalMetricRequest(
        type: GoalType.habit,
        metricKey: 'M-HYD-01',
        period: GoalPeriodType.week,
        evaluationDate: LocalDate(2027, 1, 3),
      ),
    );
    expect(weekEnded.value, 4);
    expect(source.calls, contains('water:2026-12-28..2027-01-03'));
  });

  test(
    'habit goals stay unknown when the underlying metric is insufficient',
    () async {
      source.waterLogs = [
        waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 30)),
      ];
      final reading = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.habit,
          metricKey: 'M-HYD-01',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(reading.value, isNull);
      expect(reading.reason, 'insufficient_data');
    },
  );

  test(
    'trend metric goals use the metric default grain regardless of goal period',
    () async {
      source.waterLogs = [
        for (var day = 24; day <= 30; day++)
          waterLog(id: day, cups: 8, localDate: LocalDate(2026, 12, day)),
      ];
      final reading = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.trend,
          metricKey: 'M-HYD-01',
          period: GoalPeriodType.day,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(reading.value, 7);
      expect(source.calls, contains('water:2026-12-24..2026-12-30'));
    },
  );

  test(
    'trend and balance avatar keys consume D-06 outputs without recomputing',
    () async {
      domain.avatarState = _avatarState();

      final stability = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.balance,
          metricKey: 'zen_stability',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(stability.value, 72.5);
      expect(stability.unit, 'points');
      expect(domain.calls, contains('avatar:2026-12-30'));

      final mental = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.trend,
          metricKey: 'mental_vitality',
          period: GoalPeriodType.month,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(mental.value, 68);

      domain.avatarState = _avatarState(mentalVitality: null);
      final unknownDimension = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.trend,
          metricKey: 'mental_vitality',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(unknownDimension.value, isNull);
      expect(unknownDimension.reason, 'incomplete_dimensions');

      domain.avatarState = _avatarState(stability: null);
      final unknownStability = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.balance,
          metricKey: 'zen_stability',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(unknownStability.value, isNull);
      expect(unknownStability.reason, 'incomplete_dimensions');
    },
  );

  test(
    'historical avatar evaluation is unknown when only newer state is stored',
    () async {
      domain.avatarState = _avatarState(asOf: LocalDate(2026, 12, 30));
      final expired = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.balance,
          metricKey: 'zen_stability',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 23),
        ),
      );
      expect(expired.value, isNull);
      expect(expired.reason, 'historical_state_unavailable');

      domain.avatarState = null;
      final missing = await evaluator.evaluate(
        GoalMetricRequest(
          type: GoalType.balance,
          metricKey: 'zen_stability',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(missing.value, isNull);
      expect(missing.reason, 'no_avatar_state');
    },
  );

  test(
    'invalid goal bindings are rejected without calling the engine',
    () async {
      for (final request in [
        GoalMetricRequest(
          type: GoalType.habit,
          metricKey: 'M-NUT-03',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
        GoalMetricRequest(
          type: GoalType.trend,
          metricKey: 'M-GOAL-01',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
        GoalMetricRequest(
          type: GoalType.balance,
          metricKey: 'M-HYD-01',
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
        GoalMetricRequest(
          type: GoalType.habit,
          metricKey: null,
          period: GoalPeriodType.week,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
        GoalMetricRequest(
          type: GoalType.habit,
          metricKey: 'M-HYD-01',
          period: null,
          evaluationDate: LocalDate(2026, 12, 30),
        ),
      ]) {
        final reading = await evaluator.evaluate(request);
        expect(reading.value, isNull);
        expect(reading.reason, 'invalid_goal');
      }
      expect(source.totalReads, 0);
    },
  );

  test(
    'M-GOAL-01 consumes goals domain progress through the adapter boundary',
    () async {
      configureTestSqlite();
      final database = memoryDatabase();
      addTearDown(database.close);
      final localDay = FixedLocalDayService(
        instantUtc: DateTime.utc(2026, 12, 30, 12),
        localDate: LocalDate(2026, 12, 30),
      );
      final repository = DriftGoalRepository(database, localDay);
      final service = GoalService(
        goalRepository: repository,
        localDayService: localDay,
        metricEvaluator: evaluator,
      );
      source.waterLogs = [
        waterLog(id: 1, cups: 8, localDate: LocalDate(2026, 12, 28)),
        waterLog(id: 2, cups: 8, localDate: LocalDate(2026, 12, 29)),
        waterLog(id: 3, cups: 8, localDate: LocalDate(2026, 12, 30)),
        waterLog(id: 4, cups: 8, localDate: LocalDate(2026, 12, 31)),
      ];
      final snapshot = await service.createGoal(
        goalDefinition(title: 'Hydration week', targetValue: 5),
      );
      source.goalRows = [
        goalRow(
          id: snapshot.goal.id,
          metricKey: 'M-HYD-01',
          targetValue: 5,
          currentValue: 3,
          unit: 'days',
          period: 'week',
          periodStart: LocalDate(2026, 12, 28),
          periodEnd: LocalDate(2027, 1, 3),
        ),
      ];
      final goalOutputs = GoalAnalyticsOutputs(goalService: service);
      final domainOutputs = _GoalAwareDomainOutputs(
        avatarOutputs: domain,
        goalOutputs: goalOutputs,
      );
      final goalEngine = AnalyticsEngine(
        source: source,
        localDayService: localDay,
        domainOutputs: domainOutputs,
      );

      final insight = await goalEngine.queryMetric(
        metricId: 'M-GOAL-01',
        today: LocalDate(2026, 12, 30),
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, closeTo(3 / 5, 1e-9));
      expect(insight.window.grain, AnalyticsGrain.week);
      expect(insight.window.start, LocalDate(2026, 12, 28));
      expect(insight.window.end, LocalDate(2026, 12, 30));
      expect(insight.window.partial, isTrue);
      expect(insight.valueComponents!['goal_id'], snapshot.goal.id);
      expect(insight.valueComponents!['current'], 3);
      expect(insight.valueComponents!['target'], 5);
      expect(insight.actionRefs.single.type, AnalyticsRefType.goal);

      // A read-only adapter read never mutates the stored goal state.
      expect((await repository.readGoals()).single.currentValue, 3);
    },
  );
}

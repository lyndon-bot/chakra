import 'dart:async';

import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

import 'analytics_test_support.dart';

const WorkoutLoad trainingLoadKg10 = WorkoutLoad.external(
  value: 10,
  unit: WeightUnit.kg,
);

/// Fake analytics source whose invalidation stream can be driven by tests.
final class ControllableAnalyticsSource extends FakeAnalyticsSource {
  final StreamController<AnalyticsSourceInvalidation> _controller =
      StreamController<AnalyticsSourceInvalidation>.broadcast();

  @override
  Stream<AnalyticsSourceInvalidation> get invalidations => _controller.stream;

  void emit({
    AnalyticsInvalidationTable table = AnalyticsInvalidationTable.workoutSet,
    Set<int> sourceIds = const {},
  }) {
    _controller.add(
      AnalyticsSourceInvalidation(
        table: table,
        kind: AnalyticsInvalidationKind.updated,
        sourceIds: sourceIds,
        affectedRange: null,
        observedAtUtc: analyticsBaseUtc,
      ),
    );
  }

  Future<void> close() => _controller.close();
}

/// Synthetic fixture for F-028 selector and widget tests.
final class TrainingLoadFixture {
  TrainingLoadFixture({required this.today, FakeAnalyticsSource? source})
    : source = source ?? FakeAnalyticsSource() {
    engine = buildAnalyticsEngine(this.source, domain: domain, today: today);
  }

  final LocalDate today;
  final FakeAnalyticsSource source;
  final FakeDomainOutputs domain = FakeDomainOutputs();
  late final AnalyticsEngine engine;
  int _nextSessionId = 1;
  int _nextSetId = 1;

  int addSession(
    LocalDate date, {
    RecordOrigin origin = RecordOrigin.manual,
    WorkoutKind kind = WorkoutKind.strength,
  }) {
    final id = _nextSessionId++;
    source.workoutSessions.add(
      workoutSession(id: id, localDate: date, kind: kind, origin: origin),
    );
    return id;
  }

  int addSet({
    required int sessionId,
    required LocalDate date,
    int? reps = 10,
    WorkoutLoad load = trainingLoadKg10,
    RecordOrigin origin = RecordOrigin.manual,
    bool completed = true,
    DateTime? completedAtUtc,
  }) {
    final id = _nextSetId++;
    source.workoutSets.add(
      workoutSet(
        id: id,
        workoutLogId: sessionId,
        localDate: date,
        reps: reps,
        load: load,
        origin: origin,
        completed: completed,
        completedAtUtc: completedAtUtc,
      ),
    );
    return id;
  }

  void addVolumeSession(
    LocalDate date, {
    int reps = 10,
    double loadKg = 10,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    final sessionId = addSession(date, origin: origin);
    addSet(
      sessionId: sessionId,
      date: date,
      reps: reps,
      load: WorkoutLoad.external(value: loadKg, unit: WeightUnit.kg),
      origin: origin,
    );
  }

  void seedWeek(
    LocalDate weekMonday, {
    int sessions = 2,
    int reps = 10,
    double loadKg = 10,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    for (var i = 0; i < sessions; i++) {
      addVolumeSession(weekMonday, reps: reps, loadKg: loadKg, origin: origin);
    }
  }

  /// Seeds all five windows; defaults make the current 250 kg vs 200 kg avg.
  void seedCaution({
    int currentSessions = 2,
    double currentLoadKg = 12.5,
    int baselineSessions = 2,
    double baselineLoadKg = 10,
    RecordOrigin currentOrigin = RecordOrigin.manual,
    RecordOrigin baselineOrigin = RecordOrigin.manual,
  }) {
    final monday = firstDayOfLocalWeek(today);
    seedWeek(
      monday,
      sessions: currentSessions,
      loadKg: currentLoadKg,
      origin: currentOrigin,
    );
    for (var weeksAgo = 1; weeksAgo <= 4; weeksAgo++) {
      final weekMonday = firstDayOfLocalWeek(
        addLocalDays(today, -7 * weeksAgo),
      );
      seedWeek(
        weekMonday,
        sessions: baselineSessions,
        loadKg: baselineLoadKg,
        origin: baselineOrigin,
      );
    }
  }
}

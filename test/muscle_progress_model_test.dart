import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

import 'analytics_test_support.dart';

const _kgExternal20 = WorkoutLoad.external(value: 20, unit: WeightUnit.kg);
const _kgExternal10 = WorkoutLoad.external(value: 10, unit: WeightUnit.kg);
const _kgExternal100 = WorkoutLoad.external(value: 100, unit: WeightUnit.kg);
const _lbExternal100 = WorkoutLoad.external(value: 100, unit: WeightUnit.lb);
const _added10 = WorkoutLoad.addedBodyweight(value: 10, unit: WeightUnit.kg);
const _bodyweight = WorkoutLoad.bodyweight();
const _assisted15 = WorkoutLoad.assisted(value: 15, unit: WeightUnit.kg);
const _band = WorkoutLoad.band();
const _none = WorkoutLoad.none();

final _dec15 = LocalDate(2026, 12, 15);

class _Harness {
  _Harness({LocalDate? today}) {
    engine = buildAnalyticsEngine(
      source,
      domain: domain,
      today: today ?? _dec15,
    );
  }

  final FakeAnalyticsSource source = FakeAnalyticsSource();
  final FakeDomainOutputs domain = FakeDomainOutputs();
  late final AnalyticsEngine engine;

  void map(
    String exerciseId, {
    Set<String> target = const {},
    Set<String> supporting = const {},
  }) {
    domain.exerciseMappings[exerciseId] = AnalyticsExerciseMapping(
      exerciseId: exerciseId,
      targetGroupIds: target,
      supportingGroupIds: supporting,
    );
  }

  int session(
    int id,
    LocalDate date, {
    WorkoutKind kind = WorkoutKind.strength,
  }) {
    source.workoutSessions.add(
      workoutSession(id: id, localDate: date, kind: kind),
    );
    return id;
  }

  void set({
    required int id,
    required int sessionId,
    required LocalDate date,
    String exerciseId = 'ex',
    int? reps = 10,
    int? durationSeconds,
    WorkoutLoad load = _kgExternal10,
    bool completed = true,
    DateTime? completedAtUtc,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    source.workoutSets.add(
      workoutSet(
        id: id,
        workoutLogId: sessionId,
        exerciseId: exerciseId,
        reps: reps,
        durationSeconds: durationSeconds,
        load: load,
        localDate: date,
        origin: origin,
        completed: completed,
        completedAtUtc: completedAtUtc,
      ),
    );
  }

  Future<MuscleProgressReport> query({
    MuscleProgressRange range = MuscleProgressRange.threeMonths,
  }) => engine.queryMuscleProgress(range: range);
}

void main() {
  test(
    'kg/lb volume, added bodyweight, excluded load modes, set counts',
    () async {
      final h = _Harness();
      final dec5 = LocalDate(2026, 12, 5);
      final dec10 = LocalDate(2026, 12, 10);
      h.session(1, dec5);
      h.session(2, dec10);
      h.session(3, dec10, kind: WorkoutKind.cardio);
      h.map('bench', target: {'chest', 'triceps'}, supporting: {'deltoids'});
      h.map('squat', target: {'quadriceps', 'glutes'});
      h.map('curl', target: {'biceps'});
      h.map('body', target: {'core'});
      h.map('assist', target: {'chest'});
      h.map('band', target: {'glutes'});
      h.map('none', target: {'core'});

      h.set(
        id: 1,
        sessionId: 1,
        date: dec5,
        exerciseId: 'bench',
        load: _kgExternal20,
      ); // 20*10 = 200
      h.set(
        id: 2,
        sessionId: 1,
        date: dec5,
        exerciseId: 'squat',
        reps: 5,
        load: _added10,
      ); // 10*5 = 50
      h.set(
        id: 3,
        sessionId: 2,
        date: dec10,
        exerciseId: 'curl',
        reps: 5,
        load: _lbExternal100,
      ); // 100lb*5 = 226.796185 kg
      h.set(
        id: 4,
        sessionId: 2,
        date: dec10,
        exerciseId: 'body',
        load: _bodyweight,
      );
      h.set(
        id: 5,
        sessionId: 2,
        date: dec10,
        exerciseId: 'assist',
        reps: 8,
        load: _assisted15,
      );
      h.set(
        id: 6,
        sessionId: 2,
        date: dec10,
        exerciseId: 'band',
        reps: null,
        durationSeconds: 30,
        load: _band,
      );
      h.set(
        id: 7,
        sessionId: 2,
        date: dec10,
        exerciseId: 'none',
        reps: null,
        durationSeconds: 45,
        load: _none,
      );
      // Cardio sets are never eligible even when completed.
      h.set(
        id: 8,
        sessionId: 3,
        date: dec10,
        exerciseId: 'bench',
        load: _kgExternal100,
      );

      final report = await h.query();
      final current = report.currentMonth;
      expect(current.start, LocalDate(2026, 12, 1));
      expect(current.end, _dec15);
      expect(current.partial, isTrue);
      expect(current.completedSetCount, 7);
      expect(current.mappedSetCount, 7);
      expect(current.loadBearingSetCount, 3);
      expect(current.observedVolumeSetCount, 3);
      expect(current.mappingValidSessionCount, 2);
      expect(current.volumeValidSessionCount, 2);
      expect(current.mappingCoverage.ratio, 1.0);
      expect(current.mappingCoverage.minimumMet, isTrue);
      expect(current.volumeCoverage.ratio, 1.0);
      expect(current.volumeCoverage.minimumMet, isTrue);
      expect(current.totalVolumeKg, closeTo(476.796185, 1e-9));
      expect(current.roundedVolumeKg, 477);
      expect(report.currentMonthState, MuscleProgressViewState.ready);
      expect(report.state, MuscleProgressViewState.noBaseline);

      final chest = report.groupById('chest')!;
      expect(chest.currentMonth.setCount, 2);
      expect(chest.currentMonth.targetSetCount, 2);
      expect(chest.currentMonth.volumeKg, closeTo(100, 1e-9));
      expect(chest.currentMonth.roundedVolumeKg, 100);

      final triceps = report.groupById('triceps')!;
      expect(triceps.currentMonth.setCount, 1);
      expect(triceps.currentMonth.volumeKg, closeTo(100, 1e-9));

      final deltoids = report.groupById('deltoids')!;
      expect(deltoids.currentMonth.setCount, 1);
      expect(deltoids.currentMonth.targetSetCount, 0);
      expect(deltoids.currentMonth.volumeKg, isNull);
      expect(deltoids.isSupportingOnlyThisMonth, isTrue);

      final quadriceps = report.groupById('quadriceps')!;
      expect(quadriceps.currentMonth.volumeKg, closeTo(25, 1e-9));
      final glutes = report.groupById('glutes')!;
      expect(glutes.currentMonth.setCount, 2); // squat + band set count only
      expect(glutes.currentMonth.targetSetCount, 2);
      expect(glutes.currentMonth.volumeKg, closeTo(25, 1e-9));

      final core = report.groupById('core')!;
      expect(core.currentMonth.setCount, 2); // bodyweight + none
      expect(core.currentMonth.volumeKg, isNull);

      final biceps = report.groupById('biceps')!;
      expect(biceps.currentMonth.volumeKg, closeTo(226.796185, 1e-9));
      expect(report.groups, hasLength(24));
      expect(report.groups.take(8).map((group) => group.groupId).toList(), [
        'biceps',
        'chest',
        'triceps',
        'glutes',
        'quadriceps',
        'core',
        'deltoids',
        'abductors',
      ]);
      expect(report.hasImportedHistory, isFalse);
    },
  );

  test(
    'null reps and duration-only count sets; reps+duration uses reps',
    () async {
      final h = _Harness();
      final dec5 = LocalDate(2026, 12, 5);
      final dec10 = LocalDate(2026, 12, 10);
      h.session(1, dec5);
      h.session(2, dec10);
      h.session(3, dec10);
      h.map('load', target: {'chest'});
      h.map('body', target: {'core'});
      h.map('timed', target: {'core'});

      h.set(
        id: 1,
        sessionId: 1,
        date: dec5,
        exerciseId: 'load',
        reps: null,
        durationSeconds: 30,
        load: _kgExternal10,
      ); // missing reps
      h.set(
        id: 2,
        sessionId: 2,
        date: dec10,
        exerciseId: 'body',
        reps: null,
        durationSeconds: 60,
        load: _bodyweight,
      );
      h.set(
        id: 3,
        sessionId: 2,
        date: dec10,
        exerciseId: 'timed',
        reps: 8,
        durationSeconds: 45,
        load: _kgExternal10,
      ); // 8*10 = 80
      h.set(
        id: 4,
        sessionId: 3,
        date: dec10,
        exerciseId: 'timed',
        completed: false,
        load: _kgExternal100,
      ); // incomplete

      final report = await h.query();
      final current = report.currentMonth;
      expect(current.completedSetCount, 3);
      expect(current.mappedSetCount, 3);
      expect(current.loadBearingSetCount, 2);
      expect(current.observedVolumeSetCount, 1);
      expect(current.volumeValidSessionCount, 1);
      expect(current.volumeCoverage.ratio, 0.5);
      expect(current.volumeCoverage.minimumMet, isFalse);
      expect(current.totalVolumeKg, closeTo(80, 1e-9));

      expect(
        report.currentMonthState,
        MuscleProgressViewState.insufficientVolume,
      );
      expect(report.state, MuscleProgressViewState.insufficientVolume);

      final chest = report.groupById('chest')!;
      expect(chest.currentMonth.setCount, 1);
      expect(chest.currentMonth.volumeKg, isNull);
      final core = report.groupById('core')!;
      expect(core.currentMonth.setCount, 2);
      expect(core.currentMonth.volumeKg, closeTo(80, 1e-9));
    },
  );

  test('target-only equal split, supporting sets, and rounding once', () async {
    final h = _Harness();
    final nov5 = LocalDate(2026, 11, 5);
    final nov10 = LocalDate(2026, 11, 10);
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, nov5);
    h.session(2, nov10);
    h.session(3, dec5);
    h.session(4, dec10);
    h.map('split', target: {'chest', 'triceps'}, supporting: {'deltoids'});
    h.map('tiny', target: {'chest', 'triceps'}, supporting: {'deltoids'});

    // Current month: two 0.6 kg sets (1 rep) split equally 0.3/0.3 each.
    h.set(
      id: 1,
      sessionId: 3,
      date: dec5,
      exerciseId: 'tiny',
      reps: 1,
      load: const WorkoutLoad.external(value: 0.6, unit: WeightUnit.kg),
    );
    h.set(
      id: 2,
      sessionId: 4,
      date: dec10,
      exerciseId: 'tiny',
      reps: 1,
      load: const WorkoutLoad.external(value: 0.6, unit: WeightUnit.kg),
    );
    // Baseline month: two 100 kg sets across two sessions.
    h.set(
      id: 3,
      sessionId: 1,
      date: nov5,
      exerciseId: 'split',
      reps: 1,
      load: _kgExternal100,
    );
    h.set(
      id: 4,
      sessionId: 2,
      date: nov10,
      exerciseId: 'split',
      reps: 1,
      load: _kgExternal100,
    );

    final report = await h.query();
    expect(report.state, MuscleProgressViewState.ready);
    expect(report.currentMonth.totalVolumeKg, closeTo(1.2, 1e-9));
    expect(report.currentMonth.roundedVolumeKg, 1);
    final chest = report.groupById('chest')!;
    final triceps = report.groupById('triceps')!;
    final deltoids = report.groupById('deltoids')!;
    expect(chest.currentMonth.volumeKg, closeTo(0.6, 1e-9));
    expect(chest.currentMonth.roundedVolumeKg, 1);
    expect(triceps.currentMonth.roundedVolumeKg, 1);
    // Display-rounded group values sum to 2 kg, but the headline is 1 kg.
    expect(
      chest.currentMonth.roundedVolumeKg! +
          triceps.currentMonth.roundedVolumeKg!,
      isNot(report.currentMonth.roundedVolumeKg),
    );
    expect(chest.currentMonth.setCount, 2);
    expect(triceps.currentMonth.setCount, 2);
    expect(deltoids.currentMonth.setCount, 2);
    expect(deltoids.currentMonth.volumeKg, isNull);
    expect(deltoids.currentMonth.isSupportingOnly, isTrue);
    expect(deltoids.trend, isNull);
    expect(report.monthTrend, isNotNull);
    expect(report.monthTrend!.baselineVolumeKg, closeTo(200, 1e-9));
  });

  test(
    'unmapped set stays in the total; 7/10 gate vs 8/10 gate; remap',
    () async {
      Future<MuscleProgressReport> buildWithUnmapped(int unmappedCount) async {
        final h = _Harness();
        final dec5 = LocalDate(2026, 12, 5);
        final dec10 = LocalDate(2026, 12, 10);
        h.session(1, dec5);
        h.session(2, dec10);
        h.map('mapped', target: {'chest'});
        var id = 1;
        for (var i = 0; i < 10 - unmappedCount; i++) {
          h.set(
            id: id++,
            sessionId: i.isEven ? 1 : 2,
            date: i.isEven ? dec5 : dec10,
            exerciseId: 'mapped',
          );
        }
        for (var i = 0; i < unmappedCount; i++) {
          h.set(
            id: id++,
            sessionId: i.isEven ? 1 : 2,
            date: i.isEven ? dec5 : dec10,
            exerciseId: 'missing-$i',
          );
        }
        return h.query();
      }

      final report7 = await buildWithUnmapped(3);
      expect(report7.currentMonth.completedSetCount, 10);
      expect(report7.currentMonth.mappedSetCount, 7);
      expect(report7.currentMonth.mappingCoverage.ratio, 0.7);
      expect(report7.currentMonth.mappingCoverage.minimumMet, isFalse);
      expect(
        report7.currentMonthState,
        MuscleProgressViewState.insufficientMapping,
      );
      expect(report7.state, MuscleProgressViewState.insufficientMapping);
      expect(report7.currentMonth.totalVolumeKg, closeTo(1000, 1e-9));
      expect(
        report7.groups.where((g) => g.currentMonth.setCount > 0),
        hasLength(1),
      );
      expect(
        report7.groupById('chest')!.currentMonth.volumeKg,
        closeTo(700, 1e-9),
      );
      expect(report7.unmappedExercises, hasLength(3));
      expect(report7.unmappedExercises.first.setCount, greaterThan(0));

      final report8 = await buildWithUnmapped(2);
      expect(report8.currentMonth.completedSetCount, 10);
      expect(report8.currentMonth.mappedSetCount, 8);
      expect(report8.currentMonth.mappingCoverage.ratio, 0.8);
      expect(report8.currentMonth.mappingCoverage.minimumMet, isTrue);
      expect(report8.currentMonthState, MuscleProgressViewState.ready);
      expect(report8.state, MuscleProgressViewState.noBaseline);
      expect(report8.currentMonth.totalVolumeKg, closeTo(1000, 1e-9));
      expect(
        report8.groupById('chest')!.currentMonth.volumeKg,
        closeTo(800, 1e-9),
      );
      expect(report8.unmappedExercises, hasLength(2));

      // Remapping the same completed sets changes attribution on the next query.
      final h = _Harness();
      final dec5 = LocalDate(2026, 12, 5);
      final dec10 = LocalDate(2026, 12, 10);
      h.session(1, dec5);
      h.session(2, dec10);
      h.map('remap', target: {'chest'});
      h.set(id: 1, sessionId: 1, date: dec5, exerciseId: 'remap');
      h.set(id: 2, sessionId: 2, date: dec10, exerciseId: 'remap');
      final before = await h.query();
      expect(
        before.groupById('chest')!.currentMonth.volumeKg,
        closeTo(200, 1e-9),
      );
      expect(before.groupById('biceps')!.currentMonth.volumeKg, isNull);
      h.map('remap', target: {'biceps'});
      final after = await h.query();
      expect(after.groupById('chest')!.currentMonth.volumeKg, isNull);
      expect(
        after.groupById('biceps')!.currentMonth.volumeKg,
        closeTo(200, 1e-9),
      );
    },
  );

  test('coverage gates: <2 sessions, no load-bearing, explicit zero', () async {
    // One session with mapped sets: ratio 1.0 but fewer than two valid sessions.
    var h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    h.session(1, dec5);
    h.map('ex', target: {'chest'});
    h.set(id: 1, sessionId: 1, date: dec5);
    h.set(id: 2, sessionId: 1, date: dec5);
    var report = await h.query();
    expect(report.currentMonth.mappingCoverage.ratio, 1.0);
    expect(report.currentMonth.mappingValidSessionCount, 1);
    expect(report.currentMonth.mappingCoverage.minimumMet, isFalse);
    expect(
      report.currentMonthState,
      MuscleProgressViewState.insufficientMapping,
    );

    // Sets recorded with no load-bearing set at all.
    h = _Harness();
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('body', target: {'core'});
    h.set(
      id: 1,
      sessionId: 1,
      date: dec5,
      exerciseId: 'body',
      load: _bodyweight,
    );
    h.set(id: 2, sessionId: 2, date: dec10, exerciseId: 'body', load: _band);
    report = await h.query();
    expect(report.currentMonth.completedSetCount, 2);
    expect(report.currentMonth.loadBearingSetCount, 0);
    expect(report.currentMonth.totalVolumeKg, isNull);
    expect(report.currentMonthState, MuscleProgressViewState.noVolume);
    expect(report.state, MuscleProgressViewState.noVolume);
    expect(report.groupById('core')!.currentMonth.volumeKg, isNull);

    // Explicit zero reps/load is recorded zero, not missing volume.
    h = _Harness();
    final nov5 = LocalDate(2026, 11, 5);
    final nov10 = LocalDate(2026, 11, 10);
    h.session(1, nov5);
    h.session(2, nov10);
    h.session(3, dec5);
    h.session(4, dec10);
    h.map('zero', target: {'chest'});
    const zeroLoad = WorkoutLoad.external(value: 0, unit: WeightUnit.kg);
    h.set(id: 1, sessionId: 3, date: dec5, exerciseId: 'zero', load: zeroLoad);
    h.set(
      id: 2,
      sessionId: 4,
      date: dec10,
      exerciseId: 'zero',
      reps: 0,
      load: _kgExternal10,
    );
    h.set(id: 3, sessionId: 1, date: nov5, exerciseId: 'zero', load: zeroLoad);
    h.set(
      id: 4,
      sessionId: 2,
      date: nov10,
      exerciseId: 'zero',
      reps: 0,
      load: _kgExternal10,
    );
    report = await h.query();
    expect(report.currentMonthState, MuscleProgressViewState.ready);
    expect(report.state, MuscleProgressViewState.ready);
    expect(report.currentMonth.totalVolumeKg, 0.0);
    expect(report.currentMonth.totalVolumeKg, isNotNull);
    expect(report.currentMonth.roundedVolumeKg, 0);
    expect(report.currentMonth.volumeCoverage.minimumMet, isTrue);
    expect(report.monthTrend, isNotNull);
    expect(report.monthTrend!.direction, AnalyticsDirection.stable);
    expect(report.monthTrend!.deltaPercent, isNull);
  });

  test('partial-month baseline compares the same-length prefix', () async {
    final h = _Harness(today: LocalDate(2026, 12, 10));
    final nov5 = LocalDate(2026, 11, 5);
    final nov10 = LocalDate(2026, 11, 10);
    final nov20 = LocalDate(2026, 11, 20);
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, nov5);
    h.session(2, nov10);
    h.session(3, nov20);
    h.session(4, dec5);
    h.session(5, dec10);
    h.map('ex', target: {'chest'});
    h.set(id: 1, sessionId: 1, date: nov5, exerciseId: 'ex');
    h.set(id: 2, sessionId: 2, date: nov10, exerciseId: 'ex');
    h.set(
      id: 3,
      sessionId: 3,
      date: nov20,
      exerciseId: 'ex',
      load: _kgExternal100,
    );
    h.set(id: 4, sessionId: 4, date: dec5, exerciseId: 'ex');
    h.set(id: 5, sessionId: 5, date: dec10, exerciseId: 'ex');

    final report = await h.query();
    expect(report.state, MuscleProgressViewState.ready);
    expect(report.previousMonth, isNotNull);
    expect(report.previousMonth!.start, LocalDate(2026, 11, 1));
    expect(report.previousMonth!.end, LocalDate(2026, 11, 10));
    expect(report.previousMonth!.partial, isTrue);
    expect(report.previousMonth!.totalVolumeKg, closeTo(200, 1e-9));
    expect(report.currentMonth.totalVolumeKg, closeTo(200, 1e-9));
    expect(report.monthTrend!.deltaKg, closeTo(0, 1e-9));
    expect(report.monthTrend!.direction, AnalyticsDirection.stable);
    expect(report.months, hasLength(3));
    // November's own month bucket includes the Nov 20 set, but the baseline
    // prefix does not.
    expect(report.months[1].stats.totalVolumeKg, closeTo(1200, 1e-9));
    expect(report.months[0].stats.completedSetCount, 0);
    expect(report.months[2].end, LocalDate(2026, 12, 10));
    expect(report.months[2].partial, isTrue);
  });

  test('leap day, UTC date differing from local date, year rollover', () async {
    final leap = _Harness(today: LocalDate(2028, 2, 29));
    final leapDay = LocalDate(2028, 2, 29);
    leap.session(1, leapDay);
    leap.session(2, leapDay);
    leap.map('ex', target: {'chest'});
    leap.set(
      id: 1,
      sessionId: 1,
      date: leapDay,
      exerciseId: 'ex',
      completedAtUtc: DateTime.utc(2028, 3, 1, 3),
    );
    leap.set(
      id: 2,
      sessionId: 2,
      date: leapDay,
      exerciseId: 'ex',
      completedAtUtc: DateTime.utc(2028, 3, 1, 4),
    );
    final leapReport = await leap.query(range: MuscleProgressRange.oneMonth);
    expect(leapReport.currentMonth.start, LocalDate(2028, 2, 1));
    expect(leapReport.currentMonth.end, LocalDate(2028, 2, 29));
    expect(leapReport.currentMonth.partial, isFalse);
    expect(leapReport.currentMonth.completedSetCount, 2);
    expect(leapReport.months.single.monthStart, LocalDate(2028, 2, 1));

    final rollover = _Harness(today: LocalDate(2027, 1, 2));
    final dec31 = LocalDate(2026, 12, 31);
    final jan1 = LocalDate(2027, 1, 1);
    final jan2 = LocalDate(2027, 1, 2);
    final future = LocalDate(2027, 1, 3);
    rollover.session(1, dec31);
    rollover.session(2, jan1);
    rollover.session(3, jan2);
    rollover.session(4, future);
    rollover.map('ex', target: {'chest'});
    rollover.set(id: 1, sessionId: 1, date: dec31, exerciseId: 'ex');
    rollover.set(id: 2, sessionId: 2, date: jan1, exerciseId: 'ex');
    rollover.set(id: 3, sessionId: 3, date: jan2, exerciseId: 'ex');
    rollover.set(id: 4, sessionId: 4, date: future, exerciseId: 'ex');

    final three = await rollover.query();
    expect(three.months.map((m) => m.monthStart).toList(), [
      LocalDate(2026, 11, 1),
      LocalDate(2026, 12, 1),
      LocalDate(2027, 1, 1),
    ]);
    expect(three.months[1].stats.completedSetCount, 1);
    expect(three.months[2].stats.completedSetCount, 2);
    expect(three.months[2].end, jan2);
    expect(three.months[2].partial, isTrue);
    expect(three.currentMonth.completedSetCount, 2);

    final all = await rollover.query(range: MuscleProgressRange.all);
    expect(all.months.map((m) => m.monthStart).toList(), [
      LocalDate(2026, 12, 1),
      LocalDate(2027, 1, 1),
    ]);
    expect(all.earliestCompletedStrengthSetDate, dec31);
    expect(all.previousMonth, isNull);
    expect(all.monthTrend, isNull);
    expect(all.state, MuscleProgressViewState.ready);
  });

  test('all-time starts at earliest completed strength set month', () async {
    final h = _Harness();
    final oct20 = LocalDate(2026, 10, 20);
    final oct25 = LocalDate(2026, 10, 25);
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, oct20);
    h.session(2, oct25);
    h.session(3, dec5);
    h.session(4, dec10);
    h.map('ex', target: {'chest'});
    h.set(id: 1, sessionId: 1, date: oct20, exerciseId: 'ex');
    h.set(id: 2, sessionId: 2, date: oct25, exerciseId: 'ex');
    h.set(id: 3, sessionId: 3, date: dec5, exerciseId: 'ex');
    h.set(id: 4, sessionId: 4, date: dec10, exerciseId: 'ex');

    final report = await h.query(range: MuscleProgressRange.all);
    expect(report.earliestCompletedStrengthSetDate, oct20);
    expect(report.months.map((m) => m.monthStart).toList(), [
      LocalDate(2026, 10, 1),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 12, 1),
    ]);
    expect(report.months.first.stats.completedSetCount, 2);
    expect(report.months[1].stats.completedSetCount, 0);
    expect(report.months.last.stats.completedSetCount, 2);
    expect(report.visibleWindow.completedSetCount, 4);
    expect(report.visibleWindow.totalVolumeKg, closeTo(400, 1e-9));
    expect(report.state, MuscleProgressViewState.ready);
    expect(report.monthTrend, isNull);
    expect(report.previousMonth, isNull);
    expect(
      report.months.where((m) => m.monthStart == LocalDate(2026, 9, 1)),
      isEmpty,
    );
  });

  test(
    'all-time with only current-month history has no synthetic months',
    () async {
      final h = _Harness();
      final dec5 = LocalDate(2026, 12, 5);
      final dec10 = LocalDate(2026, 12, 10);
      h.session(1, dec5);
      h.session(2, dec10);
      h.map('ex', target: {'chest'});
      h.set(id: 1, sessionId: 1, date: dec5, exerciseId: 'ex');
      h.set(id: 2, sessionId: 2, date: dec10, exerciseId: 'ex');
      final report = await h.query(range: MuscleProgressRange.all);
      expect(report.months.map((m) => m.monthStart).toList(), [
        LocalDate(2026, 12, 1),
      ]);
    },
  );

  test('imported rows are included and labelled per D-53', () async {
    final h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('ex', target: {'chest'});
    h.set(
      id: 1,
      sessionId: 1,
      date: dec5,
      exerciseId: 'ex',
      origin: RecordOrigin.imported,
    );
    h.set(
      id: 2,
      sessionId: 2,
      date: dec10,
      exerciseId: 'ex',
      origin: RecordOrigin.imported,
    );
    final report = await h.query();
    expect(report.hasImportedHistory, isTrue);
    expect(report.visibleWindow.importedSetCount, 2);
    expect(report.currentMonth.importedSetCount, 2);
    expect(report.currentMonth.totalVolumeKg, closeTo(200, 1e-9));
    expect(report.currentMonth.completedSetCount, 2);
    expect(report.currentMonthState, MuscleProgressViewState.ready);
  });

  test(
    'pure builder excludes incomplete, non-strength, future, and bad mapping',
    () async {
      final sets = <MuscleProgressSet>[
        MuscleProgressSet(
          id: 1,
          workoutLogId: 1,
          localDate: LocalDate(2026, 12, 5),
          exerciseId: 'ok',
          reps: 10,
          load: _kgExternal10,
          targetGroupIds: const {'chest', 'not-a-canonical-group'},
          supportingGroupIds: const {'deltoids'},
          origin: RecordOrigin.manual,
          completedAtUtc: analyticsBaseUtc,
          sessionKind: WorkoutKind.strength,
        ),
        MuscleProgressSet(
          id: 2,
          workoutLogId: 1,
          localDate: LocalDate(2026, 12, 5),
          exerciseId: 'incomplete',
          reps: 10,
          load: _kgExternal100,
          targetGroupIds: const {'chest'},
          supportingGroupIds: const {},
          origin: RecordOrigin.manual,
          completedAtUtc: null,
          sessionKind: WorkoutKind.strength,
        ),
        MuscleProgressSet(
          id: 3,
          workoutLogId: 1,
          localDate: LocalDate(2026, 12, 5),
          exerciseId: 'cardio',
          reps: 10,
          load: _kgExternal100,
          targetGroupIds: const {'chest'},
          supportingGroupIds: const {},
          origin: RecordOrigin.manual,
          completedAtUtc: analyticsBaseUtc,
          sessionKind: WorkoutKind.cardio,
        ),
        MuscleProgressSet(
          id: 4,
          workoutLogId: 1,
          localDate: LocalDate(2026, 12, 20),
          exerciseId: 'future',
          reps: 10,
          load: _kgExternal100,
          targetGroupIds: const {'chest'},
          supportingGroupIds: const {},
          origin: RecordOrigin.manual,
          completedAtUtc: analyticsBaseUtc,
          sessionKind: WorkoutKind.strength,
        ),
      ];
      final report = buildMuscleProgressReport(
        sets: sets,
        today: _dec15,
        range: MuscleProgressRange.oneMonth,
        generatedAtUtc: DateTime.utc(2026, 12, 15, 12),
      );
      expect(report.currentMonth.completedSetCount, 1);
      expect(report.currentMonth.totalVolumeKg, closeTo(100, 1e-9));
      expect(report.groupById('chest')!.currentMonth.setCount, 1);
      expect(
        report.groupById('chest')!.currentMonth.volumeKg,
        closeTo(100, 1e-9),
      );
      expect(report.groupById('deltoids')!.currentMonth.setCount, 1);
      expect(report.groupById('deltoids')!.currentMonth.volumeKg, isNull);
      expect(report.groupById('not-a-canonical-group'), isNull);
    },
  );

  test('source read failure returns explicit sourceUnreadable state', () async {
    final source = _ThrowingSource();
    final engine = AnalyticsEngine(
      source: source,
      localDayService: FixedLocalDayService(
        instantUtc: analyticsNowUtc,
        localDate: _dec15,
      ),
      domainOutputs: FakeDomainOutputs(),
    );
    final report = await engine.queryMuscleProgress(
      range: MuscleProgressRange.all,
    );
    expect(report.state, MuscleProgressViewState.sourceUnreadable);
    expect(report.currentMonthState, MuscleProgressViewState.sourceUnreadable);
    expect(report.months, isEmpty);
    expect(report.groups, isEmpty);
    expect(report.hasVisibleData, isFalse);
  });
}

final class _ThrowingSource extends FakeAnalyticsSource {
  @override
  Future<LocalDate?> readEarliestCompletedStrengthSetLocalDate() async {
    throw StateError('source unavailable');
  }
}

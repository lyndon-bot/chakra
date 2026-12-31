import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/cardio/cardio_points.dart';

WorkoutSession _session({
  required int id,
  required LocalDate date,
  WorkoutKind kind = WorkoutKind.cardio,
  int? duration = 30,
  EffortTier? effort = EffortTier.steady,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  final at = DateTime.utc(date.year, date.month, date.day, 18);
  return WorkoutSession(
    id: id,
    planId: null,
    kind: kind,
    localDate: date,
    startedAtUtc: at,
    durationMin: duration,
    effortTier: effort,
    rpe: null,
    notes: null,
    origin: origin,
    createdAtUtc: at,
    updatedAtUtc: at,
  );
}

void main() {
  test('cardio points use explicit effort weights and ignore non-cardio', () {
    expect(
      cardioPointsForSession(
        _session(
          id: 1,
          date: LocalDate(2026, 12, 31),
          duration: 30,
          effort: EffortTier.light,
        ),
      ),
      30,
    );
    expect(
      cardioPointsForSession(
        _session(
          id: 2,
          date: LocalDate(2026, 12, 31),
          duration: 30,
          effort: EffortTier.steady,
        ),
      ),
      45,
    );
    expect(
      cardioPointsForSession(
        _session(
          id: 3,
          date: LocalDate(2026, 12, 31),
          duration: 30,
          effort: EffortTier.hard,
        ),
      ),
      60,
    );
    expect(
      cardioPointsForSession(
        _session(
          id: 4,
          date: LocalDate(2026, 12, 31),
          duration: 30,
          effort: null,
        ),
      ),
      30,
    );
    expect(
      cardioPointsForSession(
        _session(
          id: 5,
          date: LocalDate(2026, 12, 31),
          kind: WorkoutKind.strength,
        ),
      ),
      0,
    );
    expect(
      cardioPointsForSession(
        _session(id: 6, date: LocalDate(2026, 12, 31), duration: null),
      ),
      0,
    );
  });

  test('summary separates last 7 days from the prior 7 days', () {
    final today = LocalDate(2026, 12, 31);
    final sessions = [
      _session(id: 1, date: today, duration: 40, effort: EffortTier.steady),
      _session(
        id: 2,
        date: LocalDate(2026, 12, 30),
        duration: 20,
        effort: EffortTier.hard,
        origin: RecordOrigin.imported,
      ),
      _session(
        id: 3,
        date: LocalDate(2026, 12, 24),
        duration: 20,
        effort: EffortTier.steady,
      ),
      _session(
        id: 4,
        date: LocalDate(2026, 12, 20),
        duration: 15,
        effort: EffortTier.light,
      ),
    ];

    final summary = buildCardioPointsSummary(sessions: sessions, today: today);
    expect(summary.last7Points, 100);
    expect(summary.prior7Points, 45);
    expect(summary.last7Minutes, 60);
    expect(summary.prior7Minutes, 35);
    expect(summary.last7Sessions, 2);
    expect(summary.prior7Sessions, 2);
    expect(summary.pointDelta, 55);
    expect(summary.improvementRatio, closeTo(55 / 45, 0.0001));
    expect(summary.days, hasLength(7));
    expect(summary.days.last.date, today);
    expect(summary.days.last.points, 60);
    expect(summary.days[5].points, 40);
    expect(summary.weeks, hasLength(8));
    expect(summary.weeks.last.points, 100);
    expect(summary.weeks[6].points, 30);
  });

  test('future and missing-duration sessions cannot add points', () {
    final today = LocalDate(2026, 12, 31);
    final sessions = [
      _session(id: 1, date: LocalDate(2027, 1, 1), duration: 100),
      _session(id: 2, date: today, duration: null),
      _session(id: 3, date: today, duration: 0),
    ];
    final summary = buildCardioPointsSummary(sessions: sessions, today: today);
    expect(summary.hasAnyData, isFalse);
    expect(summary.last7Points, 0);
    expect(summary.weeks.every((week) => week.points == 0), isTrue);
  });
}

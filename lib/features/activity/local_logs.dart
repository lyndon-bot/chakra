import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';

/// The local activity log families shown in recent timelines.
enum LocalLogKind {
  /// A workout session.
  workout,

  /// A meal log.
  meal,

  /// A sleep night.
  sleep,

  /// A hydration log.
  water,
}

/// One event in the local activity timeline.
final class LocalLogEntry {
  /// Creates a local log entry.
  const LocalLogEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.localDate,
    required this.dayLabel,
    required this.occurredAtUtc,
  });

  /// Stable, source-prefixed local identifier (for example `meal:12`).
  final String id;

  /// Event family.
  final LocalLogKind kind;

  /// Primary label such as `Strength session` or `Meal`.
  final String title;

  /// Supporting detail such as `25 min` or `3 plate colors`.
  final String detail;

  /// Captured local date.
  final LocalDate localDate;

  /// Friendly day label relative to the current local day.
  final String dayLabel;

  /// UTC timestamp used only for chronological sorting.
  final DateTime occurredAtUtc;
}

/// A sorted slice of local activity logs.
final class LocalLogsSnapshot {
  /// Creates a snapshot.
  const LocalLogsSnapshot({
    required this.entries,
    required this.totalCount,
    required this.rangeStart,
    required this.rangeEnd,
  });

  /// Sorted entries, limited when requested.
  final List<LocalLogEntry> entries;

  /// Total number of entries available before the display limit.
  final int totalCount;

  /// First local day included in the query.
  final LocalDate rangeStart;

  /// Last local day included in the query.
  final LocalDate rangeEnd;

  /// Whether there are no logs in the queried window.
  bool get isEmpty => totalCount == 0;
}

/// Combines local workout, meal, sleep, and water records into one timeline.
///
/// Reads are local-only repository queries. Missing optional repositories are
/// allowed so isolated Home/widget tests can omit families they do not own.
/// Derived data (scores, rewards, formulas) is never computed here.
final class LocalLogsService {
  /// Creates the local log loader.
  const LocalLogsService({
    required this.localDayService,
    this.workoutSessionRepository,
    this.mealRepository,
    this.sleepRepository,
    this.hydrationRepository,
  });

  /// Shared local-day source.
  final LocalDayService localDayService;

  /// Workout sessions, when present.
  final WorkoutSessionRepository? workoutSessionRepository;

  /// Meals, when present.
  final MealRepository? mealRepository;

  /// Sleep nights, when present.
  final SleepRepository? sleepRepository;

  /// Water logs, when present.
  final HydrationRepository? hydrationRepository;

  /// Loads and sorts the latest logs.
  ///
  /// [days] is the inclusive local lookback window ending today (default 30).
  /// [limit] caps the returned entries while [totalCount] keeps the full count.
  Future<LocalLogsSnapshot> load({int days = 30, int? limit}) async {
    assert(days > 0);
    final today = localDayService.localDateAt(localDayService.nowUtc());
    final start = _addDays(today, -(days - 1));
    final range = LocalDateRange(start: start, end: today);

    // Start every family read together. Each watch stream emits its first
    // snapshot and closes; a batched read is both faster and avoids waiting on
    // one family before another has subscribed.
    final familyResults = await Future.wait<List<LocalLogEntry>>([
      _loadWorkoutLogs(range, today),
      _loadMealLogs(range, today),
      _loadSleepLogs(range, today),
      _loadWaterLogs(range, today),
    ]);
    final entries = [for (final family in familyResults) ...family];
    entries.sort((a, b) {
      final byTime = b.occurredAtUtc.compareTo(a.occurredAtUtc);
      if (byTime != 0) return byTime;
      return b.id.compareTo(a.id);
    });
    final limited = limit == null
        ? entries
        : entries.take(limit < 0 ? 0 : limit).toList(growable: false);
    return LocalLogsSnapshot(
      entries: List.unmodifiable(limited),
      totalCount: entries.length,
      rangeStart: start,
      rangeEnd: today,
    );
  }

  Future<List<LocalLogEntry>> _loadWorkoutLogs(
    LocalDateRange range,
    LocalDate today,
  ) async {
    final workouts = workoutSessionRepository;
    if (workouts == null) return const [];
    // Each kind has its own filtered stream query, which keeps the log read
    // independent from the dashboard's unfiltered session query.
    final byKind = await Future.wait([
      for (final kind in WorkoutKind.values)
        workouts.watchSessions(dateRange: range, kind: kind).first,
    ]);
    final entries = <LocalLogEntry>[];
    for (final summary in byKind.expand((sessions) => sessions)) {
      final detail = await workouts.readSession(summary.id);
      if (detail == null) continue;
      final session = detail.session;
      final hasCompletedSet = detail.sets.any((set) => set.isCompleted);
      final hasMetadata =
          session.durationMin != null ||
          session.effortTier != null ||
          session.rpe != null ||
          (session.notes?.trim().isNotEmpty ?? false);
      final isLogged =
          hasMetadata ||
          hasCompletedSet ||
          session.origin == RecordOrigin.imported;
      if (!isLogged) continue;
      entries.add(
        LocalLogEntry(
          id: 'workout:${session.id}',
          kind: LocalLogKind.workout,
          title: '${_workoutKindLabel(session.kind)} session',
          detail: _workoutDetail(session),
          localDate: session.localDate,
          dayLabel: _dayLabel(session.localDate, today),
          occurredAtUtc: session.startedAtUtc ?? session.createdAtUtc,
        ),
      );
    }
    return entries;
  }

  Future<List<LocalLogEntry>> _loadMealLogs(
    LocalDateRange range,
    LocalDate today,
  ) async {
    final meals = mealRepository;
    if (meals == null) return const [];
    final rows = await meals.watchMeals(range: range).first;
    return [
      for (final meal in rows)
        LocalLogEntry(
          id: 'meal:${meal.id}',
          kind: LocalLogKind.meal,
          title: meal.mealType?.trim().isNotEmpty == true
              ? 'Meal · ${meal.mealType!.trim()}'
              : 'Meal',
          detail: meal.colors.isEmpty
              ? 'Logged meal'
              : '${meal.colors.length} plate '
                    '${meal.colors.length == 1 ? 'color' : 'colors'}',
          localDate: meal.localDate,
          dayLabel: _dayLabel(meal.localDate, today),
          occurredAtUtc: meal.occurredAtUtc,
        ),
    ];
  }

  Future<List<LocalLogEntry>> _loadSleepLogs(
    LocalDateRange range,
    LocalDate today,
  ) async {
    final sleep = sleepRepository;
    if (sleep == null) return const [];
    final rows = await sleep.watchSleepLogs(nightRange: range).first;
    return [
      for (final night in rows)
        LocalLogEntry(
          id: 'sleep:${night.id}',
          kind: LocalLogKind.sleep,
          title: 'Sleep',
          detail:
              '${night.durationMin ?? night.sleepEndUtc.difference(night.sleepStartUtc).inMinutes} min',
          localDate: night.localNightDate,
          dayLabel: _dayLabel(night.localNightDate, today),
          occurredAtUtc: night.sleepEndUtc,
        ),
    ];
  }

  Future<List<LocalLogEntry>> _loadWaterLogs(
    LocalDateRange range,
    LocalDate today,
  ) async {
    final hydration = hydrationRepository;
    if (hydration == null) return const [];
    final rows = await hydration.watchLogs(range: range).first;
    return [
      for (final water in rows)
        LocalLogEntry(
          id: 'water:${water.id}',
          kind: LocalLogKind.water,
          title: 'Water',
          detail: '${water.cups} ${water.cups == 1 ? 'cup' : 'cups'} logged',
          localDate: water.localDate,
          dayLabel: _dayLabel(water.localDate, today),
          occurredAtUtc: water.occurredAtUtc,
        ),
    ];
  }

  static String _workoutKindLabel(WorkoutKind kind) => switch (kind) {
    WorkoutKind.strength => 'Strength',
    WorkoutKind.cardio => 'Cardio',
    WorkoutKind.mobility => 'Mobility',
    WorkoutKind.other => 'Training',
  };

  static String _workoutDetail(WorkoutSession session) {
    final parts = <String>[];
    if (session.durationMin != null) parts.add('${session.durationMin} min');
    if (session.effortTier != null) {
      parts.add(switch (session.effortTier!) {
        EffortTier.light => 'Light effort',
        EffortTier.steady => 'Steady effort',
        EffortTier.hard => 'Hard effort',
      });
    }
    if (parts.isEmpty) return 'Logged session';
    return parts.join(' · ');
  }

  static LocalDate _addDays(LocalDate date, int days) {
    final value = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).add(Duration(days: days));
    return LocalDate(value.year, value.month, value.day);
  }

  static String _dayLabel(LocalDate date, LocalDate today) {
    if (date == today) return 'Today';
    if (date == _addDays(today, -1)) return 'Yesterday';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final yearSuffix = date.year == today.year ? '' : ', ${date.year}';
    return '${months[date.month - 1]} ${date.day}$yearSuffix';
  }
}

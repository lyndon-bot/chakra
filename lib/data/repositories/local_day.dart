/// Shared local-day value types for the P1.5 repository contracts.
///
/// D-07 / P1.10 use one local-day rule: user-action rows capture a civil local
/// date (`YYYY-MM-DD`) at logging time and analytics buckets by that captured
/// date. Repositories must not re-project a UTC instant with naive local-time
/// arithmetic; the shared D-07 date service is the only conversion authority.
library;

/// A civil local date in the device's local calendar, serialized as
/// `YYYY-MM-DD`.
///
/// This type deliberately has no `DateTime` conversion helpers: converting a
/// UTC instant to a local date or doing local-day arithmetic belongs to the
/// shared D-07 [LocalDayService] contract, not to individual repositories or
/// widgets.
final class LocalDate implements Comparable<LocalDate> {
  /// Creates a validated civil date.
  LocalDate(this.year, this.month, this.day) {
    final probe = DateTime.utc(year, month, day);
    if (probe.year != year || probe.month != month || probe.day != day) {
      throw ArgumentError('Invalid local date: $year-$month-$day');
    }
  }

  /// Parses a strict ISO `YYYY-MM-DD` local date.
  factory LocalDate.parse(String value) {
    if (!_pattern.hasMatch(value)) {
      throw FormatException('Expected a YYYY-MM-DD local date.', value);
    }
    final parts = value.split('-');
    return LocalDate(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Returns a parsed local date, or `null` when [value] is not valid.
  static LocalDate? tryParse(String value) {
    try {
      return LocalDate.parse(value);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  static final RegExp _pattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Civil year.
  final int year;

  /// Civil month, 1–12.
  final int month;

  /// Civil day of month.
  final int day;

  /// Stable `YYYY-MM-DD` representation used by the schema and analytics.
  String get iso8601 =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  /// Whether this date is strictly before [other].
  bool isBefore(LocalDate other) => compareTo(other) < 0;

  /// Whether this date is strictly after [other].
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  int compareTo(LocalDate other) {
    final byYear = year.compareTo(other.year);
    if (byYear != 0) return byYear;
    final byMonth = month.compareTo(other.month);
    if (byMonth != 0) return byMonth;
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso8601;
}

/// Inclusive local-date window `[start, end]`.
///
/// P1.10 windows are inclusive at both ends; analytics computes window,
/// baseline, partial-prefix, and coverage rules, while repositories only read
/// source rows inside the supplied range.
final class LocalDateRange {
  /// Creates an inclusive range; [start] must not be after [end].
  LocalDateRange({required this.start, required this.end}) {
    if (start.isAfter(end)) {
      throw ArgumentError.value(
        '$start..$end',
        'range',
        'start must not be after end',
      );
    }
  }

  /// First included local date.
  final LocalDate start;

  /// Last included local date.
  final LocalDate end;

  /// Whether [date] falls inside this inclusive range.
  bool contains(LocalDate date) => !date.isBefore(start) && !date.isAfter(end);

  @override
  bool operator ==(Object other) =>
      other is LocalDateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start..$end';
}

/// The shared D-07 date service and injectable time source.
///
/// Every write that needs "today" or a captured local date must receive it
/// from this service (or from a caller that used it). Repositories and domain
/// services must not call `DateTime.now()` or implement their own local-day
/// conversion. P2 implementations take an instance of this interface in their
/// constructor so tests can use a fixed clock.
abstract interface class LocalDayService {
  /// Current UTC instant.
  DateTime nowUtc();

  /// Civil local date of [utcInstant] per the shared D-07 local-day rule.
  ///
  /// [utcInstant] is interpreted as a UTC instant; implementations normalize
  /// it and apply the configured local timezone, never a naive `DateTime`
  /// local-constructor projection.
  LocalDate localDateAt(DateTime utcInstant);
}

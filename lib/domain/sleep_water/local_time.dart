/// Local wall-clock input helpers for the sleep/water UI.
///
/// The shared D-07 [LocalDayService] remains the only UTC→local-date
/// conversion authority and the only source of "now". These helpers only
/// convert a user-entered civil wall-clock time into a stored UTC instant (and
/// back for editing) using the same two timezone tokens as the P2.0
/// `DeviceLocalDayService`: `UTC` is fixed, every other token follows the
/// device time zone. They never derive the captured local date; callers derive
/// that through `LocalDayService`.
library;

import '../../data/repositories/local_day.dart';

/// A civil time of day (hour 0–23, minute 0–59).
final class LocalClockTime implements Comparable<LocalClockTime> {
  /// Creates a validated clock time.
  LocalClockTime(this.hour, this.minute) {
    if (hour < 0 || hour > 23) {
      throw ArgumentError.value(hour, 'hour', 'must be 0–23');
    }
    if (minute < 0 || minute > 59) {
      throw ArgumentError.value(minute, 'minute', 'must be 0–59');
    }
  }

  /// Hour of day, 0–23.
  final int hour;

  /// Minute of hour, 0–59.
  final int minute;

  /// Parses an `H:MM` or `HH:MM` 24-hour time, returning `null` when invalid.
  static LocalClockTime? tryParse(String value) {
    final parts = value.trim().split(':');
    if (parts.length != 2) return null;
    if (parts[0].isEmpty || parts[1].length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return LocalClockTime(hour, minute);
  }

  /// Whether this clock time is strictly after [other] on the same day.
  bool isAfter(LocalClockTime other) => compareTo(other) > 0;

  /// `HH:MM` 24-hour representation.
  String get label =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  int compareTo(LocalClockTime other) {
    final byHour = hour.compareTo(other.hour);
    if (byHour != 0) return byHour;
    return minute.compareTo(other.minute);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => label;
}

/// Converts between civil wall-clock values and UTC for the profile timezone.
final class LocalWallClock {
  /// Creates a converter for the profile timezone token.
  const LocalWallClock(this.timeZone);

  /// Profile timezone token (`'local'`, `'UTC'`, or a fallback identifier).
  final String timeZone;

  /// Converts a local civil date and clock time to its UTC instant.
  ///
  /// `UTC` uses fixed UTC; any other token follows the device time zone,
  /// matching the P2.0 shared local-day service fallback behavior.
  DateTime utcAt(LocalDate date, LocalClockTime time) {
    if (timeZone.trim() == 'UTC') {
      return DateTime.utc(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).toUtc();
  }

  /// Projects a stored UTC instant to the local clock time for editing/display.
  LocalClockTime clockTimeAt(DateTime utcInstant) {
    final projected = timeZone.trim() == 'UTC'
        ? utcInstant.toUtc()
        : utcInstant.toLocal();
    return LocalClockTime(projected.hour, projected.minute);
  }

  /// Human-readable timezone label for the editor.
  String get label {
    switch (timeZone.trim()) {
      case 'UTC':
        return 'UTC';
      case 'local':
        return 'device time zone';
      default:
        return timeZone.trim();
    }
  }
}

/// Civil local-date arithmetic on the UTC calendar (no DST length effects).
///
/// This is date arithmetic on an already-captured local date, not a UTC→local
/// projection. The shared `LocalDayService` remains the conversion authority.
LocalDate localDateAddDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

import 'dart:ffi';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';

/// Configures the host SQLite library for Linux unit tests.
void configureTestSqlite() {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
}

/// Opens an empty in-memory database at the current schema.
AppDatabase openMemoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Controllable D-07 local-day service for repository tests.
final class FixedLocalDayService implements LocalDayService {
  FixedLocalDayService({DateTime? nowUtc, LocalDate? localDate})
    : _nowUtc = nowUtc ?? DateTime.utc(2026, 12, 30, 18),
      _localDate = localDate ?? LocalDate(2026, 12, 30);

  DateTime _nowUtc;
  LocalDate _localDate;

  /// Updates the fixed instant and projected local date.
  void set({DateTime? nowUtc, LocalDate? localDate}) {
    if (nowUtc != null) _nowUtc = nowUtc;
    if (localDate != null) _localDate = localDate;
  }

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => _localDate;
}

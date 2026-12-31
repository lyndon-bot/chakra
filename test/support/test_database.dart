import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

/// Loads the system SQLite library on Linux for Drift in-memory tests.
void configureTestSqlite() {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
}

/// Creates an in-memory Drift database (no files, no network).
AppDatabase memoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Fixed D-07 clock/local-day service for deterministic tests.
class FixedLocalDayService implements LocalDayService {
  /// Creates a fixed service at [instantUtc] and [localDate].
  FixedLocalDayService({required this.instantUtc, required this.localDate});

  /// Fixed UTC instant returned by [nowUtc].
  DateTime instantUtc;

  /// Fixed local date returned by [localDateAt].
  LocalDate localDate;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => localDate;
}

/// Synthetic profile settings fixture; never real personal data.
ProfileSettings testSettings({
  String name = 'River',
  WeightUnit weightUnit = WeightUnit.kg,
  int? heightCm = 170,
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
  int cupMl = 240,
  String timeZone = 'local',
}) {
  return ProfileSettings(
    name: name,
    weightUnit: weightUnit,
    heightCm: heightCm,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
    cupMl: cupMl,
    timeZone: timeZone,
  );
}

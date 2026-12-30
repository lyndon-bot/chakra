import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

/// Loads the system SQLite library on Linux for Drift in-memory tests.
void configureSleepWaterTestSqlite() {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
}

/// Creates an in-memory Drift database (no files, no network).
AppDatabase sleepWaterMemoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Test D-07 local-day service with a mutable clock and fixed UTC projection.
///
/// Sleep/water tests run in a UTC profile timezone so wake dates are the UTC
/// date of sleep end; production uses the shared DeviceLocalDayService.
class TestLocalDayService implements LocalDayService {
  TestLocalDayService({required this.instantUtc});

  DateTime instantUtc;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) {
    final utc = utcInstant.toUtc();
    return LocalDate(utc.year, utc.month, utc.day);
  }
}

/// In-memory [ProfileRepository] fake for sleep/water tests.
class TestProfileRepository implements ProfileRepository {
  TestProfileRepository([this.profile]);

  UserProfile? profile;

  final StreamController<UserProfile?> _controller =
      StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> watchProfile() async* {
    yield profile;
    yield* _controller.stream;
  }

  @override
  Future<UserProfile?> readProfile() async => profile;

  @override
  Future<void> saveProfile(ProfileSettings settings) async {
    final existing = profile;
    final now = existing?.updatedAtUtc ?? DateTime.utc(2026, 12, 30, 12);
    profile = UserProfile(
      id: existing?.id ?? 1,
      name: settings.name,
      weightUnit: settings.weightUnit,
      heightCm: settings.heightCm,
      sleepTargetMin: settings.sleepTargetMin,
      sleepTargetMax: settings.sleepTargetMax,
      waterTargetCups: settings.waterTargetCups,
      cupMl: settings.cupMl,
      timeZone: settings.timeZone,
      usageEventsOptIn: existing?.usageEventsOptIn ?? false,
      createdAtUtc: existing?.createdAtUtc ?? now,
      updatedAtUtc: now,
    );
    _controller.add(profile);
  }

  /// Replaces the current profile and notifies watchers.
  void setProfile(UserProfile? value) {
    profile = value;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();
}

/// Synthetic local profile fixture; never real personal data.
UserProfile testProfile({
  int id = 1,
  String name = 'River',
  WeightUnit weightUnit = WeightUnit.kg,
  int? heightCm = 170,
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
  int cupMl = 240,
  String timeZone = 'UTC',
  bool usageEventsOptIn = false,
  DateTime? createdAtUtc,
  DateTime? updatedAtUtc,
}) {
  final timestamp = DateTime.utc(2026, 12, 30, 12);
  return UserProfile(
    id: id,
    name: name,
    weightUnit: weightUnit,
    heightCm: heightCm,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
    cupMl: cupMl,
    timeZone: timeZone,
    usageEventsOptIn: usageEventsOptIn,
    createdAtUtc: createdAtUtc ?? timestamp,
    updatedAtUtc: updatedAtUtc ?? timestamp,
  );
}

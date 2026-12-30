import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

/// Loads the system SQLite library on Linux for Drift in-memory tests.
void configureMealTestSqlite() {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
}

/// Creates an in-memory Drift database (no files, no network).
AppDatabase mealMemoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Fixed D-07 clock/local-day service for deterministic nutrition tests.
class FixedMealLocalDayService implements LocalDayService {
  /// Creates a fixed service at [instantUtc] and [localDate].
  FixedMealLocalDayService({DateTime? instantUtc, LocalDate? localDate})
    : instantUtc = instantUtc ?? mealTestNowUtc,
      localDate = localDate ?? mealTestDate;

  /// Mutable fixed UTC instant returned by [nowUtc].
  DateTime instantUtc;

  /// Mutable fixed local date returned by [localDateAt].
  LocalDate localDate;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => localDate;
}

/// Synthetic anchor local date.
final LocalDate mealTestDate = LocalDate(2026, 12, 30);

/// Synthetic UTC instant.
final DateTime mealTestNowUtc = DateTime.utc(2026, 12, 30, 18);

/// Builds a synthetic meal draft for tests.
MealLogDraft mealDraft({
  String? mealType,
  Set<MealColor> colors = const {},
  ProcessingLevel? processingLevel,
  double? wholeFoodRatio,
  MealQualityRating? fiberRichness,
  ProteinSourceQuality? proteinSourceQuality,
  MealQualityRating? waterContent,
  String? notes,
  LocalDate? localDate,
  DateTime? occurredAtUtc,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return MealLogDraft(
    mealType: mealType,
    colors: colors,
    processingLevel: processingLevel,
    wholeFoodRatio: wholeFoodRatio,
    fiberRichness: fiberRichness,
    proteinSourceQuality: proteinSourceQuality,
    waterContent: waterContent,
    notes: notes,
    localDate: localDate ?? mealTestDate,
    occurredAtUtc: occurredAtUtc ?? mealTestNowUtc,
    origin: origin,
  );
}

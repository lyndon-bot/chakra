import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/milestones/milestone_definitions.dart';
import '../../domain/milestones/milestone_domain.dart';
import '../../domain/milestones/milestone_source.dart';
import '../app_database.dart' as db;
import 'exercise_reference_catalog.dart';
import 'local_day.dart';
import 'profile_repository.dart';

/// Production [MilestoneSourceReader] over the existing local source tables.
///
/// Only `origin = 'manual'` rows contribute (D-07/D-09); imported/starter rows
/// are excluded from reward streaks, counts, coverage, and milestones. Current
/// profile sleep/water targets are applied at evaluation time. The reader is
/// read-only and never changes D-06/D-07 formulas or writes any ledger row.
final class DriftMilestoneSourceReader implements MilestoneSourceReader {
  /// Creates the reader over [database], the current [profileRepository], and
  /// the approved canonical muscle-group resolver.
  DriftMilestoneSourceReader(
    this._database, {
    required ProfileRepository profileRepository,
    required MilestoneMuscleGroupResolver muscleGroups,
  }) : _profileRepository = profileRepository,
       _muscleGroups = muscleGroups;

  final db.AppDatabase _database;
  final ProfileRepository _profileRepository;
  final MilestoneMuscleGroupResolver _muscleGroups;

  static const Set<String> _approvedMealColorTokens = {
    'red',
    'orange_yellow',
    'green',
    'blue_purple',
    'white_brown',
  };

  @override
  Future<MilestoneFacts> readFacts() async {
    final profile = await _profileRepository.readProfile();
    final sleepMin = profile?.sleepTargetMin;
    final sleepMax = profile?.sleepTargetMax;
    final sleepTargetValid =
        sleepMin != null && sleepMax != null && sleepMin <= sleepMax;
    final waterTarget = profile?.waterTargetCups;
    final waterTargetValid = waterTarget != null && waterTarget > 0;

    final workoutRows = await (_database.select(
      _database.workoutLogs,
    )..where((table) => table.origin.equals('manual'))).get();
    final manualSessionIds = <int>{};
    final workoutDates = <LocalDate>{};
    for (final row in workoutRows) {
      manualSessionIds.add(row.id);
      final date = LocalDate.tryParse(row.localDate);
      if (date != null) workoutDates.add(date);
    }

    final setRows =
        await (_database.select(_database.workoutSetLogs)..where(
              (table) =>
                  table.origin.equals('manual') & table.completedAt.isNotNull(),
            ))
            .get();
    final exercisesWithCompletedSets = <String>{
      for (final row in setRows)
        if (manualSessionIds.contains(row.workoutLogId)) row.exerciseId,
    };
    final coveredGroups = <String>{};
    for (final exerciseId in exercisesWithCompletedSets) {
      final groups = await _muscleGroups.resolveGroups(exerciseId);
      coveredGroups.addAll(groups);
    }
    coveredGroups.removeWhere(
      (group) => !MilestoneDefinitions.canonicalMuscleGroups.contains(group),
    );

    final mealRows = await (_database.select(
      _database.mealLogs,
    )..where((table) => table.origin.equals('manual'))).get();
    final mealDates = <LocalDate>{};
    final colorsByDate = <LocalDate, Set<String>>{};
    final threeColorMealDates = <LocalDate>{};
    for (final row in mealRows) {
      final date = LocalDate.tryParse(row.localDate);
      if (date == null) continue;
      mealDates.add(date);
      final colors = _decodeMealColors(row.colorTagsJson);
      if (colors.length >= 3) threeColorMealDates.add(date);
      colorsByDate.putIfAbsent(date, () => <String>{}).addAll(colors);
    }

    final sleepRows = await (_database.select(
      _database.sleepLogs,
    )..where((table) => table.origin.equals('manual'))).get();
    final sleepDates = <LocalDate>{};
    final sleepTargetHitDates = <LocalDate>{};
    for (final row in sleepRows) {
      final date = LocalDate.tryParse(row.localNightDate);
      if (date == null) continue;
      sleepDates.add(date);
      final duration = row.durationMin;
      if (sleepTargetValid &&
          duration != null &&
          duration >= sleepMin &&
          duration <= sleepMax) {
        sleepTargetHitDates.add(date);
      }
    }

    final waterRows = await (_database.select(
      _database.waterLogs,
    )..where((table) => table.origin.equals('manual'))).get();
    final waterDates = <LocalDate>{};
    final waterCupsByDate = <LocalDate, int>{};
    for (final row in waterRows) {
      final date = LocalDate.tryParse(row.localDate);
      if (date == null) continue;
      waterDates.add(date);
      waterCupsByDate[date] = (waterCupsByDate[date] ?? 0) + row.cups;
    }

    final allDates = <LocalDate>{
      ...workoutDates,
      ...mealDates,
      ...sleepDates,
      ...waterDates,
    }.toList()..sort();
    final days = <MilestoneDayFacts>[
      for (final date in allDates)
        MilestoneDayFacts(
          localDate: date,
          hasManualWorkout: workoutDates.contains(date),
          hasThreeColorMeal: threeColorMealDates.contains(date),
          dayColorCount: colorsByDate[date]?.length ?? 0,
          sleepTargetMet: sleepTargetHitDates.contains(date),
          hydrationTargetMet:
              waterTargetValid && (waterCupsByDate[date] ?? 0) >= waterTarget,
        ),
    ];

    return MilestoneFacts(
      manualWorkoutCount: workoutRows.length,
      coveredMuscleGroupIds: coveredGroups,
      days: days,
    );
  }

  Set<String> _decodeMealColors(String raw) {
    if (raw.trim().isEmpty) return const {};
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const {};
    }
    if (decoded is! List) return const {};
    final result = <String>{};
    for (final item in decoded) {
      if (item is String && _approvedMealColorTokens.contains(item)) {
        result.add(item);
      }
    }
    return result;
  }
}

/// Resolves canonical exercise IDs through the approved P1.12 reference
/// catalog to canonical muscle groups (target and supporting mappings).
final class CatalogMilestoneMuscleGroupResolver
    implements MilestoneMuscleGroupResolver {
  /// Creates the resolver over the approved [catalog].
  CatalogMilestoneMuscleGroupResolver(this._catalog);

  final ExerciseReferenceCatalog _catalog;
  final Map<String, Set<String>> _cache = {};

  @override
  Future<Set<String>> resolveGroups(String exerciseId) async {
    final cached = _cache[exerciseId];
    if (cached != null) return cached;
    final data = await _catalog.load();
    final record = data.exercisesById[exerciseId];
    final groups = record == null
        ? const <String>{}
        : Set<String>.unmodifiable(
            data.groupContributionsFor(record).keys.toSet(),
          );
    _cache[exerciseId] = groups;
    return groups;
  }
}

/// On-demand local seeding of approved canonical exercise reference rows.
///
/// Workout plan items and completed sets carry real foreign keys to
/// `exercise_entries`, so a SQLite-backed workout write needs the canonical
/// reference row to exist. This seeder inserts only approved structural rows
/// from the accepted P1.12 catalog (taxonomy/equipment, exercise entry,
/// contributions, variants, body areas, and preserved source tokens). It does
/// **not** seed wiki claims, citations, glossary terms, or localized prose;
/// P2.12 production content seeding remains separate.
library;

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'exercise_reference_catalog.dart';
import 'repository_types.dart';

/// Seeds approved exercise reference rows for workout writes.
final class DriftExerciseReferenceSeeder {
  /// Creates the seeder over [database] and the approved [catalog].
  DriftExerciseReferenceSeeder(this._database, this._catalog);

  final db.AppDatabase _database;
  final ExerciseReferenceCatalog _catalog;

  /// Seeds the approved taxonomy/equipment catalog if it is not already there.
  Future<void> ensureTaxonomy() async {
    final data = await _catalog.load();
    await _database.transaction(() => _seedTaxonomy(data));
  }

  /// Ensures one approved canonical exercise has its structural rows.
  ///
  /// Existing rows are never overwritten. Invalid or non-displayable IDs raise
  /// [RepositoryInvariantException] with `exercise_unknown`.
  Future<void> ensureExercise(String exerciseId) async {
    final data = await _catalog.load();
    final record = data.exercisesById[exerciseId];
    if (record == null) {
      throw RepositoryInvariantException(
        'exercise_unknown',
        'Exercise $exerciseId is not an approved canonical exercise.',
      );
    }
    final existing = await (_database.select(
      _database.exerciseEntries,
    )..where((table) => table.id.equals(exerciseId))).getSingleOrNull();
    if (existing != null) return;

    _validateReference(data, record);
    await _database.transaction(() async {
      await _seedTaxonomy(data);
      await _insertExercise(data, record);
    });
  }

  void _validateReference(
    ApprovedExerciseCatalogData data,
    ApprovedExerciseRecord record,
  ) {
    Never fail(String detail) {
      throw RepositoryInvariantException(
        'exercise_reference_incomplete',
        'Exercise ${record.id}: $detail',
      );
    }

    if (!data.subtypesById.containsKey(record.primaryEquipmentSubtypeId)) {
      fail('unknown primary equipment subtype');
    }
    for (final variant in record.equipmentVariants) {
      if (!data.subtypesById.containsKey(variant.subtypeId)) {
        fail('unknown equipment variant ${variant.subtypeId}');
      }
      if (!data.familiesById.containsKey(variant.familyId)) {
        fail('unknown equipment family ${variant.familyId}');
      }
    }
    if (record.muscleContributions.isEmpty) {
      fail('no canonical muscle contributions');
    }
    for (final contribution in record.muscleContributions) {
      final region = data.regionsById[contribution.regionId];
      if (region == null) {
        fail('unknown muscle region ${contribution.regionId}');
      }
      if (!data.groupsById.containsKey(region.primaryGroupId)) {
        fail('unknown primary muscle group ${region.primaryGroupId}');
      }
    }
    for (final bodyAreaId in record.bodyAreaIds) {
      if (!data.bodyAreasById.containsKey(bodyAreaId)) {
        fail('unknown body area $bodyAreaId');
      }
    }
    if ((record.lastReviewed ?? '').length != 10) {
      fail('missing last_reviewed date');
    }
  }

  Future<void> _seedTaxonomy(ApprovedExerciseCatalogData data) async {
    final taxonomy = data.taxonomy;
    for (final area in taxonomy.bodyAreas) {
      await _database
          .into(_database.bodyAreas)
          .insert(
            db.BodyAreasCompanion.insert(
              id: area.id,
              displayNameKey: 'taxonomy.body_area.${area.id}.display_name',
              sortOrder: Value(area.sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final group in taxonomy.groups) {
      await _database
          .into(_database.muscleGroups)
          .insert(
            db.MuscleGroupsCompanion.insert(
              id: group.id,
              displayNameKey: 'taxonomy.group.${group.id}.display_name',
              sortOrder: Value(group.sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final region in taxonomy.regions) {
      await _database
          .into(_database.muscleRegions)
          .insert(
            db.MuscleRegionsCompanion.insert(
              id: region.id,
              tissueType: region.tissueType,
              canonicalNameKey: 'taxonomy.region.${region.id}.canonical_name',
              shortNameKey: 'taxonomy.region.${region.id}.short_name',
              primaryGroupId: region.primaryGroupId,
              sortOrder: Value(region.sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final group in taxonomy.groups) {
      for (var index = 0; index < group.memberRegionIds.length; index++) {
        final regionId = group.memberRegionIds[index];
        final region = data.regionsById[regionId];
        if (region == null) continue;
        await _database
            .into(_database.muscleGroupMemberships)
            .insert(
              db.MuscleGroupMembershipsCompanion.insert(
                groupId: group.id,
                regionId: regionId,
                isPrimary: Value(region.primaryGroupId == group.id),
                membershipOrder: index,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final bodyAreaId in group.bodyAreaIds) {
        await _database
            .into(_database.muscleGroupBodyAreas)
            .insert(
              db.MuscleGroupBodyAreasCompanion.insert(
                groupId: group.id,
                bodyAreaId: bodyAreaId,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
    for (final family in taxonomy.equipmentFamilies) {
      await _database
          .into(_database.equipmentFamilies)
          .insert(
            db.EquipmentFamiliesCompanion.insert(
              id: family.id,
              displayNameKey:
                  'taxonomy.equipment.family.${family.id}.display_name',
              sortOrder: Value(family.sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final subtype in taxonomy.equipmentSubtypes) {
      await _database
          .into(_database.equipmentSubtypes)
          .insert(
            db.EquipmentSubtypesCompanion.insert(
              id: subtype.id,
              familyId: subtype.familyId,
              displayNameKey:
                  'taxonomy.equipment.subtype.${subtype.id}.display_name',
              sortOrder: Value(subtype.sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }

  Future<void> _insertExercise(
    ApprovedExerciseCatalogData data,
    ApprovedExerciseRecord record,
  ) async {
    final lastReviewed = record.lastReviewed;
    await _database
        .into(_database.exerciseEntries)
        .insert(
          db.ExerciseEntriesCompanion.insert(
            id: record.id,
            sourceId: record.sourceId,
            sourceName: record.sourceName,
            sourceRef: record.sourceRef,
            canonicalNameKey: 'wiki.exercise.${record.id.toLowerCase()}.name',
            exerciseClass: record.exerciseClassToken,
            trainingCategory: record.trainingCategoryToken,
            movementPattern: record.movementPatternToken,
            jointAction: Value(record.jointActionToken),
            primaryEquipmentSubtypeId: record.primaryEquipmentSubtypeId,
            summaryKey: record.summaryKey,
            techniqueSummaryKey: record.techniqueSummaryKey,
            reviewState: record.reviewState,
            lastReviewed: Value(lastReviewed),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    for (final contribution in record.muscleContributions) {
      await _database
          .into(_database.exerciseMuscleContributions)
          .insert(
            db.ExerciseMuscleContributionsCompanion.insert(
              exerciseId: record.id,
              regionId: contribution.regionId,
              contribution: contribution.contribution,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final variant in record.equipmentVariants) {
      await _database
          .into(_database.exerciseEquipmentVariants)
          .insert(
            db.ExerciseEquipmentVariantsCompanion.insert(
              exerciseId: record.id,
              equipmentSubtypeId: variant.subtypeId,
              isPrimary: Value(variant.isPrimary),
              sourceLabel: Value(variant.sourceLabel),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final bodyAreaId in record.bodyAreaIds) {
      await _database
          .into(_database.exerciseBodyAreas)
          .insert(
            db.ExerciseBodyAreasCompanion.insert(
              exerciseId: record.id,
              bodyAreaId: bodyAreaId,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final token in record.sourceTokens) {
      await _database
          .into(_database.exerciseSourceTokens)
          .insert(
            db.ExerciseSourceTokensCompanion.insert(
              exerciseId: record.id,
              sourceToken: token.token,
              sourceTokenWeight: Value(token.weight),
              ordinal: token.ordinal,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }
}

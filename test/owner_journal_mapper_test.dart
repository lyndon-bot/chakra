import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_document.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_importer.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_mapper.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';

import 'support/owner_journal_fixture.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;
  late OwnerJournalExerciseMatcher matcher;

  setUpAll(() async {
    configureTestSqlite();
    catalogData = await AssetExerciseDataSource().load();
    matcher = OwnerJournalExerciseMatcher(catalogData);
  });

  OwnerJournalImporter buildImporter(ApprovedExerciseCatalogData catalog) {
    final database = memoryDatabase();
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 1, 6, 12),
      localDate: LocalDate(2026, 1, 6),
    );
    final exerciseData = AssetExerciseDataSource(preloadedData: catalog);
    final sessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    return OwnerJournalImporter(
      database: database,
      sessionRepository: sessionRepository,
      economyService: ZenEconomyService(
        economyRepository: DriftEconomyRepository(database),
        localDayService: localDay,
        workoutSessionRepository: sessionRepository,
        exerciseTaxonomyRepository: exerciseData,
      ),
      exerciseCatalog: exerciseData,
    );
  }

  test('normalizes case, punctuation, ampersands, and diacritics', () {
    expect(normalizeOwnerJournalExerciseName('  LEG-PRESS  '), 'leg press');
    expect(
      normalizeOwnerJournalExerciseName('Estiramiento de cuádriceps'),
      'estiramiento de cuadriceps',
    );
    expect(
      normalizeOwnerJournalExerciseName('Push-Ups & Pulls'),
      'push ups and pulls',
    );
    expect(normalizeOwnerJournalExerciseName('3/4 Sit-Up'), '3 4 sit up');
  });

  test('honors approved canonical_id and falls back to normalized names', () {
    OwnerJournalEntry entry({
      String name = '',
      String? canonicalId,
      String? canonicalName,
    }) {
      return OwnerJournalEntry(
        raw: '',
        name: name,
        kind: 'exercise',
        canonicalId: canonicalId,
        canonicalName: canonicalName,
        sets: 1,
        reps: 10,
        loadKg: null,
      );
    }

    final byId = matcher.match(entry(name: 'Anything', canonicalId: 'Plank'));
    expect(byId.exerciseId, 'Plank');
    expect(byId.method, OwnerJournalMappingMethod.canonicalId);

    final byName = matcher.match(entry(name: 'Leg press'));
    expect(byName.exerciseId, 'Leg_Press');
    expect(byName.method, OwnerJournalMappingMethod.normalizedName);

    final byPlural = matcher.match(entry(name: 'Russian twists'));
    expect(byPlural.exerciseId, 'Russian_Twist');
    expect(byPlural.method, OwnerJournalMappingMethod.normalizedName);

    final byAccent = matcher.match(entry(name: ' BÁRBELL CURL '));
    expect(byAccent.exerciseId, 'Barbell_Curl');
    expect(byAccent.method, OwnerJournalMappingMethod.normalizedName);

    final invalidIdFallsBack = matcher.match(
      entry(name: 'Ab Roller', canonicalId: 'Not_A_Real_Exercise'),
    );
    expect(invalidIdFallsBack.exerciseId, 'Ab_Roller');
    expect(invalidIdFallsBack.method, OwnerJournalMappingMethod.normalizedName);
    expect(matcher.hasExerciseId('Not_A_Real_Exercise'), isFalse);

    final unknown = matcher.match(entry(name: 'Synthetic Unmapped Movement'));
    expect(unknown.isResolved, isFalse);
    expect(unknown.method, OwnerJournalMappingMethod.unresolved);
  });

  test('curated aliases and group-aware fallback resolve owner names', () {
    OwnerJournalEntry entry({
      required String name,
      List<String> groups = const [],
    }) {
      return OwnerJournalEntry(
        raw: '',
        name: name,
        kind: 'exercise',
        canonicalId: null,
        canonicalName: null,
        sets: 1,
        reps: 10,
        loadKg: null,
        groups: groups,
      );
    }

    final deadlift = matcher.match(entry(name: 'Deadlift'));
    expect(deadlift.exerciseId, 'Barbell_Deadlift');
    expect(deadlift.method, OwnerJournalMappingMethod.normalizedName);

    final hipAbduction = matcher.match(entry(name: 'Hip abduction'));
    expect(hipAbduction.exerciseId, 'Thigh_Abductor');
    expect(hipAbduction.method, OwnerJournalMappingMethod.normalizedName);

    final groupFallback = matcher.matchBySimilarity(
      entry(name: 'Mystery calf movement', groups: ['calves']),
    );
    expect(groupFallback.isResolved, isTrue);
    expect(groupFallback.method, OwnerJournalMappingMethod.similarity);

    final noSignal = matcher.matchBySimilarity(
      entry(name: 'Synthetic Unmapped Movement'),
    );
    expect(noSignal.isResolved, isFalse);
    expect(noSignal.method, OwnerJournalMappingMethod.unresolved);
    expect(ownerJournalSourceNameKey('Arm curls'), 'arm curl');
  });

  test(
    'preview counts dated/inferred sessions, mappings, sets, warnings',
    () async {
      final document = OwnerJournalParser.parseBytes(
        syntheticOwnerJournalBytes(),
      );
      final preview = await buildImporter(catalogData).preview(document);

      expect(preview.recordedDateSessionCount, 3);
      expect(preview.inferredDateSessionCount, 1);
      expect(preview.importableSessionCount, 4);
      expect(preview.skippedUndatedSessionCount, 1);
      expect(preview.skippedDuplicateSessionCount, 0);
      expect(preview.undatedEntryCount, 2);
      expect(preview.entryCount, 10);
      expect(preview.exerciseEntryCount, 6);
      expect(preview.resolvedByCanonicalIdCount, 2);
      expect(preview.resolvedByNameCount, 3);
      expect(preview.resolvedExerciseEntryCount, 5);
      expect(preview.unresolvedExerciseEntryCount, 1);
      expect(preview.invalidCanonicalIdCount, 0);
      expect(preview.setsToCreateCount, 10);
      expect(preview.sessionsWithSetsCount, 3);
      expect(preview.sessionsWithoutSetsCount, 1);
      expect(
        preview.warnings,
        contains(
          'The source does not record the year; dates rely on the file\'s '
          'inferred year.',
        ),
      );
      expect(
        preview.warnings.any(
          (warning) => warning.contains('low-confidence inferred dates'),
        ),
        isTrue,
      );
      expect(
        preview.warnings.any((warning) => warning.contains('undated entr')),
        isTrue,
      );
      expect(
        preview.warnings.any(
          (warning) => warning.contains('could not be resolved'),
        ),
        isTrue,
      );
      expect(
        preview.warnings.any((warning) => warning.contains('no resolved sets')),
        isTrue,
      );
    },
  );

  test(
    'preview reports duplicate source keys and invalid canonical IDs',
    () async {
      final duplicateDocument = OwnerJournalParser.parseString(
        jsonEncode(syntheticOwnerJournalJson(includeDuplicateSession: true)),
      );
      final duplicatePreview = await buildImporter(
        catalogData,
      ).preview(duplicateDocument);
      expect(duplicatePreview.skippedDuplicateSessionCount, 1);
      expect(duplicatePreview.recordedDateSessionCount, 3);
      expect(duplicatePreview.setsToCreateCount, 10);
      expect(
        duplicatePreview.warnings.any(
          (warning) => warning.contains('duplicate session key'),
        ),
        isTrue,
      );

      final json = syntheticOwnerJournalJson();
      final sessions = json['sessions'] as List<dynamic>;
      final firstEntries =
          (sessions.first as Map<String, dynamic>)['entries'] as List<dynamic>;
      final firstExercise = firstEntries[1] as Map<String, dynamic>;
      firstExercise['canonical_id'] = 'Not_A_Real_Exercise';
      final invalidIdDocument = OwnerJournalParser.parseString(
        jsonEncode(json),
      );
      final invalidIdPreview = await buildImporter(
        catalogData,
      ).preview(invalidIdDocument);
      expect(invalidIdPreview.invalidCanonicalIdCount, 1);
      expect(
        invalidIdPreview.warnings.any(
          (warning) => warning.contains('not in the approved catalog'),
        ),
        isTrue,
      );
    },
  );
}

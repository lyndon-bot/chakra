import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_document.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_importer.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';

import 'support/owner_journal_fixture.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;

  setUpAll(() async {
    configureTestSqlite();
    catalogData = await AssetExerciseDataSource().load();
  });

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late AssetExerciseDataSource exerciseData;
  late DriftProfileRepository profileRepository;
  late DriftWorkoutSessionRepository sessionRepository;
  late DriftEconomyRepository economyRepository;
  late ZenEconomyService economyService;
  late OwnerJournalImporter importer;

  setUp(() async {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 1, 6, 12),
      localDate: LocalDate(2026, 1, 6),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    sessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    economyRepository = DriftEconomyRepository(database);
    economyService = ZenEconomyService(
      economyRepository: economyRepository,
      localDayService: localDay,
      profileRepository: profileRepository,
      workoutSessionRepository: sessionRepository,
      exerciseTaxonomyRepository: exerciseData,
    );
    importer = OwnerJournalImporter(
      database: database,
      sessionRepository: sessionRepository,
      economyService: economyService,
      exerciseCatalog: exerciseData,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('imports dated/inferred sessions, sets, and owner rewards', () async {
    final document = OwnerJournalParser.parseBytes(
      syntheticOwnerJournalBytes(),
    );
    final report = await importer.importDocument(
      document: document,
      effort: EffortTier.steady,
    );

    expect(report.effort, EffortTier.steady);
    expect(report.sessionsCreated, 4);
    expect(report.sessionsAlreadyPresent, 0);
    expect(report.setsCreated, 10);
    expect(report.rewardsAwarded, 4);
    expect(report.rewardsAlreadyPresent, 0);
    expect(report.rewardsNotRecorded, 0);
    expect(report.undatedSessionsSkipped, 1);
    expect(report.duplicateSessionsSkipped, 0);
    expect(report.undatedEntriesSkipped, 2);

    final sessionRows = await database.select(database.workoutLogs).get();
    expect(sessionRows.length, 4);
    final byDate = {for (final row in sessionRows) row.localDate: row};
    expect(byDate.keys.toSet(), {
      '2025-12-30',
      '2026-01-04',
      '2026-01-05',
      '2026-01-06',
    });
    for (final row in sessionRows) {
      expect(row.origin, 'imported');
      expect(row.effortTier, 'steady');
      expect(row.planId, isNull);
      expect(row.startedAtUtc, isNull);
      expect(row.durationMin, isNull);
      expect(row.rpe, isNull);
      expect(ownerImportSourceKeyFromNotes(row.notes), isNotNull);
      expect(row.notes, startsWith(ownerImportNotesMarkerPrefix));
    }
    expect(byDate['2026-01-04']!.kind, 'strength');
    expect(byDate['2026-01-05']!.kind, 'cardio');
    expect(byDate['2026-01-06']!.kind, 'strength');
    expect(byDate['2025-12-30']!.kind, 'strength');
    expect(
      ownerImportSourceKeyFromNotes(byDate['2025-12-30']!.notes),
      'owner_import:inferred:2025-12-30',
    );
    expect(byDate['2025-12-30']!.notes, contains('inferred early session'));
    expect(byDate['2026-01-04']!.notes, contains('Synthetic push focus'));
    expect(
      byDate['2026-01-04']!.notes,
      contains('Synthetic leg press 3x10 at 40 kg'),
    );
    expect(
      byDate['2026-01-04']!.notes,
      contains('Synthetic unmapped movement 4x8 at 10 kg'),
    );
    expect(byDate['2026-01-05']!.notes, contains('Synthetic cardio block'));

    final setRows = await database.select(database.workoutSetLogs).get();
    expect(setRows.length, 10);
    expect(setRows.every((row) => row.origin == 'imported'), isTrue);
    expect(setRows.every((row) => row.completedAt != null), isTrue);
    final legPressSets = setRows
        .where((row) => row.exerciseId == 'Leg_Press')
        .toList();
    expect(legPressSets.length, 3);
    for (final row in legPressSets) {
      expect(row.reps, 10);
      expect(row.loadMode, 'external');
      expect(row.loadValue, 40.0);
      expect(row.loadUnit, 'kg');
      expect(row.localDate, '2026-01-04');
    }
    final plankSets = setRows.where((row) => row.exerciseId == 'Plank');
    expect(plankSets.length, 2);
    expect(plankSets.every((row) => row.loadMode == 'none'), isTrue);
    final twistSets = setRows.where((row) => row.exerciseId == 'Russian_Twist');
    expect(twistSets.length, 2);
    final abRollerSets = setRows.where((row) => row.exerciseId == 'Ab_Roller');
    expect(abRollerSets.length, 1);
    final curlSets = setRows.where((row) => row.exerciseId == 'Barbell_Curl');
    expect(curlSets.length, 2);
    expect(
      setRows.any((row) => row.exerciseId == 'Synthetic_Unmapped_Movement'),
      isFalse,
    );

    final firstDetail = await sessionRepository.readSession(
      byDate['2026-01-04']!.id,
    );
    expect(firstDetail!.sets.map((set) => set.setIndex).toList(), [
      0,
      1,
      2,
      3,
      4,
    ]);
    final cardioDetail = await sessionRepository.readSession(
      byDate['2026-01-05']!.id,
    );
    expect(cardioDetail!.sets, isEmpty);
    expect(cardioDetail.session.origin, RecordOrigin.imported);

    final entries = await economyRepository.readEntries();
    expect(entries.length, 4);
    expect(
      entries.every(
        (entry) =>
            entry.kind == ZenTransactionKind.workout &&
            entry.amount == 20 &&
            entry.effort == EffortTier.steady,
      ),
      isTrue,
    );
    expect(entries.map((entry) => entry.sourceEventId).toSet(), {
      'owner_import:session:2026-01-04',
      'owner_import:session:2026-01-05',
      'owner_import:session:2026-01-06',
      'owner_import:inferred:2025-12-30',
    });
    expect(entries.map((entry) => entry.localDate.iso8601).toSet(), {
      '2025-12-30',
      '2026-01-04',
      '2026-01-05',
      '2026-01-06',
    });
    expect(
      entries.every(
        (entry) =>
            entry.note != null &&
            entry.note!.contains('Owner-authorized journal import') &&
            entry.note!.contains('F-014/D-50'),
      ),
      isTrue,
    );
    final inferredEntry = entries.firstWhere(
      (entry) => entry.localDate == LocalDate(2025, 12, 30),
    );
    expect(inferredEntry.createdAtUtc, DateTime.utc(2025, 12, 30, 12));
    expect(inferredEntry.note, contains('inferred date'));

    final scoreboard = await economyRepository.readScoreboard(
      today: LocalDate(2026, 1, 6),
    );
    expect(scoreboard.balance, 80);
    expect(scoreboard.totalEarned, 80);
    expect(scoreboard.totalSpent, 0);
    expect(scoreboard.completedPracticeCount, 4);
    expect(scoreboard.currentWorkoutStreak, 3);
    expect(scoreboard.lastWorkoutLocalDate, LocalDate(2026, 1, 6));
  });

  test(
    're-import is idempotent for sessions, sets, and ledger entries',
    () async {
      final document = OwnerJournalParser.parseBytes(
        syntheticOwnerJournalBytes(),
      );
      final first = await importer.importDocument(
        document: document,
        effort: EffortTier.steady,
      );
      expect(first.sessionsCreated, 4);
      expect(first.rewardsAwarded, 4);

      final second = await importer.importDocument(
        document: document,
        effort: EffortTier.steady,
      );
      expect(second.sessionsCreated, 0);
      expect(second.sessionsAlreadyPresent, 4);
      expect(second.setsCreated, 0);
      expect(second.rewardsAwarded, 0);
      expect(second.rewardsAlreadyPresent, 4);
      expect(second.rewardsNotRecorded, 0);

      expect((await database.select(database.workoutLogs).get()).length, 4);
      expect((await database.select(database.workoutSetLogs).get()).length, 10);
      final entries = await economyRepository.readEntries();
      expect(entries.length, 4);
      expect(entries.every((entry) => entry.amount == 20), isTrue);

      // Re-import with another effort must not rewrite historical rewards or
      // session effort; the append-only ledger stays unchanged.
      final third = await importer.importDocument(
        document: document,
        effort: EffortTier.hard,
      );
      expect(third.sessionsCreated, 0);
      expect(third.sessionsAlreadyPresent, 4);
      expect(third.rewardsAwarded, 0);
      expect(third.rewardsAlreadyPresent, 4);
      final afterHard = await economyRepository.readEntries();
      expect(afterHard.length, 4);
      expect(afterHard.every((entry) => entry.amount == 20), isTrue);
      final sessionRows = await database.select(database.workoutLogs).get();
      expect(sessionRows.every((row) => row.effortTier == 'steady'), isTrue);

      // Default reconciliation still excludes imported sessions/sets, so the
      // current-week reconcile does not create more workout or weekly rewards.
      await economyService.reconcileCurrentWeek();
      expect((await economyRepository.readEntries()).length, 4);
    },
  );

  test('duplicate source keys within a file are skipped', () async {
    final document = OwnerJournalParser.parseString(
      jsonEncode(syntheticOwnerJournalJson(includeDuplicateSession: true)),
    );
    final report = await importer.importDocument(
      document: document,
      effort: EffortTier.light,
    );
    expect(report.sessionsCreated, 4);
    expect(report.duplicateSessionsSkipped, 1);
    expect(report.setsCreated, 10);
    expect(report.rewardsAwarded, 4);
    expect(
      report.warnings.any(
        (warning) => warning.contains('duplicate session key'),
      ),
      isTrue,
    );
    expect((await database.select(database.workoutLogs).get()).length, 4);
    final entries = await economyRepository.readEntries();
    expect(entries.length, 4);
    expect(entries.every((entry) => entry.amount == 10), isTrue);
    expect(entries.every((entry) => entry.effort == EffortTier.light), isTrue);
  });

  test('ordinary imported/starter rows still cannot earn rewards', () async {
    final timestamp = DateTime.utc(2026, 1, 7, 18);
    final date = LocalDate(2026, 1, 7);
    final importedSessionId = await sessionRepository.recordSession(
      WorkoutSessionDraft(
        planId: null,
        kind: WorkoutKind.strength,
        localDate: date,
        startedAtUtc: timestamp,
        durationMin: 20,
        effortTier: EffortTier.hard,
        rpe: null,
        notes: 'Ordinary imported row',
        origin: RecordOrigin.imported,
      ),
    );
    await sessionRepository.logSet(
      WorkoutSetDraft(
        workoutLogId: importedSessionId,
        blockItemId: null,
        roundIndex: null,
        exerciseId: 'Plank',
        setIndex: 0,
        localDate: date,
        reps: 10,
        durationSeconds: null,
        load: const WorkoutLoad.none(),
        rpe: null,
        completedAtUtc: timestamp,
        origin: RecordOrigin.imported,
      ),
    );
    final importedDetail = await sessionRepository.readSession(
      importedSessionId,
    );
    final skipped = await economyService.processWorkoutSession(importedDetail!);
    expect(skipped.skipped, isTrue);
    expect(
      (skipped as ZenRewardSkipped).reason,
      ZenRewardSkipReason.importedOrigin,
    );
    expect((await economyRepository.readEntries()).length, 0);

    final manualSessionId = await sessionRepository.recordSession(
      WorkoutSessionDraft(
        planId: null,
        kind: WorkoutKind.strength,
        localDate: date,
        startedAtUtc: timestamp,
        durationMin: 20,
        effortTier: EffortTier.hard,
        rpe: null,
        notes: 'Manual row',
        origin: RecordOrigin.manual,
      ),
    );
    await sessionRepository.logSet(
      WorkoutSetDraft(
        workoutLogId: manualSessionId,
        blockItemId: null,
        roundIndex: null,
        exerciseId: 'Plank',
        setIndex: 0,
        localDate: date,
        reps: 10,
        durationSeconds: null,
        load: const WorkoutLoad.none(),
        rpe: null,
        completedAtUtc: timestamp,
        origin: RecordOrigin.manual,
      ),
    );
    final manualDetail = await sessionRepository.readSession(manualSessionId);
    final awarded = await economyService.processWorkoutSession(manualDetail!);
    expect(awarded.awarded, isTrue);
    final entries = await economyRepository.readEntries();
    expect(entries.length, 1);
    expect(entries.single.amount, 30);
    expect(entries.single.sourceEventId, 'workout_session:$manualSessionId');
  });

  test(
    'existing marker without ledger is self-healed with its stored effort',
    () async {
      final timestamp = DateTime.utc(2026, 1, 4, 18);
      final date = LocalDate(2026, 1, 4);
      await sessionRepository.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.strength,
          localDate: date,
          startedAtUtc: timestamp,
          durationMin: null,
          effortTier: EffortTier.hard,
          rpe: null,
          notes:
              '${ownerImportNotesMarker('owner_import:session:2026-01-04')}\n'
              'Synthetic pre-existing imported session',
          origin: RecordOrigin.imported,
        ),
      );

      final report = await importer.importDocument(
        document: OwnerJournalParser.parseBytes(syntheticOwnerJournalBytes()),
        effort: EffortTier.steady,
      );
      expect(report.sessionsCreated, 3);
      expect(report.sessionsAlreadyPresent, 1);
      // The pre-existing session had no stored source entries, so the
      // v3 backfill rebuilds it too (5 sets), in addition to the 3 new sessions.
      expect(report.setsCreated, 10);
      expect(report.rewardsAwarded, 4);
      expect((await database.select(database.workoutLogs).get()).length, 4);
      final entries = await economyRepository.readEntries();
      expect(entries.length, 4);
      final selfHealed = entries.firstWhere(
        (entry) => entry.sourceEventId == 'owner_import:session:2026-01-04',
      );
      expect(selfHealed.amount, 30);
      expect(selfHealed.effort, EffortTier.hard);
      // Legacy sessions are backfilled with source entries on re-import.
      expect(
        await database.select(database.ownerImportEntries).get(),
        hasLength(6),
      );
    },
  );

  test(
    'stores source muscle groups, similarity mappings, and owner remaps',
    () async {
      final json = syntheticOwnerJournalJson();
      final sessions = json['sessions'] as List<dynamic>;
      final firstEntries =
          (sessions.first as Map<String, dynamic>)['entries'] as List<dynamic>;
      final unmapped = firstEntries[3] as Map<String, dynamic>;
      unmapped['groups'] = ['calves'];
      final document = OwnerJournalParser.parseString(jsonEncode(json));

      final preview = await importer.preview(document);
      expect(preview.exerciseEntryCount, 6);
      expect(preview.resolvedBySimilarityCount, 1);
      expect(preview.unresolvedExerciseEntryCount, 0);
      expect(preview.setsToCreateCount, 14);
      expect(preview.sessionsWithoutSetsCount, 1);

      final report = await importer.importDocument(
        document: document,
        effort: EffortTier.steady,
      );
      expect(report.setsCreated, 14);
      expect(report.rewardsAwarded, 4);

      final stored = await database.select(database.ownerImportEntries).get();
      expect(stored, hasLength(6));
      final sourceRow = stored.singleWhere(
        (row) => row.sourceName == 'Synthetic Unmapped Movement',
      );
      expect(sourceRow.groupsJson, '["calves"]');
      expect(sourceRow.mappingMethod, 'similarity');
      expect(sourceRow.reportedSets, 4);
      expect(sourceRow.canonicalExerciseId, isNotNull);
      final sessionId = sourceRow.workoutLogId;

      final storedForSession = await importer
          .watchSessionEntries(sessionId)
          .first;
      expect(storedForSession, hasLength(3));
      expect(
        storedForSession
            .singleWhere(
              (entry) => entry.sourceName == 'Synthetic Unmapped Movement',
            )
            .sourceGroups,
        ['calves'],
      );

      await importer.remapSourceName(
        nameKey: sourceRow.nameKey,
        canonicalExerciseId: 'Plank',
      );
      final afterRemap = await database
          .select(database.ownerImportEntries)
          .get();
      final remapped = afterRemap
          .where((row) => row.nameKey == sourceRow.nameKey)
          .toList();
      expect(remapped, hasLength(1));
      expect(remapped.single.mappingMethod, 'manual');
      expect(remapped.single.canonicalExerciseId, 'Plank');

      final allSets = await database.select(database.workoutSetLogs).get();
      final sessionSets = allSets
          .where((set) => set.workoutLogId == sessionId)
          .toList();
      expect(sessionSets, hasLength(9));
      expect(
        sessionSets.where((set) => set.exerciseId == 'Plank'),
        hasLength(6),
      );

      final repreview = await importer.preview(document);
      expect(repreview.resolvedByManualCount, 1);
      expect(repreview.resolvedBySimilarityCount, 0);
    },
  );
}

/// Owner-authorized production import of the local journal preview JSON.
///
/// The importer is an explicit, local, owner-approved exception to D-09/D-07
/// (recorded as D-50): dated imported sessions are stored with
/// `origin=imported`, but each confirmed dated session also earns the D-07
/// workout reward through [ZenEconomyService.recordWorkoutCompletion] with a
/// stable owner-import source-event key. The resulting ledger entries feed the
/// existing scoreboard/streak. Ordinary imported/starter rows elsewhere remain
/// excluded because the default source processors are unchanged.
///
/// Imported sessions keep their stable source key in `workout_logs.notes`, and
/// the ledger's unique `source_event_id` provides durable reward idempotency.
/// Schema v3 adds `owner_import_entries` for source names, the journal's own
/// muscle-group tags, canonical mappings, and in-app remapping.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../data/app_database.dart';
import '../../data/repositories/exercise_reference_catalog.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_mapping.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../economy/zen_economy_service.dart';
import 'owner_journal_document.dart';
import 'owner_journal_mapper.dart';
import 'owner_journal_stored_entry.dart';

/// Preview counts and warnings shown before the owner confirms an import.
final class OwnerJournalImportPreview {
  /// Creates a preview snapshot.
  const OwnerJournalImportPreview({
    required this.recordedDateSessionCount,
    required this.inferredDateSessionCount,
    required this.skippedUndatedSessionCount,
    required this.skippedDuplicateSessionCount,
    required this.undatedEntryCount,
    required this.entryCount,
    required this.exerciseEntryCount,
    required this.resolvedByCanonicalIdCount,
    required this.resolvedByNameCount,
    required this.resolvedBySimilarityCount,
    required this.resolvedByManualCount,
    required this.unresolvedExerciseEntryCount,
    required this.invalidCanonicalIdCount,
    required this.setsToCreateCount,
    required this.sessionsWithSetsCount,
    required this.sessionsWithoutSetsCount,
    required this.warnings,
  });

  /// Valid recorded-date sessions that will be imported.
  final int recordedDateSessionCount;

  /// Valid inferred early sessions that will be imported (low-confidence dates).
  final int inferredDateSessionCount;

  /// Sessions skipped because they have no valid `date_iso`.
  final int skippedUndatedSessionCount;

  /// Sessions skipped because their stable source key repeats in the file.
  final int skippedDuplicateSessionCount;

  /// Top-level undated provenance entries skipped (dates are never fabricated).
  final int undatedEntryCount;

  /// All entries in importable sessions.
  final int entryCount;

  /// Exercise-kind entries in importable sessions.
  final int exerciseEntryCount;

  /// Exercise entries resolved by an approved source `canonical_id`.
  final int resolvedByCanonicalIdCount;

  /// Exercise entries resolved by normalized name/alias matching.
  final int resolvedByNameCount;

  /// Exercise entries resolved by the group/name similarity fallback.
  final int resolvedBySimilarityCount;

  /// Exercise entries resolved by an owner remap stored in the app.
  final int resolvedByManualCount;

  /// Exercise entries that remained unresolved (no name/group signal).
  final int unresolvedExerciseEntryCount;

  /// Non-empty source canonical IDs not found in the approved catalog.
  final int invalidCanonicalIdCount;

  /// Production workout set rows that will be created from resolved entries.
  final int setsToCreateCount;

  /// Importable sessions that will receive at least one resolved set.
  final int sessionsWithSetsCount;

  /// Importable sessions that will still get a workout record without sets.
  final int sessionsWithoutSetsCount;

  /// Human-readable warnings shown in the preview/report.
  final List<String> warnings;

  /// Total dated sessions that will be considered for import.
  int get importableSessionCount =>
      recordedDateSessionCount + inferredDateSessionCount;

  /// Total resolved exercise mappings.
  int get resolvedExerciseEntryCount =>
      resolvedByCanonicalIdCount +
      resolvedByNameCount +
      resolvedBySimilarityCount +
      resolvedByManualCount;
}

/// Result counts for one confirmed owner import.
final class OwnerJournalImportReport {
  /// Creates an import report.
  const OwnerJournalImportReport({
    required this.effort,
    required this.sessionsCreated,
    required this.sessionsAlreadyPresent,
    required this.setsCreated,
    required this.rewardsAwarded,
    required this.rewardsAlreadyPresent,
    required this.rewardsNotRecorded,
    required this.undatedSessionsSkipped,
    required this.duplicateSessionsSkipped,
    required this.undatedEntriesSkipped,
    required this.warnings,
  });

  /// Effort tier applied to every newly created imported session and reward.
  final EffortTier effort;

  /// New workout session rows created.
  final int sessionsCreated;

  /// Dated sessions already imported (same stable source key).
  final int sessionsAlreadyPresent;

  /// New workout set rows created.
  final int setsCreated;

  /// New workout reward entries appended to the ledger.
  final int rewardsAwarded;

  /// Reward entries that already existed for the same source key.
  final int rewardsAlreadyPresent;

  /// Rewards that were not recorded (unexpected skip/rejection).
  final int rewardsNotRecorded;

  /// Sessions skipped because they have no valid date.
  final int undatedSessionsSkipped;

  /// Sessions skipped because their source key repeats.
  final int duplicateSessionsSkipped;

  /// Top-level undated entries skipped.
  final int undatedEntriesSkipped;

  /// Warnings carried from the preview plus any import-time warnings.
  final List<String> warnings;
}

/// Production owner-journal importer over the shared local schema.
final class OwnerJournalImporter {
  /// Creates the importer with the shared local database, repositories,
  /// approved exercise catalog, and economy service.
  OwnerJournalImporter({
    required AppDatabase database,
    required WorkoutSessionRepository sessionRepository,
    required ZenEconomyService economyService,
    required ExerciseReferenceCatalog exerciseCatalog,
  }) : _database = database,
       _sessionRepository = sessionRepository,
       _economyService = economyService,
       _exerciseCatalog = exerciseCatalog;

  final AppDatabase _database;
  final WorkoutSessionRepository _sessionRepository;
  final ZenEconomyService _economyService;
  final ExerciseReferenceCatalog _exerciseCatalog;

  /// Computes the confirmation preview for [document].
  Future<OwnerJournalImportPreview> preview(
    OwnerJournalDocument document,
  ) async {
    final catalog = await _exerciseCatalog.load();
    final matcher = OwnerJournalExerciseMatcher(catalog);
    final manualMappings = await _loadManualMappings();
    return _prepare(document, matcher, manualMappings).preview;
  }

  /// Imports every valid dated session in [document] after confirmation.
  ///
  /// Each session is written atomically with its sets and workout reward. A
  /// session whose stable source key already exists is never duplicated; its
  /// missing reward is self-healed if the ledger entry is absent.
  Future<OwnerJournalImportReport> importDocument({
    required OwnerJournalDocument document,
    required EffortTier effort,
  }) async {
    final catalog = await _exerciseCatalog.load();
    final matcher = OwnerJournalExerciseMatcher(catalog);
    final manualMappings = await _loadManualMappings();
    final plan = _prepare(document, matcher, manualMappings);
    final existing = await _loadExistingImportedSessions();
    final warnings = <String>[...plan.preview.warnings];

    var sessionsCreated = 0;
    var sessionsAlreadyPresent = 0;
    var setsCreated = 0;
    var rewardsAwarded = 0;
    var rewardsAlreadyPresent = 0;
    var rewardsNotRecorded = 0;
    var missingMarkerSessionsSkipped = 0;
    var upgradedImportedSessions = 0;

    for (final prepared in plan.sessions) {
      final existingRow = existing.sessionsBySourceKey[prepared.sourceKey];
      if (existingRow != null) {
        sessionsAlreadyPresent++;
        // Sessions imported by builds that predate owner-import entries have
        // no stored source entries. Re-importing the owner file upgrades them:
        // store the source entries/muscle groups and rebuild only imported
        // sets from the new mappings. Manual sets and the reward ledger stay
        // untouched.
        if (!await _hasOwnerEntries(existingRow.sessionId) &&
            prepared.hasExerciseEntries) {
          await _database.transaction(() async {
            await _insertOwnerEntries(existingRow.sessionId, prepared);
            setsCreated += await _rebuildImportedSetsFromPrepared(
              existingRow.sessionId,
              prepared,
              existingRow.localDate,
            );
          });
          upgradedImportedSessions++;
        }
        final existingEntry = await _economyService.repository
            .findEntryBySourceEventId(prepared.sourceKey);
        if (existingEntry != null) {
          rewardsAlreadyPresent++;
          continue;
        }
        final outcome = await _award(
          prepared,
          effort: existingRow.effortTier ?? effort,
          localDate: existingRow.localDate,
          matcher: matcher,
        );
        if (outcome.awarded) {
          rewardsAwarded++;
        } else if (outcome.alreadyRecorded) {
          rewardsAlreadyPresent++;
        } else {
          rewardsNotRecorded++;
        }
        continue;
      }

      // A ledger entry without a session marker means this source key was
      // already imported (for example, the marker note was edited away). Skip
      // to preserve no-duplicate-session semantics; the reward already exists.
      final existingWithoutMarker = await _economyService.repository
          .findEntryBySourceEventId(prepared.sourceKey);
      if (existingWithoutMarker != null) {
        sessionsAlreadyPresent++;
        rewardsAlreadyPresent++;
        missingMarkerSessionsSkipped++;
        continue;
      }

      final result = await _database.transaction(() async {
        final sessionId = await _sessionRepository.recordSession(
          WorkoutSessionDraft(
            planId: null,
            kind: _sessionKind(prepared.session),
            localDate: prepared.date,
            startedAtUtc: null,
            durationMin: null,
            effortTier: effort,
            rpe: null,
            notes: _sessionNotes(prepared),
            origin: RecordOrigin.imported,
          ),
        );
        await _insertOwnerEntries(sessionId, prepared);
        final createdSets = await _createSetsFromPrepared(
          sessionId,
          prepared,
          prepared.date,
        );
        final outcome = await _award(
          prepared,
          effort: effort,
          localDate: prepared.date,
          matcher: matcher,
        );
        return _SessionImportResult(createdSets, outcome);
      });

      sessionsCreated++;
      setsCreated += result.setsCreated;
      if (result.reward.awarded) {
        rewardsAwarded++;
      } else if (result.reward.alreadyRecorded) {
        rewardsAlreadyPresent++;
      } else {
        rewardsNotRecorded++;
      }
    }

    if (rewardsNotRecorded > 0) {
      warnings.add(
        '$rewardsNotRecorded imported session reward(s) were not recorded.',
      );
    }
    if (missingMarkerSessionsSkipped > 0) {
      warnings.add(
        '$missingMarkerSessionsSkipped source session(s) already had a ledger '
        'entry without a session marker and were skipped to avoid duplicates.',
      );
    }
    if (upgradedImportedSessions > 0) {
      warnings.add(
        '$upgradedImportedSessions previously imported session(s) were '
        'updated with source muscle groups and automatically mapped exercises; '
        'imported sets were rebuilt.',
      );
    }

    return OwnerJournalImportReport(
      effort: effort,
      sessionsCreated: sessionsCreated,
      sessionsAlreadyPresent: sessionsAlreadyPresent,
      setsCreated: setsCreated,
      rewardsAwarded: rewardsAwarded,
      rewardsAlreadyPresent: rewardsAlreadyPresent,
      rewardsNotRecorded: rewardsNotRecorded,
      undatedSessionsSkipped: plan.preview.skippedUndatedSessionCount,
      duplicateSessionsSkipped: plan.preview.skippedDuplicateSessionCount,
      undatedEntriesSkipped: plan.preview.undatedEntryCount,
      warnings: List.unmodifiable(warnings),
    );
  }

  /// Watches source exercise entries stored for one imported session.
  Stream<List<OwnerJournalStoredEntry>> watchSessionEntries(int workoutLogId) {
    final query = _database.select(_database.ownerImportEntries)
      ..where((table) => table.workoutLogId.equals(workoutLogId))
      ..orderBy([(table) => OrderingTerm(expression: table.orderIndex)]);
    return query.watch().map(
      (rows) => List.unmodifiable(rows.map(_storedEntry)),
    );
  }

  /// Watches one summary per unique imported source exercise label.
  ///
  /// Automatic-similarity matches sort first so the owner can review them
  /// from the in-app mapping manager. Remapping a summary applies to every
  /// session using that source label.
  Stream<List<OwnerJournalMappingSummary>> watchMappingSummaries() {
    final query = _database.select(_database.ownerImportEntries);
    return query.watch().map((rows) {
      final accumulators = <String, _MappingAccumulator>{};
      for (final row in rows) {
        final accumulator = accumulators.putIfAbsent(
          row.nameKey,
          () => _MappingAccumulator(row),
        );
        accumulator.add(row);
      }
      final summaries = [
        for (final accumulator in accumulators.values) accumulator.toSummary(),
      ];
      summaries.sort((a, b) {
        final byReview = (b.needsReview ? 1 : 0).compareTo(
          a.needsReview ? 1 : 0,
        );
        if (byReview != 0) return byReview;
        final byCount = b.entryCount.compareTo(a.entryCount);
        if (byCount != 0) return byCount;
        return a.sourceName.toLowerCase().compareTo(b.sourceName.toLowerCase());
      });
      return List.unmodifiable(summaries);
    });
  }

  /// Remaps every imported entry with [nameKey] to [canonicalExerciseId].
  ///
  /// The mapping is stored with `mapping_method='manual'`, becomes the
  /// preferred mapping for future imports of the same source label, and
  /// rebuilds imported sets in every affected session. Manual sets are kept.
  Future<void> remapSourceName({
    required String nameKey,
    required String canonicalExerciseId,
  }) async {
    final catalog = await _exerciseCatalog.load();
    final matcher = OwnerJournalExerciseMatcher(catalog);
    if (!matcher.hasExerciseId(canonicalExerciseId)) {
      throw ArgumentError.value(
        canonicalExerciseId,
        'canonicalExerciseId',
        'not in the approved exercise catalog',
      );
    }
    final key = nameKey.trim();
    if (key.isEmpty) return;

    await _database.transaction(() async {
      final affected = await (_database.select(
        _database.ownerImportEntries,
      )..where((table) => table.nameKey.equals(key))).get();
      if (affected.isEmpty) return;

      await (_database.update(
        _database.ownerImportEntries,
      )..where((table) => table.nameKey.equals(key))).write(
        OwnerImportEntriesCompanion(
          canonicalExerciseId: Value(canonicalExerciseId),
          mappingMethod: Value(OwnerJournalMappingMethod.manual.storageKey),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );

      final sessionIds = {for (final row in affected) row.workoutLogId};
      for (final sessionId in sessionIds) {
        await _rebuildSessionSetsFromStoredEntries(sessionId);
      }
    });
  }

  Future<bool> _hasOwnerEntries(int sessionId) async {
    final row =
        await (_database.select(_database.ownerImportEntries)
              ..where((table) => table.workoutLogId.equals(sessionId))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  Future<Map<String, String>> _loadManualMappings() async {
    final rows =
        await (_database.select(_database.ownerImportEntries)..where(
              (table) => table.mappingMethod.equals(
                OwnerJournalMappingMethod.manual.storageKey,
              ),
            ))
            .get();
    final mappings = <String, String>{};
    for (final row in rows) {
      final exerciseId = row.canonicalExerciseId;
      if (exerciseId == null || exerciseId.isEmpty) continue;
      mappings.putIfAbsent(row.nameKey, () => exerciseId);
    }
    return mappings;
  }

  Future<void> _insertOwnerEntries(
    int sessionId,
    _PreparedSession prepared,
  ) async {
    for (var index = 0; index < prepared.entries.length; index++) {
      final preparedEntry = prepared.entries[index];
      final entry = preparedEntry.entry;
      if (!entry.isExercise) continue;
      final sourceName = entry.name.trim().isNotEmpty
          ? entry.name.trim()
          : entry.raw.trim();
      await _database
          .into(_database.ownerImportEntries)
          .insert(
            OwnerImportEntriesCompanion(
              workoutLogId: Value(sessionId),
              orderIndex: Value(index),
              sourceName: Value(sourceName),
              nameKey: Value(ownerJournalSourceNameKey(sourceName)),
              groupsJson: Value(jsonEncode(entry.groups)),
              canonicalExerciseId: Value(preparedEntry.match.exerciseId),
              mappingMethod: Value(preparedEntry.match.method.storageKey),
              reportedSets: Value(entry.reportedSetCount),
              reps: Value(entry.reps),
              loadKg: Value(entry.loadKg),
            ),
          );
    }
  }

  Future<int> _createSetsFromPrepared(
    int sessionId,
    _PreparedSession prepared,
    LocalDate localDate,
  ) async {
    var createdSets = 0;
    var nextSetIndex = 0;
    for (final preparedEntry in prepared.entries) {
      final match = preparedEntry.match;
      final entry = preparedEntry.entry;
      final reps = entry.reps;
      if (!match.isResolved || entry.reportedSetCount <= 0 || reps == null) {
        continue;
      }
      final exerciseId = match.exerciseId!;
      for (var setOffset = 0; setOffset < entry.reportedSetCount; setOffset++) {
        await _sessionRepository.logSet(
          WorkoutSetDraft(
            workoutLogId: sessionId,
            blockItemId: null,
            roundIndex: null,
            exerciseId: exerciseId,
            setIndex: nextSetIndex++,
            localDate: localDate,
            reps: reps,
            durationSeconds: null,
            load: _loadFor(entry),
            rpe: null,
            completedAtUtc: _anchorFor(localDate),
            origin: RecordOrigin.imported,
          ),
        );
        createdSets++;
      }
    }
    return createdSets;
  }

  Future<int> _rebuildImportedSetsFromPrepared(
    int sessionId,
    _PreparedSession prepared,
    LocalDate localDate,
  ) async {
    await _deleteImportedSets(sessionId);
    return _createSetsFromPrepared(sessionId, prepared, localDate);
  }

  Future<void> _rebuildSessionSetsFromStoredEntries(int sessionId) async {
    final sessionRow = await (_database.select(
      _database.workoutLogs,
    )..where((table) => table.id.equals(sessionId))).getSingleOrNull();
    if (sessionRow == null) return;
    final localDate = LocalDate.tryParse(sessionRow.localDate);
    if (localDate == null) return;

    final rows =
        await (_database.select(_database.ownerImportEntries)
              ..where((table) => table.workoutLogId.equals(sessionId))
              ..orderBy([
                (table) => OrderingTerm(expression: table.orderIndex),
              ]))
            .get();
    await _deleteImportedSets(sessionId);

    var nextSetIndex = 0;
    for (final row in rows) {
      final exerciseId = row.canonicalExerciseId;
      final reps = row.reps;
      final setCount = row.reportedSets;
      if (exerciseId == null || reps == null || setCount == null) continue;
      if (setCount <= 0) continue;
      for (var setOffset = 0; setOffset < setCount; setOffset++) {
        await _sessionRepository.logSet(
          WorkoutSetDraft(
            workoutLogId: sessionId,
            blockItemId: null,
            roundIndex: null,
            exerciseId: exerciseId,
            setIndex: nextSetIndex++,
            localDate: localDate,
            reps: reps,
            durationSeconds: null,
            load: _loadFromKg(row.loadKg),
            rpe: null,
            completedAtUtc: _anchorFor(localDate),
            origin: RecordOrigin.imported,
          ),
        );
      }
    }
  }

  Future<void> _deleteImportedSets(int sessionId) async {
    await (_database.delete(_database.workoutSetLogs)..where(
          (table) =>
              table.workoutLogId.equals(sessionId) &
              table.origin.equals('imported'),
        ))
        .go();
  }

  OwnerJournalStoredEntry _storedEntry(OwnerImportEntry row) {
    return OwnerJournalStoredEntry(
      id: row.id,
      workoutLogId: row.workoutLogId,
      orderIndex: row.orderIndex,
      sourceName: row.sourceName,
      nameKey: row.nameKey,
      sourceGroups: _decodeGroups(row.groupsJson),
      canonicalExerciseId: row.canonicalExerciseId,
      mappingMethod: OwnerJournalMappingMethod.fromStorageKey(
        row.mappingMethod,
      ),
      reportedSets: row.reportedSets ?? 0,
      reps: row.reps,
      loadKg: row.loadKg,
    );
  }

  List<String> _decodeGroups(String groupsJson) {
    try {
      final decoded = jsonDecode(groupsJson);
      if (decoded is List) {
        return List.unmodifiable(decoded.whereType<String>());
      }
    } on FormatException {
      // tolerate older or manually edited rows
    }
    return const [];
  }

  Future<ZenRewardOutcome> _award(
    _PreparedSession prepared, {
    required EffortTier effort,
    required LocalDate localDate,
    required OwnerJournalExerciseMatcher matcher,
  }) {
    final exerciseIds = prepared.resolvedExerciseIds.toList();
    final exerciseId = exerciseIds.length == 1 ? exerciseIds.single : null;
    final exerciseName = exerciseId == null
        ? null
        : matcher.displayNameFor(exerciseId);
    return _economyService.recordWorkoutCompletion(
      sourceEventId: prepared.sourceKey,
      effort: effort,
      localDate: localDate,
      occurredAtUtc: _anchorFor(localDate),
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      note:
          'Owner-authorized journal import '
          '(${prepared.session.inferredDate ? 'inferred date' : 'recorded date'}; '
          'F-014/D-50)',
    );
  }

  Future<_ExistingImportedSessions> _loadExistingImportedSessions() async {
    final rows = await (_database.select(
      _database.workoutLogs,
    )..where((table) => table.origin.equals('imported'))).get();
    final bySourceKey = <String, _ExistingImportedSession>{};
    for (final row in rows) {
      final sourceKey = ownerImportSourceKeyFromNotes(row.notes);
      if (sourceKey == null) continue;
      final date = LocalDate.tryParse(row.localDate);
      if (date == null) continue;
      EffortTier? effort;
      final effortToken = row.effortTier;
      if (effortToken != null) {
        try {
          effort = parseEffortTier(effortToken);
        } on RepositoryInvariantException {
          effort = null;
        }
      }
      bySourceKey.putIfAbsent(
        sourceKey,
        () => _ExistingImportedSession(
          sessionId: row.id,
          localDate: date,
          effortTier: effort,
        ),
      );
    }
    return _ExistingImportedSessions(bySourceKey);
  }

  _ImportPlan _prepare(
    OwnerJournalDocument document,
    OwnerJournalExerciseMatcher matcher,
    Map<String, String> manualMappings,
  ) {
    final seenSourceKeys = <String>{};
    final sessions = <_PreparedSession>[];
    var recordedSessions = 0;
    var inferredSessions = 0;
    var skippedUndatedSessions = 0;
    var skippedDuplicateSessions = 0;
    var entryCount = 0;
    var exerciseEntryCount = 0;
    var resolvedByCanonicalId = 0;
    var resolvedByName = 0;
    var resolvedBySimilarity = 0;
    var resolvedByManual = 0;
    var unresolvedExerciseEntries = 0;
    var invalidCanonicalIds = 0;
    var setsToCreate = 0;
    var sessionsWithSets = 0;

    for (final session in document.sessions) {
      final date = session.localDate;
      if (date == null) {
        skippedUndatedSessions++;
        continue;
      }
      final sourceKey = ownerImportSourceKeyFor(
        inferred: session.inferredDate,
        date: date,
      );
      if (!seenSourceKeys.add(sourceKey)) {
        skippedDuplicateSessions++;
        continue;
      }

      final preparedEntries = <_PreparedEntry>[];
      var sessionSets = 0;
      for (final entry in session.entries) {
        if (!entry.isExercise) {
          preparedEntries.add(
            _PreparedEntry(
              entry: entry,
              match: const OwnerJournalExerciseMatch.unresolved(),
              setCount: 0,
            ),
          );
          continue;
        }
        final manualId = manualMappings[ownerJournalSourceNameKey(entry.name)];
        var match = manualId != null && matcher.hasExerciseId(manualId)
            ? OwnerJournalExerciseMatch(
                manualId,
                OwnerJournalMappingMethod.manual,
              )
            : matcher.match(entry);
        if (!match.isResolved) {
          match = matcher.matchBySimilarity(entry);
        }
        final setCount = match.isResolved ? entry.reportedSetCount : 0;
        preparedEntries.add(
          _PreparedEntry(entry: entry, match: match, setCount: setCount),
        );
        exerciseEntryCount++;
        switch (match.method) {
          case OwnerJournalMappingMethod.canonicalId:
            resolvedByCanonicalId++;
          case OwnerJournalMappingMethod.normalizedName:
            resolvedByName++;
          case OwnerJournalMappingMethod.similarity:
            resolvedBySimilarity++;
          case OwnerJournalMappingMethod.manual:
            resolvedByManual++;
          case OwnerJournalMappingMethod.unresolved:
            unresolvedExerciseEntries++;
        }
        if (entry.canonicalId != null &&
            entry.canonicalId!.trim().isNotEmpty &&
            !matcher.hasExerciseId(entry.canonicalId)) {
          invalidCanonicalIds++;
        }
        sessionSets += setCount;
      }
      entryCount += session.entries.length;
      setsToCreate += sessionSets;
      if (sessionSets > 0) {
        sessionsWithSets++;
      }
      if (session.inferredDate) {
        inferredSessions++;
      } else {
        recordedSessions++;
      }
      sessions.add(
        _PreparedSession(
          session: session,
          sourceKey: sourceKey,
          date: date,
          entries: List.unmodifiable(preparedEntries),
        ),
      );
    }

    sessions.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      final byInferred = (a.session.inferredDate ? 1 : 0).compareTo(
        b.session.inferredDate ? 1 : 0,
      );
      if (byInferred != 0) return byInferred;
      return a.sourceKey.compareTo(b.sourceKey);
    });

    final sessionsWithoutSets = sessions.length - sessionsWithSets;
    final warnings = <String>[];
    if (document.sessions.every((session) => session.localDate == null)) {
      warnings.add(
        'No dated sessions with a valid date_iso were found; nothing can be '
        'imported.',
      );
    }
    if (document.yearIsInferred) {
      warnings.add(
        'The source does not record the year; dates rely on the file\'s '
        'inferred year.',
      );
    }
    if (inferredSessions > 0) {
      warnings.add(
        '$inferredSessions early session(s) use low-confidence inferred dates '
        'from the file; they are imported with those dates and flagged in '
        'their notes.',
      );
    }
    if (skippedUndatedSessions > 0) {
      warnings.add(
        '$skippedUndatedSessions session(s) had no valid date and were '
        'skipped; dates are never fabricated.',
      );
    }
    if (document.undatedEntryCount > 0) {
      warnings.add(
        '${document.undatedEntryCount} undated entr'
        '${document.undatedEntryCount == 1 ? 'y was' : 'ies were'} skipped; '
        'only dated sessions are imported.',
      );
    }
    if (skippedDuplicateSessions > 0) {
      warnings.add(
        '$skippedDuplicateSessions duplicate session key(s) were skipped.',
      );
    }
    if (invalidCanonicalIds > 0) {
      warnings.add(
        '$invalidCanonicalIds source canonical exercise ID(s) were not in the '
        'approved catalog; normalized name matching was attempted.',
      );
    }
    if (resolvedBySimilarity > 0) {
      warnings.add(
        '$resolvedBySimilarity exercise entr'
        '${resolvedBySimilarity == 1 ? 'y was' : 'ies were'} matched '
        'automatically by name and muscle-group similarity; review them in a '
        'session and use Remap to correct any match.',
      );
    }
    if (unresolvedExerciseEntries > 0) {
      warnings.add(
        '$unresolvedExerciseEntries exercise entr'
        '${unresolvedExerciseEntries == 1 ? 'y' : 'ies'} could not be '
        'resolved to an approved canonical exercise; they stay in notes and '
        'create no sets.',
      );
    }
    if (sessionsWithoutSets > 0) {
      warnings.add(
        '$sessionsWithoutSets session(s) have no resolved sets; a workout '
        'session with notes will still be created and included in the owner '
        'import reward path.',
      );
    }
    final metaDated = document.metaDatedSessionCount;
    if (metaDated != null && metaDated != recordedSessions) {
      warnings.add(
        'File metadata reports $metaDated dated sessions; $recordedSessions '
        'recorded-date sessions with valid dates were found.',
      );
    }

    final preview = OwnerJournalImportPreview(
      recordedDateSessionCount: recordedSessions,
      inferredDateSessionCount: inferredSessions,
      skippedUndatedSessionCount: skippedUndatedSessions,
      skippedDuplicateSessionCount: skippedDuplicateSessions,
      undatedEntryCount: document.undatedEntryCount,
      entryCount: entryCount,
      exerciseEntryCount: exerciseEntryCount,
      resolvedByCanonicalIdCount: resolvedByCanonicalId,
      resolvedByNameCount: resolvedByName,
      resolvedBySimilarityCount: resolvedBySimilarity,
      resolvedByManualCount: resolvedByManual,
      unresolvedExerciseEntryCount: unresolvedExerciseEntries,
      invalidCanonicalIdCount: invalidCanonicalIds,
      setsToCreateCount: setsToCreate,
      sessionsWithSetsCount: sessionsWithSets,
      sessionsWithoutSetsCount: sessionsWithoutSets,
      warnings: List.unmodifiable(warnings),
    );
    return _ImportPlan(sessions: sessions, preview: preview);
  }
}

WorkoutKind _sessionKind(OwnerJournalSession session) {
  final kinds = {for (final entry in session.entries) entry.kind};
  if (kinds.contains('exercise')) return WorkoutKind.strength;
  if (kinds.contains('cardio')) return WorkoutKind.cardio;
  if (kinds.contains('mobility')) return WorkoutKind.mobility;
  return WorkoutKind.other;
}

WorkoutLoad _loadFor(OwnerJournalEntry entry) => _loadFromKg(entry.loadKg);

WorkoutLoad _loadFromKg(double? loadKg) {
  if (loadKg != null && loadKg.isFinite && loadKg >= 0) {
    return WorkoutLoad.external(value: loadKg, unit: WeightUnit.kg);
  }
  return const WorkoutLoad.none();
}

DateTime _anchorFor(LocalDate date) =>
    DateTime.utc(date.year, date.month, date.day, 12);

String _sessionNotes(_PreparedSession prepared) {
  final session = prepared.session;
  final buffer = StringBuffer()
    ..writeln(ownerImportNotesMarker(prepared.sourceKey))
    ..writeln(
      'Source: ${session.inferredDate ? 'inferred early session (low confidence)' : 'recorded date session'}',
    )
    ..writeln('Local date: ${prepared.date.iso8601}');
  if (session.dateLabel.trim().isNotEmpty) {
    buffer.writeln('Date label: ${session.dateLabel.trim()}');
  }
  if (session.focus.trim().isNotEmpty) {
    buffer.writeln('Focus: ${session.focus.trim()}');
  }
  buffer.writeln('Entries:');
  for (final entry in session.entries) {
    final raw = entry.raw.trim();
    final text = raw.isNotEmpty ? raw : entry.name.trim();
    if (text.isNotEmpty) buffer.writeln(text);
  }
  return buffer.toString();
}

final class _PreparedEntry {
  const _PreparedEntry({
    required this.entry,
    required this.match,
    required this.setCount,
  });

  final OwnerJournalEntry entry;
  final OwnerJournalExerciseMatch match;
  final int setCount;
}

final class _PreparedSession {
  const _PreparedSession({
    required this.session,
    required this.sourceKey,
    required this.date,
    required this.entries,
  });

  final OwnerJournalSession session;
  final String sourceKey;
  final LocalDate date;
  final List<_PreparedEntry> entries;

  bool get hasExerciseEntries =>
      entries.any((prepared) => prepared.entry.isExercise);

  Set<String> get resolvedExerciseIds => {
    for (final prepared in entries)
      if (prepared.match.isResolved) prepared.match.exerciseId!,
  };
}

final class _ImportPlan {
  const _ImportPlan({required this.sessions, required this.preview});

  final List<_PreparedSession> sessions;
  final OwnerJournalImportPreview preview;
}

final class _ExistingImportedSession {
  const _ExistingImportedSession({
    required this.sessionId,
    required this.localDate,
    required this.effortTier,
  });

  final int sessionId;
  final LocalDate localDate;
  final EffortTier? effortTier;
}

final class _ExistingImportedSessions {
  const _ExistingImportedSessions(this.sessionsBySourceKey);

  final Map<String, _ExistingImportedSession> sessionsBySourceKey;
}

final class _SessionImportResult {
  const _SessionImportResult(this.setsCreated, this.reward);

  final int setsCreated;
  final ZenRewardOutcome reward;
}

final class _MappingAccumulator {
  _MappingAccumulator(OwnerImportEntry first)
    : sourceName = first.sourceName,
      sourceGroups = _decodeGroupsStatic(first.groupsJson),
      canonicalExerciseId = first.canonicalExerciseId,
      mappingMethod = first.mappingMethod,
      _sessionIds = {first.workoutLogId};

  String sourceName;
  List<String> sourceGroups;
  String? canonicalExerciseId;
  String mappingMethod;
  final Set<int> _sessionIds;
  int entryCount = 0;

  void add(OwnerImportEntry row) {
    entryCount++;
    _sessionIds.add(row.workoutLogId);
    if (row.sourceName.trim().isNotEmpty) sourceName = row.sourceName;
    if (sourceGroups.isEmpty) {
      sourceGroups = _decodeGroupsStatic(row.groupsJson);
    }
    if (row.mappingMethod == OwnerJournalMappingMethod.manual.storageKey ||
        mappingMethod != OwnerJournalMappingMethod.manual.storageKey) {
      canonicalExerciseId = row.canonicalExerciseId;
      mappingMethod = row.mappingMethod;
    }
  }

  OwnerJournalMappingSummary toSummary() {
    return OwnerJournalMappingSummary(
      nameKey: ownerJournalSourceNameKey(sourceName),
      sourceName: sourceName,
      sourceGroups: sourceGroups,
      canonicalExerciseId: canonicalExerciseId,
      mappingMethod: OwnerJournalMappingMethod.fromStorageKey(mappingMethod),
      entryCount: entryCount,
      sessionCount: _sessionIds.length,
    );
  }
}

List<String> _decodeGroupsStatic(String groupsJson) {
  try {
    final decoded = jsonDecode(groupsJson);
    if (decoded is List) {
      return List.unmodifiable(decoded.whereType<String>());
    }
  } on FormatException {
    // tolerate older or manually edited rows
  }
  return const [];
}

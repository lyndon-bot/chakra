/// Drift-backed production implementation of the P2.10
/// [AnalyticsSourceRepository] contract over the accepted schema v2 tables.
///
/// This adapter is deliberately read-only and formula-free: it maps stored
/// rows to the typed analytics source rows (stable IDs, captured local dates,
/// origin, and timestamps) and reports table changes on the invalidation
/// stream. It never computes metric values, windows, coverage, baselines,
/// scores, rewards, or insights; P2.10 owns those rules and consumes the
/// approved domain outputs separately through [AnalyticsDomainOutputs].
///
/// Notes, profile names/heights, body weight, and other non-analytics content
/// are not exposed. Imported rows are returned with their labelled origin so
/// the engine can exclude them from primary manual-origin values and report
/// the excluded count. Usage context is consent-gated: read paths return no
/// rows and provenance treats usage refs as missing while consent is off.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'analytics_source_repository.dart';
import 'drift_economy_repository.dart' show parseZenTransactionKind;
import 'enum_tokens.dart';
import 'goal_repository.dart';
import 'local_day.dart';
import 'meal_repository.dart';
import 'repository_types.dart';
import 'usage_event_repository.dart';
import 'workout_mapping.dart';

/// Production analytics source/provenance adapter over `AppDatabase`.
final class DriftAnalyticsSourceRepository
    implements AnalyticsSourceRepository {
  /// Creates the read-only adapter over [database] and the shared local clock.
  ///
  /// The local-day service is used only for provenance timestamps that need a
  /// captured local date (goals without a period start) and for the
  /// `observedAtUtc` stamp on invalidation events. Captured source-row local
  /// dates always remain authoritative and are never re-projected.
  DriftAnalyticsSourceRepository(
    this._database, {
    required LocalDayService localDayService,
  }) : _localDay = localDayService;

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Future<List<AnalyticsWorkoutSessionRow>> readWorkoutSessions({
    required LocalDateRange range,
  }) async {
    final query = _database.select(_database.workoutLogs)
      ..where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapWorkoutSession(row)];
  }

  @override
  Future<List<AnalyticsWorkoutSetRow>> readWorkoutSets({
    required LocalDateRange range,
    bool includeIncomplete = false,
  }) async {
    final query = _database.select(_database.workoutSetLogs)
      ..where((table) {
        var expression = table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        );
        if (!includeIncomplete) {
          expression = expression & table.completedAt.isNotNull();
        }
        return expression;
      })
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapWorkoutSet(row)];
  }

  @override
  Future<LocalDate?> readEarliestCompletedStrengthSetLocalDate() async {
    final query = _database.customSelect(
      '''
SELECT MIN(s.local_date) AS earliest
FROM workout_set_logs s
INNER JOIN workout_logs w ON w.id = s.workout_log_id
WHERE s.completed_at IS NOT NULL AND w.kind = 'strength'
''',
      readsFrom: {_database.workoutSetLogs, _database.workoutLogs},
    );
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final earliest = row.readNullable<String>('earliest');
    if (earliest == null) return null;
    return LocalDate.tryParse(earliest);
  }

  @override
  Future<List<AnalyticsMealRow>> readMeals({
    required LocalDateRange range,
  }) async {
    final query = _database.select(_database.mealLogs)
      ..where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapMeal(row)];
  }

  @override
  Future<List<AnalyticsSleepRow>> readSleepNights({
    required LocalDateRange range,
  }) async {
    final query = _database.select(_database.sleepLogs)
      ..where(
        (table) => table.localNightDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.localNightDate),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapSleep(row)];
  }

  @override
  Future<List<AnalyticsWaterRow>> readWaterLogs({
    required LocalDateRange range,
  }) async {
    final query = _database.select(_database.waterLogs)
      ..where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapWater(row)];
  }

  @override
  Future<List<AnalyticsGoalRow>> readGoalRows({bool? activeOnly}) async {
    final query = _database.select(_database.goals);
    if (activeOnly != null) {
      query.where((table) => table.active.equals(activeOnly));
    }
    query.orderBy([(table) => OrderingTerm.asc(table.id)]);
    final rows = await query.get();
    return [for (final row in rows) _mapGoal(row)];
  }

  @override
  Future<List<AnalyticsLedgerRow>> readLedgerEntries({
    required LocalDateRange range,
  }) async {
    final query = _database.select(_database.zenTransactions)
      ..where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.createdAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _mapLedger(row)];
  }

  @override
  Future<AnalyticsProfileSnapshot?> readProfileSnapshot() async {
    final query = _database.select(_database.userProfiles)
      ..orderBy([(table) => OrderingTerm.asc(table.id)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return AnalyticsProfileSnapshot(
      id: row.id,
      sleepTargetMin: row.sleepTargetMin,
      sleepTargetMax: row.sleepTargetMax,
      waterTargetCups: row.waterTargetCups,
      cupMl: row.cupMl,
      weightUnit: parseWeightUnit(row.weightUnit),
      timeZone: row.timeZone,
      usageEventsOptIn: row.usageEventsOptIn,
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  @override
  Future<List<AnalyticsUsageContextRow>> readUsageContext({
    required LocalDateRange range,
  }) async {
    // The EXISTS clause keeps context reads gated by consent and reactive to
    // the current profile row; disabling/purging yields an empty read.
    final query = _database.customSelect(
      '''
SELECT e.id, e.screen_id, e.occurred_at, e.local_date, e.created_at
FROM usage_events e
WHERE e.local_date >= ? AND e.local_date <= ?
  AND e.event_type = ?
  AND EXISTS (
    SELECT 1 FROM user_profiles p WHERE p.usage_events_opt_in = 1
  )
ORDER BY e.occurred_at ASC, e.id ASC
''',
      variables: [
        Variable.withString(range.start.iso8601),
        Variable.withString(range.end.iso8601),
        Variable.withString(UsageEventPolicy.screenViewType),
      ],
      readsFrom: {_database.usageEvents, _database.userProfiles},
    );
    final rows = await query.get();
    return [
      for (final row in rows)
        AnalyticsUsageContextRow(
          id: row.read<int>('id'),
          screenId: row.read<String>('screen_id'),
          occurredAtUtc: row.read<DateTime>('occurred_at').toUtc(),
          localDate: _parseLocalDate(row.read<String>('local_date')),
          createdAtUtc: row.read<DateTime>('created_at').toUtc(),
        ),
    ];
  }

  @override
  Future<AnalyticsProvenanceBatch> resolveProvenance(
    Iterable<AnalyticsSourceRef> refs,
  ) async {
    final records = <AnalyticsProvenanceRecord>[];
    final missing = <AnalyticsSourceRef>[];
    final usageOptIn = await _usageOptInEnabled();
    for (final ref in refs) {
      final record = await _resolveOne(ref, usageOptIn: usageOptIn);
      if (record == null) {
        missing.add(ref);
      } else {
        records.add(record);
      }
    }
    return AnalyticsProvenanceBatch(records: records, missingRefs: missing);
  }

  @override
  Stream<AnalyticsSourceInvalidation> get invalidations {
    return _database.tableUpdates().asyncExpand((updates) async* {
      final seen = <AnalyticsInvalidationTable>{};
      for (final update in updates) {
        final table = _invalidationTableFor(update.table);
        if (table == null || !seen.add(table)) continue;
        yield AnalyticsSourceInvalidation(
          table: table,
          kind: _invalidationKind(update.kind),
          sourceIds: const <int>{},
          affectedRange: null,
          observedAtUtc: _localDay.nowUtc().toUtc(),
        );
      }
    });
  }

  Future<AnalyticsProvenanceRecord?> _resolveOne(
    AnalyticsSourceRef ref, {
    required bool usageOptIn,
  }) async {
    switch (ref.type) {
      case AnalyticsRefType.workoutSession:
        final row = await (_database.select(
          _database.workoutLogs,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.startedAtUtc?.toUtc() ?? row.createdAt.toUtc(),
          origin: parseRecordOrigin(row.origin),
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.workoutSet:
        final row = await (_database.select(
          _database.workoutSetLogs,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.completedAt?.toUtc() ?? row.createdAt.toUtc(),
          origin: parseRecordOrigin(row.origin),
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.meal:
        final row = await (_database.select(
          _database.mealLogs,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.occurredAt.toUtc(),
          origin: parseRecordOrigin(row.origin),
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.sleep:
        final row = await (_database.select(
          _database.sleepLogs,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localNightDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.occurredAt.toUtc(),
          origin: parseRecordOrigin(row.origin),
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.water:
        final row = await (_database.select(
          _database.waterLogs,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.occurredAt.toUtc(),
          origin: parseRecordOrigin(row.origin),
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.goal:
        final row = await (_database.select(
          _database.goals,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final start = row.periodStart == null
            ? null
            : LocalDate.tryParse(row.periodStart!);
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: start ?? _localDay.localDateAt(row.createdAt.toUtc()),
          occurredAtUtc: row.createdAt.toUtc(),
          origin: null,
          updatedAtUtc: row.updatedAt.toUtc(),
        );
      case AnalyticsRefType.zenTransaction:
        final row = await (_database.select(
          _database.zenTransactions,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.createdAt.toUtc(),
          origin: null,
          updatedAtUtc: null,
        );
      case AnalyticsRefType.usageEvent:
        if (!usageOptIn) return null;
        final row = await (_database.select(
          _database.usageEvents,
        )..where((table) => table.id.equals(ref.sourceId))).getSingleOrNull();
        if (row == null) return null;
        final localDate = LocalDate.tryParse(row.localDate);
        if (localDate == null) return null;
        return AnalyticsProvenanceRecord(
          ref: ref,
          localDate: localDate,
          occurredAtUtc: row.occurredAt.toUtc(),
          origin: null,
          updatedAtUtc: null,
        );
    }
  }

  Future<bool> _usageOptInEnabled() async {
    final row =
        await (_database.select(_database.userProfiles)
              ..orderBy([(table) => OrderingTerm.asc(table.id)])
              ..limit(1))
            .getSingleOrNull();
    return row?.usageEventsOptIn ?? false;
  }

  AnalyticsWorkoutSessionRow _mapWorkoutSession(db.WorkoutLog row) {
    return AnalyticsWorkoutSessionRow(
      id: row.id,
      planId: row.planId,
      kind: parseWorkoutKind(row.kind),
      localDate: _parseLocalDate(row.localDate),
      startedAtUtc: row.startedAtUtc?.toUtc(),
      durationMin: row.durationMin,
      effortTier: row.effortTier == null
          ? null
          : parseEffortTier(row.effortTier!),
      rpe: row.rpe,
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  AnalyticsWorkoutSetRow _mapWorkoutSet(db.WorkoutSetLog row) {
    return AnalyticsWorkoutSetRow(
      id: row.id,
      workoutLogId: row.workoutLogId,
      blockItemId: row.blockItemId,
      roundIndex: row.roundIndex,
      exerciseId: row.exerciseId,
      setIndex: row.setIndex,
      localDate: _parseLocalDate(row.localDate),
      reps: row.reps,
      durationSeconds: row.durationSeconds,
      load: loadFromColumns(
        mode: row.loadMode,
        value: row.loadValue,
        unit: row.loadUnit,
      ),
      rpe: row.rpe,
      completedAtUtc: row.completedAt?.toUtc(),
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
      startedAtUtc: row.startedAt?.toUtc(),
      activeSeconds: row.activeSeconds,
    );
  }

  AnalyticsMealRow _mapMeal(db.MealLog row) {
    return AnalyticsMealRow(
      id: row.id,
      mealType: row.mealType,
      colors: Set<MealColor>.unmodifiable(_decodeMealColors(row.colorTagsJson)),
      processingLevel: _parseProcessingLevel(row.processingLevel),
      wholeFoodRatio: row.wholeFoodRatio,
      fiberRichness: _parseQuality(row.fiberRichness),
      proteinSourceQuality: _parseProteinSource(row.proteinSourceQuality),
      waterContent: _parseQuality(row.waterContent),
      localDate: _parseLocalDate(row.localDate),
      occurredAtUtc: row.occurredAt.toUtc(),
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  AnalyticsSleepRow _mapSleep(db.SleepLog row) {
    return AnalyticsSleepRow(
      id: row.id,
      sleepStartUtc: row.sleepStart.toUtc(),
      sleepEndUtc: row.sleepEnd.toUtc(),
      localNightDate: _parseLocalDate(row.localNightDate),
      durationMin: row.durationMin,
      qualityScore: row.qualityScore,
      recoveryFeeling: row.recoveryFeeling,
      recoveryScore: row.recoveryScore,
      origin: parseRecordOrigin(row.origin),
      occurredAtUtc: row.occurredAt.toUtc(),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  AnalyticsWaterRow _mapWater(db.WaterLog row) {
    return AnalyticsWaterRow(
      id: row.id,
      cups: row.cups,
      localDate: _parseLocalDate(row.localDate),
      occurredAtUtc: row.occurredAt.toUtc(),
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  AnalyticsGoalRow _mapGoal(db.Goal row) {
    return AnalyticsGoalRow(
      id: row.id,
      type: _parseGoalType(row.goalType),
      metricKey: row.metricKey,
      targetValue: row.targetValue,
      currentValue: row.currentValue,
      unit: row.unit,
      period: row.period,
      periodStart: row.periodStart == null
          ? null
          : _parseLocalDate(row.periodStart!),
      periodEnd: row.periodEnd == null ? null : _parseLocalDate(row.periodEnd!),
      recurrence: _parseGoalRecurrence(row.recurrence),
      status: _parseGoalStatus(row.status),
      completedAt: row.completedAt == null
          ? null
          : _parseLocalDate(row.completedAt!),
      active: row.active,
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  AnalyticsLedgerRow _mapLedger(db.ZenTransaction row) {
    return AnalyticsLedgerRow(
      id: row.id,
      kind: parseZenTransactionKind(row.kind),
      amount: row.amount,
      sourceEventId: row.sourceEventId,
      exerciseId: row.exerciseId,
      exerciseName: row.exerciseName,
      effort: row.effort == null ? null : parseEffortTier(row.effort!),
      localDate: _parseLocalDate(row.localDate),
      createdAtUtc: row.createdAt.toUtc(),
      balanceAfter: row.balanceAfter,
    );
  }

  Set<MealColor> _decodeMealColors(String raw) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const RepositoryInvariantException(
        'color_tags_invalid',
        'Stored color tags are not valid JSON.',
      );
    }
    if (decoded is! List) {
      throw const RepositoryInvariantException(
        'color_tags_invalid',
        'Stored color tags must be a JSON array.',
      );
    }
    final colors = <MealColor>{};
    for (final item in decoded) {
      if (item is! String) {
        throw const RepositoryInvariantException(
          'color_tags_invalid',
          'Stored color tags must contain only strings.',
        );
      }
      final color = _mealColorFromToken(item);
      if (color == null) {
        throw RepositoryInvariantException(
          'color_token_invalid',
          'Unknown meal color token: $item',
        );
      }
      if (!colors.add(color)) {
        throw const RepositoryInvariantException(
          'color_tags_duplicate',
          'Stored color tags contain duplicates.',
        );
      }
    }
    return colors;
  }

  MealColor? _mealColorFromToken(String token) => switch (token) {
    'red' => MealColor.red,
    'orange_yellow' => MealColor.orangeYellow,
    'green' => MealColor.green,
    'blue_purple' => MealColor.bluePurple,
    'white_brown' => MealColor.whiteBrown,
    _ => null,
  };

  ProcessingLevel? _parseProcessingLevel(String? token) => switch (token) {
    null => null,
    'whole' => ProcessingLevel.whole,
    'minimally_processed' => ProcessingLevel.minimallyProcessed,
    'ultra_processed' => ProcessingLevel.ultraProcessed,
    _ => throw _invalidStored('processing_level', token),
  };

  MealQualityRating? _parseQuality(String? token) => switch (token) {
    null => null,
    'low' => MealQualityRating.low,
    'medium' => MealQualityRating.medium,
    'high' => MealQualityRating.high,
    _ => throw _invalidStored('meal_quality_rating', token),
  };

  ProteinSourceQuality? _parseProteinSource(String? token) => switch (token) {
    null => null,
    'low' => ProteinSourceQuality.low,
    'mixed' => ProteinSourceQuality.mixed,
    'high' => ProteinSourceQuality.high,
    _ => throw _invalidStored('protein_source_quality', token),
  };

  GoalType _parseGoalType(String token) {
    final parsed = parseEnumValueToken(GoalType.values, token);
    if (parsed != null) return parsed;
    throw _invalidStored('goal_type', token);
  }

  GoalRecurrence _parseGoalRecurrence(String token) {
    final parsed = parseEnumValueToken(GoalRecurrence.values, token);
    if (parsed != null) return parsed;
    throw _invalidStored('recurrence', token);
  }

  GoalStatus _parseGoalStatus(String token) {
    final parsed = parseEnumValueToken(GoalStatus.values, token);
    if (parsed != null) return parsed;
    throw _invalidStored('goal_status', token);
  }

  LocalDate _parseLocalDate(String value) {
    final parsed = LocalDate.tryParse(value);
    if (parsed == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored local date "$value".',
      );
    }
    return parsed;
  }

  RepositoryInvariantException _invalidStored(String field, String token) {
    return RepositoryInvariantException(
      'invalid_stored_value',
      'Invalid stored $field token "$token".',
    );
  }

  AnalyticsInvalidationTable? _invalidationTableFor(String table) {
    return switch (table) {
      'user_profiles' => AnalyticsInvalidationTable.profile,
      'workout_logs' => AnalyticsInvalidationTable.workoutSession,
      'workout_set_logs' => AnalyticsInvalidationTable.workoutSet,
      'meal_logs' => AnalyticsInvalidationTable.meal,
      'sleep_logs' => AnalyticsInvalidationTable.sleep,
      'water_logs' => AnalyticsInvalidationTable.water,
      'goals' => AnalyticsInvalidationTable.goal,
      'zen_transactions' => AnalyticsInvalidationTable.zenTransaction,
      'usage_events' => AnalyticsInvalidationTable.usageEvent,
      'monkey_state' => AnalyticsInvalidationTable.avatarState,
      'muscle_groups' ||
      'muscle_regions' ||
      'muscle_group_memberships' ||
      'body_areas' ||
      'muscle_group_body_areas' ||
      'exercise_entries' ||
      'exercise_muscle_contributions' ||
      'exercise_equipment_variants' ||
      'exercise_body_areas' ||
      'exercise_source_tokens' => AnalyticsInvalidationTable.exerciseTaxonomy,
      _ => null,
    };
  }

  AnalyticsInvalidationKind _invalidationKind(UpdateKind? kind) {
    return switch (kind) {
      UpdateKind.insert => AnalyticsInvalidationKind.inserted,
      UpdateKind.update => AnalyticsInvalidationKind.updated,
      UpdateKind.delete => AnalyticsInvalidationKind.deleted,
      null => AnalyticsInvalidationKind.updated,
    };
  }
}

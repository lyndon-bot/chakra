import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'meal_repository.dart';
import 'repository_types.dart';

/// Drift-backed production implementation of [MealRepository] over schema v2's
/// `meal_logs` table.
///
/// The repository owns structural validation (approved color tokens without
/// duplicates, processing/quality/rating enum values, whole-food ratio bounds,
/// origin, and local-date parsing) and reactive local-date reads. Color
/// diversity and processing summaries are domain outputs and are never computed
/// here. Imported rows are stored and served with their labelled origin; they
/// are not silently reclassified as manual.
class DriftMealRepository implements MealRepository {
  /// Creates the repository over [database] and the injected D-07 date service.
  DriftMealRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<MealLog>> watchMeals({required LocalDateRange range}) {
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
    return query.watch().map((rows) => [for (final row in rows) _map(row)]);
  }

  @override
  Future<MealLog?> readMeal(int mealId) async {
    final query = _database.select(_database.mealLogs)
      ..where((table) => table.id.equals(mealId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<int> logMeal(MealLogDraft draft) async {
    _validateDraft(draft);
    final now = _localDay.nowUtc();
    return _database
        .into(_database.mealLogs)
        .insert(
          db.MealLogsCompanion.insert(
            mealType: Value<String?>(draft.mealType),
            colorTagsJson: Value(_encodeColors(draft.colors)),
            processingLevel: Value<String?>(
              _processingToken(draft.processingLevel),
            ),
            wholeFoodRatio: Value<double?>(draft.wholeFoodRatio),
            fiberRichness: Value<String?>(_qualityToken(draft.fiberRichness)),
            proteinSourceQuality: Value<String?>(
              _proteinToken(draft.proteinSourceQuality),
            ),
            waterContent: Value<String?>(_qualityToken(draft.waterContent)),
            notes: Value<String?>(draft.notes),
            localDate: draft.localDate.iso8601,
            occurredAt: draft.occurredAtUtc.toUtc(),
            origin: Value(draft.origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> updateMeal(int mealId, MealLogDraft draft) async {
    _validateDraft(draft);
    final now = _localDay.nowUtc();
    await _database.transaction(() async {
      final existing = await _readRow(mealId);
      if (existing == null) {
        throw RepositoryInvariantException(
          'meal_not_found',
          'No meal log exists with id $mealId.',
        );
      }
      await (_database.update(
        _database.mealLogs,
      )..where((table) => table.id.equals(mealId))).write(
        db.MealLogsCompanion(
          mealType: Value<String?>(draft.mealType),
          colorTagsJson: Value(_encodeColors(draft.colors)),
          processingLevel: Value<String?>(
            _processingToken(draft.processingLevel),
          ),
          wholeFoodRatio: Value<double?>(draft.wholeFoodRatio),
          fiberRichness: Value<String?>(_qualityToken(draft.fiberRichness)),
          proteinSourceQuality: Value<String?>(
            _proteinToken(draft.proteinSourceQuality),
          ),
          waterContent: Value<String?>(_qualityToken(draft.waterContent)),
          notes: Value<String?>(draft.notes),
          localDate: Value(draft.localDate.iso8601),
          occurredAt: Value(draft.occurredAtUtc.toUtc()),
          origin: Value(draft.origin.name),
          // createdAt is deliberately omitted to preserve the original time.
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> deleteMeal(int mealId) async {
    await (_database.delete(
      _database.mealLogs,
    )..where((table) => table.id.equals(mealId))).go();
  }

  Future<db.MealLog?> _readRow(int mealId) {
    final query = _database.select(_database.mealLogs)
      ..where((table) => table.id.equals(mealId));
    return query.getSingleOrNull();
  }

  MealLog _map(db.MealLog row) {
    return MealLog(
      id: row.id,
      mealType: row.mealType,
      colors: Set<MealColor>.unmodifiable(_decodeColors(row.colorTagsJson)),
      processingLevel: _parseProcessing(row.processingLevel),
      wholeFoodRatio: row.wholeFoodRatio,
      fiberRichness: _parseQuality(row.fiberRichness),
      proteinSourceQuality: _parseProtein(row.proteinSourceQuality),
      waterContent: _parseQuality(row.waterContent),
      notes: row.notes,
      localDate: _parseLocalDate(row.localDate),
      occurredAtUtc: row.occurredAt.toUtc(),
      origin: _parseOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  void _validateDraft(MealLogDraft draft) {
    // Set<MealColor> makes duplicate/unknown color tokens unrepresentable at
    // the API boundary. The stored representation is re-validated on read.
    final ratio = draft.wholeFoodRatio;
    if (ratio != null && (!ratio.isFinite || ratio < 0 || ratio > 1)) {
      throw const RepositoryInvariantException(
        'whole_food_ratio_range',
        'Whole-food ratio must be between 0 and 1 when present.',
      );
    }
  }

  String _encodeColors(Set<MealColor> colors) {
    final ordered = [
      for (final color in MealColor.values)
        if (colors.contains(color)) _colorToken(color),
    ];
    return jsonEncode(ordered);
  }

  Set<MealColor> _decodeColors(String raw) {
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
      final color = _colorFromToken(item);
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

  String _colorToken(MealColor color) => switch (color) {
    MealColor.red => 'red',
    MealColor.orangeYellow => 'orange_yellow',
    MealColor.green => 'green',
    MealColor.bluePurple => 'blue_purple',
    MealColor.whiteBrown => 'white_brown',
  };

  MealColor? _colorFromToken(String token) => switch (token) {
    'red' => MealColor.red,
    'orange_yellow' => MealColor.orangeYellow,
    'green' => MealColor.green,
    'blue_purple' => MealColor.bluePurple,
    'white_brown' => MealColor.whiteBrown,
    _ => null,
  };

  String? _processingToken(ProcessingLevel? level) => switch (level) {
    ProcessingLevel.whole => 'whole',
    ProcessingLevel.minimallyProcessed => 'minimally_processed',
    ProcessingLevel.ultraProcessed => 'ultra_processed',
    null => null,
  };

  ProcessingLevel? _parseProcessing(String? token) => switch (token) {
    null => null,
    'whole' => ProcessingLevel.whole,
    'minimally_processed' => ProcessingLevel.minimallyProcessed,
    'ultra_processed' => ProcessingLevel.ultraProcessed,
    _ => throw RepositoryInvariantException(
      'processing_level_invalid',
      'Unsupported processing level: $token',
    ),
  };

  String? _qualityToken(MealQualityRating? rating) => switch (rating) {
    MealQualityRating.low => 'low',
    MealQualityRating.medium => 'medium',
    MealQualityRating.high => 'high',
    null => null,
  };

  MealQualityRating? _parseQuality(String? token) => switch (token) {
    null => null,
    'low' => MealQualityRating.low,
    'medium' => MealQualityRating.medium,
    'high' => MealQualityRating.high,
    _ => throw RepositoryInvariantException(
      'quality_rating_invalid',
      'Unsupported quality rating: $token',
    ),
  };

  String? _proteinToken(ProteinSourceQuality? quality) => switch (quality) {
    ProteinSourceQuality.low => 'low',
    ProteinSourceQuality.mixed => 'mixed',
    ProteinSourceQuality.high => 'high',
    null => null,
  };

  ProteinSourceQuality? _parseProtein(String? token) => switch (token) {
    null => null,
    'low' => ProteinSourceQuality.low,
    'mixed' => ProteinSourceQuality.mixed,
    'high' => ProteinSourceQuality.high,
    _ => throw RepositoryInvariantException(
      'protein_source_quality_invalid',
      'Unsupported protein-source quality: $token',
    ),
  };

  LocalDate _parseLocalDate(String raw) {
    final parsed = LocalDate.tryParse(raw);
    if (parsed == null) {
      throw RepositoryInvariantException(
        'local_date_invalid',
        'Stored local date is not a valid YYYY-MM-DD date: $raw',
      );
    }
    return parsed;
  }

  RecordOrigin _parseOrigin(String token) => switch (token) {
    'manual' => RecordOrigin.manual,
    'imported' => RecordOrigin.imported,
    _ => throw RepositoryInvariantException(
      'origin_invalid',
      'Unsupported meal origin: $token',
    ),
  };
}

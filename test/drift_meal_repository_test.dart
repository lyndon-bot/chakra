import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' as db;
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/meal_test_support.dart';

void main() {
  setUpAll(configureMealTestSqlite);

  late db.AppDatabase database;
  late FixedMealLocalDayService localDay;
  late DriftMealRepository repository;

  setUp(() {
    database = mealMemoryDatabase();
    localDay = FixedMealLocalDayService();
    repository = DriftMealRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test('logMeal round-trips every approved field and UTC timestamp', () async {
    final now = mealTestNowUtc;
    final occurred = DateTime.utc(2026, 12, 30, 17, 30);
    final id = await repository.logMeal(
      mealDraft(
        mealType: 'Dinner',
        colors: const {
          MealColor.whiteBrown,
          MealColor.red,
          MealColor.green,
          MealColor.orangeYellow,
          MealColor.bluePurple,
        },
        processingLevel: ProcessingLevel.minimallyProcessed,
        wholeFoodRatio: 0.75,
        fiberRichness: MealQualityRating.high,
        proteinSourceQuality: ProteinSourceQuality.mixed,
        waterContent: MealQualityRating.medium,
        notes: 'Synthetic test meal',
        occurredAtUtc: occurred,
      ),
    );

    final meal = await repository.readMeal(id);
    expect(meal, isNotNull);
    expect(meal!.id, id);
    expect(meal.mealType, 'Dinner');
    expect(meal.colors, {
      MealColor.red,
      MealColor.orangeYellow,
      MealColor.green,
      MealColor.bluePurple,
      MealColor.whiteBrown,
    });
    expect(meal.processingLevel, ProcessingLevel.minimallyProcessed);
    expect(meal.wholeFoodRatio, 0.75);
    expect(meal.fiberRichness, MealQualityRating.high);
    expect(meal.proteinSourceQuality, ProteinSourceQuality.mixed);
    expect(meal.waterContent, MealQualityRating.medium);
    expect(meal.notes, 'Synthetic test meal');
    expect(meal.localDate, mealTestDate);
    expect(meal.occurredAtUtc, occurred);
    expect(meal.occurredAtUtc.isUtc, isTrue);
    expect(meal.origin, RecordOrigin.manual);
    expect(meal.createdAtUtc, now);
    expect(meal.updatedAtUtc, now);
    expect(meal.createdAtUtc.isUtc, isTrue);
    expect(meal.updatedAtUtc.isUtc, isTrue);

    final row = await (database.select(
      database.mealLogs,
    )..where((table) => table.id.equals(id))).getSingle();
    expect(jsonDecode(row.colorTagsJson), [
      'red',
      'orange_yellow',
      'green',
      'blue_purple',
      'white_brown',
    ]);
    expect(row.processingLevel, 'minimally_processed');
    expect(row.fiberRichness, 'high');
    expect(row.proteinSourceQuality, 'mixed');
    expect(row.waterContent, 'medium');
    expect(row.origin, 'manual');
  });

  test('null/unknown fields and exported enum tokens round-trip', () async {
    final unknownId = await repository.logMeal(mealDraft());
    final unknown = await repository.readMeal(unknownId);
    expect(unknown, isNotNull);
    expect(unknown!.mealType, isNull);
    expect(unknown.colors, isEmpty);
    expect(unknown.processingLevel, isNull);
    expect(unknown.wholeFoodRatio, isNull);
    expect(unknown.fiberRichness, isNull);
    expect(unknown.proteinSourceQuality, isNull);
    expect(unknown.waterContent, isNull);
    expect(unknown.notes, isNull);
    expect(unknown.origin, RecordOrigin.manual);

    final levels = <ProcessingLevel, String>{
      ProcessingLevel.whole: 'whole',
      ProcessingLevel.minimallyProcessed: 'minimally_processed',
      ProcessingLevel.ultraProcessed: 'ultra_processed',
    };
    for (final entry in levels.entries) {
      final id = await repository.logMeal(
        mealDraft(
          colors: const {MealColor.orangeYellow},
          processingLevel: entry.key,
          fiberRichness: MealQualityRating.low,
          proteinSourceQuality: ProteinSourceQuality.low,
          waterContent: MealQualityRating.high,
          origin: RecordOrigin.imported,
        ),
      );
      final meal = await repository.readMeal(id);
      expect(meal!.processingLevel, entry.key);
      expect(meal.fiberRichness, MealQualityRating.low);
      expect(meal.proteinSourceQuality, ProteinSourceQuality.low);
      expect(meal.waterContent, MealQualityRating.high);
      expect(meal.origin, RecordOrigin.imported);
      final row = await (database.select(
        database.mealLogs,
      )..where((table) => table.id.equals(id))).getSingle();
      expect(row.processingLevel, entry.value);
      expect(row.origin, 'imported');
    }
  });

  test(
    'updateMeal replaces fields, preserves createdAt, and updates now',
    () async {
      final id = await repository.logMeal(
        mealDraft(
          mealType: 'Lunch',
          colors: const {MealColor.red},
          processingLevel: ProcessingLevel.whole,
          wholeFoodRatio: 1,
          fiberRichness: MealQualityRating.high,
          proteinSourceQuality: ProteinSourceQuality.high,
          waterContent: MealQualityRating.high,
          notes: 'Original',
        ),
      );
      final original = await repository.readMeal(id);

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      await repository.updateMeal(
        id,
        mealDraft(
          mealType: 'Dinner',
          colors: const {MealColor.green, MealColor.bluePurple},
          processingLevel: ProcessingLevel.ultraProcessed,
          wholeFoodRatio: null,
          notes: 'Updated',
          occurredAtUtc: DateTime.utc(2026, 12, 30, 20),
        ),
      );

      final updated = await repository.readMeal(id);
      expect(updated, isNotNull);
      expect(updated!.id, id);
      expect(updated.mealType, 'Dinner');
      expect(updated.colors, {MealColor.green, MealColor.bluePurple});
      expect(updated.processingLevel, ProcessingLevel.ultraProcessed);
      expect(updated.wholeFoodRatio, isNull);
      expect(updated.fiberRichness, isNull);
      expect(updated.proteinSourceQuality, isNull);
      expect(updated.waterContent, isNull);
      expect(updated.notes, 'Updated');
      expect(updated.occurredAtUtc, DateTime.utc(2026, 12, 30, 20));
      expect(updated.createdAtUtc, original!.createdAtUtc);
      expect(updated.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    },
  );

  test('updateMeal fails fast for a missing row', () async {
    await expectLater(
      repository.updateMeal(99, mealDraft()),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'meal_not_found',
        ),
      ),
    );
  });

  test('deleteMeal removes the row and is a no-op when missing', () async {
    final id = await repository.logMeal(mealDraft());
    expect(await repository.readMeal(id), isNotNull);
    await repository.deleteMeal(id);
    expect(await repository.readMeal(id), isNull);
    await repository.deleteMeal(id);
    await repository.deleteMeal(404);
  });

  test('watchMeals is date-bounded, ordered, and reactive', () async {
    final range = LocalDateRange(
      start: LocalDate(2026, 12, 30),
      end: LocalDate(2026, 12, 31),
    );
    final emissions = <List<MealLog>>[];
    final subscription = repository
        .watchMeals(range: range)
        .listen(emissions.add);
    await pumpEventQueue();
    expect(emissions.last, isEmpty);

    final beforeId = await repository.logMeal(
      mealDraft(
        localDate: LocalDate(2026, 12, 29),
        occurredAtUtc: DateTime.utc(2026, 12, 29, 8),
        colors: const {MealColor.red},
      ),
    );
    final lateId = await repository.logMeal(
      mealDraft(
        localDate: LocalDate(2026, 12, 31),
        occurredAtUtc: DateTime.utc(2026, 12, 31, 20),
        colors: const {MealColor.green},
      ),
    );
    final firstId = await repository.logMeal(
      mealDraft(
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 20),
        colors: const {MealColor.bluePurple},
      ),
    );
    final secondId = await repository.logMeal(
      mealDraft(
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 8),
        colors: const {MealColor.whiteBrown},
      ),
    );
    await pumpEventQueue();
    expect(emissions.last.map((meal) => meal.id), [secondId, firstId, lateId]);
    expect(emissions.last.map((meal) => meal.id), isNot(contains(beforeId)));

    await repository.updateMeal(
      firstId,
      mealDraft(
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 20),
        colors: const {MealColor.red, MealColor.green},
      ),
    );
    await pumpEventQueue();
    expect(emissions.last.firstWhere((meal) => meal.id == firstId).colors, {
      MealColor.red,
      MealColor.green,
    });

    await repository.deleteMeal(secondId);
    await pumpEventQueue();
    expect(emissions.last.map((meal) => meal.id), [firstId, lateId]);
    await subscription.cancel();
  });

  test('watchMeals includes both range boundaries', () async {
    final startId = await repository.logMeal(
      mealDraft(localDate: LocalDate(2026, 12, 1)),
    );
    final endId = await repository.logMeal(
      mealDraft(localDate: LocalDate(2026, 12, 31)),
    );
    final meals = await repository
        .watchMeals(
          range: LocalDateRange(
            start: LocalDate(2026, 12, 1),
            end: LocalDate(2026, 12, 31),
          ),
        )
        .first;
    expect(meals.map((meal) => meal.id), [startId, endId]);
  });

  test('wholeFoodRatio validates bounds and finite values', () async {
    for (final invalid in [-0.01, 1.01, double.nan, double.infinity]) {
      await expectLater(
        repository.logMeal(mealDraft(wholeFoodRatio: invalid)),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'whole_food_ratio_range',
          ),
        ),
      );
    }
    final id = await repository.logMeal(mealDraft(wholeFoodRatio: 0));
    expect((await repository.readMeal(id))!.wholeFoodRatio, 0);
  });

  test('malformed stored color tags and dates fail fast on read', () async {
    Future<int> insertRaw({
      String localDate = '2026-12-30',
      String colorTagsJson = '[]',
    }) {
      return database
          .into(database.mealLogs)
          .insert(
            db.MealLogsCompanion.insert(
              localDate: localDate,
              occurredAt: DateTime.utc(2026, 12, 30, 12),
              colorTagsJson: Value(colorTagsJson),
            ),
          );
    }

    Future<void> expectReadCode(int id, String code) async {
      await expectLater(
        repository.readMeal(id),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            code,
          ),
        ),
      );
    }

    await expectReadCode(
      await insertRaw(colorTagsJson: 'not json'),
      'color_tags_invalid',
    );
    await expectReadCode(
      await insertRaw(colorTagsJson: '{}'),
      'color_tags_invalid',
    );
    await expectReadCode(
      await insertRaw(colorTagsJson: '[1]'),
      'color_tags_invalid',
    );
    await expectReadCode(
      await insertRaw(colorTagsJson: '["red","red"]'),
      'color_tags_duplicate',
    );
    await expectReadCode(
      await insertRaw(colorTagsJson: '["pink"]'),
      'color_token_invalid',
    );
    await expectReadCode(
      await insertRaw(localDate: '2026-02-30'),
      'local_date_invalid',
    );
  });
}

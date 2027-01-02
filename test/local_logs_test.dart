import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/features/activity/local_logs.dart';

import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late dynamic database;
  late FixedLocalDayService localDay;
  late DriftMealRepository mealRepository;
  late DriftSleepRepository sleepRepository;
  late DriftHydrationRepository hydrationRepository;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    mealRepository = DriftMealRepository(database, localDay);
    sleepRepository = DriftSleepRepository(database, localDay);
    hydrationRepository = DriftHydrationRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'sorts local logs newest first, limits the slice, and labels days',
    () async {
      await mealRepository.logMeal(
        MealLogDraft(
          mealType: 'Lunch',
          colors: const {MealColor.green, MealColor.red},
          processingLevel: ProcessingLevel.whole,
          wholeFoodRatio: null,
          fiberRichness: null,
          proteinSourceQuality: null,
          waterContent: null,
          notes: null,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
          origin: RecordOrigin.manual,
        ),
      );
      await hydrationRepository.logWater(
        WaterLogDraft(
          cups: 2,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 13),
          origin: RecordOrigin.manual,
        ),
      );
      await sleepRepository.logSleep(
        SleepLogDraft(
          sleepStartUtc: DateTime.utc(2026, 12, 29, 22),
          sleepEndUtc: DateTime.utc(2026, 12, 30, 6, 30),
          localNightDate: LocalDate(2026, 12, 30),
          durationMin: 510,
          qualityScore: null,
          recoveryFeeling: null,
          recoveryScore: null,
          notes: null,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 6, 30),
          origin: RecordOrigin.manual,
        ),
      );

      final service = LocalLogsService(
        localDayService: localDay,
        mealRepository: mealRepository,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
      );
      final latest = await service.load(limit: 2);
      expect(latest.totalCount, 3);
      expect(latest.entries, hasLength(2));
      expect(latest.entries.map((entry) => entry.kind), [
        LocalLogKind.water,
        LocalLogKind.meal,
      ]);
      expect(latest.entries.first.title, 'Water');
      expect(latest.entries.first.detail, '2 cups logged');
      expect(latest.entries.first.dayLabel, 'Today');
      expect(latest.entries.last.title, 'Meal · Lunch');
      expect(latest.entries.last.detail, '2 plate colors');
      expect(latest.rangeStart, LocalDate(2026, 12, 1));
      expect(latest.rangeEnd, LocalDate(2026, 12, 30));

      final all = await service.load(limit: null);
      expect(all.entries.map((entry) => entry.kind), [
        LocalLogKind.water,
        LocalLogKind.meal,
        LocalLogKind.sleep,
      ]);
      expect(all.entries.last.detail, '510 min');
    },
  );

  test('is honestly empty when no local logs exist', () async {
    final service = LocalLogsService(
      localDayService: localDay,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
    );
    final snapshot = await service.load(limit: 5);
    expect(snapshot.isEmpty, isTrue);
    expect(snapshot.entries, isEmpty);
    expect(snapshot.totalCount, 0);
  });
}

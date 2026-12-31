import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/hydration/hydration_progress.dart';
import 'package:zen_monkey/domain/hydration/hydration_service.dart';

import 'support/sleep_water_test_support.dart';

void main() {
  setUpAll(configureSleepWaterTestSqlite);

  late AppDatabase database;
  late TestLocalDayService localDay;
  late DriftHydrationRepository repository;
  late HydrationService service;

  setUp(() {
    database = sleepWaterMemoryDatabase();
    localDay = TestLocalDayService(instantUtc: DateTime.utc(2026, 12, 30, 12));
    repository = DriftHydrationRepository(database, localDay);
    service = HydrationService(
      hydrationRepository: repository,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('one-tap appends manual cup rows on the current local day', () async {
    final first = await service.logOneCup();
    localDay.instantUtc = DateTime.utc(2026, 12, 30, 13);
    final second = await service.logOneCup();

    expect(second, isNot(first));
    final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
    expect(day.totalCups, 2);
    expect(day.logs, hasLength(2));
    expect(day.logs.every((log) => log.cups == 1), isTrue);
    expect(day.logs.every((log) => log.origin == RecordOrigin.manual), isTrue);
    expect(day.logs.first.occurredAtUtc, DateTime.utc(2026, 12, 30, 12));
    expect(day.logs.last.occurredAtUtc, DateTime.utc(2026, 12, 30, 13));
  });

  test('progress counts manual cups and excludes imported rows', () async {
    await repository.logWater(
      WaterLogDraft(
        cups: 1,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 8),
        origin: RecordOrigin.manual,
      ),
    );
    await repository.logWater(
      WaterLogDraft(
        cups: 2,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
        origin: RecordOrigin.manual,
      ),
    );
    await repository.logWater(
      WaterLogDraft(
        cups: 4,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
        origin: RecordOrigin.imported,
      ),
    );
    final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
    expect(day.totalCups, 7);

    final progress = service.progressFor(
      day,
      testProfile(waterTargetCups: 5, cupMl: 300),
    );
    expect(progress.localDate, LocalDate(2026, 12, 30));
    expect(progress.manualCups, 3);
    expect(progress.importedCups, 4);
    expect(progress.targetCups, 5);
    expect(progress.cupMl, 300);
    expect(progress.hasTarget, isTrue);
    expect(progress.targetMet, isFalse);
    expect(progress.remainingCups, 2);
    expect(progress.progressRatio, closeTo(0.6, 1e-9));
  });

  test('progress caps at the target and reports target reached', () async {
    final day = HydrationDay(
      localDate: LocalDate(2026, 12, 30),
      totalCups: 7,
      logs: [
        WaterLog(
          id: 1,
          cups: 7,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          origin: RecordOrigin.manual,
          createdAtUtc: DateTime.utc(2026, 12, 30, 9),
          updatedAtUtc: DateTime.utc(2026, 12, 30, 9),
        ),
      ],
    );
    final progress = HydrationProgress.fromDay(
      day,
      testProfile(waterTargetCups: 5),
    );
    expect(progress.manualCups, 7);
    expect(progress.targetMet, isTrue);
    expect(progress.remainingCups, 0);
    expect(progress.progressRatio, 1.0);
  });

  test('missing or zero target is unknown, not zero progress', () async {
    final emptyDay = HydrationDay(
      localDate: LocalDate(2026, 12, 30),
      totalCups: 0,
      logs: const [],
    );
    for (final profile in [
      testProfile(waterTargetCups: null),
      testProfile(waterTargetCups: 0),
      null,
    ]) {
      final progress = HydrationProgress.fromDay(emptyDay, profile);
      expect(progress.manualCups, 0);
      expect(progress.hasTarget, isFalse);
      expect(progress.targetCups, isNull);
      expect(progress.targetMet, isNull);
      expect(progress.progressRatio, isNull);
      expect(progress.remainingCups, isNull);
    }
  });
}

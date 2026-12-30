import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/sleep_water_test_support.dart';

WaterLogDraft _draft({
  int cups = 1,
  LocalDate? localDate,
  DateTime? occurredAtUtc,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return WaterLogDraft(
    cups: cups,
    localDate: localDate ?? LocalDate(2026, 12, 30),
    occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 30, 9),
    origin: origin,
  );
}

Matcher _invariant(String code) {
  return isA<RepositoryInvariantException>().having(
    (error) => error.code,
    'code',
    code,
  );
}

void main() {
  setUpAll(configureSleepWaterTestSqlite);

  late AppDatabase database;
  late TestLocalDayService localDay;
  late DriftHydrationRepository repository;

  setUp(() {
    database = sleepWaterMemoryDatabase();
    localDay = TestLocalDayService(instantUtc: DateTime.utc(2026, 12, 30, 12));
    repository = DriftHydrationRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test('watchDay emits an explicit empty day before any logs', () async {
    final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
    expect(day.localDate, LocalDate(2026, 12, 30));
    expect(day.totalCups, 0);
    expect(day.logs, isEmpty);
  });

  test(
    'logWater persists fields and watchDay aggregates cups in order',
    () async {
      final first = await repository.logWater(
        _draft(occurredAtUtc: DateTime.utc(2026, 12, 30, 8)),
      );
      final second = await repository.logWater(
        _draft(
          cups: 2,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          origin: RecordOrigin.imported,
        ),
      );

      final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
      expect(day.localDate, LocalDate(2026, 12, 30));
      expect(day.totalCups, 3);
      expect(day.logs.map((log) => log.id).toList(), [first, second]);
      expect(day.logs.first.cups, 1);
      expect(day.logs.first.localDate, LocalDate(2026, 12, 30));
      expect(day.logs.first.origin, RecordOrigin.manual);
      expect(day.logs.first.occurredAtUtc, DateTime.utc(2026, 12, 30, 8));
      expect(day.logs.first.createdAtUtc, DateTime.utc(2026, 12, 30, 12));
      expect(day.logs.first.updatedAtUtc, DateTime.utc(2026, 12, 30, 12));
      expect(day.logs.last.origin, RecordOrigin.imported);
      expect(day.logs.last.cups, 2);
    },
  );

  test('watchLogs filters by inclusive local-date range', () async {
    Future<int> insert(LocalDate date, int hour) {
      return repository.logWater(
        _draft(
          localDate: date,
          occurredAtUtc: DateTime.utc(date.year, date.month, date.day, hour),
        ),
      );
    }

    final dec29 = await insert(LocalDate(2026, 12, 29), 8);
    final dec30 = await insert(LocalDate(2026, 12, 30), 8);
    await insert(LocalDate(2026, 12, 31), 8);

    final logs = await repository
        .watchLogs(
          range: LocalDateRange(
            start: LocalDate(2026, 12, 29),
            end: LocalDate(2026, 12, 30),
          ),
        )
        .first;
    expect(logs.map((log) => log.id).toList(), [dec29, dec30]);
  });

  test('watchDay emits reactively after one-tap inserts', () async {
    final emissions = <HydrationDay>[];
    final subscription = repository
        .watchDay(LocalDate(2026, 12, 30))
        .listen(emissions.add);
    await pumpEventQueue();
    expect(emissions.last.totalCups, 0);

    await repository.logWater(_draft(cups: 1));
    await pumpEventQueue();
    expect(emissions.last.totalCups, 1);

    await repository.logWater(
      _draft(cups: 1, occurredAtUtc: DateTime.utc(2026, 12, 30, 10)),
    );
    await pumpEventQueue();
    expect(emissions.last.totalCups, 2);
    expect(emissions.last.logs, hasLength(2));
    await subscription.cancel();
  });

  test(
    'updateWater replaces fields, preserves createdAt, advances updatedAt',
    () async {
      final id = await repository.logWater(_draft());
      final before = await repository.watchDay(LocalDate(2026, 12, 30)).first;
      expect(before.logs.single.createdAtUtc, DateTime.utc(2026, 12, 30, 12));

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      await repository.updateWater(
        id,
        _draft(
          cups: 2,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
          origin: RecordOrigin.imported,
        ),
      );

      final after = await repository.watchDay(LocalDate(2026, 12, 30)).first;
      final updated = after.logs.single;
      expect(updated.id, id);
      expect(updated.cups, 2);
      expect(updated.localDate, LocalDate(2026, 12, 30));
      expect(updated.occurredAtUtc, DateTime.utc(2026, 12, 30, 10));
      expect(updated.origin, RecordOrigin.imported);
      expect(updated.createdAtUtc, DateTime.utc(2026, 12, 30, 12));
      expect(updated.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    },
  );

  test('updateWater rejects a missing row', () async {
    await expectLater(
      repository.updateWater(99, _draft()),
      throwsA(_invariant('hydration_log_not_found')),
    );
  });

  test('deleteWater removes the row', () async {
    final id = await repository.logWater(_draft());
    await repository.deleteWater(id);
    final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
    expect(day.totalCups, 0);
    expect(day.logs, isEmpty);
  });

  test(
    'logWater rejects non-positive cups and mismatched local date',
    () async {
      await expectLater(
        repository.logWater(_draft(cups: 0)),
        throwsA(_invariant('water_cups_positive')),
      );
      await expectLater(
        repository.logWater(_draft(cups: -1)),
        throwsA(_invariant('water_cups_positive')),
      );
      await expectLater(
        repository.logWater(_draft(localDate: LocalDate(2026, 12, 31))),
        throwsA(_invariant('local_date_mismatch')),
      );
      final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
      expect(day.totalCups, 0);
    },
  );

  test('updateWater enforces the same validation as logWater', () async {
    final id = await repository.logWater(_draft());
    await expectLater(
      repository.updateWater(id, _draft(cups: 0)),
      throwsA(_invariant('water_cups_positive')),
    );
    await expectLater(
      repository.updateWater(id, _draft(localDate: LocalDate(2026, 12, 31))),
      throwsA(_invariant('local_date_mismatch')),
    );
    final day = await repository.watchDay(LocalDate(2026, 12, 30)).first;
    expect(day.logs.single.cups, 1);
  });
}

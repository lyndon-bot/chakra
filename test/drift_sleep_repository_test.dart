import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';

import 'support/sleep_water_test_support.dart';

SleepLogDraft _draft({
  DateTime? sleepStartUtc,
  DateTime? sleepEndUtc,
  LocalDate? localNightDate,
  int? durationMin = 480,
  int? qualityScore = 4,
  int? recoveryFeeling = 3,
  double? recoveryScore = 76,
  String? notes = 'synthetic night',
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? occurredAtUtc,
}) {
  return SleepLogDraft(
    sleepStartUtc: sleepStartUtc ?? DateTime.utc(2026, 12, 29, 23),
    sleepEndUtc: sleepEndUtc ?? DateTime.utc(2026, 12, 30, 7),
    localNightDate: localNightDate ?? LocalDate(2026, 12, 30),
    durationMin: durationMin,
    qualityScore: qualityScore,
    recoveryFeeling: recoveryFeeling,
    recoveryScore: recoveryScore,
    notes: notes,
    occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 30, 7),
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
  late DriftSleepRepository repository;

  setUp(() {
    database = sleepWaterMemoryDatabase();
    localDay = TestLocalDayService(instantUtc: DateTime.utc(2026, 12, 30, 8));
    repository = DriftSleepRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test('logSleep persists v2 fields, UTC timestamps, and stable id', () async {
    final id = await repository.logSleep(_draft());

    final stored = await repository.readSleepLog(id);
    expect(stored, isNotNull);
    expect(stored!.id, id);
    expect(stored.sleepStartUtc, DateTime.utc(2026, 12, 29, 23));
    expect(stored.sleepEndUtc, DateTime.utc(2026, 12, 30, 7));
    expect(stored.sleepStartUtc.isUtc, isTrue);
    expect(stored.sleepEndUtc.isUtc, isTrue);
    expect(stored.localNightDate, LocalDate(2026, 12, 30));
    expect(stored.durationMin, 480);
    expect(stored.qualityScore, 4);
    expect(stored.recoveryFeeling, 3);
    expect(stored.recoveryScore, 76);
    expect(stored.notes, 'synthetic night');
    expect(stored.origin, RecordOrigin.manual);
    expect(stored.occurredAtUtc, DateTime.utc(2026, 12, 30, 7));
    expect(stored.createdAtUtc, DateTime.utc(2026, 12, 30, 8));
    expect(stored.updatedAtUtc, DateTime.utc(2026, 12, 30, 8));
    expect(stored.createdAtUtc.isUtc, isTrue);
    expect(stored.updatedAtUtc.isUtc, isTrue);
  });

  test(
    'null and zero optional fields and imported origin round-trip',
    () async {
      final id = await repository.logSleep(
        _draft(
          durationMin: 0,
          qualityScore: null,
          recoveryFeeling: null,
          recoveryScore: null,
          notes: null,
          origin: RecordOrigin.imported,
        ),
      );

      final stored = await repository.readSleepLog(id);
      expect(stored, isNotNull);
      expect(stored!.durationMin, 0);
      expect(stored.qualityScore, isNull);
      expect(stored.recoveryFeeling, isNull);
      expect(stored.recoveryScore, isNull);
      expect(stored.notes, isNull);
      expect(stored.origin, RecordOrigin.imported);
    },
  );

  test('readSleepLog returns null for a missing row', () async {
    expect(await repository.readSleepLog(999), isNull);
  });

  test(
    'watchSleepLogs uses an inclusive wake-date range and stable order',
    () async {
      Future<int> insertDate(DateTime end) {
        final wakeDate = LocalDate(end.year, end.month, end.day);
        return repository.logSleep(
          _draft(
            sleepStartUtc: end.subtract(const Duration(hours: 8)),
            sleepEndUtc: end,
            localNightDate: wakeDate,
            occurredAtUtc: end,
          ),
        );
      }

      final dec28 = await insertDate(DateTime.utc(2026, 12, 28, 7));
      final dec29 = await insertDate(DateTime.utc(2026, 12, 29, 7));
      final dec30 = await insertDate(DateTime.utc(2026, 12, 30, 7));
      final dec31 = await insertDate(DateTime.utc(2026, 12, 31, 7));

      final logs = await repository
          .watchSleepLogs(
            nightRange: LocalDateRange(
              start: LocalDate(2026, 12, 29),
              end: LocalDate(2026, 12, 30),
            ),
          )
          .first;
      expect(logs.map((log) => log.id).toList(), [dec29, dec30]);
      expect(dec28, isNot(dec30));
      expect(dec31, greaterThan(dec30));
    },
  );

  test('watchSleepLogs emits after inserts and updates', () async {
    final range = LocalDateRange(
      start: LocalDate(2026, 12, 30),
      end: LocalDate(2026, 12, 30),
    );
    final emissions = <List<SleepLog>>[];
    final subscription = repository
        .watchSleepLogs(nightRange: range)
        .listen(emissions.add);
    await pumpEventQueue();
    expect(emissions.last, isEmpty);

    final id = await repository.logSleep(_draft());
    await pumpEventQueue();
    expect(emissions.last.map((log) => log.id).toList(), [id]);

    localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
    await repository.updateSleep(
      id,
      _draft(recoveryFeeling: 5, recoveryScore: 90, notes: 'edited'),
    );
    await pumpEventQueue();
    expect(emissions.last.single.recoveryFeeling, 5);
    expect(emissions.last.single.notes, 'edited');
    expect(emissions.last.single.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    await subscription.cancel();
  });

  test('updateSleep preserves createdAt and advances updatedAt', () async {
    final id = await repository.logSleep(_draft());
    final created = await repository.readSleepLog(id);
    expect(created, isNotNull);

    localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
    await repository.updateSleep(
      id,
      _draft(
        durationMin: 450,
        qualityScore: 5,
        recoveryFeeling: 5,
        recoveryScore: 92.5,
        notes: 'updated',
        occurredAtUtc: DateTime.utc(2026, 12, 30, 7, 5),
      ),
    );

    final updated = await repository.readSleepLog(id);
    expect(updated, isNotNull);
    expect(updated!.id, id);
    expect(updated.createdAtUtc, created!.createdAtUtc);
    expect(updated.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    expect(updated.durationMin, 450);
    expect(updated.qualityScore, 5);
    expect(updated.recoveryFeeling, 5);
    expect(updated.recoveryScore, 92.5);
    expect(updated.notes, 'updated');
    expect(updated.occurredAtUtc, DateTime.utc(2026, 12, 30, 7, 5));
  });

  test('updateSleep rejects a missing row', () async {
    await expectLater(
      repository.updateSleep(99, _draft()),
      throwsA(_invariant('sleep_log_not_found')),
    );
  });

  test('deleteSleep removes the row', () async {
    final id = await repository.logSleep(_draft());
    await repository.deleteSleep(id);
    expect(await repository.readSleepLog(id), isNull);
  });

  test(
    'logSleep rejects invalid timestamp, date, rating, and cache values',
    () async {
      Future<void> expectRejected(SleepLogDraft draft, String code) async {
        await expectLater(
          repository.logSleep(draft),
          throwsA(_invariant(code)),
        );
      }

      await expectRejected(
        _draft(
          sleepStartUtc: DateTime.utc(2026, 12, 30, 7),
          sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
        ),
        'sleep_end_after_start',
      );
      await expectRejected(
        _draft(localNightDate: LocalDate(2026, 12, 31)),
        'local_night_date_mismatch',
      );
      await expectRejected(
        _draft(durationMin: -1),
        'sleep_duration_non_negative',
      );
      await expectRejected(_draft(qualityScore: 0), 'sleep_quality_range');
      await expectRejected(_draft(qualityScore: 6), 'sleep_quality_range');
      await expectRejected(
        _draft(recoveryFeeling: 0),
        'recovery_feeling_range',
      );
      await expectRejected(
        _draft(recoveryFeeling: 6),
        'recovery_feeling_range',
      );
      await expectRejected(_draft(recoveryScore: -0.1), 'recovery_score_range');
      await expectRejected(
        _draft(recoveryScore: 100.1),
        'recovery_score_range',
      );
      await expectRejected(
        _draft(recoveryScore: double.nan),
        'recovery_score_range',
      );
      await expectRejected(
        _draft(recoveryScore: double.infinity),
        'recovery_score_range',
      );

      final logs = await repository
          .watchSleepLogs(
            nightRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2027, 1, 1),
            ),
          )
          .first;
      expect(logs, isEmpty);
    },
  );

  test('updateSleep enforces the same validation as logSleep', () async {
    final id = await repository.logSleep(_draft());
    await expectLater(
      repository.updateSleep(
        id,
        _draft(localNightDate: LocalDate(2026, 12, 31)),
      ),
      throwsA(_invariant('local_night_date_mismatch')),
    );
    await expectLater(
      repository.updateSleep(id, _draft(qualityScore: 7)),
      throwsA(_invariant('sleep_quality_range')),
    );
    final unchanged = await repository.readSleepLog(id);
    expect(unchanged, isNotNull);
    expect(unchanged!.qualityScore, 4);
    expect(unchanged.localNightDate, LocalDate(2026, 12, 30));
  });
}

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart'
    show AppDatabase, WeightLogsCompanion;
import 'package:zen_monkey/data/repositories/drift_weight_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/weight_repository.dart';

import 'support/test_database.dart';

WeightEntryDraft _draft({
  LocalDate? localDate,
  double weightValue = 82.4,
  WeightUnit unit = WeightUnit.kg,
  double? bodyFatPct = 18.5,
  int? muscleDensityRating = 4,
  DateTime? occurredAtUtc,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return WeightEntryDraft(
    localDate: localDate ?? LocalDate(2026, 12, 31),
    weightValue: weightValue,
    weightUnit: unit,
    bodyFatPct: bodyFatPct,
    muscleDensityRating: muscleDensityRating,
    occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 31, 9),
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
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftWeightRepository repository;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 31, 12),
      localDate: LocalDate(2026, 12, 31),
    );
    repository = DriftWeightRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test('logs weight, body fat, density, and derives lean mass', () async {
    final id = await repository.logWeight(_draft());
    final entries = await repository.watchEntries().first;
    expect(entries, hasLength(1));
    final entry = entries.single;
    expect(entry.id, id);
    expect(entry.localDate, LocalDate(2026, 12, 31));
    expect(entry.weightValue, 82.4);
    expect(entry.weightUnit, WeightUnit.kg);
    expect(entry.bodyFatPct, 18.5);
    expect(entry.muscleDensityRating, 4);
    expect(entry.origin, RecordOrigin.manual);
    expect(entry.leanMassKg, closeTo(82.4 * 0.815, 0.0001));
    expect(entry.weightIn(WeightUnit.lb), closeTo(82.4 / 0.45359237, 0.0001));
    expect(entry.leanMassIn(WeightUnit.kg), entry.leanMassKg);
  });

  test('supports lb weights, optional fields, update, and delete', () async {
    final id = await repository.logWeight(
      _draft(
        weightValue: 180.0,
        unit: WeightUnit.lb,
        bodyFatPct: null,
        muscleDensityRating: null,
      ),
    );
    var entry = (await repository.readEntries()).single;
    expect(entry.weightUnit, WeightUnit.lb);
    expect(entry.weightKg, closeTo(180 * 0.45359237, 0.0001));
    expect(entry.leanMassKg, isNull);
    expect(entry.muscleDensityRating, isNull);

    await repository.updateWeight(
      id,
      _draft(
        weightValue: 80.0,
        unit: WeightUnit.kg,
        bodyFatPct: 20.0,
        muscleDensityRating: 3,
      ),
    );
    entry = (await repository.readEntries()).single;
    expect(entry.weightValue, 80.0);
    expect(entry.bodyFatPct, 20.0);
    expect(entry.muscleDensityRating, 3);
    expect(entry.leanMassKg, closeTo(64.0, 0.0001));

    await repository.deleteWeight(id);
    expect(await repository.readEntries(), isEmpty);
  });

  test('rejects invalid weight, body fat, density, and local date', () async {
    await expectLater(
      repository.logWeight(_draft(weightValue: 0)),
      throwsA(_invariant('weight_value_positive')),
    );
    await expectLater(
      repository.logWeight(_draft(bodyFatPct: 80.1)),
      throwsA(_invariant('body_fat_percent_range')),
    );
    await expectLater(
      repository.logWeight(_draft(bodyFatPct: -0.1)),
      throwsA(_invariant('body_fat_percent_range')),
    );
    await expectLater(
      repository.logWeight(_draft(muscleDensityRating: 0)),
      throwsA(_invariant('muscle_density_range')),
    );
    await expectLater(
      repository.logWeight(_draft(muscleDensityRating: 6)),
      throwsA(_invariant('muscle_density_range')),
    );
    await expectLater(
      repository.logWeight(_draft(localDate: LocalDate(2026, 12, 30))),
      throwsA(_invariant('local_date_mismatch')),
    );
    expect(await repository.readEntries(), isEmpty);
  });

  test('database checks reject out-of-range values directly', () async {
    await expectLater(
      database
          .into(database.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              localDate: '2026-12-31',
              weightValue: 80,
              bodyFatPct: const Value(81),
              occurredAt: DateTime.utc(2026, 12, 31, 9),
            ),
          ),
      throwsA(anything),
    );
    await expectLater(
      database
          .into(database.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              localDate: '2026-12-31',
              weightValue: 80,
              muscleDensityRating: const Value(6),
              occurredAt: DateTime.utc(2026, 12, 31, 9),
            ),
          ),
      throwsA(anything),
    );
  });
}

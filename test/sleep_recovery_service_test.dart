import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/domain/recovery/recovery_score.dart';
import 'package:zen_monkey/domain/recovery/sleep_recovery_service.dart';

import 'support/sleep_water_test_support.dart';

SleepLogDraft _draft({
  DateTime? sleepStartUtc,
  DateTime? sleepEndUtc,
  LocalDate? localNightDate,
  int? durationMin = 480,
  int? qualityScore = 4,
  int? recoveryFeeling = 4,
  double? recoveryScore = 99,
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
  late TestProfileRepository profileRepository;
  late DriftSleepRepository sleepRepository;
  late SleepRecoveryService service;

  setUp(() {
    database = sleepWaterMemoryDatabase();
    localDay = TestLocalDayService(instantUtc: DateTime.utc(2026, 12, 30, 8));
    profileRepository = TestProfileRepository(testProfile());
    sleepRepository = DriftSleepRepository(database, localDay);
    service = SleepRecoveryService(
      sleepRepository: sleepRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await database.close();
    await profileRepository.dispose();
  });

  test(
    'logNight computes the D-08 score and ignores a supplied cache',
    () async {
      final id = await service.logNight(
        _draft(),
        profile: profileRepository.profile,
      );

      final stored = await sleepRepository.readSleepLog(id);
      expect(stored, isNotNull);
      expect(stored!.recoveryScore, 88.0);
      expect(stored.qualityScore, 4);
      expect(stored.recoveryFeeling, 4);
      expect(stored.durationMin, 480);
      expect(stored.notes, 'synthetic night');
      expect(stored.origin, RecordOrigin.manual);
      expect(
        service.evaluateLog(stored, profileRepository.profile).score,
        88.0,
      );
    },
  );

  test(
    'logNight derives duration from UTC times when duration is absent',
    () async {
      final id = await service.logNight(
        _draft(durationMin: null),
        profile: profileRepository.profile,
      );
      final stored = await sleepRepository.readSleepLog(id);
      expect(stored!.durationMin, isNull);
      expect(stored.recoveryScore, 88.0);
    },
  );

  test('updateNight recomputes against the current profile target', () async {
    final id = await service.logNight(
      _draft(),
      profile: profileRepository.profile,
    );
    final before = await sleepRepository.readSleepLog(id);
    expect(before!.recoveryScore, 88.0);

    final newProfile = testProfile(sleepTargetMin: 600, sleepTargetMax: 660);
    localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
    await service.updateNight(
      id,
      _draft(qualityScore: 4, recoveryFeeling: 4),
      profile: newProfile,
    );

    final after = await sleepRepository.readSleepLog(id);
    expect(after!.recoveryScore, 80.0);
    expect(after.createdAtUtc, before.createdAtUtc);
    expect(after.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    expect(service.evaluateLog(after, newProfile).score, 80.0);
  });

  test(
    'reconcileScores updates changed caches, clears imported caches, and is idempotent',
    () async {
      final manualId = await service.logNight(
        _draft(notes: 'keep me'),
        profile: profileRepository.profile,
      );
      final importedId = await sleepRepository.logSleep(
        _draft(
          origin: RecordOrigin.imported,
          recoveryScore: 50,
          notes: 'imported row',
        ),
      );
      final missingId = await service.logNight(
        _draft(recoveryFeeling: null),
        profile: profileRepository.profile,
      );

      final missingBefore = await sleepRepository.readSleepLog(missingId);
      expect(missingBefore!.recoveryScore, isNull);

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      final newProfile = testProfile(sleepTargetMin: 600, sleepTargetMax: 660);
      final range = LocalDateRange(
        start: LocalDate(2026, 12, 30),
        end: LocalDate(2026, 12, 30),
      );

      final changed = await service.reconcileScores(
        nightRange: range,
        profile: newProfile,
      );
      expect(changed, 2);

      final manual = await sleepRepository.readSleepLog(manualId);
      expect(manual!.recoveryScore, 80.0);
      expect(manual.notes, 'keep me');
      expect(manual.qualityScore, 4);
      expect(manual.recoveryFeeling, 4);
      expect(manual.durationMin, 480);
      expect(manual.occurredAtUtc, DateTime.utc(2026, 12, 30, 7));
      expect(manual.createdAtUtc, DateTime.utc(2026, 12, 30, 8));
      expect(manual.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));

      final imported = await sleepRepository.readSleepLog(importedId);
      expect(imported!.recoveryScore, isNull);
      expect(imported.recoveryFeeling, 4);
      expect(imported.notes, 'imported row');
      expect(imported.origin, RecordOrigin.imported);

      final missing = await sleepRepository.readSleepLog(missingId);
      expect(missing!.recoveryScore, isNull);
      expect(missing.updatedAtUtc, DateTime.utc(2026, 12, 30, 8));

      expect(
        await service.reconcileScores(nightRange: range, profile: newProfile),
        0,
      );

      // The stored-profile helper reads the current profile row.
      profileRepository.profile = testProfile();
      expect(
        await service.reconcileScoresFromStoredProfile(nightRange: range),
        1,
      );
      final restored = await sleepRepository.readSleepLog(manualId);
      expect(restored!.recoveryScore, 88.0);
    },
  );

  test(
    'logNight validates the captured local wake date through the shared local-day service',
    () async {
      final wake = DateTime.utc(2026, 12, 30, 7);
      expect(service.wakeDateFor(wake), LocalDate(2026, 12, 30));

      await expectLater(
        service.logNight(
          _draft(localNightDate: LocalDate(2026, 12, 31)),
          profile: profileRepository.profile,
        ),
        throwsA(_invariant('local_night_date_mismatch')),
      );

      final logs = await sleepRepository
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

  test('imported nights never receive a recovery cache', () async {
    final id = await service.logNight(
      _draft(origin: RecordOrigin.imported, recoveryScore: 99),
      profile: profileRepository.profile,
    );
    final stored = await sleepRepository.readSleepLog(id);
    expect(stored!.recoveryScore, isNull);
    final evaluation = service.evaluateLog(stored, profileRepository.profile);
    expect(evaluation.score, isNull);
    expect(evaluation.unknownReason, RecoveryUnknownReason.imported);
  });

  test(
    'missing target stores null instead of zero; invalid target is reported',
    () async {
      final noTargetProfile = testProfile(
        sleepTargetMin: null,
        sleepTargetMax: 540,
      );
      final id = await service.logNight(
        _draft(qualityScore: 5, recoveryFeeling: 5),
        profile: noTargetProfile,
      );
      final stored = await sleepRepository.readSleepLog(id);
      expect(stored!.recoveryScore, isNull);
      expect(
        service.evaluateLog(stored, noTargetProfile).unknownReason,
        RecoveryUnknownReason.noTarget,
      );

      final invalidProfile = testProfile(
        sleepTargetMin: 540,
        sleepTargetMax: 420,
      );
      final evaluation = service.evaluateDraft(_draft(), invalidProfile);
      expect(evaluation.score, isNull);
      expect(evaluation.unknownReason, RecoveryUnknownReason.invalidTarget);
    },
  );
}

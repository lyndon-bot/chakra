import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' hide UserProfile;
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository repository;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    repository = DriftProfileRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'readProfile is null before onboarding and watchProfile emits',
    () async {
      expect(await repository.readProfile(), isNull);

      final emissions = <UserProfile?>[];
      final subscription = repository.watchProfile().listen(emissions.add);
      await pumpEventQueue();
      expect(emissions, [null]);

      await repository.saveProfile(testSettings());
      await pumpEventQueue();
      expect(emissions.last?.name, 'River');
      expect(emissions.last?.usageEventsOptIn, isFalse);
      await subscription.cancel();
    },
  );

  test('saveProfile creates a full profile with UTC timestamps', () async {
    final now = DateTime.utc(2026, 12, 30, 12);
    await repository.saveProfile(
      testSettings(
        name: '  River  ',
        weightUnit: WeightUnit.lb,
        heightCm: 165,
        sleepTargetMin: 390,
        sleepTargetMax: 510,
        waterTargetCups: 6,
        cupMl: 300,
        timeZone: 'UTC',
      ),
    );

    final profile = await repository.readProfile();
    expect(profile, isNotNull);
    expect(profile!.name, 'River');
    expect(profile.weightUnit, WeightUnit.lb);
    expect(profile.heightCm, 165);
    expect(profile.sleepTargetMin, 390);
    expect(profile.sleepTargetMax, 510);
    expect(profile.waterTargetCups, 6);
    expect(profile.cupMl, 300);
    expect(profile.timeZone, 'UTC');
    expect(profile.usageEventsOptIn, isFalse);
    expect(profile.createdAtUtc, now);
    expect(profile.updatedAtUtc, now);
    expect(profile.createdAtUtc.isUtc, isTrue);
    expect(profile.updatedAtUtc.isUtc, isTrue);
  });

  test(
    'saveProfile updates settings, preserves consent and created time',
    () async {
      await repository.saveProfile(testSettings(cupMl: 240));
      final before = await repository.readProfile();

      final usage = DriftUsageEventRepository(
        database,
        localDay,
        allowedScreenIds: const {'home'},
      );
      await usage.enableOptIn();
      expect(await usage.isOptInEnabled(), isTrue);

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      await repository.saveProfile(
        testSettings(
          name: 'Sky',
          weightUnit: WeightUnit.lb,
          heightCm: null,
          sleepTargetMin: null,
          sleepTargetMax: null,
          waterTargetCups: null,
          cupMl: 250,
          timeZone: 'UTC',
        ),
      );

      final profile = await repository.readProfile();
      expect(profile, isNotNull);
      expect(profile!.id, before!.id);
      expect(profile.name, 'Sky');
      expect(profile.weightUnit, WeightUnit.lb);
      expect(profile.heightCm, isNull);
      expect(profile.sleepTargetMin, isNull);
      expect(profile.sleepTargetMax, isNull);
      expect(profile.waterTargetCups, isNull);
      expect(profile.cupMl, 250);
      expect(profile.timeZone, 'UTC');
      expect(profile.usageEventsOptIn, isTrue);
      expect(profile.createdAtUtc, before.createdAtUtc);
      expect(profile.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    },
  );

  test(
    'saveProfile validates target, volume, and timezone invariants',
    () async {
      Future<void> expectInvariant(
        ProfileSettings settings,
        String code,
      ) async {
        await expectLater(
          repository.saveProfile(settings),
          throwsA(
            isA<RepositoryInvariantException>().having(
              (error) => error.code,
              'code',
              code,
            ),
          ),
        );
      }

      await expectInvariant(
        testSettings(sleepTargetMin: 600, sleepTargetMax: 540),
        'sleep_target_order',
      );
      await expectInvariant(
        testSettings(waterTargetCups: -1),
        'water_target_non_negative',
      );
      await expectInvariant(testSettings(cupMl: 0), 'cup_volume_positive');
      await expectInvariant(
        testSettings(timeZone: '   '),
        'time_zone_required',
      );
      expect(await repository.readProfile(), isNull);
    },
  );

  test('clearProfile removes the local profile', () async {
    await repository.saveProfile(testSettings());
    expect(await repository.readProfile(), isNotNull);

    final emissions = <UserProfile?>[];
    final subscription = repository.watchProfile().listen(emissions.add);
    await pumpEventQueue();

    await repository.clearProfile();
    await pumpEventQueue();
    expect(await repository.readProfile(), isNull);
    expect(emissions.last, isNull);
    await subscription.cancel();
  });
}

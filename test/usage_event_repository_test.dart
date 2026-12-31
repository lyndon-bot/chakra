import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/usage_event_repository.dart';

import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profiles;
  late DriftUsageEventRepository usage;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    profiles = DriftProfileRepository(database, localDay);
    usage = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: const {'home', 'training'},
    );
  });

  tearDown(() async {
    await database.close();
  });

  ScreenViewDraft draft({
    String screenId = 'home',
    LocalDate? localDate,
    DateTime? occurredAtUtc,
  }) {
    final date = localDate ?? LocalDate(2026, 12, 30);
    return ScreenViewDraft(
      screenId: screenId,
      occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 30, 10),
      localDate: date,
    );
  }

  test('consent is off by default and requires a profile to enable', () async {
    expect(await usage.isOptInEnabled(), isFalse);
    final emissions = <bool>[];
    final subscription = usage.watchOptIn().listen(emissions.add);
    await pumpEventQueue();
    expect(emissions, [false]);

    await expectLater(
      usage.enableOptIn(),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'profile_required',
        ),
      ),
    );

    await profiles.saveProfile(testSettings());
    expect(await usage.isOptInEnabled(), isFalse);
    await subscription.cancel();
  });

  test('recording is gated by consent and the screen allowlist', () async {
    await profiles.saveProfile(testSettings());

    final optedOut = await usage.recordScreenView(draft());
    expect(optedOut.status, UsageEventRecordStatus.optedOut);
    expect(optedOut.event, isNull);

    await usage.enableOptIn();
    final recorded = await usage.recordScreenView(draft());
    expect(recorded.status, UsageEventRecordStatus.recorded);
    expect(recorded.event, isNotNull);
    expect(recorded.event!.screenId, 'home');
    expect(recorded.event!.localDate, LocalDate(2026, 12, 30));
    expect(recorded.event!.occurredAtUtc, DateTime.utc(2026, 12, 30, 10));
    expect(recorded.event!.createdAtUtc, DateTime.utc(2026, 12, 30, 12));

    final disallowed = await usage.recordScreenView(draft(screenId: 'profile'));
    expect(disallowed.status, UsageEventRecordStatus.screenNotAllowed);
    expect(disallowed.event, isNull);

    final events = await usage
        .watchEvents(
          range: LocalDateRange(
            start: LocalDate(2026, 12, 30),
            end: LocalDate(2026, 12, 30),
          ),
        )
        .first;
    expect(events, hasLength(1));
    expect(events.single.screenId, 'home');
  });

  test('watchEvents returns empty while opted out', () async {
    await profiles.saveProfile(testSettings());
    await usage.enableOptIn();
    await usage.recordScreenView(draft());

    final range = LocalDateRange(
      start: LocalDate(2026, 12, 1),
      end: LocalDate(2026, 12, 31),
    );
    expect(await usage.watchEvents(range: range).first, hasLength(1));

    await usage.disableAndPurge();
    expect(await usage.watchEvents(range: range).first, isEmpty);
  });

  test(
    'disableAndPurge clears consent and all stored events atomically',
    () async {
      await profiles.saveProfile(testSettings());
      await usage.enableOptIn();
      await usage.recordScreenView(draft());
      await usage.recordScreenView(
        draft(
          screenId: 'training',
          localDate: LocalDate(2026, 12, 29),
          occurredAtUtc: DateTime.utc(2026, 12, 29, 8),
        ),
      );
      expect(await usage.isOptInEnabled(), isTrue);

      final purged = await usage.disableAndPurge();
      expect(purged, 2);
      expect(await usage.isOptInEnabled(), isFalse);
      expect(await database.select(database.usageEvents).get(), isEmpty);
      final profile = await profiles.readProfile();
      expect(profile, isNotNull);
      expect(profile!.usageEventsOptIn, isFalse);

      final again = await usage.recordScreenView(draft());
      expect(again.status, UsageEventRecordStatus.optedOut);
    },
  );

  test('purgeExpired keeps events at the 30-day cutoff', () async {
    await profiles.saveProfile(testSettings());
    await usage.enableOptIn();

    Future<void> add(LocalDate date) async {
      final result = await usage.recordScreenView(draft(localDate: date));
      expect(result.status, UsageEventRecordStatus.recorded);
    }

    await add(LocalDate(2026, 11, 29)); // older than cutoff
    await add(LocalDate(2026, 11, 30)); // exactly 30 days old
    await add(LocalDate(2026, 12, 30)); // today

    final purged = await usage.purgeExpired(today: LocalDate(2026, 12, 30));
    expect(purged, 1);

    final kept = await usage
        .watchEvents(
          range: LocalDateRange(
            start: LocalDate(2026, 11, 1),
            end: LocalDate(2026, 12, 31),
          ),
        )
        .first;
    expect(kept.map((event) => event.localDate.iso8601), [
      '2026-11-30',
      '2026-12-30',
    ]);
  });

  test('profile saves preserve an existing opt-in', () async {
    await profiles.saveProfile(testSettings());
    await usage.enableOptIn();
    await profiles.saveProfile(testSettings(name: 'Changed'));
    final profile = await profiles.readProfile();
    expect(profile!.usageEventsOptIn, isTrue);
    expect(profile.name, 'Changed');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/features/sleep_water/sleep_water_module_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/sleep_water_test_support.dart';

SleepLogDraft _sleepDraft({
  int? qualityScore = 4,
  int? recoveryFeeling = 4,
  double? recoveryScore,
  String? notes,
  DateTime? sleepStartUtc,
  DateTime? sleepEndUtc,
  LocalDate? localNightDate,
  int? durationMin = 480,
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
    origin: RecordOrigin.manual,
  );
}

Future<void> _pumpModule(
  WidgetTester tester, {
  required SleepRepository sleepRepository,
  required HydrationRepository hydrationRepository,
  required ProfileRepository profileRepository,
  required LocalDayService localDayService,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      home: SleepWaterModulePage(
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
        profileRepository: profileRepository,
        localDayService: localDayService,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _disposeModule(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 10));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterVisible(
  WidgetTester tester,
  Finder finder,
  String text,
) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

void main() {
  setUpAll(configureSleepWaterTestSqlite);

  late AppDatabase database;
  late TestLocalDayService localDay;
  late TestProfileRepository profileRepository;
  late DriftSleepRepository sleepRepository;
  late DriftHydrationRepository hydrationRepository;

  setUp(() {
    database = sleepWaterMemoryDatabase();
    localDay = TestLocalDayService(instantUtc: DateTime.utc(2026, 12, 30, 12));
    profileRepository = TestProfileRepository(testProfile());
    sleepRepository = DriftSleepRepository(database, localDay);
    hydrationRepository = DriftHydrationRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
    await profileRepository.dispose();
  });

  testWidgets('empty module shows neutral sleep and hydration states', (
    tester,
  ) async {
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    expect(find.text('Sleep & water'), findsWidgets);
    expect(find.text('Personal sleep target'), findsOneWidget);
    expect(find.text('7 h – 9 h'), findsOneWidget);
    expect(find.byKey(const Key('sleep-add-button')), findsOneWidget);
    expect(find.text('No sleep logged yet'), findsOneWidget);
    expect(find.text('0 of 8 cups'), findsOneWidget);
    expect(find.text('No cups logged yet today.'), findsOneWidget);
    expect(find.text('Cup size: 240 ml'), findsOneWidget);
    expect(find.byKey(const Key('water-progress')), findsOneWidget);
    expect(find.byKey(const Key('water-add-cup')), findsOneWidget);
    await _disposeModule(tester);
  });

  testWidgets(
    'missing targets stay unknown and one-tap hydration still works',
    (tester) async {
      profileRepository.profile = testProfile(
        sleepTargetMin: null,
        sleepTargetMax: null,
        waterTargetCups: null,
      );
      await _pumpModule(
        tester,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
        profileRepository: profileRepository,
        localDayService: localDay,
      );

      expect(find.text('Not set'), findsOneWidget);
      expect(
        find.text(
          'Add both sleep target bounds in Profile to enable recovery scores. '
          'A night without a valid target stays unknown.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('No daily water target set. You can add one in Profile.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('water-progress')), findsNothing);
      expect(find.text('0 cups logged today'), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('water-add-cup')));
      expect(find.text('1 cup logged today'), findsOneWidget);
      expect(find.byKey(const Key('water-empty-state')), findsNothing);
      final day = await tester.runAsync(
        () => hydrationRepository.watchDay(LocalDate(2026, 12, 30)).first,
      );
      expect(day, isNotNull);
      expect(day!.totalCups, 1);
      expect(day.logs.single.origin, RecordOrigin.manual);
      await _disposeModule(tester);
    },
  );

  testWidgets('logging a sleep night stores the D-08 score and shows context', (
    tester,
  ) async {
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    await _tapVisible(tester, find.byKey(const Key('sleep-add-button')));
    expect(find.text('Log a night'), findsOneWidget);
    expect(find.text('Duration: 8 h (480 min)'), findsOneWidget);
    expect(
      find.text(
        'Recovery score: not available. Add a sleep quality rating (1–5).',
      ),
      findsOneWidget,
    );

    await _tapVisible(tester, find.byKey(const Key('sleep-quality-4')));
    await _tapVisible(tester, find.byKey(const Key('sleep-feeling-4')));
    expect(find.text('Recovery score: 88.0 / 100'), findsOneWidget);

    await _enterVisible(
      tester,
      find.byKey(const Key('sleep-notes')),
      'Synthetic restful night',
    );
    await _tapVisible(tester, find.byKey(const Key('sleep-save')));

    expect(find.text('Night ending 2026-12-30'), findsOneWidget);
    expect(find.text('8 h'), findsOneWidget);
    expect(find.text('Recovery score: 88.0 / 100'), findsOneWidget);
    expect(find.text('Notes: Synthetic restful night'), findsOneWidget);
    expect(find.text('4 / 5'), findsNWidgets(2));

    final logs = await tester.runAsync(
      () => sleepRepository
          .watchSleepLogs(
            nightRange: LocalDateRange(
              start: LocalDate(2026, 12, 30),
              end: LocalDate(2026, 12, 30),
            ),
          )
          .first,
    );
    expect(logs, isNotNull);
    expect(logs!, hasLength(1));
    final log = logs.single;
    expect(log.recoveryScore, 88.0);
    expect(log.recoveryFeeling, 4);
    expect(log.qualityScore, 4);
    expect(log.durationMin, 480);
    expect(log.localNightDate, LocalDate(2026, 12, 30));
    expect(log.notes, 'Synthetic restful night');
    await _disposeModule(tester);
  });

  testWidgets('unknown recovery state is shown, then editing recomputes it', (
    tester,
  ) async {
    final id = await sleepRepository.logSleep(
      _sleepDraft(qualityScore: 4, recoveryFeeling: null, recoveryScore: null),
    );
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    expect(find.byKey(Key('sleep-recovery-unknown-$id')), findsOneWidget);
    expect(find.text('Add a recovery feeling rating (1–5).'), findsOneWidget);
    expect(find.byKey(Key('sleep-recovery-score-$id')), findsNothing);

    await _tapVisible(tester, find.byKey(Key('sleep-edit-$id')));
    expect(find.text('Edit night'), findsOneWidget);
    expect(
      find.text(
        'Recovery score: not available. Add a recovery feeling rating (1–5).',
      ),
      findsOneWidget,
    );

    await _tapVisible(tester, find.byKey(const Key('sleep-feeling-5')));
    await _enterVisible(
      tester,
      find.byKey(const Key('sleep-wake-time')),
      '09:00',
    );
    expect(find.text('Duration: 10 h (600 min)'), findsOneWidget);
    expect(find.text('Recovery score: 89.0 / 100'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const Key('sleep-save')));

    expect(find.text('Night ending 2026-12-30'), findsOneWidget);
    expect(find.text('Recovery score: 89.0 / 100'), findsOneWidget);
    final stored = await sleepRepository.readSleepLog(id);
    expect(stored, isNotNull);
    expect(stored!.id, id);
    expect(stored.sleepEndUtc, DateTime.utc(2026, 12, 30, 9));
    expect(stored.durationMin, 600);
    expect(stored.qualityScore, 4);
    expect(stored.recoveryFeeling, 5);
    expect(stored.recoveryScore, 89.0);
    expect(stored.updatedAtUtc, DateTime.utc(2026, 12, 30, 12));
    await _disposeModule(tester);
  });

  testWidgets('a night with no valid sleep target shows an unknown score', (
    tester,
  ) async {
    profileRepository.profile = testProfile(
      sleepTargetMin: null,
      sleepTargetMax: 540,
    );
    final id = await sleepRepository.logSleep(_sleepDraft());
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    expect(find.text('Not set'), findsOneWidget);
    expect(find.text('Recovery score not available'), findsOneWidget);
    expect(
      find.text(
        'Set both sleep target bounds in Profile to see a recovery score.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(Key('sleep-recovery-score-$id')), findsNothing);
    await _disposeModule(tester);
  });

  testWidgets('one-tap hydration adds cups and updates daily progress', (
    tester,
  ) async {
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    expect(find.text('0 of 8 cups'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const Key('water-add-cup')));
    expect(find.text('1 of 8 cups'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const Key('water-add-cup')));
    expect(find.text('2 of 8 cups'), findsOneWidget);
    expect(find.byKey(const Key('water-empty-state')), findsNothing);

    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('water-progress')),
    );
    expect(progress.value, closeTo(0.25, 1e-9));
    expect(find.text('Daily target: 8 cups'), findsOneWidget);

    final day = await tester.runAsync(
      () => hydrationRepository.watchDay(LocalDate(2026, 12, 30)).first,
    );
    expect(day, isNotNull);
    expect(day!.totalCups, 2);
    expect(day.logs, hasLength(2));
    expect(day.logs.every((log) => log.cups == 1), isTrue);
    expect(day.logs.every((log) => log.origin == RecordOrigin.manual), isTrue);
    await _disposeModule(tester);
  });

  testWidgets('hydration target reached is shown without reward language', (
    tester,
  ) async {
    profileRepository.profile = testProfile(waterTargetCups: 2);
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );

    await _tapVisible(tester, find.byKey(const Key('water-add-cup')));
    await _tapVisible(tester, find.byKey(const Key('water-add-cup')));
    expect(find.text('2 of 2 cups'), findsOneWidget);
    expect(find.text('Daily target reached for today.'), findsOneWidget);
    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('water-progress')),
    );
    expect(progress.value, 1.0);
    expect(find.textContaining('Zen Coin'), findsNothing);
    await _disposeModule(tester);
  });

  testWidgets('invalid sleep times are rejected with neutral copy', (
    tester,
  ) async {
    await _pumpModule(
      tester,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
      localDayService: localDay,
    );
    await _tapVisible(tester, find.byKey(const Key('sleep-add-button')));

    await _enterVisible(
      tester,
      find.byKey(const Key('sleep-wake-time')),
      '25:00',
    );
    expect(find.text('Use HH:MM, like 07:00.'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const Key('sleep-save')));
    expect(
      find.textContaining('Enter valid sleep start and wake times'),
      findsOneWidget,
    );
    expect(find.text('Log a night'), findsOneWidget);

    final logs = await tester.runAsync(
      () => sleepRepository
          .watchSleepLogs(
            nightRange: LocalDateRange(
              start: LocalDate(2026, 12, 1),
              end: LocalDate(2027, 1, 1),
            ),
          )
          .first,
    );
    expect(logs, isNotNull);
    expect(logs, isEmpty);
    await _disposeModule(tester);
  });
}

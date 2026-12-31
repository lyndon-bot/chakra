import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_importer.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';
import 'package:zen_monkey/features/profile/owner_journal_import_page.dart';
import 'package:zen_monkey/features/profile/profile_settings_page.dart';

import 'support/owner_journal_fixture.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;

  setUpAll(() async {
    configureTestSqlite();
    catalogData = await AssetExerciseDataSource().load();
  });

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late AssetExerciseDataSource exerciseData;
  late DriftProfileRepository profileRepository;
  late DriftUsageEventRepository usageRepository;
  late DriftWorkoutSessionRepository sessionRepository;
  late DriftEconomyRepository economyRepository;
  late OwnerJournalImporter importer;

  setUp(() async {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 1, 6, 12),
      localDate: LocalDate(2026, 1, 6),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    usageRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: AppScreens.allowed,
    );
    exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    sessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    economyRepository = DriftEconomyRepository(database);
    final economyService = ZenEconomyService(
      economyRepository: economyRepository,
      localDayService: localDay,
      profileRepository: profileRepository,
      workoutSessionRepository: sessionRepository,
      exerciseTaxonomyRepository: exerciseData,
    );
    importer = OwnerJournalImporter(
      database: database,
      sessionRepository: sessionRepository,
      economyService: economyService,
      exerciseCatalog: exerciseData,
    );
  });

  tearDown(() async {
    // Live widget streams can keep Drift close timers pending in fake async;
    // the test process releases the in-memory databases.
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> disposeWidgetTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('choose-file preview, effort choice, and confirm flow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OwnerJournalImportPage(
          importer: importer,
          filePicker: () async => OwnerJournalPickedFile(
            name: 'synthetic_owner_journal.json',
            bytes: syntheticOwnerJournalBytes(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Owner-authorized history import'), findsOneWidget);
    expect(
      find.textContaining('earns the D-07 workout reward'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('owner-import-preview')), findsNothing);

    await tapVisible(tester, find.byKey(const Key('owner-import-choose-file')));

    expect(find.byKey(const Key('owner-import-preview')), findsOneWidget);
    expect(find.text('Recorded-date sessions'), findsOneWidget);
    expect(
      find.text('Inferred-date sessions (low confidence)'),
      findsOneWidget,
    );
    expect(find.text('Resolved exercise mappings'), findsOneWidget);
    expect(find.text('Unresolved exercise mappings'), findsOneWidget);
    expect(find.text('Synthetic Unmapped Movement'), findsNothing);
    expect(find.byKey(const Key('owner-import-warning')), findsWidgets);

    final effortButton = tester.widget<SegmentedButton<EffortTier>>(
      find.byKey(const Key('owner-import-effort-tier')),
    );
    expect(effortButton.selected, {EffortTier.steady});

    await tapVisible(tester, find.byKey(const Key('owner-import-effort-hard')));
    final hardButton = tester.widget<SegmentedButton<EffortTier>>(
      find.byKey(const Key('owner-import-effort-tier')),
    );
    expect(hardButton.selected, {EffortTier.hard});

    await tapVisible(tester, find.byKey(const Key('owner-import-confirm')));

    expect(find.byKey(const Key('owner-import-report')), findsOneWidget);
    expect(find.text('Import complete'), findsWidgets);
    expect(find.text('Effort tier applied: Hard'), findsOneWidget);
    expect(find.text('Sessions created'), findsOneWidget);
    expect(find.text('Workout rewards awarded'), findsOneWidget);

    await tester.runAsync(() async {
      final entries = await economyRepository.readEntries();
      expect(entries.length, 4);
      expect(entries.every((entry) => entry.amount == 30), isTrue);
      expect(entries.every((entry) => entry.effort == EffortTier.hard), isTrue);
      expect((await database.select(database.workoutLogs).get()).length, 4);
      expect((await database.select(database.workoutSetLogs).get()).length, 10);
      final scoreboard = await economyRepository.readScoreboard(
        today: LocalDate(2026, 1, 6),
      );
      expect(scoreboard.currentWorkoutStreak, 3);
    });

    await disposeWidgetTree(tester);
  });

  testWidgets('invalid file shows an error and does not import', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OwnerJournalImportPage(
          importer: importer,
          filePicker: () async => OwnerJournalPickedFile(
            name: 'not_a_journal.json',
            bytes: utf8.encode('{}'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('owner-import-choose-file')));

    expect(find.byKey(const Key('owner-import-error')), findsOneWidget);
    expect(
      find.text('Owner journal file is missing the "meta" object.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('owner-import-preview')), findsNothing);
    await tester.runAsync(() async {
      expect((await database.select(database.workoutLogs).get()).length, 0);
    });
    await disposeWidgetTree(tester);
  });

  test('owner import metadata guard rejects wrong or oversized picks', () {
    expect(
      () => validateOwnerJournalPickMetadata(
        name: 'zen_monkey_owner_journal.json',
        size: 536033,
      ),
      returnsNormally,
    );
    expect(
      () => validateOwnerJournalPickMetadata(
        name: 'zen-monkey-production-v1.0.0.apk',
        size: 75505316,
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => validateOwnerJournalPickMetadata(
        name: 'zen_monkey_owner_journal.json',
        size: OwnerJournalParser.maxBytes + 1,
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('too large'),
        ),
      ),
    );
  });

  testWidgets('owner import is reachable from Profile settings', (
    tester,
  ) async {
    final profile = await profileRepository.readProfile();
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileSettingsPage(
          profile: profile!,
          profileRepository: profileRepository,
          usageEventRepository: usageRepository,
          profileReset: profileRepository,
          ownerJournalImporter: importer,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final openButton = find.byKey(const Key('open-owner-import'));
    await tester.ensureVisible(openButton);
    await tester.pumpAndSettle();
    await tester.tap(openButton);
    await tester.pumpAndSettle();

    expect(find.text('Owner journal import'), findsOneWidget);
    expect(find.text('Owner-authorized history import'), findsOneWidget);
    expect(find.byKey(const Key('owner-import-choose-file')), findsOneWidget);
    expect(find.byKey(const Key('owner-import-preview')), findsNothing);
    await disposeWidgetTree(tester);
  });
}

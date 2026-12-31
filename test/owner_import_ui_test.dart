import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_importer.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';
import 'package:zen_monkey/features/workout/owner_import_mapping_page.dart';
import 'package:zen_monkey/features/workout/workout_session_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/owner_journal_fixture.dart';
import 'support/test_database.dart';

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int attempts = 20,
}) async {
  for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late AssetExerciseDataSource exerciseData;
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    exerciseData = AssetExerciseDataSource();
    await exerciseData.load();
    vocabulary = await WorkoutVocabulary.load();
  });

  late AppDatabase db;
  late FixedLocalDayService localDay;
  late DriftWorkoutSessionRepository sessionRepository;
  late DriftWorkoutPlanRepository planRepository;
  late OwnerJournalImporter importer;
  late TaxonomyCatalog catalog;
  late OwnerImportEntry legPress;
  late OwnerImportEntry unmapped;

  setUp(() async {
    db = memoryDatabase();
    addTearDown(db.close);
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 1, 6, 12),
      localDate: LocalDate(2026, 1, 6),
    );
    final profile = DriftProfileRepository(db, localDay);
    await profile.saveProfile(testSettings());
    sessionRepository = DriftWorkoutSessionRepository(
      db,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    planRepository = DriftWorkoutPlanRepository(
      db,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    importer = OwnerJournalImporter(
      database: db,
      sessionRepository: sessionRepository,
      economyService: ZenEconomyService(
        economyRepository: DriftEconomyRepository(db),
        localDayService: localDay,
        profileRepository: profile,
        workoutSessionRepository: sessionRepository,
        exerciseTaxonomyRepository: exerciseData,
      ),
      exerciseCatalog: exerciseData,
    );
    catalog = await exerciseData.readCatalog(locale: 'en');
    final json = syntheticOwnerJournalJson();
    final sessions = json['sessions'] as List<dynamic>;
    final entries =
        (sessions.first as Map<String, dynamic>)['entries'] as List<dynamic>;
    (entries[1] as Map<String, dynamic>)['groups'] = ['quadriceps', 'glutes'];
    (entries[3] as Map<String, dynamic>)['groups'] = ['calves'];
    final document = OwnerJournalParser.parseString(jsonEncode(json));
    await importer.importDocument(
      document: document,
      effort: EffortTier.steady,
    );
    final stored = await db.select(db.ownerImportEntries).get();
    legPress = stored.singleWhere((row) => row.sourceName == 'Leg press');
    unmapped = stored.singleWhere(
      (row) => row.sourceName == 'Synthetic Unmapped Movement',
    );
  });

  testWidgets(
    'imported session shows source muscle groups and can remap an exercise',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildZenTheme(),
          home: WorkoutSessionPage(
            sessionRepository: sessionRepository,
            planRepository: planRepository,
            library: exerciseData,
            catalog: catalog,
            localDayService: localDay,
            vocabulary: vocabulary,
            locale: 'en',
            sessionId: legPress.workoutLogId,
            ownerImporter: importer,
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      for (
        var attempt = 0;
        attempt < 12 && find.text('Mapped to Leg Press').evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('Imported source exercises'), findsOneWidget);
      expect(find.text('Leg press'), findsOneWidget);
      expect(find.text('Mapped to Leg Press'), findsAtLeastNWidgets(1));
      expect(find.text('Journal muscle groups'), findsAtLeastNWidgets(1));
      expect(find.text('Quadriceps'), findsAtLeastNWidgets(1));
      expect(
        find.text('Auto-matched by name and muscle groups'),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('workout.owner.remap.${legPress.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('workout.owner.body.${legPress.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('workout.owner.entry.${unmapped.id}')),
        findsOneWidget,
      );

      final remap = find.byKey(ValueKey('workout.owner.remap.${legPress.id}'));
      await tester.ensureVisible(remap);
      await tester.tap(remap);
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('workout.library.search')),
      );
      expect(
        find.byKey(const ValueKey('workout.library.search')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('workout.library.search')),
        'plank',
      );
      await tester.pump();
      final plank = find.byKey(const ValueKey('workout.exercise.Plank'));
      await _pumpUntilFound(tester, plank);
      expect(plank, findsOneWidget);
      await tester.tap(plank);
      await tester.pump();
      await _pumpUntilFound(tester, find.text('Remapped by you'));

      expect(
        find.byKey(const ValueKey('workout.owner.entry.empty')),
        findsNothing,
      );
      final updated = await tester.runAsync(() async {
        final rows = await db.select(db.ownerImportEntries).get();
        return rows.where((row) => row.nameKey == legPress.nameKey).toList();
      });
      expect(updated, hasLength(1));
      expect(updated!.single.canonicalExerciseId, 'Plank');
      expect(updated.single.mappingMethod, 'manual');

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
    },
  );

  testWidgets('mapping manager lists unique sources and filters them', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: OwnerImportMappingPage(
          importer: importer,
          library: exerciseData,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: 'en',
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
    expect(find.text('Imported exercise mappings'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workout.mapping.search')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('workout.mapping.search')),
      'synthetic',
    );
    await tester.pump();
    await _pumpUntilFound(tester, find.text('Synthetic Unmapped Movement'));
    expect(find.text('Synthetic Unmapped Movement'), findsOneWidget);
    expect(find.text('Auto-matched by name and muscle groups'), findsOneWidget);
    expect(
      find.byKey(ValueKey('workout.mapping.remap.${unmapped.nameKey}')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('workout.mapping.body.${legPress.nameKey}')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  });
}

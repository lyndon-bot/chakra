import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_weight_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/features/feedback/activity_feedback_overlay.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/features/feedback/zen_activity_scope.dart';
import 'package:zen_monkey/features/nutrition/meal_editor_page.dart';
import 'package:zen_monkey/features/profile/profile_settings_page.dart';
import 'package:zen_monkey/features/progress/progress_page.dart';
import 'package:zen_monkey/features/sleep_water/sleep_water_module_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/sleep_water_test_support.dart'
    show TestProfileRepository, testProfile;
import 'support/test_database.dart';

final class _RecordingPlatform implements FeedbackPlatform {
  final List<String> calls = [];

  @override
  Future<void> lightHaptic() async => calls.add('light');

  @override
  Future<void> mediumHaptic() async => calls.add('medium');

  @override
  Future<void> selectionHaptic() async => calls.add('selection');

  @override
  Future<void> clickSound() async => calls.add('click');

  @override
  Future<void> alertSound() async => calls.add('alert');
}

Widget _host({
  required Widget page,
  required FeedbackService feedback,
  required ZenEconomyService economy,
}) {
  return ZenActivityScope(
    feedback: feedback,
    economy: economy,
    child: MaterialApp(
      theme: buildZenTheme(),
      builder: (context, child) => ActivityFeedbackOverlay(
        feedback: feedback,
        rewardAppends: economy.rewardAppends,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              key: const Key('open-page'),
              onPressed: () => Navigator.of(
                context,
              ).push<void>(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  int attempts = 30,
}) async {
  for (var i = 0; i < attempts && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump();
}

Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  testWidgets(
    'three-color meal save confirms once and reveals +5 from the ledger',
    (tester) async {
      final database = memoryDatabase();
      addTearDown(database.close);
      final localDay = FixedLocalDayService(
        instantUtc: DateTime.utc(2026, 12, 30, 18),
        localDate: LocalDate(2026, 12, 30),
      );
      final meals = DriftMealRepository(database, localDay);
      final economy = DriftEconomyRepository(database);
      final service = ZenEconomyService(
        economyRepository: economy,
        localDayService: localDay,
        mealRepository: meals,
      );
      addTearDown(service.dispose);
      final platform = _RecordingPlatform();
      final feedback = FeedbackService(
        store: InMemoryFeedbackSettingsStore(),
        platform: platform,
      );
      await feedback.load();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        _host(
          page: MealEditorPage(
            mealRepository: meals,
            localDayService: localDay,
          ),
          feedback: feedback,
          economy: service,
        ),
      );
      await tester.tap(find.byKey(const Key('open-page')));
      await tester.pumpAndSettle();

      for (final color in ['red', 'green', 'bluePurple']) {
        final chip = find.byKey(Key('color-chip-$color'));
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pump();
      }
      final save = find.byKey(const Key('save-meal-button'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);

      await _waitFor(tester, find.text('+5 Zen Coins'));
      expect(find.text('+5 Zen Coins'), findsOneWidget);
      expect(platform.calls.where((call) => call == 'light'), hasLength(1));

      final entries = await tester.runAsync(() => economy.readEntries());
      expect(entries, hasLength(1));
      expect(entries!.single.kind, ZenTransactionKind.mealColors);
      expect(entries.single.amount, 5);
      expect(entries.single.balanceAfter, 5);

      // The reward card replaces this save's logged check; a plain Logged
      // card must not follow it as a duplicate notice.
      await tester.pump(const Duration(milliseconds: 1800));
      expect(find.byKey(const Key('activity-feedback-card')), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
      // Further frames/rebuilds never replay the reveal.
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('+5 Zen Coins'), findsNothing);
      expect(platform.calls.where((call) => call == 'light'), hasLength(1));
      await _disposeTree(tester);
    },
  );

  testWidgets('two-color meal save confirms logged with no points reveal', (
    tester,
  ) async {
    final database = memoryDatabase();
    addTearDown(database.close);
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    final meals = DriftMealRepository(database, localDay);
    final economy = DriftEconomyRepository(database);
    final service = ZenEconomyService(
      economyRepository: economy,
      localDayService: localDay,
      mealRepository: meals,
    );
    addTearDown(service.dispose);
    final platform = _RecordingPlatform();
    final feedback = FeedbackService(
      store: InMemoryFeedbackSettingsStore(),
      platform: platform,
    );
    await feedback.load();
    addTearDown(feedback.dispose);

    await tester.pumpWidget(
      _host(
        page: MealEditorPage(mealRepository: meals, localDayService: localDay),
        feedback: feedback,
        economy: service,
      ),
    );
    await tester.tap(find.byKey(const Key('open-page')));
    await tester.pumpAndSettle();

    for (final color in ['red', 'green']) {
      final chip = find.byKey(Key('color-chip-$color'));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pump();
    }
    final save = find.byKey(const Key('save-meal-button'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);

    await _waitFor(tester, find.text('Logged'));
    expect(find.text('Logged'), findsOneWidget);
    expect(find.textContaining('Zen Coins'), findsNothing);
    expect(platform.calls.where((call) => call == 'light'), hasLength(1));

    final entries = await tester.runAsync(() => economy.readEntries());
    expect(entries, isEmpty);
    await tester.pumpAndSettle();
    await _disposeTree(tester);
  });

  testWidgets(
    'water cups confirm logged and crossing the target reveals +5 once',
    (tester) async {
      final database = memoryDatabase();
      addTearDown(database.close);
      final localDay = FixedLocalDayService(
        instantUtc: DateTime.utc(2026, 12, 30, 12),
        localDate: LocalDate(2026, 12, 30),
      );
      final profileRepository = TestProfileRepository(
        testProfile(
          waterTargetCups: 2,
          sleepTargetMin: 420,
          sleepTargetMax: 540,
        ),
      );
      addTearDown(profileRepository.dispose);
      final sleepRepository = DriftSleepRepository(database, localDay);
      final hydrationRepository = DriftHydrationRepository(database, localDay);
      final economy = DriftEconomyRepository(database);
      final service = ZenEconomyService(
        economyRepository: economy,
        localDayService: localDay,
        profileRepository: profileRepository,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
      );
      addTearDown(service.dispose);
      final platform = _RecordingPlatform();
      final feedback = FeedbackService(
        store: InMemoryFeedbackSettingsStore(),
        platform: platform,
      );
      await feedback.load();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        _host(
          page: SleepWaterModuleView(
            sleepRepository: sleepRepository,
            hydrationRepository: hydrationRepository,
            profileRepository: profileRepository,
            localDayService: localDay,
          ),
          feedback: feedback,
          economy: service,
        ),
      );
      await tester.tap(find.byKey(const Key('open-page')));
      await tester.pumpAndSettle();
      await _waitFor(tester, find.byKey(const Key('water-add-cup')));

      final addCup = find.byKey(const Key('water-add-cup'));
      await tester.ensureVisible(addCup);
      await tester.pumpAndSettle();
      await tester.tap(addCup);
      await _waitFor(tester, find.text('Logged'));
      expect(find.text('Logged'), findsOneWidget);
      expect(find.textContaining('Zen Coins'), findsNothing);
      expect(platform.calls.where((call) => call == 'light'), hasLength(1));
      expect(await tester.runAsync(() => economy.readEntries()), isEmpty);
      await tester.pumpAndSettle();

      await tester.ensureVisible(addCup);
      await tester.pumpAndSettle();
      await tester.tap(addCup);
      await _waitFor(tester, find.text('+5 Zen Coins'));
      expect(find.text('+5 Zen Coins'), findsOneWidget);
      expect(platform.calls.where((call) => call == 'light'), hasLength(2));
      final entries = await tester.runAsync(() => economy.readEntries());
      expect(entries, hasLength(1));
      expect(entries!.single.kind, ZenTransactionKind.hydrationTarget);
      expect(entries.single.amount, 5);
      await tester.pumpAndSettle();

      // A sleep night inside the target earns and reveals +10 once.
      final addSleep = find.byKey(const Key('sleep-add-button'));
      await tester.ensureVisible(addSleep);
      await tester.pumpAndSettle();
      await tester.tap(addSleep);
      await tester.pumpAndSettle();
      final saveSleep = find.byKey(const Key('sleep-save'));
      await tester.ensureVisible(saveSleep);
      await tester.pumpAndSettle();
      await tester.tap(saveSleep);
      await _waitFor(tester, find.text('+10 Zen Coins'));
      expect(find.text('+10 Zen Coins'), findsOneWidget);
      expect(platform.calls.where((call) => call == 'light'), hasLength(3));
      final afterSleep = await tester.runAsync(() => economy.readEntries());
      expect(afterSleep, hasLength(2));
      expect(
        afterSleep!.any(
          (entry) =>
              entry.kind == ZenTransactionKind.sleepTarget &&
              entry.amount == 10,
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      await _disposeTree(tester);
    },
  );

  testWidgets('body composition and cardio saves confirm logged only', (
    tester,
  ) async {
    final database = memoryDatabase();
    addTearDown(database.close);
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    final weightRepository = DriftWeightRepository(database, localDay);
    final sessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: AssetExerciseDataSource(),
    );
    final economy = DriftEconomyRepository(database);
    final service = ZenEconomyService(
      economyRepository: economy,
      localDayService: localDay,
      workoutSessionRepository: sessionRepository,
    );
    addTearDown(service.dispose);
    final platform = _RecordingPlatform();
    final feedback = FeedbackService(
      store: InMemoryFeedbackSettingsStore(),
      platform: platform,
    );
    await feedback.load();
    addTearDown(feedback.dispose);

    await tester.pumpWidget(
      _host(
        page: ProgressPage(
          weightRepository: weightRepository,
          sessionRepository: sessionRepository,
          localDayService: localDay,
          preferredWeightUnit: WeightUnit.kg,
        ),
        feedback: feedback,
        economy: service,
      ),
    );
    await tester.tap(find.byKey(const Key('open-page')));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Body composition'));

    await tester.tap(find.byKey(const ValueKey('body.log')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('body.log.weight')),
      '82.4',
    );
    await tester.tap(find.byKey(const ValueKey('body.log.save')));
    await _waitFor(tester, find.text('Logged'));
    expect(find.text('Logged'), findsOneWidget);
    expect(find.textContaining('Zen Coins'), findsNothing);
    expect(platform.calls.where((call) => call == 'light'), hasLength(1));
    expect(await tester.runAsync(() => economy.readEntries()), isEmpty);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('progress.tab.cardio')));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Cardio points'));
    await tester.tap(find.byKey(const ValueKey('cardio.log')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cardio.log.minutes')),
      '30',
    );
    await tester.tap(find.byKey(const ValueKey('cardio.log.save')));
    await _waitFor(tester, find.text('Logged'));
    expect(find.text('Logged'), findsOneWidget);
    expect(platform.calls.where((call) => call == 'light'), hasLength(2));
    expect(await tester.runAsync(() => economy.readEntries()), isEmpty);
    await tester.pumpAndSettle();
    await _disposeTree(tester);
  });

  testWidgets('preferences toggles apply immediately and persist', (
    tester,
  ) async {
    final database = memoryDatabase();
    addTearDown(database.close);
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    final profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(
      testSettings(name: 'River', waterTargetCups: 8),
    );
    final profile = await profileRepository.readProfile();
    final usageRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: const <String>{},
    );
    final platform = _RecordingPlatform();
    final store = InMemoryFeedbackSettingsStore();
    final feedback = FeedbackService(store: store, platform: platform);
    await feedback.load();
    addTearDown(feedback.dispose);

    await tester.pumpWidget(
      ZenActivityScope(
        feedback: feedback,
        child: MaterialApp(
          theme: buildZenTheme(),
          home: ProfileSettingsPage(
            profile: profile!,
            profileRepository: profileRepository,
            usageEventRepository: usageRepository,
            profileReset: profileRepository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final haptics = find.byKey(const Key('feedback-haptics-switch'));
    final sounds = find.byKey(const Key('feedback-sounds-switch'));
    await tester.ensureVisible(haptics);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(haptics).value, isTrue);
    expect(tester.widget<SwitchListTile>(sounds).value, isFalse);

    await tester.ensureVisible(sounds);
    await tester.pumpAndSettle();
    await tester.tap(sounds);
    await tester.pumpAndSettle();
    expect(feedback.soundsEnabled, isTrue);
    expect(store.settings.soundsEnabled, isTrue);
    expect(tester.widget<SwitchListTile>(sounds).value, isTrue);

    await tester.ensureVisible(haptics);
    await tester.pumpAndSettle();
    await tester.tap(haptics);
    await tester.pumpAndSettle();
    expect(feedback.hapticsEnabled, isFalse);
    expect(store.settings.hapticsEnabled, isFalse);
    expect(store.settings.soundsEnabled, isTrue);
    expect(tester.widget<SwitchListTile>(haptics).value, isFalse);
    await _disposeTree(tester);
  });
}

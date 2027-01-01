import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/features/feedback/zen_activity_scope.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_section.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_service.dart';
import 'package:zen_monkey/features/profile/profile_settings_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/daily_wisdom_test_support.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late DriftProfileRepository profileRepository;
  late DriftUsageEventRepository usageEventRepository;
  late UserProfile profile;

  setUp(() async {
    database = memoryDatabase();
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 31, 18),
      localDate: LocalDate(2026, 12, 31),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(testSettings());
    profile = (await profileRepository.readProfile())!;
    usageEventRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: const <String>{},
    );
  });

  tearDown(() async {
    await database.close();
  });

  ProfileSettingsPage page({DailyWisdomNotificationService? notifications}) {
    return ProfileSettingsPage(
      profile: profile,
      profileRepository: profileRepository,
      usageEventRepository: usageEventRepository,
      profileReset: profileRepository,
      notifications: notifications,
    );
  }

  Widget app(Widget home) {
    return MaterialApp(theme: buildZenTheme(), home: home);
  }

  testWidgets(
    'reminder section is hidden when no notification service exists',
    (tester) async {
      await tester.pumpWidget(app(page()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('daily-wisdom-switch')), findsNothing);
      expect(find.text('Daily wisdom notification'), findsNothing);
      expect(find.byKey(const Key('daily-wisdom-gate-card')), findsNothing);
    },
  );

  testWidgets('off by default, gate copy, and permission denial are honest', (
    tester,
  ) async {
    final harness = DailyWisdomTestHarness(
      permissionGranted: false,
      notificationsAllowed: false,
    );
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await tester.pumpWidget(app(page(notifications: harness.service)));
    await tester.pumpAndSettle();

    final switchFinder = find.byKey(const Key('daily-wisdom-switch'));
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
    expect(
      find.textContaining('Off. No reminder is scheduled.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Optional local reflection reminders.'),
      findsOneWidget,
    );
    expect(find.textContaining('08:00 device local time'), findsWidgets);
    expect(find.textContaining('inexact'), findsOneWidget);
    expect(find.textContaining('next 60 days'), findsOneWidget);
    expect(find.textContaining('No server push'), findsOneWidget);

    final gateCard = find.byKey(const Key('daily-wisdom-gate-card'));
    await tester.ensureVisible(gateCard);
    await tester.pumpAndSettle();
    expect(find.text('Content and P1.8 gate'), findsOneWidget);
    expect(find.textContaining('P1.8 gate note'), findsOneWidget);
    expect(find.textContaining('legal review'), findsOneWidget);
    expect(find.textContaining('release credits'), findsOneWidget);
    expect(find.textContaining('Spanish localization review'), findsOneWidget);
    expect(
      find.textContaining('final legal or Spanish approval'),
      findsOneWidget,
    );
    expect(find.textContaining('English-only'), findsOneWidget);
    expect(
      find.textContaining('generic local reflection reminder'),
      findsOneWidget,
    );

    final statusFinder = find.byKey(const Key('daily-wisdom-status'));
    final statusSemantics = tester.widget<Semantics>(
      find.ancestor(of: statusFinder, matching: find.byType(Semantics)).first,
    );
    expect(statusSemantics.properties.liveRegion, isTrue);

    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(harness.scheduler.requestCalls, 1);
    expect(harness.service.enabled, isFalse);
    expect(harness.memoryStore.settings.enabled, isFalse);
    expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
    expect(find.textContaining('did not allow notifications'), findsOneWidget);
    expect(harness.scheduler.scheduled, isEmpty);
  });

  testWidgets(
    'scope-provided service enables, schedules, and disables from settings',
    (tester) async {
      final harness = DailyWisdomTestHarness(
        nowUtc: DateTime.utc(2026, 12, 31, 13),
      );
      addTearDown(harness.service.dispose);
      await harness.service.start();
      final feedback = FeedbackService(
        store: InMemoryFeedbackSettingsStore(),
        platform: const NoopFeedbackPlatform(),
      );
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        ZenActivityScope(
          feedback: feedback,
          notifications: harness.service,
          child: app(page()),
        ),
      );
      await tester.pumpAndSettle();

      final switchFinder = find.byKey(const Key('daily-wisdom-switch'));
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(harness.scheduler.requestCalls, 1);
      expect(harness.service.enabled, isTrue);
      expect(harness.memoryStore.settings.enabled, isTrue);
      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);
      expect(harness.scheduler.scheduled, hasLength(60));
      expect(
        find.textContaining('Reminders scheduled for the next 60 days.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Next reminder: 2026-12-31 at 08:00'),
        findsOneWidget,
      );

      final cancelCallsBefore = harness.scheduler.cancelCalls;
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(harness.service.enabled, isFalse);
      expect(harness.memoryStore.settings.enabled, isFalse);
      expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
      expect(harness.scheduler.cancelCalls, cancelCallsBefore + 1);
      expect(harness.scheduler.scheduled, isEmpty);
      expect(
        find.textContaining('Off. No reminder is scheduled.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('scheduling failure shows an honest error state', (tester) async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);
    await harness.service.start();
    harness.scheduler.failSchedule = true;

    await tester.pumpWidget(app(page(notifications: harness.service)));
    await tester.pumpAndSettle();

    final switchFinder = find.byKey(const Key('daily-wisdom-switch'));
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(harness.service.enabled, isTrue);
    expect(harness.memoryStore.settings.enabled, isTrue);
    expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);
    expect(harness.service.status, DailyWisdomNotificationStatus.error);
    expect(
      find.textContaining('Daily reminders could not be scheduled right now.'),
      findsOneWidget,
    );
    expect(harness.scheduler.scheduled, isEmpty);
  });

  testWidgets('reminder section stays usable at 200% text scaling', (
    tester,
  ) async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: DailyWisdomNotificationSection(service: harness.service),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('daily-wisdom-switch')), findsOneWidget);
    expect(find.byKey(const Key('daily-wisdom-gate-card')), findsOneWidget);
  });
}

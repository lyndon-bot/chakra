import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/milestones/quote_release_gates.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_content.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_service.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_settings.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_schedule_planner.dart';

import 'support/daily_wisdom_test_support.dart';

void main() {
  test(
    'off by default: start loads preference and never touches platform',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);

      await harness.service.start();

      expect(harness.service.isLoaded, isTrue);
      expect(harness.service.enabled, isFalse);
      expect(harness.service.status, DailyWisdomNotificationStatus.idle);
      expect(harness.service.scheduledCount, 0);
      expect(harness.service.nextDeliveryLocal, isNull);
      expect(harness.memoryStore.saveCount, 0);
      expect(harness.scheduler.events, isEmpty);
      expect(harness.quoteRepository.watchCalls, 0);
      expect(harness.timeZone.calls, 0);
    },
  );

  test('refresh while disabled stays off and never touches platform', () async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);

    await harness.service.refresh();
    await harness.service.start();
    await harness.service.refresh();

    expect(harness.service.isLoaded, isTrue);
    expect(harness.service.enabled, isFalse);
    expect(harness.scheduler.events, isEmpty);
    // refresh-before-start loads once, then start loads again; later refreshes
    // while disabled do not re-read the store.
    expect(harness.memoryStore.loadCount, 2);
    expect(harness.quoteRepository.watchCalls, 0);
  });

  test(
    'enable requests permission only on opt-in and schedules 60 days',
    () async {
      final harness = DailyWisdomTestHarness(
        nowUtc: DateTime.utc(2026, 12, 31, 13), // 07:00 America/Mexico_City
      );
      addTearDown(harness.service.dispose);
      await harness.service.start();
      expect(harness.scheduler.requestCalls, 0);

      await harness.service.setEnabled(true);

      expect(harness.scheduler.requestCalls, 1);
      expect(
        harness.scheduler.events.indexOf('initialize'),
        lessThan(harness.scheduler.events.indexOf('requestPermission')),
      );
      expect(harness.service.enabled, isTrue);
      expect(harness.memoryStore.settings.enabled, isTrue);
      expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
      expect(harness.service.scheduledCount, 60);
      expect(harness.service.errorMessage, isNull);
      expect(harness.scheduler.scheduled, hasLength(60));
      expect(harness.timeZone.calls, 1);
      expect(harness.quoteRepository.lastLocale, 'en');

      final first = harness.scheduler.scheduled.first;
      final last = harness.scheduler.scheduled.last;
      expect(first.scheduledDate.hour, kDailyWisdomHour);
      expect(first.scheduledDate.minute, kDailyWisdomMinute);
      expect(first.scheduledDate.year, 2026);
      expect(first.scheduledDate.month, 12);
      expect(first.scheduledDate.day, 31);
      expect(first.scheduledDate.location.name, 'America/Mexico_City');
      expect(last.scheduledDate.year, 2027);
      expect(last.scheduledDate.month, 2);
      expect(last.scheduledDate.day, 28);
      expect(
        harness.scheduler.scheduled
            .map((notification) => notification.id)
            .toSet(),
        hasLength(60),
      );

      final firstDayIndex = dailyWisdomDayIndex(DateTime(2026, 12, 31));
      final expectedQuote = harness
          .quoteRepository
          .cards[firstDayIndex % harness.quoteRepository.cards.length];
      expect(
        harness.scheduler.scheduled.first.id,
        kDailyWisdomNotificationIdBase + firstDayIndex,
      );
      expect(first.body, contains(expectedQuote.text.text));
      expect(first.body, contains('P1.8 gates still open'));
      expect(first.body, contains(kQuoteRequiredAttributionLine));

      final cancelIndex = harness.scheduler.events.indexOf('cancelAll');
      final firstScheduleIndex = harness.scheduler.events.indexWhere(
        (event) => event.startsWith('schedule:'),
      );
      expect(cancelIndex, greaterThanOrEqualTo(0));
      expect(cancelIndex, lessThan(firstScheduleIndex));
      expect(harness.service.nextDeliveryLocal, isNotNull);
      expect(harness.service.nextDeliveryLocal!.year, 2026);
      expect(harness.service.nextDeliveryLocal!.month, 12);
      expect(harness.service.nextDeliveryLocal!.day, 31);
      expect(harness.service.nextDeliveryLocal!.hour, kDailyWisdomHour);
    },
  );

  test('permission denial leaves the reminder off with honest state', () async {
    final harness = DailyWisdomTestHarness(
      permissionGranted: false,
      notificationsAllowed: false,
    );
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await harness.service.setEnabled(true);

    expect(harness.scheduler.requestCalls, 1);
    expect(harness.service.enabled, isFalse);
    expect(
      harness.service.status,
      DailyWisdomNotificationStatus.permissionDenied,
    );
    expect(
      harness.service.errorMessage,
      DailyWisdomNotificationService.permissionDeniedMessage,
    );
    expect(harness.memoryStore.settings.enabled, isFalse);
    expect(harness.service.scheduledCount, 0);
    expect(harness.service.nextDeliveryLocal, isNull);
    expect(harness.scheduler.scheduled, isEmpty);
    expect(
      harness.scheduler.events.where((event) => event.startsWith('schedule:')),
      isEmpty,
    );
    expect(harness.scheduler.events, isNot(contains('cancelAll')));

    final eventsBeforeRefresh = harness.scheduler.events.length;
    await harness.service.refresh();
    expect(harness.scheduler.events.length, eventsBeforeRefresh);
    expect(harness.scheduler.requestCalls, 1);
  });

  test('enable failure while initializing leaves the reminder off', () async {
    final harness = DailyWisdomTestHarness();
    harness.scheduler.failInitialize = true;
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await harness.service.setEnabled(true);

    expect(harness.service.enabled, isFalse);
    expect(harness.service.status, DailyWisdomNotificationStatus.error);
    expect(
      harness.service.errorMessage,
      DailyWisdomNotificationService.enableErrorMessage,
    );
    expect(harness.memoryStore.settings.enabled, isFalse);
    expect(harness.scheduler.requestCalls, 0);
    expect(harness.scheduler.scheduled, isEmpty);
  });

  test(
    'enable failure while requesting permission leaves the reminder off',
    () async {
      final harness = DailyWisdomTestHarness();
      harness.scheduler.failRequest = true;
      addTearDown(harness.service.dispose);
      await harness.service.start();

      await harness.service.setEnabled(true);

      expect(harness.scheduler.requestCalls, 1);
      expect(harness.service.enabled, isFalse);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.enableErrorMessage,
      );
      expect(harness.memoryStore.settings.enabled, isFalse);
      expect(harness.scheduler.scheduled, isEmpty);
    },
  );

  test(
    'schedule failure keeps preference on with error and refresh recovers',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);
      await harness.service.start();
      harness.scheduler.scheduleFailureIndex = 10;

      await harness.service.setEnabled(true);

      expect(harness.service.enabled, isTrue);
      expect(harness.memoryStore.settings.enabled, isTrue);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.schedulingErrorMessage,
      );
      expect(harness.service.scheduledCount, 0);
      expect(harness.service.nextDeliveryLocal, isNull);

      harness.scheduler.scheduleFailureIndex = null;
      await harness.service.refresh();

      expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
      expect(harness.service.errorMessage, isNull);
      expect(harness.service.scheduledCount, 60);
      expect(harness.scheduler.scheduled, hasLength(60));
      expect(harness.scheduler.cancelCalls, greaterThanOrEqualTo(2));
      expect(harness.scheduler.requestCalls, 1);
    },
  );

  test('disable cancels scheduled reminders and persists off', () async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);
    await harness.service.start();
    await harness.service.setEnabled(true);
    final cancelCallsBefore = harness.scheduler.cancelCalls;
    final scheduleCallsBefore = harness.scheduler.scheduleCalls;
    final eventsBeforeDisable = harness.scheduler.events.length;

    await harness.service.setEnabled(false);

    expect(harness.service.enabled, isFalse);
    expect(harness.memoryStore.settings.enabled, isFalse);
    expect(harness.service.status, DailyWisdomNotificationStatus.idle);
    expect(harness.service.errorMessage, isNull);
    expect(harness.service.scheduledCount, 0);
    expect(harness.service.nextDeliveryLocal, isNull);
    expect(harness.scheduler.cancelCalls, cancelCallsBefore + 1);
    expect(harness.scheduler.scheduleCalls, scheduleCallsBefore);
    expect(harness.scheduler.scheduled, isEmpty);
    expect(harness.scheduler.events.length, eventsBeforeDisable + 1);

    final eventsBeforeRefresh = harness.scheduler.events.length;
    await harness.service.refresh();
    expect(harness.scheduler.events.length, eventsBeforeRefresh);
    expect(harness.scheduler.scheduled, isEmpty);
  });

  test('disable keeps reminder on when cancellation fails', () async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);
    await harness.service.start();
    await harness.service.setEnabled(true);
    harness.scheduler.failCancel = true;

    await harness.service.setEnabled(false);

    expect(harness.service.enabled, isTrue);
    expect(harness.memoryStore.settings.enabled, isTrue);
    expect(harness.service.status, DailyWisdomNotificationStatus.error);
    expect(
      harness.service.errorMessage,
      DailyWisdomNotificationService.disableErrorMessage,
    );
    expect(harness.service.scheduledCount, 60);

    harness.scheduler.failCancel = false;
    await harness.service.setEnabled(false);
    expect(harness.service.enabled, isFalse);
    expect(harness.memoryStore.settings.enabled, isFalse);
    expect(harness.service.status, DailyWisdomNotificationStatus.idle);
    expect(harness.scheduler.scheduled, isEmpty);
  });

  test(
    'refresh only schedules when enabled and refreshes the 60-day window',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);
      await harness.service.start();
      await harness.service.refresh();
      expect(harness.scheduler.scheduleCalls, 0);
      expect(harness.scheduler.cancelCalls, 0);
      expect(harness.quoteRepository.watchCalls, 0);

      await harness.service.setEnabled(true);
      expect(harness.scheduler.scheduleCalls, 60);
      expect(harness.scheduler.cancelCalls, 1);
      final idsBefore = harness.scheduler.scheduled
          .map((notification) => notification.id)
          .toList();

      await harness.service.refresh();

      expect(harness.scheduler.scheduleCalls, 120);
      expect(harness.scheduler.cancelCalls, 2);
      expect(harness.scheduler.scheduled, hasLength(60));
      expect(harness.scheduler.requestCalls, 1);
      expect(harness.quoteRepository.watchCalls, 2);
      expect(harness.timeZone.calls, 2);
      expect(
        harness.scheduler.scheduled
            .map((notification) => notification.id)
            .toList(),
        idsBefore,
      );
      expect(
        harness.scheduler.events.lastIndexOf('cancelAll'),
        lessThan(
          harness.scheduler.events.lastIndexOf('schedule:${idsBefore.last}'),
        ),
      );
    },
  );

  test(
    'refresh with OS notifications blocked reports denied without prompting',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);
      await harness.service.start();
      await harness.service.setEnabled(true);
      final scheduleCallsBefore = harness.scheduler.scheduleCalls;
      harness.scheduler.notificationsAllowed = false;

      await harness.service.refresh();

      expect(harness.scheduler.requestCalls, 1);
      expect(harness.service.enabled, isTrue);
      expect(harness.memoryStore.settings.enabled, isTrue);
      expect(
        harness.service.status,
        DailyWisdomNotificationStatus.permissionDenied,
      );
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.notificationsBlockedMessage,
      );
      expect(harness.service.scheduledCount, 0);
      expect(harness.service.nextDeliveryLocal, isNull);
      expect(harness.scheduler.scheduleCalls, scheduleCallsBefore);

      harness.scheduler.notificationsAllowed = true;
      await harness.service.refresh();
      expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
      expect(harness.service.scheduledCount, 60);
      expect(harness.scheduler.requestCalls, 1);
    },
  );

  test(
    'enabled preference loaded on start schedules without prompting',
    () async {
      final harness = DailyWisdomTestHarness(
        initialSettings: const DailyWisdomNotificationSettings(enabled: true),
        nowUtc: DateTime.utc(2026, 12, 31, 15), // 09:00 local
      );
      addTearDown(harness.service.dispose);

      await harness.service.start();

      expect(harness.memoryStore.loadCount, 1);
      expect(harness.service.enabled, isTrue);
      expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
      expect(harness.service.scheduledCount, 60);
      expect(harness.scheduler.requestCalls, 0);
      expect(harness.scheduler.notificationsEnabledCalls, 1);
      expect(harness.scheduler.initializeCalls, 1);
      expect(harness.scheduler.scheduled.first.scheduledDate.year, 2027);
      expect(harness.scheduler.scheduled.first.scheduledDate.month, 1);
      expect(harness.scheduler.scheduled.first.scheduledDate.day, 1);
      expect(
        harness.scheduler.scheduled.first.scheduledDate.hour,
        kDailyWisdomHour,
      );
    },
  );

  test(
    'enabled preference loaded on start with OS block schedules nothing',
    () async {
      final harness = DailyWisdomTestHarness(
        initialSettings: const DailyWisdomNotificationSettings(enabled: true),
        notificationsAllowed: false,
      );
      addTearDown(harness.service.dispose);

      await harness.service.start();

      expect(harness.service.enabled, isTrue);
      expect(
        harness.service.status,
        DailyWisdomNotificationStatus.permissionDenied,
      );
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.notificationsBlockedMessage,
      );
      expect(harness.scheduler.requestCalls, 0);
      expect(harness.scheduler.scheduled, isEmpty);
      expect(harness.scheduler.scheduleCalls, 0);
      expect(harness.memoryStore.settings.enabled, isTrue);
    },
  );

  test('empty local quote library uses generic local reminder', () async {
    final harness = DailyWisdomTestHarness(quotes: const []);
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await harness.service.setEnabled(true);

    expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
    expect(harness.scheduler.scheduled, hasLength(60));
    for (final notification in harness.scheduler.scheduled) {
      expect(notification.title, kDailyWisdomNotificationTitle);
      expect(notification.body, kDailyWisdomGenericReminder);
    }
    expect(harness.scheduler.scheduled.every((n) => n.id > 0), isTrue);
  });

  test('local quote read failure falls back to generic reminder', () async {
    final harness = DailyWisdomTestHarness();
    harness.quoteRepository.throwOnWatch = true;
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await harness.service.setEnabled(true);

    expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
    expect(harness.service.scheduledCount, 60);
    expect(
      harness.scheduler.scheduled.every(
        (notification) => notification.body == kDailyWisdomGenericReminder,
      ),
      isTrue,
    );
  });

  test(
    'time-zone failure keeps preference but reports scheduling error',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);
      await harness.service.start();
      harness.timeZone.fail = true;

      await harness.service.setEnabled(true);

      expect(harness.service.enabled, isTrue);
      expect(harness.memoryStore.settings.enabled, isTrue);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.schedulingErrorMessage,
      );
      expect(harness.service.scheduledCount, 0);
      expect(harness.service.nextDeliveryLocal, isNull);
      expect(harness.scheduler.scheduled, isEmpty);
    },
  );

  test(
    'preference load failure defaults off and clears stale schedules',
    () async {
      final store = ThrowingDailyWisdomSettingsStore(failLoad: true);
      final harness = DailyWisdomTestHarness(store: store);
      addTearDown(harness.service.dispose);

      await harness.service.start();

      expect(harness.service.isLoaded, isTrue);
      expect(harness.service.enabled, isFalse);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.loadErrorMessage,
      );
      // Load failure cannot know whether old reminders exist, so it clears
      // any local schedule rather than showing "off" over hidden reminders.
      expect(harness.scheduler.events, ['cancelAll']);
      expect(harness.quoteRepository.watchCalls, 0);
    },
  );

  test(
    'enable save failure leaves the reminder off and schedules nothing',
    () async {
      final store = ThrowingDailyWisdomSettingsStore(failSave: true);
      final harness = DailyWisdomTestHarness(store: store);
      addTearDown(harness.service.dispose);
      await harness.service.start();

      await harness.service.setEnabled(true);

      expect(harness.service.enabled, isFalse);
      expect(store.settings.enabled, isFalse);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.preferenceErrorMessage,
      );
      expect(harness.scheduler.scheduleCalls, 0);
      expect(harness.scheduler.scheduled, isEmpty);
      expect(harness.scheduler.cancelCalls, 0);
      expect(harness.scheduler.events, ['initialize', 'requestPermission']);
    },
  );

  test(
    'disable save failure keeps the reminder on and leaves schedules intact',
    () async {
      final store = ThrowingDailyWisdomSettingsStore(failSave: true);
      store.settings = const DailyWisdomNotificationSettings(enabled: true);
      final harness = DailyWisdomTestHarness(store: store);
      addTearDown(harness.service.dispose);
      await harness.service.start();
      final cancelCallsBefore = harness.scheduler.cancelCalls;
      expect(harness.service.enabled, isTrue);
      expect(harness.scheduler.scheduled, hasLength(60));

      await harness.service.setEnabled(false);

      expect(harness.service.enabled, isTrue);
      expect(store.settings.enabled, isTrue);
      expect(harness.service.status, DailyWisdomNotificationStatus.error);
      expect(
        harness.service.errorMessage,
        DailyWisdomNotificationService.preferenceErrorMessage,
      );
      expect(harness.scheduler.cancelCalls, cancelCallsBefore);
      expect(harness.scheduler.scheduled, hasLength(60));
    },
  );

  test(
    'fixed-offset timezone identifiers still schedule at local 08:00',
    () async {
      final harness = DailyWisdomTestHarness();
      addTearDown(harness.service.dispose);
      harness.timeZone.id = 'GMT+05:30';
      await harness.service.start();

      await harness.service.setEnabled(true);

      expect(harness.service.status, DailyWisdomNotificationStatus.scheduled);
      expect(harness.scheduler.scheduled, hasLength(60));
      final first = harness.scheduler.scheduled.first;
      expect(first.scheduledDate.location.name, 'GMT+05:30');
      expect(first.scheduledDate.hour, 8);
      expect(first.scheduledDate.minute, 0);
    },
  );

  test('notification failures never throw out of the service', () async {
    final harness = DailyWisdomTestHarness();
    addTearDown(harness.service.dispose);
    await harness.service.start();

    await harness.service.setEnabled(true);
    harness.scheduler.failCancel = true;
    await expectLater(harness.service.setEnabled(false), completes);
    harness.scheduler.failCancel = false;
    harness.scheduler.failSchedule = true;
    await harness.service.refresh();
    expect(harness.service.status, DailyWisdomNotificationStatus.error);
    expect(harness.service.errorMessage, isNotNull);
    expect(harness.service.enabled, isTrue);
  });
}

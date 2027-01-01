import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static F-022 platform contract guards. These never call plugin channels.
void main() {
  test(
    'manifest declares safe notification permissions and receivers without boot catch-up',
    () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
      expect(
        manifest,
        contains(
          'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
        ),
      );
      expect(manifest, isNot(contains('RECEIVE_BOOT_COMPLETED')));
      expect(
        manifest,
        isNot(
          contains(
            'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
          ),
        ),
      );
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(manifest, isNot(contains('USE_EXACT_ALARM')));
      expect(manifest, isNot(contains('android.permission.INTERNET')));
      expect(manifest, isNot(contains('USE_FULL_SCREEN_INTENT')));
      expect(manifest, isNot(contains('ActionBroadcastReceiver')));
    },
  );

  test('Android build enables desugaring and multidex for plugin 22.x', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(gradle, contains('isCoreLibraryDesugaringEnabled = true'));
    expect(gradle, contains('multiDexEnabled = true'));
    expect(
      gradle,
      contains(
        'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
      ),
    );
  });

  test(
    'production scheduler uses only inexact delivery and no exact alarms',
    () {
      final source = File(
        'lib/features/notifications/daily_wisdom_scheduler.dart',
      ).readAsStringSync();

      expect(source, contains('AndroidScheduleMode.inexactAllowWhileIdle'));
      expect(
        source,
        isNot(contains('AndroidScheduleMode.exactAllowWhileIdle')),
      );
      expect(source, isNot(contains('AndroidScheduleMode.alarmClock')));
      expect(source, isNot(contains('AndroidScheduleMode.exact')));
      expect(source, isNot(contains('requestExactAlarmsPermission')));
      expect(source, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(source, isNot(contains('USE_EXACT_ALARM')));
      expect(source, isNot(contains('dart:io')));
      expect(
        source,
        contains("AndroidInitializationSettings('ic_stat_daily_wisdom')"),
      );
      expect(
        File(
          'android/app/src/main/res/drawable/ic_stat_daily_wisdom.xml',
        ).existsSync(),
        isTrue,
      );
    },
  );

  test(
    'reminder service never uses network APIs or schedules recurring exact work',
    () {
      final source = File(
        'lib/features/notifications/daily_wisdom_notification_service.dart',
      ).readAsStringSync();
      for (final forbidden in const [
        'HttpClient',
        'Socket',
        'WebSocket',
        'package:http/',
        'package:dio/',
        'matchDateTimeComponents',
        'exactAllowWhileIdle',
        'alarmClock',
      ]) {
        expect(source, isNot(contains(forbidden)), reason: forbidden);
      }
    },
  );
  test('release resource keep rule preserves the notification small icon', () {
    final keep = File('android/app/src/main/res/raw/keep.xml');
    expect(keep.existsSync(), isTrue);
    final xml = keep.readAsStringSync();
    expect(xml, contains('tools:keep="@drawable/ic_stat_daily_wisdom"'));
    expect(
      File(
        'android/app/src/main/res/drawable/ic_stat_daily_wisdom.xml',
      ).existsSync(),
      isTrue,
    );
  });
}

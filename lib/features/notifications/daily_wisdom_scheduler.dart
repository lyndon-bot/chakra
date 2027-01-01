/// Platform boundary for F-022 local daily-wisdom notifications.
///
/// The production adapter uses `flutter_local_notifications` with Android
/// inexact scheduling (`AndroidScheduleMode.inexactAllowWhileIdle`) and no
/// exact-alarm permission, plus `flutter_timezone` for the device IANA zone.
/// Widget and service tests inject fakes and never touch plugin channels.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;

import 'daily_wisdom_content.dart';

/// One concrete local reminder to hand to the platform scheduler.
final class DailyWisdomScheduledNotification {
  /// Creates a scheduled notification.
  const DailyWisdomScheduledNotification({
    required this.id,
    required this.scheduledDate,
    required this.title,
    required this.body,
  });

  /// Stable Android notification ID.
  final int id;

  /// Delivery time in the device's local time zone.
  final tz.TZDateTime scheduledDate;

  /// Notification title.
  final String title;

  /// Notification body (also used as the BigText style body).
  final String body;
}

/// Notification permission/scheduling platform used by the service.
abstract interface class DailyWisdomScheduler {
  /// Initializes the local notification plugin. Called only when enabled.
  Future<void> initialize();

  /// Requests notification permission after an explicit user opt-in.
  Future<bool> requestPermission();

  /// Whether the OS currently allows notifications from this app.
  Future<bool> notificationsEnabled();

  /// Cancels all scheduled and presented app notifications.
  Future<void> cancelAll();

  /// Schedules one local notification (inexact on Android).
  Future<void> schedule(DailyWisdomScheduledNotification notification);
}

/// Device local time-zone identifier provider.
abstract interface class DailyWisdomTimeZoneProvider {
  /// Returns the device's IANA time-zone identifier (for example
  /// `America/Mexico_City`).
  Future<String> localTimeZoneId();
}

/// Production scheduler adapter over `flutter_local_notifications`.
///
/// Android delivery is intentionally inexact; this adapter never requests or
/// declares an exact-alarm permission and never uses network APIs.
final class FlutterLocalNotificationsScheduler implements DailyWisdomScheduler {
  /// Creates the production adapter, optionally with an injected plugin.
  FlutterLocalNotificationsScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const AndroidInitializationSettings _androidInit =
      AndroidInitializationSettings('ic_stat_daily_wisdom');
  static const InitializationSettings _initSettings = InitializationSettings(
    android: _androidInit,
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    await _plugin.initialize(settings: _initSettings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android == null) return false;
    return (await android.requestNotificationsPermission()) ?? false;
  }

  @override
  Future<bool> notificationsEnabled() async {
    final android = _android;
    if (android == null) return false;
    return (await android.areNotificationsEnabled()) ?? false;
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> schedule(DailyWisdomScheduledNotification notification) async {
    await initialize();
    await _plugin.zonedSchedule(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      scheduledDate: notification.scheduledDate,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          kDailyWisdomChannelId,
          kDailyWisdomChannelName,
          channelDescription: kDailyWisdomChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(notification.body),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}

/// Production time-zone provider over `flutter_timezone`.
final class FlutterLocalTimeZoneProvider
    implements DailyWisdomTimeZoneProvider {
  /// Creates the production time-zone provider.
  const FlutterLocalTimeZoneProvider();

  @override
  Future<String> localTimeZoneId() async {
    final info = await FlutterTimezone.getLocalTimezone();
    final id = info.identifier.trim();
    if (id.isEmpty) {
      throw StateError('The device time zone could not be determined.');
    }
    return id;
  }
}

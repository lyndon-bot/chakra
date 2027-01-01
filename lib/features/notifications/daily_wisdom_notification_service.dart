/// F-022 opt-in local daily-wisdom notification service.
///
/// Off by default. Turning the preference on requests notification permission
/// at that moment; a denial leaves the reminder off with an honest state.
/// Turning it on schedules the next 60 local days at 08:00 device local time
/// with inexact delivery. Refresh runs on app start/resume and only touches the
/// platform when the preference is enabled. All content is local.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/repositories/quote_repository.dart';
import 'daily_wisdom_content.dart';
import 'daily_wisdom_notification_settings.dart';
import 'daily_wisdom_schedule_planner.dart';
import 'daily_wisdom_scheduler.dart';

/// Current scheduling state surfaced to settings UI/tests.
enum DailyWisdomNotificationStatus {
  /// Disabled; nothing is scheduled by this service.
  idle,

  /// A permission/schedule/disable operation is in progress.
  loading,

  /// Reminders are scheduled for the upcoming local days.
  scheduled,

  /// The OS did not grant or currently blocks notification permission.
  permissionDenied,

  /// A local failure occurred; [DailyWisdomNotificationService.errorMessage]
  /// explains the user-visible state.
  error,
}

/// App-wide coordinator for F-022 local daily-wisdom reminders.
///
/// The service is a [ChangeNotifier] so the settings section can react to
/// preference, permission, and error states. It serializes operations so
/// rapid toggles/resumes cannot interleave scheduling work.
class DailyWisdomNotificationService extends ChangeNotifier {
  /// Creates the service with injectable storage, platform, time-zone, quote,
  /// and clock dependencies. It never calls the platform until enabled.
  DailyWisdomNotificationService({
    required DailyWisdomNotificationSettingsStore store,
    required DailyWisdomScheduler scheduler,
    required DailyWisdomTimeZoneProvider timeZoneProvider,
    required QuoteRepository quoteRepository,
    DateTime Function()? nowUtc,
    String locale = 'en',
    int horizonDays = kDailyWisdomHorizonDays,
  }) : _store = store,
       _scheduler = scheduler,
       _timeZoneProvider = timeZoneProvider,
       _quoteRepository = quoteRepository,
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _locale = locale,
       _horizonDays = horizonDays;

  static const String permissionDeniedMessage =
      'Notifications are off. Android did not allow notifications. You can '
      'allow them in Android settings, then turn this on again.';
  static const String notificationsBlockedMessage =
      'Notifications are blocked in Android settings. Allow them for Zen '
      'Monkey, then reopen the app to reschedule reminders.';
  static const String schedulingErrorMessage =
      'Daily reminders could not be scheduled right now. Your preference is '
      'saved; Zen Monkey will try again the next time you open the app.';
  static const String enableErrorMessage =
      'Daily reminders could not be turned on. Nothing was scheduled; try '
      'again later.';
  static const String disableErrorMessage =
      'The reminder could not be turned off because scheduled notifications '
      'could not be cancelled. Try again.';
  static const String loadErrorMessage =
      'The saved reminder preference could not be read. Reminders are off.';
  static const String preferenceErrorMessage =
      'The reminder preference could not be saved on this device. Try again.';

  final DailyWisdomNotificationSettingsStore _store;
  final DailyWisdomScheduler _scheduler;
  final DailyWisdomTimeZoneProvider _timeZoneProvider;
  final QuoteRepository _quoteRepository;
  final DateTime Function() _nowUtc;
  final String _locale;
  final int _horizonDays;

  static bool _timeZoneDatabaseInitialized = false;

  bool _enabled = false;
  bool _loaded = false;
  bool _started = false;
  bool _busy = false;
  bool _disposed = false;
  DailyWisdomNotificationStatus _status = DailyWisdomNotificationStatus.idle;
  String? _errorMessage;
  int _scheduledCount = 0;
  DateTime? _nextDeliveryLocal;
  Future<void> _tail = Future<void>.value();

  /// Whether the persisted preference has been loaded (or failed safely).
  bool get isLoaded => _loaded;

  /// Whether the user has opted into daily reminders.
  bool get enabled => _enabled;

  /// Whether a scheduling operation is in flight.
  bool get busy => _busy;

  /// Current scheduling state.
  DailyWisdomNotificationStatus get status => _status;

  /// Honest permission/error copy, or null when there is no error.
  String? get errorMessage => _errorMessage;

  /// Number of reminders currently scheduled by the last successful refresh.
  int get scheduledCount => _scheduledCount;

  /// Local date/time of the next scheduled reminder after a successful refresh.
  DateTime? get nextDeliveryLocal => _nextDeliveryLocal;

  /// Loads the saved preference and, only when enabled, refreshes the schedule.
  ///
  /// Call off the startup critical path (for example after the first frame).
  Future<void> start() {
    return _serialize(() async {
      if (_started) return;
      _started = true;
      await _loadSettings();
      if (_enabled) {
        await _refreshInternal();
      }
    });
  }

  /// Re-schedules the next 60 days when enabled (app resume/launch refresh).
  ///
  /// When disabled this loads the preference if needed and returns without
  /// touching the platform.
  Future<void> refresh() {
    return _serialize(() async {
      if (!_loaded) {
        await _loadSettings();
      }
      if (!_enabled) return;
      await _refreshInternal();
    });
  }

  /// Applies the opt-in preference immediately.
  ///
  /// Turning on requests permission only now. A denial leaves the preference
  /// off and reports [DailyWisdomNotificationStatus.permissionDenied]. Turning
  /// off cancels our scheduled notifications; if cancellation fails the
  /// reminder stays on with an error so it is never silently disabled with
  /// stale reminders still pending.
  Future<void> setEnabled(bool enabled) {
    return _serialize(() async {
      if (!_loaded) {
        await _loadSettings();
      }
      if (enabled == _enabled) return;
      if (enabled) {
        await _enable();
      } else {
        await _disable();
      }
    });
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await _store.load();
      _enabled = settings.enabled;
      _errorMessage = null;
    } catch (_) {
      _enabled = false;
      _scheduledCount = 0;
      _nextDeliveryLocal = null;
      _status = DailyWisdomNotificationStatus.error;
      _errorMessage = loadErrorMessage;
      // The saved preference is unreadable; remove any stale local schedule
      // so the UI's "off" state cannot coexist with hidden reminders.
      try {
        await _scheduler.cancelAll();
      } catch (_) {
        // Cancellation is best-effort; the error state still warns the user.
      }
    }
    _loaded = true;
    _notify();
  }

  Future<void> _enable() async {
    _busy = true;
    _status = DailyWisdomNotificationStatus.loading;
    _errorMessage = null;
    _notify();

    var granted = false;
    try {
      await _scheduler.initialize();
      granted = await _scheduler.requestPermission();
    } catch (_) {
      _busy = false;
      _enabled = false;
      _scheduledCount = 0;
      _nextDeliveryLocal = null;
      _status = DailyWisdomNotificationStatus.error;
      _errorMessage = enableErrorMessage;
      _notify();
      return;
    }

    if (!granted) {
      _busy = false;
      _enabled = false;
      _scheduledCount = 0;
      _nextDeliveryLocal = null;
      _status = DailyWisdomNotificationStatus.permissionDenied;
      _errorMessage = permissionDeniedMessage;
      await _persist(false);
      _notify();
      return;
    }

    final saved = await _persist(true);
    if (!saved) {
      _busy = false;
      _enabled = false;
      _scheduledCount = 0;
      _nextDeliveryLocal = null;
      _status = DailyWisdomNotificationStatus.error;
      _errorMessage = preferenceErrorMessage;
      _notify();
      return;
    }

    _enabled = true;
    _busy = false;
    _notify();
    await _refreshInternal();
  }

  Future<void> _disable() async {
    _busy = true;
    _status = DailyWisdomNotificationStatus.loading;
    _errorMessage = null;
    _notify();

    // Persist the off choice before cancelling. If the preference cannot be
    // saved, leave the reminder on rather than creating a hidden off state.
    final saved = await _persist(false);
    if (!saved) {
      _busy = false;
      _status = DailyWisdomNotificationStatus.error;
      _errorMessage = preferenceErrorMessage;
      _notify();
      return;
    }

    try {
      await _scheduler.cancelAll();
    } catch (_) {
      // Cancellation failed after the off preference was saved. Try to restore
      // the on preference so the visible state matches the still-live schedule.
      final restored = await _persist(true);
      _busy = false;
      if (restored) {
        _status = DailyWisdomNotificationStatus.error;
        _errorMessage = disableErrorMessage;
      } else {
        _enabled = false;
        _scheduledCount = 0;
        _nextDeliveryLocal = null;
        _status = DailyWisdomNotificationStatus.error;
        _errorMessage = disableErrorMessage;
      }
      _notify();
      return;
    }

    _enabled = false;
    _scheduledCount = 0;
    _nextDeliveryLocal = null;
    _status = DailyWisdomNotificationStatus.idle;
    _errorMessage = null;
    _busy = false;
    _notify();
  }

  Future<void> _refreshInternal() async {
    _busy = true;
    _status = DailyWisdomNotificationStatus.loading;
    _errorMessage = null;
    _notify();

    try {
      final allowed = await _scheduler.notificationsEnabled();
      if (!allowed) {
        _scheduledCount = 0;
        _nextDeliveryLocal = null;
        _status = DailyWisdomNotificationStatus.permissionDenied;
        _errorMessage = notificationsBlockedMessage;
        return;
      }
      await _scheduler.initialize();
      await _scheduleAll();
    } catch (_) {
      // Clean up any partial schedule left by a mid-way failure. If cleanup
      // also fails, the error state remains honest about the failure.
      try {
        await _scheduler.cancelAll();
      } catch (_) {
        // Best effort only.
      }
      _scheduledCount = 0;
      _nextDeliveryLocal = null;
      _status = DailyWisdomNotificationStatus.error;
      _errorMessage = schedulingErrorMessage;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> _scheduleAll() async {
    final timeZoneId = await _timeZoneProvider.localTimeZoneId();
    _ensureTimeZoneDatabase();
    final location = _resolveLocation(timeZoneId);
    final nowLocal = tz.TZDateTime.from(_nowUtc().toUtc(), location);
    final quotes = await _loadQuotes();
    final plannedDays = planDailyWisdomSchedule(
      nowLocal: nowLocal,
      quoteCount: quotes.length,
      horizonDays: _horizonDays,
    );

    final notifications = <DailyWisdomScheduledNotification>[];
    for (final day in plannedDays) {
      final quote = day.quoteIndex == null ? null : quotes[day.quoteIndex!];
      final content = buildDailyWisdomNotificationContent(quote: quote);
      notifications.add(
        DailyWisdomScheduledNotification(
          id: day.notificationId,
          scheduledDate: tz.TZDateTime(
            location,
            day.date.year,
            day.date.month,
            day.date.day,
            kDailyWisdomHour,
            kDailyWisdomMinute,
          ),
          title: content.title,
          body: content.body,
        ),
      );
    }

    // Clear our previous schedule before writing the refreshed window. The app
    // creates no other notifications, so cancel-all is the narrowest reliable
    // way to remove stale days as the 60-day window moves forward.
    await _scheduler.cancelAll();
    for (final notification in notifications) {
      await _scheduler.schedule(notification);
    }

    _scheduledCount = notifications.length;
    _nextDeliveryLocal = notifications.isEmpty
        ? null
        : notifications.first.scheduledDate;
    _status = DailyWisdomNotificationStatus.scheduled;
    _errorMessage = null;
  }

  Future<List<QuoteCard>> _loadQuotes() async {
    try {
      final cards = await _quoteRepository.watchQuotes(locale: _locale).first;
      return List<QuoteCard>.of(cards);
    } catch (_) {
      // Any local read failure falls back to the generic local reminder
      // rather than inventing quote content or blocking scheduling.
      return const <QuoteCard>[];
    }
  }

  Future<bool> _persist(bool enabled) async {
    try {
      await _store.save(DailyWisdomNotificationSettings(enabled: enabled));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Resolves an IANA or fixed-offset timezone identifier.
  ///
  /// `flutter_timezone` normally returns an IANA identifier, but Android's
  /// `ZoneId.systemDefault().id` can also be a fixed-offset token such as
  /// `GMT+08:00` that is not in the timezone database. Those are represented
  /// as a constant-offset [tz.Location] so local 08:00 still schedules.
  tz.Location _resolveLocation(String id) {
    try {
      return tz.getLocation(id);
    } catch (_) {
      final match = RegExp(
        r'^(?:GMT|UTC)([+-])(\d{1,2})(?::(\d{2}))?$',
      ).firstMatch(id.trim());
      if (match == null) rethrow;
      final sign = match.group(1) == '-' ? -1 : 1;
      final hours = int.parse(match.group(2)!);
      final minutes = match.group(3) == null ? 0 : int.parse(match.group(3)!);
      final totalMinutes = sign * (hours * 60 + minutes);
      return tz.Location(id, const [tz.minTime], const [0], [
        tz.TimeZone(
          Duration(minutes: totalMinutes),
          isDst: false,
          abbreviation: id,
        ),
      ]);
    }
  }

  void _ensureTimeZoneDatabase() {
    if (_timeZoneDatabaseInitialized) return;
    timezone_data.initializeTimeZones();
    _timeZoneDatabaseInitialized = true;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

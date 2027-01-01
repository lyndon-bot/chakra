/// Local daily-wisdom reminder preferences (F-022).
///
/// The reminder is off by default. Only the opt-in flag is persisted; the
/// delivery time is the approved fixed 08:00 device local time with inexact
/// scheduling. The store is a small injectable abstraction over
/// `shared_preferences` so unit and widget tests never touch platform channels.
library;

import 'package:shared_preferences/shared_preferences.dart';

/// Immutable daily-wisdom reminder preference values.
final class DailyWisdomNotificationSettings {
  /// Creates reminder preferences (off by default).
  const DailyWisdomNotificationSettings({this.enabled = false});

  /// Whether the opt-in daily reflection reminder is enabled.
  final bool enabled;

  /// Returns a copy with the requested values replaced.
  DailyWisdomNotificationSettings copyWith({bool? enabled}) {
    return DailyWisdomNotificationSettings(enabled: enabled ?? this.enabled);
  }
}

/// Persistence contract for [DailyWisdomNotificationSettings].
abstract interface class DailyWisdomNotificationSettingsStore {
  /// Loads the saved preference, defaulting to off when missing.
  Future<DailyWisdomNotificationSettings> load();

  /// Persists the complete preference snapshot.
  Future<void> save(DailyWisdomNotificationSettings settings);
}

/// `shared_preferences`-backed reminder preference store for production.
final class SharedPreferencesDailyWisdomNotificationSettingsStore
    implements DailyWisdomNotificationSettingsStore {
  /// Creates the production store.
  const SharedPreferencesDailyWisdomNotificationSettingsStore();

  /// Preference key for the opt-in reminder toggle.
  static const String enabledKey = 'zen_daily_wisdom_notifications_enabled';

  @override
  Future<DailyWisdomNotificationSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return DailyWisdomNotificationSettings(
      enabled: preferences.getBool(enabledKey) ?? false,
    );
  }

  @override
  Future<void> save(DailyWisdomNotificationSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(enabledKey, settings.enabled);
    if (!saved) {
      throw StateError('The daily-wisdom preference could not be saved.');
    }
  }
}

/// In-memory store used by tests and non-persistent test app harnesses.
final class InMemoryDailyWisdomNotificationSettingsStore
    implements DailyWisdomNotificationSettingsStore {
  /// Creates an in-memory store, optionally seeded with [settings].
  InMemoryDailyWisdomNotificationSettingsStore([
    this.settings = const DailyWisdomNotificationSettings(),
  ]);

  /// Current persisted snapshot.
  DailyWisdomNotificationSettings settings;

  /// Number of [load] calls, for assertions.
  int loadCount = 0;

  /// Number of [save] calls, for persistence assertions.
  int saveCount = 0;

  @override
  Future<DailyWisdomNotificationSettings> load() async {
    loadCount++;
    return settings;
  }

  @override
  Future<void> save(DailyWisdomNotificationSettings settings) async {
    this.settings = settings;
    saveCount++;
  }
}

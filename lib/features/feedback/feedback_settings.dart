/// Local feedback preferences for F-020 haptics and system sounds.
///
/// Haptics are on by default and system sounds are off by default. The store
/// is a small injectable abstraction over `shared_preferences` so widget and
/// unit tests can use deterministic in-memory settings without touching the
/// platform channel.
library;

import 'package:shared_preferences/shared_preferences.dart';

/// Immutable feedback preference values.
final class FeedbackSettings {
  /// Creates feedback preferences.
  const FeedbackSettings({
    this.hapticsEnabled = true,
    this.soundsEnabled = false,
  });

  /// Whether save/rest-confirmation haptics are enabled.
  final bool hapticsEnabled;

  /// Whether system click/alert sounds are enabled.
  final bool soundsEnabled;

  /// Returns a copy with the requested values replaced.
  FeedbackSettings copyWith({bool? hapticsEnabled, bool? soundsEnabled}) {
    return FeedbackSettings(
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundsEnabled: soundsEnabled ?? this.soundsEnabled,
    );
  }
}

/// Persistence contract for [FeedbackSettings].
abstract interface class FeedbackSettingsStore {
  /// Loads the saved settings, falling back to the defaults per missing key.
  Future<FeedbackSettings> load();

  /// Persists the complete settings snapshot.
  Future<void> save(FeedbackSettings settings);
}

/// `shared_preferences`-backed settings store for production.
final class SharedPreferencesFeedbackSettingsStore
    implements FeedbackSettingsStore {
  /// Creates the production store.
  const SharedPreferencesFeedbackSettingsStore();

  /// Preference key for the haptics toggle.
  static const String hapticsKey = 'zen_feedback_haptics_enabled';

  /// Preference key for the system-sounds toggle.
  static const String soundsKey = 'zen_feedback_sounds_enabled';

  @override
  Future<FeedbackSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return FeedbackSettings(
      hapticsEnabled: preferences.getBool(hapticsKey) ?? true,
      soundsEnabled: preferences.getBool(soundsKey) ?? false,
    );
  }

  @override
  Future<void> save(FeedbackSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(hapticsKey, settings.hapticsEnabled);
    await preferences.setBool(soundsKey, settings.soundsEnabled);
  }
}

/// In-memory store used by tests and by non-persistent test app harnesses.
final class InMemoryFeedbackSettingsStore implements FeedbackSettingsStore {
  /// Creates an in-memory store, optionally seeded with [settings].
  InMemoryFeedbackSettingsStore([this.settings = const FeedbackSettings()]);

  /// Current persisted snapshot.
  FeedbackSettings settings;

  /// Number of [save] calls, for persistence assertions.
  int saveCount = 0;

  @override
  Future<FeedbackSettings> load() async => settings;

  @override
  Future<void> save(FeedbackSettings settings) async {
    this.settings = settings;
    saveCount++;
  }
}

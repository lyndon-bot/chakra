/// Central injectable haptic and system-sound feedback service (F-020).
///
/// All app haptics and system sounds go through this service. Widgets never
/// call `HapticFeedback` or `SystemSound` directly. The platform adapter uses
/// Flutter's standard `HapticFeedback`/`SystemSound`, which follow the device
/// OS silent/vibrate and haptic settings; platform-channel failures are
/// swallowed so feedback can never break a save flow.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../theme/zen_sound_scope.dart';
import 'feedback_settings.dart';

/// Visual feedback cues emitted by [FeedbackService] to the root overlay.
enum FeedbackEvent {
  /// An explicit in-app save was recorded successfully.
  logged,
}

/// Platform calls used by [FeedbackService]; injectable for tests.
abstract interface class FeedbackPlatform {
  /// Short, light confirmation haptic.
  Future<void> lightHaptic();

  /// Stronger cue for rest completion.
  Future<void> mediumHaptic();

  /// Subtle selection/segmented-control haptic.
  Future<void> selectionHaptic();

  /// System click sound for explicit save confirmation.
  Future<void> clickSound();

  /// System alert sound for rest completion.
  Future<void> alertSound();
}

/// Production platform adapter using Flutter's OS-mediated feedback APIs.
final class SystemFeedbackPlatform implements FeedbackPlatform {
  /// Creates the system adapter.
  const SystemFeedbackPlatform();

  @override
  Future<void> lightHaptic() => HapticFeedback.lightImpact();

  @override
  Future<void> mediumHaptic() => HapticFeedback.mediumImpact();

  @override
  Future<void> selectionHaptic() => HapticFeedback.selectionClick();

  @override
  Future<void> clickSound() => SystemSound.play(SystemSoundType.click);

  @override
  Future<void> alertSound() => SystemSound.play(SystemSoundType.alert);
}

/// No-op platform adapter for tests and silent hosts.
///
/// This also mirrors the OS-silent case: the service emits its visual event
/// and no platform feedback is attempted.
final class NoopFeedbackPlatform implements FeedbackPlatform {
  /// Creates the no-op adapter.
  const NoopFeedbackPlatform();

  @override
  Future<void> lightHaptic() async {}

  @override
  Future<void> mediumHaptic() async {}

  @override
  Future<void> selectionHaptic() async {}

  @override
  Future<void> clickSound() async {}

  @override
  Future<void> alertSound() async {}
}

/// App-wide feedback coordinator with persisted user preferences.
class FeedbackService extends ChangeNotifier {
  /// Creates the service with optional injectable storage/platform adapters.
  FeedbackService({FeedbackSettingsStore? store, FeedbackPlatform? platform})
    : _store = store ?? const SharedPreferencesFeedbackSettingsStore(),
      _platform = platform ?? const SystemFeedbackPlatform();

  final FeedbackSettingsStore _store;
  final FeedbackPlatform _platform;
  ZenSoundHandler? _interactionSounds;
  final StreamController<FeedbackEvent> _events =
      StreamController<FeedbackEvent>.broadcast();

  FeedbackSettings _settings = const FeedbackSettings();
  bool _loaded = false;

  /// Whether [load] has completed (or failed with defaults).
  bool get isLoaded => _loaded;

  /// Whether haptic feedback is currently enabled.
  bool get hapticsEnabled => _settings.hapticsEnabled;

  /// Whether system sounds are currently enabled.
  bool get soundsEnabled => _settings.soundsEnabled;

  /// Current preference snapshot.
  FeedbackSettings get settings => _settings;

  /// Attaches the T6 interaction-sound handler for save-confirmation sounds.
  ///
  /// When set, `confirmLogged` plays the bundle's `data_add` sound instead of
  /// the OS click sound, avoiding a double cue. Tests and hosts without a
  /// handler keep the original system-sound behavior.
  void attachInteractionSounds(ZenSoundHandler? handler) {
    _interactionSounds = handler;
  }

  /// Visual cues consumed by the root overlay.
  ///
  /// The stream is broadcast and never replays on rebuilds or navigation.
  Stream<FeedbackEvent> get events => _events.stream;

  /// Loads persisted preferences; missing/failed loads keep safe defaults.
  Future<void> load() async {
    try {
      _settings = await _store.load();
    } catch (_) {
      _settings = const FeedbackSettings();
    }
    _loaded = true;
    notifyListeners();
  }

  /// Applies and persists the haptics preference immediately.
  Future<void> setHapticsEnabled(bool enabled) async {
    if (_settings.hapticsEnabled == enabled) return;
    _settings = _settings.copyWith(hapticsEnabled: enabled);
    notifyListeners();
    await _persist();
  }

  /// Applies and persists the system-sounds preference immediately.
  Future<void> setSoundsEnabled(bool enabled) async {
    if (_settings.soundsEnabled == enabled) return;
    _settings = _settings.copyWith(soundsEnabled: enabled);
    notifyListeners();
    await _persist();
  }

  /// Explicit save/action confirmation: optional light haptic + click sound
  /// and the finite visual "Logged" cue.
  void confirmLogged() {
    if (_settings.hapticsEnabled) {
      unawaited(_safely(_platform.lightHaptic));
    }
    if (_settings.soundsEnabled) {
      final interactionSounds = _interactionSounds;
      if (interactionSounds != null) {
        interactionSounds.playEvent(ZenSoundEvent.dataAdd);
      } else {
        unawaited(_safely(_platform.clickSound));
      }
    }
    _emit(FeedbackEvent.logged);
  }

  /// Rest-completion cue used by Gym Mode.
  void restComplete() {
    if (_settings.hapticsEnabled) {
      unawaited(_safely(_platform.mediumHaptic));
    }
    if (_settings.soundsEnabled) {
      unawaited(_safely(_platform.alertSound));
    }
  }

  /// Optional subtle selection cue for explicit segmented-control changes.
  ///
  /// Passive navigation, scrolling, and typing never call this.
  void selectionChanged() {
    if (!_settings.hapticsEnabled) return;
    unawaited(_safely(_platform.selectionHaptic));
  }

  Future<void> _persist() async {
    try {
      await _store.save(_settings);
    } catch (_) {
      // Keep the immediate in-memory choice; a later save can retry.
    }
  }

  Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Feedback is best-effort and never blocks a save or navigation.
    }
  }

  void _emit(FeedbackEvent event) {
    if (_events.isClosed) return;
    _events.add(event);
  }

  @override
  void dispose() {
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
    super.dispose();
  }
}

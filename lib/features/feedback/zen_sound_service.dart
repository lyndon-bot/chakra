/// T6 offline interaction-sound service.
///
/// Implements the event map, gains, rate limits, loop rule, and silent-mode /
/// media-volume gates from `assets/sound/manifest.json`. All sounds are local
/// assets; no network or third-party audio is involved.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../theme/zen_sound_scope.dart';
import 'feedback_service.dart';

/// One synthesized sound and its manifest playback contract.
final class ZenSoundSpec {
  /// Creates a sound spec.
  const ZenSoundSpec({
    required this.file,
    required this.gain,
    required this.maxPerSecond,
    this.loop = false,
  });

  /// Asset file name under `assets/sound/`.
  final String file;

  /// Manifest gain before reduced-motion capping.
  final double gain;

  /// Sliding one-second playback cap.
  final int maxPerSecond;

  /// Whether playback loops (the loading pad only).
  final bool loop;
}

/// Sound specs mirrored from the manifest (`test/sound_library_test.dart`
/// keeps these aligned with the packaged JSON).
const ZenSoundSpec zenTapSound = ZenSoundSpec(
  file: 'tap_soft.wav',
  gain: 0.8,
  maxPerSecond: 6,
);
const ZenSoundSpec zenToggleOnSound = ZenSoundSpec(
  file: 'toggle_on.wav',
  gain: 0.7,
  maxPerSecond: 4,
);
const ZenSoundSpec zenToggleOffSound = ZenSoundSpec(
  file: 'toggle_off.wav',
  gain: 0.7,
  maxPerSecond: 4,
);
const ZenSoundSpec zenTabSwipeSound = ZenSoundSpec(
  file: 'tab_swipe.wav',
  gain: 0.55,
  maxPerSecond: 2,
);
const ZenSoundSpec zenCardOpenSound = ZenSoundSpec(
  file: 'card_open.wav',
  gain: 0.55,
  maxPerSecond: 3,
);
const ZenSoundSpec zenDataAddSound = ZenSoundSpec(
  file: 'data_add.wav',
  gain: 0.75,
  maxPerSecond: 1,
);
const ZenSoundSpec zenChakraRewardSound = ZenSoundSpec(
  file: 'chakra_reward.wav',
  gain: 0.8,
  maxPerSecond: 1,
);
const ZenSoundSpec zenLoadingPadSound = ZenSoundSpec(
  file: 'loading_pad.wav',
  gain: 0.35,
  maxPerSecond: 0,
  loop: true,
);
const ZenSoundSpec zenErrorSoftSound = ZenSoundSpec(
  file: 'error_soft.wav',
  gain: 0.6,
  maxPerSecond: 2,
);

/// Platform playback seam, injectable for tests.
abstract interface class ZenSoundPlatform {
  /// Whether the device currently allows audible feedback (not silent mode and
  /// media volume above zero).
  Future<bool> canPlay();

  /// Plays one short asset at [gain] (relative media-stream gain).
  Future<void> play(String asset, {required double gain});

  /// Starts (or replaces) the single loopable asset at [gain].
  Future<void> startLoop(String asset, {required double gain});

  /// Stops any active loop.
  Future<void> stopLoop();

  /// Releases platform resources.
  Future<void> dispose();
}

/// Platform adapter for the local Android SoundPool channel.
final class ChannelZenSoundPlatform implements ZenSoundPlatform {
  /// Creates the channel adapter.
  const ChannelZenSoundPlatform();

  static const MethodChannel _channel = MethodChannel(
    'zen_monkey/interaction_sound',
  );

  @override
  Future<bool> canPlay() async {
    try {
      return await _channel.invokeMethod<bool>('canPlay') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> play(String asset, {required double gain}) async {
    try {
      await _channel.invokeMethod<void>('play', <String, Object>{
        'name': asset,
        'gain': gain,
      });
    } catch (_) {
      // Audio is best-effort and must never break a UI action.
    }
  }

  @override
  Future<void> startLoop(String asset, {required double gain}) async {
    try {
      await _channel.invokeMethod<void>('startLoop', <String, Object>{
        'name': asset,
        'gain': gain,
      });
    } catch (_) {
      // Best-effort.
    }
  }

  @override
  Future<void> stopLoop() async {
    try {
      await _channel.invokeMethod<void>('stopLoop');
    } catch (_) {
      // Best-effort.
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _channel.invokeMethod<void>('dispose');
    } catch (_) {
      // Best-effort.
    }
  }
}

/// Silent adapter for tests and non-audio hosts.
final class NoopZenSoundPlatform implements ZenSoundPlatform {
  /// Creates a no-op adapter.
  const NoopZenSoundPlatform();

  @override
  Future<bool> canPlay() async => false;

  @override
  Future<void> play(String asset, {required double gain}) async {}

  @override
  Future<void> startLoop(String asset, {required double gain}) async {}

  @override
  Future<void> stopLoop() async {}

  @override
  Future<void> dispose() async {}
}

/// App-wide interaction-sound coordinator.
class ZenSoundService implements ZenSoundHandler {
  /// Creates the service.
  ZenSoundService({
    required FeedbackService feedback,
    required ZenSoundPlatform platform,
    DateTime Function()? clock,
  }) : _feedback = feedback,
       _platform = platform,
       _clock = clock ?? DateTime.now {
    _feedback.addListener(_onFeedbackChanged);
  }

  final FeedbackService _feedback;
  final ZenSoundPlatform _platform;
  final DateTime Function() _clock;
  final Map<String, List<DateTime>> _playTimes = {};
  bool _disposed = false;
  bool _loadingAllowed = false;
  bool _loadingWanted = false;
  bool _loadingReduceMotion = false;
  bool _loopPlaying = false;
  bool _loopStarting = false;

  bool get _soundsEnabled => !_disposed && _feedback.soundsEnabled;

  /// Emits a semantic sound event according to the manifest.
  @override
  void playEvent(ZenSoundEvent event, {bool reduceMotion = false}) {
    if (!_soundsEnabled) return;
    final spec = switch (event) {
      ZenSoundEvent.buttonPress => zenTapSound,
      ZenSoundEvent.toggleEnable => zenToggleOnSound,
      ZenSoundEvent.toggleDisable => zenToggleOffSound,
      ZenSoundEvent.tabSwitch => zenTabSwipeSound,
      ZenSoundEvent.cardExpand => zenCardOpenSound,
      ZenSoundEvent.dataAdd => zenDataAddSound,
      ZenSoundEvent.chakraReward => zenChakraRewardSound,
      ZenSoundEvent.errorSoft => zenErrorSoftSound,
    };
    if (!_allowPlayback(spec)) return;
    final effectiveReduceMotion =
        reduceMotion ||
        ui.PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
    final gain = effectiveReduceMotion ? math.min(spec.gain, 0.5) : spec.gain;
    unawaited(_playOneShot(spec, gain));
  }

  Future<void> _playOneShot(ZenSoundSpec spec, double gain) async {
    try {
      if (!_soundsEnabled) return;
      if (!await _platform.canPlay()) return;
      if (!_soundsEnabled) return;
      await _platform.play(spec.file, gain: gain);
    } catch (_) {
      // Best-effort.
    }
  }

  bool _allowPlayback(ZenSoundSpec spec) {
    final now = _clock();
    final windowStart = now.subtract(const Duration(seconds: 1));
    final entries = _playTimes.putIfAbsent(spec.file, () => []);
    entries.removeWhere((time) => !time.isAfter(windowStart));
    if (entries.length >= spec.maxPerSecond) return false;
    entries.add(now);
    return true;
  }

  @override
  void setLoadingLoopVisible(bool visible, {bool reduceMotion = false}) {
    _loadingWanted = visible;
    _loadingReduceMotion = reduceMotion;
    _onLoadingStateChanged();
  }

  @override
  void markLaunched() {
    _loadingAllowed = true;
    _onLoadingStateChanged();
  }

  bool get _shouldPlayLoadingPad =>
      _soundsEnabled &&
      _loadingAllowed &&
      _loadingWanted &&
      !_loadingReduceMotion;

  void _onFeedbackChanged() {
    _onLoadingStateChanged();
  }

  void _onLoadingStateChanged() {
    if (_disposed) return;
    if (_shouldPlayLoadingPad) {
      unawaited(_startLoadingPad());
    } else {
      unawaited(_stopLoadingPad());
    }
  }

  Future<void> _startLoadingPad() async {
    if (_loopPlaying || _loopStarting) return;
    _loopStarting = true;
    try {
      if (!_shouldPlayLoadingPad) return;
      if (!await _platform.canPlay()) return;
      if (!_shouldPlayLoadingPad) return;
      await _platform.startLoop(
        zenLoadingPadSound.file,
        gain: zenLoadingPadSound.gain,
      );
      _loopPlaying = true;
    } catch (_) {
      // Best-effort.
    } finally {
      _loopStarting = false;
    }
  }

  Future<void> _stopLoadingPad() async {
    if (!_loopPlaying) return;
    _loopPlaying = false;
    try {
      await _platform.stopLoop();
    } catch (_) {
      // Best-effort.
    }
  }

  /// Releases listeners and any active loop.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _feedback.removeListener(_onFeedbackChanged);
    await _stopLoadingPad();
    await _platform.dispose();
  }
}

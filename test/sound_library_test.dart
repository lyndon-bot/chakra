import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/features/feedback/zen_sound_service.dart';
import 'package:zen_monkey/theme/zen_buttons.dart';
import 'package:zen_monkey/theme/zen_sound_scope.dart';

class _PlayCall {
  const _PlayCall(this.asset, this.gain);
  final String asset;
  final double gain;
}

class _RecordingSoundPlatform implements ZenSoundPlatform {
  bool audible = true;
  final plays = <_PlayCall>[];
  final starts = <_PlayCall>[];
  final calls = <String>[];
  int loopStops = 0;

  @override
  Future<bool> canPlay() async {
    calls.add('canPlay');
    return audible;
  }

  @override
  Future<void> play(String asset, {required double gain}) async {
    calls.add('play:$asset');
    plays.add(_PlayCall(asset, gain));
  }

  @override
  Future<void> startLoop(String asset, {required double gain}) async {
    calls.add('startLoop:$asset');
    starts.add(_PlayCall(asset, gain));
  }

  @override
  Future<void> stopLoop() async {
    calls.add('stopLoop');
    loopStops++;
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
  }
}

class _RecordingFeedbackPlatform implements FeedbackPlatform {
  final calls = <String>[];

  @override
  Future<void> lightHaptic() async => calls.add('haptic');

  @override
  Future<void> mediumHaptic() async => calls.add('medium');

  @override
  Future<void> selectionHaptic() async => calls.add('selection');

  @override
  Future<void> clickSound() async => calls.add('click');

  @override
  Future<void> alertSound() async => calls.add('alert');
}

class _RecordingSoundHandler implements ZenSoundHandler {
  final events = <ZenSoundEvent>[];
  final loopVisibility = <bool>[];
  bool launched = false;

  @override
  void playEvent(ZenSoundEvent event, {bool reduceMotion = false}) {
    events.add(event);
  }

  @override
  void setLoadingLoopVisible(bool visible, {bool reduceMotion = false}) {
    loopVisibility.add(visible);
  }

  @override
  void markLaunched() {
    launched = true;
  }
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Future<FeedbackService> _enabledFeedback({FeedbackPlatform? platform}) async {
  final feedback = FeedbackService(
    store: InMemoryFeedbackSettingsStore(
      const FeedbackSettings(hapticsEnabled: false, soundsEnabled: true),
    ),
    platform: platform ?? const NoopFeedbackPlatform(),
  );
  await feedback.load();
  return feedback;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestWidgetsFlutterBinding
            .instance
            .platformDispatcher
            .accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
  });
  tearDown(
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .clearAccessibilityFeaturesTestValue,
  );

  test('all nine synthesized sounds and manifest rules are packaged', () {
    final manifest =
        jsonDecode(File('assets/sound/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(manifest['library'], 'zen-monkey-interaction-sounds');
    expect(manifest['offline'], isTrue);
    final sounds = manifest['sounds'] as Map<String, dynamic>;
    expect(sounds, hasLength(9));
    for (final entry in sounds.entries) {
      final file = File('assets/sound/${entry.key}');
      final artFile = File('art/renders/sound/${entry.key}');
      expect(file.existsSync(), isTrue, reason: file.path);
      expect(file.readAsBytesSync(), artFile.readAsBytesSync());
      final bytes = entry.value as Map<String, dynamic>;
      expect(bytes['bytes'], file.lengthSync());
      expect(bytes['sample_rate'], 22050);
      expect(bytes['channels'], 1);
      expect(bytes['format'], 'pcm_s16le');
    }
    expect(
      File('assets/sound/manifest.json').readAsBytesSync(),
      File('art/renders/sound/manifest.json').readAsBytesSync(),
    );

    final eventMap = manifest['event_map'] as Map<String, dynamic>;
    final rules = manifest['playback_rules'] as Map<String, dynamic>;
    expect(rules['respect_silent_mode'], isTrue);
    expect(rules['respect_media_volume'], isTrue);
    expect(rules['never_autoplay_on_launch'], isTrue);
    expect(eventMap['tap_soft.wav']['gain'], zenTapSound.gain);
    expect(
      eventMap['tap_soft.wav']['max_per_second'],
      zenTapSound.maxPerSecond,
    );
    expect(eventMap['toggle_on.wav']['gain'], zenToggleOnSound.gain);
    expect(eventMap['toggle_off.wav']['gain'], zenToggleOffSound.gain);
    expect(eventMap['tab_swipe.wav']['gain'], zenTabSwipeSound.gain);
    expect(eventMap['card_open.wav']['gain'], zenCardOpenSound.gain);
    expect(eventMap['data_add.wav']['gain'], zenDataAddSound.gain);
    expect(eventMap['chakra_reward.wav']['gain'], zenChakraRewardSound.gain);
    expect(eventMap['loading_pad.wav']['gain'], zenLoadingPadSound.gain);
    expect(eventMap['error_soft.wav']['gain'], zenErrorSoftSound.gain);
    expect(eventMap['loading_pad.wav']['loop'], isTrue);
  });

  test('sounds remain silent until the user enables them', () async {
    final feedback = FeedbackService(store: InMemoryFeedbackSettingsStore());
    addTearDown(feedback.dispose);
    await feedback.load();
    final platform = _RecordingSoundPlatform();
    final service = ZenSoundService(feedback: feedback, platform: platform);
    addTearDown(service.dispose);

    service.playEvent(ZenSoundEvent.buttonPress);
    await _flush();
    expect(platform.calls, isEmpty);
  });

  test('event map plays each bundled file at its manifest gain', () async {
    final feedback = await _enabledFeedback();
    addTearDown(feedback.dispose);
    final platform = _RecordingSoundPlatform();
    var now = DateTime.utc(2026, 1, 1);
    final service = ZenSoundService(
      feedback: feedback,
      platform: platform,
      clock: () => now,
    );
    addTearDown(service.dispose);

    const events = [
      ZenSoundEvent.buttonPress,
      ZenSoundEvent.toggleEnable,
      ZenSoundEvent.toggleDisable,
      ZenSoundEvent.tabSwitch,
      ZenSoundEvent.cardExpand,
      ZenSoundEvent.dataAdd,
      ZenSoundEvent.chakraReward,
      ZenSoundEvent.errorSoft,
    ];
    for (final event in events) {
      service.playEvent(event);
      await _flush();
      now = now.add(const Duration(seconds: 2));
    }

    expect(platform.plays.map((call) => call.asset), [
      'tap_soft.wav',
      'toggle_on.wav',
      'toggle_off.wav',
      'tab_swipe.wav',
      'card_open.wav',
      'data_add.wav',
      'chakra_reward.wav',
      'error_soft.wav',
    ]);
    expect(platform.plays.map((call) => call.gain), [
      0.8,
      0.7,
      0.7,
      0.55,
      0.55,
      0.75,
      0.8,
      0.6,
    ]);
  });

  test('rate limits drop excess events within one second', () async {
    final feedback = await _enabledFeedback();
    addTearDown(feedback.dispose);
    final platform = _RecordingSoundPlatform();
    var now = DateTime.utc(2026, 1, 1);
    final service = ZenSoundService(
      feedback: feedback,
      platform: platform,
      clock: () => now,
    );
    addTearDown(service.dispose);

    for (var i = 0; i < 4; i++) {
      service.playEvent(ZenSoundEvent.tabSwitch);
    }
    await _flush();
    expect(
      platform.plays.where((call) => call.asset == 'tab_swipe.wav'),
      hasLength(2),
    );

    now = now.add(const Duration(seconds: 2));
    service.playEvent(ZenSoundEvent.tabSwitch);
    await _flush();
    expect(
      platform.plays.where((call) => call.asset == 'tab_swipe.wav'),
      hasLength(3),
    );
  });

  test('reduced motion caps gain and disables the loading pad', () async {
    final feedback = await _enabledFeedback();
    addTearDown(feedback.dispose);
    final platform = _RecordingSoundPlatform();
    final service = ZenSoundService(feedback: feedback, platform: platform);
    addTearDown(service.dispose);

    service.playEvent(ZenSoundEvent.buttonPress, reduceMotion: true);
    await _flush();
    expect(platform.plays.single.gain, 0.5);

    service.markLaunched();
    service.setLoadingLoopVisible(true, reduceMotion: true);
    await _flush();
    expect(platform.starts, isEmpty);
  });

  test('silent mode / zero media volume suppresses playback', () async {
    final feedback = await _enabledFeedback();
    addTearDown(feedback.dispose);
    final platform = _RecordingSoundPlatform()..audible = false;
    final service = ZenSoundService(feedback: feedback, platform: platform);
    addTearDown(service.dispose);

    service.playEvent(ZenSoundEvent.buttonPress);
    await _flush();
    expect(platform.calls, contains('canPlay'));
    expect(platform.plays, isEmpty);
  });

  test(
    'loading pad waits for launch, then follows loading visibility',
    () async {
      final feedback = await _enabledFeedback();
      addTearDown(feedback.dispose);
      final platform = _RecordingSoundPlatform();
      final service = ZenSoundService(feedback: feedback, platform: platform);
      addTearDown(service.dispose);

      service.setLoadingLoopVisible(true);
      await _flush();
      expect(platform.starts, isEmpty, reason: 'never autoplay on launch');

      service.markLaunched();
      await _flush();
      expect(platform.starts, hasLength(1));
      expect(platform.starts.single.asset, 'loading_pad.wav');
      expect(platform.starts.single.gain, 0.35);

      service.setLoadingLoopVisible(false);
      await _flush();
      expect(platform.loopStops, greaterThanOrEqualTo(1));

      service.setLoadingLoopVisible(true);
      await _flush();
      final startsBeforeDisable = platform.starts.length;
      await feedback.setSoundsEnabled(false);
      await _flush();
      expect(platform.starts.length, startsBeforeDisable);
      expect(platform.loopStops, greaterThanOrEqualTo(2));
    },
  );

  test(
    'save confirmations use dataAdd instead of the OS click when attached',
    () async {
      final feedback = await _enabledFeedback(
        platform: _RecordingFeedbackPlatform(),
      );
      addTearDown(feedback.dispose);
      final handler = _RecordingSoundHandler();
      feedback.attachInteractionSounds(handler);

      feedback.confirmLogged();
      await _flush();
      expect(handler.events, [ZenSoundEvent.dataAdd]);
      expect((feedback.settings.soundsEnabled), isTrue);
    },
  );

  testWidgets('shared buttons emit buttonPress even under reduced motion', (
    tester,
  ) async {
    final handler = _RecordingSoundHandler();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ZenSoundScope(
            handler: handler,
            child: Scaffold(
              body: Center(
                child: ZenFilledButton(
                  onPressed: () {},
                  child: const Text('Tap'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tap'));
    expect(handler.events, [ZenSoundEvent.buttonPress]);
    expect(handler.launched, isFalse);
  });
}

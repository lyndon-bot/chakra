import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';

final class _RecordingPlatform implements FeedbackPlatform {
  final List<String> calls = [];

  @override
  Future<void> lightHaptic() async => calls.add('light');

  @override
  Future<void> mediumHaptic() async => calls.add('medium');

  @override
  Future<void> selectionHaptic() async => calls.add('selection');

  @override
  Future<void> clickSound() async => calls.add('click');

  @override
  Future<void> alertSound() async => calls.add('alert');
}

final class _ThrowingPlatform implements FeedbackPlatform {
  @override
  Future<void> lightHaptic() async => throw StateError('no haptics');

  @override
  Future<void> mediumHaptic() async => throw StateError('no haptics');

  @override
  Future<void> selectionHaptic() async => throw StateError('no haptics');

  @override
  Future<void> clickSound() async => throw StateError('no sound');

  @override
  Future<void> alertSound() async => throw StateError('no sound');
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('feedback defaults are haptics on and sounds off', () async {
    final store = InMemoryFeedbackSettingsStore();
    final platform = _RecordingPlatform();
    final service = FeedbackService(store: store, platform: platform);

    await service.load();

    expect(service.hapticsEnabled, isTrue);
    expect(service.soundsEnabled, isFalse);
    expect(service.isLoaded, isTrue);
    expect(platform.calls, isEmpty);
  });

  test('settings toggle immediately, notify, and persist', () async {
    final store = InMemoryFeedbackSettingsStore();
    final service = FeedbackService(
      store: store,
      platform: _RecordingPlatform(),
    );
    await service.load();
    var notifications = 0;
    service.addListener(() => notifications++);

    await service.setSoundsEnabled(true);

    expect(service.soundsEnabled, isTrue);
    expect(store.settings.soundsEnabled, isTrue);
    expect(store.saveCount, 1);
    expect(notifications, 1);

    await service.setHapticsEnabled(false);

    expect(service.hapticsEnabled, isFalse);
    expect(store.settings.hapticsEnabled, isFalse);
    expect(store.settings.soundsEnabled, isTrue);
    expect(store.saveCount, 2);
    expect(notifications, 2);
  });

  test('logged confirmation respects haptics and sound settings', () async {
    final platform = _RecordingPlatform();
    final service = FeedbackService(
      store: InMemoryFeedbackSettingsStore(),
      platform: platform,
    );
    await service.load();

    service.confirmLogged();
    await _flush();
    expect(platform.calls, ['light']);

    await service.setSoundsEnabled(true);
    service.confirmLogged();
    await _flush();
    expect(platform.calls, ['light', 'light', 'click']);

    await service.setHapticsEnabled(false);
    service.confirmLogged();
    await _flush();
    expect(platform.calls, ['light', 'light', 'click', 'click']);

    await service.setSoundsEnabled(false);
    service.confirmLogged();
    await _flush();
    expect(platform.calls, ['light', 'light', 'click', 'click']);
  });

  test('disabled feedback still emits the visual logged cue', () async {
    final platform = _RecordingPlatform();
    final service = FeedbackService(
      store: InMemoryFeedbackSettingsStore(
        const FeedbackSettings(hapticsEnabled: false, soundsEnabled: false),
      ),
      platform: platform,
    );
    await service.load();
    final events = <FeedbackEvent>[];
    final subscription = service.events.listen(events.add);

    service.confirmLogged();
    await _flush();

    expect(platform.calls, isEmpty);
    expect(events, [FeedbackEvent.logged]);
    await subscription.cancel();
    service.dispose();
  });

  test(
    'rest completion uses medium haptic and alert only when enabled',
    () async {
      final platform = _RecordingPlatform();
      final service = FeedbackService(
        store: InMemoryFeedbackSettingsStore(),
        platform: platform,
      );
      await service.load();

      service.restComplete();
      await _flush();
      expect(platform.calls, ['medium']);

      await service.setSoundsEnabled(true);
      service.restComplete();
      await _flush();
      expect(platform.calls, ['medium', 'medium', 'alert']);

      await service.setHapticsEnabled(false);
      await service.setSoundsEnabled(false);
      service.restComplete();
      await _flush();
      expect(platform.calls, ['medium', 'medium', 'alert']);
    },
  );

  test('platform failures are swallowed and never block the cue', () async {
    final service = FeedbackService(
      store: InMemoryFeedbackSettingsStore(),
      platform: _ThrowingPlatform(),
    );
    await service.load();
    final events = <FeedbackEvent>[];
    final subscription = service.events.listen(events.add);

    service.confirmLogged();
    await _flush();

    expect(events, [FeedbackEvent.logged]);
    await subscription.cancel();
    service.dispose();
  });

  test('noop platform is silent while the logged cue still fires', () async {
    final service = FeedbackService(
      store: InMemoryFeedbackSettingsStore(
        const FeedbackSettings(hapticsEnabled: true, soundsEnabled: true),
      ),
      platform: const NoopFeedbackPlatform(),
    );
    await service.load();
    final events = <FeedbackEvent>[];
    final subscription = service.events.listen(events.add);

    service.confirmLogged();
    await _flush();

    expect(events, [FeedbackEvent.logged]);
    await subscription.cancel();
    service.dispose();
  });

  test('shared_preferences store persists defaults and changes', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesFeedbackSettingsStore();

    final initial = await store.load();
    expect(initial.hapticsEnabled, isTrue);
    expect(initial.soundsEnabled, isFalse);

    await store.save(
      const FeedbackSettings(hapticsEnabled: false, soundsEnabled: true),
    );
    final reloaded = await store.load();
    expect(reloaded.hapticsEnabled, isFalse);
    expect(reloaded.soundsEnabled, isTrue);
  });

  test('load falls back to defaults when the store fails', () async {
    final service = FeedbackService(
      store: _ThrowingSettingsStore(),
      platform: const NoopFeedbackPlatform(),
    );

    await service.load();

    expect(service.isLoaded, isTrue);
    expect(service.hapticsEnabled, isTrue);
    expect(service.soundsEnabled, isFalse);
  });
}

final class _ThrowingSettingsStore implements FeedbackSettingsStore {
  @override
  Future<FeedbackSettings> load() async => throw StateError('read failed');

  @override
  Future<void> save(FeedbackSettings settings) async =>
      throw StateError('write failed');
}

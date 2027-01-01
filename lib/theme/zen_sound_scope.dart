/// Shared interaction-sound seam for the T6 sound library.
///
/// The root app supplies an optional [ZenSoundHandler] via [ZenSoundScope].
/// Widgets only emit semantic events (tap, tab switch, log confirmation, ...),
/// so standalone widgets/tests without a scope stay silent and the actual
/// audio implementation stays outside the theme layer.
library;

import 'package:flutter/material.dart';

/// Semantic interaction events mapped to the bundled sound library.
enum ZenSoundEvent {
  /// Shared button press (`tap_soft.wav`).
  buttonPress,

  /// A setting/switch is enabled (`toggle_on.wav`).
  toggleEnable,

  /// A setting/switch is disabled (`toggle_off.wav`).
  toggleDisable,

  /// A top-level tab switch (`tab_swipe.wav`).
  tabSwitch,

  /// A card or sheet expands (`card_open.wav`).
  cardExpand,

  /// A workout, meal, water, or sleep log is confirmed (`data_add.wav`).
  dataAdd,

  /// A Zen Coin/chakra reward is granted (`chakra_reward.wav`).
  chakraReward,

  /// A form/save validation error (`error_soft.wav`).
  errorSoft,
}

/// Best-effort interaction-sound implementation.
abstract interface class ZenSoundHandler {
  /// Emits a semantic sound event.
  void playEvent(ZenSoundEvent event, {bool reduceMotion = false});

  /// Reports whether a loading loop is on screen so the loading pad can start
  /// or stop (subject to sounds-enabled, launch-gating, and reduced-motion
  /// rules).
  void setLoadingLoopVisible(bool visible, {bool reduceMotion = false});

  /// Marks the app-open launch as complete so the loading pad may start on a
  /// later loading surface without autoplaying on app open.
  void markLaunched();
}

/// Provides a [ZenSoundHandler] to the widget tree.
class ZenSoundScope extends InheritedWidget {
  /// Creates a sound scope.
  const ZenSoundScope({super.key, required this.handler, required super.child});

  /// Active handler.
  final ZenSoundHandler handler;

  /// Finds the nearest sound handler, if any.
  static ZenSoundHandler? maybeRead(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ZenSoundScope>()?.handler;
  }

  /// Plays [event] using the nearest handler. Standalone widgets without a
  /// scope remain silent; reduced-motion gain caps are applied downstream.
  static void play(BuildContext context, ZenSoundEvent event) {
    final handler = maybeRead(context);
    if (handler == null) return;
    handler.playEvent(
      event,
      reduceMotion: MediaQuery.maybeOf(context)?.disableAnimations ?? false,
    );
  }

  @override
  bool updateShouldNotify(ZenSoundScope oldWidget) =>
      handler != oldWidget.handler;
}

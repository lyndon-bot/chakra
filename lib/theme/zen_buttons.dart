/// Shared Zen button wrappers implementing the T5 press/release motion contract.
///
/// Each wrapper renders the corresponding Material button so existing theme
/// styles, ripples, semantics, and finders are preserved. The caller's key is
/// forwarded to that inner Material button (not the anonymous wrapper) so
/// existing `find.byKey` / `tester.widget<FilledButton>` style tests keep
/// working. Press feedback: 100 ms `easeIn` to 0.97 scale, then 150 ms
/// `easeOut` back to 1.0. Under `MediaQuery.disableAnimations` the scale is
/// held at 1.0 and the button remains fully usable. The standard Material
/// 200 ms ripple/highlight is retained. The flat Zen theme has no resting
/// elevation to reduce, so no invented shadow is added.
library;

// Caller keys are intentionally kept on the inner Material button so existing
// keys/finders target the real button instead of this anonymous wrapper; that
// also means the wrapper has no key to pass to super and uses a stored key
// field initializer.
// ignore_for_file: prefer_initializing_formals, use_key_in_widget_constructors

import 'package:flutter/material.dart';

import 'zen_sound_scope.dart';

const Duration _zenButtonPressDuration = Duration(milliseconds: 100);
const Duration _zenButtonReleaseDuration = Duration(milliseconds: 150);
const double _zenButtonPressedScale = 0.97;
const ValueKey<String> zenButtonPressScaleKey = ValueKey<String>(
  'zen-button-press-scale',
);

/// Filled button with shared press-scale feedback.
class ZenFilledButton extends StatelessWidget {
  /// Creates a filled button.
  const ZenFilledButton({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
    this.statesController,
    required Widget child,
  }) : buttonKey = key,
       child = child,
       icon = null,
       label = null,
       iconAlignment = null,
       _isIcon = false,
       _isTonal = false;

  /// Creates a filled button from an icon and label.
  const ZenFilledButton.icon({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
    this.statesController,
    this.icon,
    required Widget label,
    this.iconAlignment,
  }) : buttonKey = key,
       child = null,
       label = label,
       _isIcon = true,
       _isTonal = false;

  /// Creates a tonal filled button.
  const ZenFilledButton.tonal({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
    this.statesController,
    required Widget child,
  }) : buttonKey = key,
       child = child,
       icon = null,
       label = null,
       iconAlignment = null,
       _isIcon = false,
       _isTonal = true;

  /// Creates a tonal filled button from an icon and label.
  const ZenFilledButton.tonalIcon({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
    this.statesController,
    this.icon,
    required Widget label,
    this.iconAlignment,
  }) : buttonKey = key,
       child = null,
       label = label,
       _isIcon = true,
       _isTonal = true;

  /// Forwarded caller key for the inner Material button.
  final Key? buttonKey;

  /// Press callback.
  final VoidCallback? onPressed;

  /// Long-press callback.
  final VoidCallback? onLongPress;

  /// Hover callback.
  final ValueChanged<bool>? onHover;

  /// Focus callback.
  final ValueChanged<bool>? onFocusChange;

  /// Button style.
  final ButtonStyle? style;

  /// Focus node.
  final FocusNode? focusNode;

  /// Whether the button requests focus.
  final bool autofocus;

  /// Clip behavior.
  final Clip? clipBehavior;

  /// Material button state controller.
  final WidgetStatesController? statesController;

  /// Plain label child.
  final Widget? child;

  /// Icon for icon variants.
  final Widget? icon;

  /// Label for icon variants.
  final Widget? label;

  /// Icon alignment for icon variants.
  final IconAlignment? iconAlignment;

  final bool _isIcon;
  final bool _isTonal;

  @override
  Widget build(BuildContext context) {
    final Widget button;
    if (_isIcon) {
      button = _isTonal
          ? FilledButton.tonalIcon(
              key: buttonKey,
              onPressed: onPressed,
              onLongPress: onLongPress,
              onHover: onHover,
              onFocusChange: onFocusChange,
              style: style,
              focusNode: focusNode,
              autofocus: autofocus,
              clipBehavior: clipBehavior ?? Clip.none,
              statesController: statesController,
              icon: icon,
              label: label!,
              iconAlignment: iconAlignment,
            )
          : FilledButton.icon(
              key: buttonKey,
              onPressed: onPressed,
              onLongPress: onLongPress,
              onHover: onHover,
              onFocusChange: onFocusChange,
              style: style,
              focusNode: focusNode,
              autofocus: autofocus,
              clipBehavior: clipBehavior ?? Clip.none,
              statesController: statesController,
              icon: icon,
              label: label!,
              iconAlignment: iconAlignment,
            );
    } else {
      button = _isTonal
          ? FilledButton.tonal(
              key: buttonKey,
              onPressed: onPressed,
              onLongPress: onLongPress,
              onHover: onHover,
              onFocusChange: onFocusChange,
              style: style,
              focusNode: focusNode,
              autofocus: autofocus,
              clipBehavior: clipBehavior ?? Clip.none,
              statesController: statesController,
              child: child!,
            )
          : FilledButton(
              key: buttonKey,
              onPressed: onPressed,
              onLongPress: onLongPress,
              onHover: onHover,
              onFocusChange: onFocusChange,
              style: style,
              focusNode: focusNode,
              autofocus: autofocus,
              clipBehavior: clipBehavior ?? Clip.none,
              statesController: statesController,
              child: child!,
            );
    }
    return _ZenButtonPress(
      enabled: onPressed != null || onLongPress != null,
      child: button,
    );
  }
}

/// Outlined button with shared press-scale feedback.
class ZenOutlinedButton extends StatelessWidget {
  /// Creates an outlined button.
  const ZenOutlinedButton({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior,
    this.statesController,
    required Widget child,
  }) : buttonKey = key,
       child = child,
       icon = null,
       label = null,
       iconAlignment = null,
       _isIcon = false;

  /// Creates an outlined button from an icon and label.
  const ZenOutlinedButton.icon({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior,
    this.statesController,
    this.icon,
    required Widget label,
    this.iconAlignment,
  }) : buttonKey = key,
       child = null,
       label = label,
       _isIcon = true;

  /// Forwarded caller key for the inner Material button.
  final Key? buttonKey;

  /// Press callback.
  final VoidCallback? onPressed;

  /// Long-press callback.
  final VoidCallback? onLongPress;

  /// Hover callback.
  final ValueChanged<bool>? onHover;

  /// Focus callback.
  final ValueChanged<bool>? onFocusChange;

  /// Button style.
  final ButtonStyle? style;

  /// Focus node.
  final FocusNode? focusNode;

  /// Whether the button requests focus.
  final bool autofocus;

  /// Clip behavior.
  final Clip? clipBehavior;

  /// Material button state controller.
  final WidgetStatesController? statesController;

  /// Plain label child.
  final Widget? child;

  /// Icon for icon variants.
  final Widget? icon;

  /// Label for icon variants.
  final Widget? label;

  /// Icon alignment for icon variants.
  final IconAlignment? iconAlignment;

  final bool _isIcon;

  @override
  Widget build(BuildContext context) {
    final Widget button = _isIcon
        ? OutlinedButton.icon(
            key: buttonKey,
            onPressed: onPressed,
            onLongPress: onLongPress,
            onHover: onHover,
            onFocusChange: onFocusChange,
            style: style,
            focusNode: focusNode,
            autofocus: autofocus,
            clipBehavior: clipBehavior,
            statesController: statesController,
            icon: icon,
            label: label!,
            iconAlignment: iconAlignment,
          )
        : OutlinedButton(
            key: buttonKey,
            onPressed: onPressed,
            onLongPress: onLongPress,
            onHover: onHover,
            onFocusChange: onFocusChange,
            style: style,
            focusNode: focusNode,
            autofocus: autofocus,
            clipBehavior: clipBehavior,
            statesController: statesController,
            child: child!,
          );
    return _ZenButtonPress(
      enabled: onPressed != null || onLongPress != null,
      child: button,
    );
  }
}

/// Text button with shared press-scale feedback.
class ZenTextButton extends StatelessWidget {
  /// Creates a text button.
  const ZenTextButton({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior,
    this.statesController,
    this.isSemanticButton = true,
    required Widget child,
  }) : buttonKey = key,
       child = child,
       icon = null,
       label = null,
       iconAlignment = null,
       _isIcon = false;

  /// Creates a text button from an icon and label.
  const ZenTextButton.icon({
    Key? key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
    this.statesController,
    this.icon,
    required Widget label,
    this.iconAlignment,
  }) : buttonKey = key,
       child = null,
       label = label,
       _isIcon = true,
       isSemanticButton = null;

  /// Forwarded caller key for the inner Material button.
  final Key? buttonKey;

  /// Press callback.
  final VoidCallback? onPressed;

  /// Long-press callback.
  final VoidCallback? onLongPress;

  /// Hover callback.
  final ValueChanged<bool>? onHover;

  /// Focus callback.
  final ValueChanged<bool>? onFocusChange;

  /// Button style.
  final ButtonStyle? style;

  /// Focus node.
  final FocusNode? focusNode;

  /// Whether the button requests focus.
  final bool autofocus;

  /// Clip behavior.
  final Clip? clipBehavior;

  /// Material button state controller.
  final WidgetStatesController? statesController;

  /// Whether this is a semantic button.
  final bool? isSemanticButton;

  /// Plain label child.
  final Widget? child;

  /// Icon for icon variants.
  final Widget? icon;

  /// Label for icon variants.
  final Widget? label;

  /// Icon alignment for icon variants.
  final IconAlignment? iconAlignment;

  final bool _isIcon;

  @override
  Widget build(BuildContext context) {
    final Widget button = _isIcon
        ? TextButton.icon(
            key: buttonKey,
            onPressed: onPressed,
            onLongPress: onLongPress,
            onHover: onHover,
            onFocusChange: onFocusChange,
            style: style,
            focusNode: focusNode,
            autofocus: autofocus,
            clipBehavior: clipBehavior,
            statesController: statesController,
            icon: icon,
            label: label!,
            iconAlignment: iconAlignment,
          )
        : TextButton(
            key: buttonKey,
            onPressed: onPressed,
            onLongPress: onLongPress,
            onHover: onHover,
            onFocusChange: onFocusChange,
            style: style,
            focusNode: focusNode,
            autofocus: autofocus,
            clipBehavior: clipBehavior,
            statesController: statesController,
            isSemanticButton: isSemanticButton,
            child: child!,
          );
    return _ZenButtonPress(
      enabled: onPressed != null || onLongPress != null,
      child: button,
    );
  }
}

class _ZenButtonPress extends StatefulWidget {
  const _ZenButtonPress({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_ZenButtonPress> createState() => _ZenButtonPressState();
}

class _ZenButtonPressState extends State<_ZenButtonPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _zenButtonPressDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  void _animatePressed() {
    if (!widget.enabled) return;
    ZenSoundScope.play(context, ZenSoundEvent.buttonPress);
    if (_reduceMotion) return;
    _controller
      ..stop()
      ..duration = _zenButtonPressDuration
      ..animateTo(1, curve: Curves.easeIn);
  }

  void _animateReleased() {
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (_controller.value == 0 && !_controller.isAnimating) return;
    _controller
      ..stop()
      ..duration = _zenButtonReleaseDuration
      ..animateTo(0, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _animatePressed(),
      onPointerUp: (_) => _animateReleased(),
      onPointerCancel: (_) => _animateReleased(),
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final scale = 1 - (1 - _zenButtonPressedScale) * _controller.value;
          return Transform.scale(
            key: zenButtonPressScaleKey,
            scale: scale,
            alignment: Alignment.center,
            child: child,
          );
        },
      ),
    );
  }
}

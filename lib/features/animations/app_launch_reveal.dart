/// App-open garden reveal (T6).
///
/// Shows the 36-frame launch sequence once over the boot canvas. The launch is
/// deliberately silent and uses the final frame as a static still when
/// `MediaQuery.disableAnimations` is set. Once its hold completes it fades out
/// and removes itself; reduced-motion users get an instant removal without a
/// fade.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'zen_animation_package.dart';
import 'zen_frame_animation.dart';

/// Full-screen one-shot launch reveal.
class AppLaunchReveal extends StatefulWidget {
  /// Creates the launch reveal.
  const AppLaunchReveal({
    super.key,
    this.duration = const Duration(seconds: 3),
    this.fadeDuration = const Duration(milliseconds: 420),
    this.onFinished,
  });

  /// How long the reveal (or its reduced-motion still) is held before exit.
  final Duration duration;

  /// Fade-out length after the reveal completes. Zero under reduced motion.
  final Duration fadeDuration;

  /// Called once after the reveal (and any fade) is no longer visible.
  final VoidCallback? onFinished;

  @override
  State<AppLaunchReveal> createState() => _AppLaunchRevealState();
}

class _AppLaunchRevealState extends State<AppLaunchReveal> {
  static const Color _canvas = Color(0xFF2D3C39);

  Timer? _holdTimer;
  bool _fading = false;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    _holdTimer = Timer(widget.duration, _beginDismiss);
  }

  bool _finishReported = false;

  void _reportFinished() {
    if (_finishReported) return;
    _finishReported = true;
    widget.onFinished?.call();
  }

  void _beginDismiss() {
    if (!mounted) return;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      setState(() => _removed = true);
      _reportFinished();
      return;
    }
    setState(() => _fading = true);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_removed) return const SizedBox.shrink();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final fadeDuration = reduceMotion ? Duration.zero : widget.fadeDuration;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _canvas,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: AnimatedOpacity(
        key: const Key('app-launch-reveal'),
        opacity: _fading ? 0 : 1,
        duration: fadeDuration,
        curve: Curves.easeOutCubic,
        onEnd: () {
          if (_fading && mounted) {
            setState(() => _removed = true);
            _reportFinished();
          }
        },
        child: BlockSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ModalBarrier(
                dismissible: false,
                color: _canvas,
                semanticsLabel: 'Zen Monkey is opening',
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: ZenFrameAnimation(
                        package: zenLaunchAnimation,
                        size: 600,
                        cacheWidth: 600,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

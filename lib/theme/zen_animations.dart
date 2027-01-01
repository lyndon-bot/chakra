import 'package:flutter/material.dart';

/// Quiet, finite entrance animation shared by images, cards, and charts.
///
/// The animation is finite so widget tests and reduced-motion users settle
/// immediately. Set [delay] to stagger a list of children without stateful
/// controllers. MediaQuery.disableAnimations bypasses the tween entirely.
class ZenReveal extends StatelessWidget {
  /// Creates a gentle fade/slide/scale entrance.
  const ZenReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 420),
    this.delay = Duration.zero,
    this.beginOffset = const Offset(0, 0.035),
    this.beginScale = 0.97,
    this.alignment = Alignment.center,
  });

  /// Content to reveal.
  final Widget child;

  /// Duration of the motion after [delay].
  final Duration duration;

  /// Optional delay before the motion starts.
  final Duration delay;

  /// Slide distance as a fraction of the child size (y axis).
  final Offset beginOffset;

  /// Initial scale. Set to 1 to skip scaling.
  final double beginScale;

  /// Transform alignment.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || duration == Duration.zero) return child;
    final total = duration + delay;
    final from = total.inMicroseconds == 0
        ? 0.0
        : delay.inMicroseconds / total.inMicroseconds;
    final curve = delay == Duration.zero
        ? Curves.easeOutCubic
        : Interval(from, 1, curve: Curves.easeOutCubic);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: curve,
      builder: (context, value, child) {
        final opacity = value.clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, beginOffset.dy * (1 - opacity)),
            child: Transform.scale(
              scale: beginScale + (1 - beginScale) * opacity,
              alignment: alignment,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// A one-off count-up number that keeps its final formatted string exact.
///
/// [formatter] receives the animated value; pass a stable suffix/prefix in the
/// formatter when surrounding copy must remain visible. The final frame is
/// always [value], formatted once with the final value.
class ZenAnimatedNumber extends StatelessWidget {
  /// Creates a count-up value.
  const ZenAnimatedNumber({
    super.key,
    required this.value,
    required this.formatter,
    this.textKey,
    this.style,
    this.textAlign,
    this.duration = const Duration(milliseconds: 520),
  });

  /// Final numeric value.
  final num value;

  /// Formats any animated intermediate value.
  final String Function(num value) formatter;

  /// Optional key placed on the final [Text] for existing widget tests.
  final Key? textKey;

  /// Text style.
  final TextStyle? style;

  /// Text alignment.
  final TextAlign? textAlign;

  /// Count-up duration.
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || duration == Duration.zero) {
      return Text(
        formatter(value),
        key: textKey,
        style: style,
        textAlign: textAlign,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        final isFinal = (animated - value).abs() < 0.000001;
        return Text(
          formatter(isFinal ? value : animated),
          key: textKey,
          style: style,
          textAlign: textAlign,
        );
      },
    );
  }
}

/// Bottom-anchored fade/scale entrance for charts.
class ZenChartReveal extends StatelessWidget {
  /// Creates a chart entrance.
  const ZenChartReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  /// Chart widget.
  final Widget child;

  /// Optional stagger delay.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return ZenReveal(
      duration: const Duration(milliseconds: 520),
      delay: delay,
      beginOffset: Offset.zero,
      beginScale: 0.985,
      alignment: Alignment.bottomCenter,
      child: child,
    );
  }
}

/// Reusable frame-sequence playback for the T5/T6 animation packages.
///
/// Playback follows the packaged manifests: frames advance at the package's
/// suggested rate, one-shot packages stop on their final frame, and loops repeat
/// while their ticker is active. `MediaQuery.disableAnimations` selects each
/// package's documented static frame (or hides a package whose manifest skips
/// it, such as the add-burst where the existing static confirmation remains).
/// Ticker muting/offstage saves work through Flutter's normal [TickerMode].
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'zen_animation_package.dart';

/// Frames decoded ahead of the visible frame to keep playback smooth.
const int _zenFramePrefetchAhead = 4;

/// Displays a [ZenAnimationPackage] as a sequence of bundled image frames.
class ZenFrameAnimation extends StatefulWidget {
  /// Creates a frame animation.
  const ZenFrameAnimation({
    super.key,
    required this.package,
    this.size = 64,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    this.onCompleted,
    this.durationOverride,
  });

  /// Package to play.
  final ZenAnimationPackage package;

  /// Display width in logical pixels; height follows the package aspect ratio.
  final double size;

  /// How frames fit inside their box.
  final BoxFit fit;

  /// Optional explicit decode width; defaults to the physical display width.
  final int? cacheWidth;

  /// Invoked once after a one-shot package reaches its final frame.
  final VoidCallback? onCompleted;

  /// Optional playback-duration override (for example, the T6 12-frame tab
  /// wipe runs over the 300 ms crossfade even though its manifest suggests
  /// 24 fps). The package's frame count and order stay unchanged.
  final Duration? durationOverride;

  @override
  State<ZenFrameAnimation> createState() => _ZenFrameAnimationState();
}

class _ZenFrameAnimationState extends State<ZenFrameAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _reduceMotion;
  ZenAnimationPackage? _configuredPackage;
  Duration? _configuredDuration;
  int _frameIndex = 0;
  final Set<int> _prefetchInFlight = <int>{};

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.durationOverride ?? widget.package.totalDuration,
    )..addListener(_onTick);
    _controller.addStatusListener(_onStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduceMotion &&
        _configuredPackage == widget.package &&
        _configuredDuration == widget.durationOverride) {
      return;
    }
    _reduceMotion = reduceMotion;
    _configuredPackage = widget.package;
    _configuredDuration = widget.durationOverride;
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant ZenFrameAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.package == widget.package &&
        oldWidget.durationOverride == widget.durationOverride) {
      return;
    }
    _configuredPackage = widget.package;
    _configuredDuration = widget.durationOverride;
    _syncPlayback();
  }

  void _syncPlayback() {
    final package = widget.package;
    _controller.stop();
    _controller.duration = widget.durationOverride ?? package.totalDuration;
    _prefetchInFlight.clear();
    if (_reduceMotion ?? false) {
      _frameIndex = package.reducedMotionFrame ?? 0;
      return;
    }
    _frameIndex = 0;
    if (package.loop) {
      _controller.repeat();
    } else {
      _controller.forward(from: 0);
    }
    _prefetchAround(0);
  }

  ImageProvider _frameProvider(int index) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth =
        widget.cacheWidth ?? (widget.size * devicePixelRatio).ceil();
    return ResizeImage.resizeIfNeeded(
      decodeWidth,
      null,
      AssetImage(widget.package.frameAsset(index)),
    );
  }

  void _prefetchAround(int currentFrame) {
    if (_reduceMotion ?? false) return;
    final package = widget.package;
    for (var step = 1; step <= _zenFramePrefetchAhead; step++) {
      var index = currentFrame + step;
      if (package.loop) index %= package.frameCount;
      if (index >= package.frameCount) continue;
      _prefetchFrame(index);
    }
  }

  void _prefetchFrame(int index) {
    if (!mounted || !_prefetchInFlight.add(index)) return;
    unawaited(_precacheFrame(index));
  }

  Future<void> _precacheFrame(int index) async {
    try {
      await precacheImage(_frameProvider(index), context);
    } catch (_) {
      // Prefetch is an optimization; the visible Image still loads on demand.
    } finally {
      _prefetchInFlight.remove(index);
    }
  }

  void _onTick() {
    if (_reduceMotion ?? false) return;
    final package = widget.package;
    final next = (_controller.value * package.frameCount).floor().clamp(
      0,
      package.frameCount - 1,
    );
    if (next == _frameIndex) return;
    setState(() => _frameIndex = next);
    _prefetchAround(next);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onCompleted?.call();
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTick)
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final package = widget.package;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final frame = reduceMotion ? package.reducedMotionFrame : _frameIndex;
    if (frame == null) {
      // Manifests such as the add-burst skip the animation under reduced
      // motion; the surrounding feedback keeps its static confirmation.
      return const SizedBox.shrink();
    }
    final height = widget.size / package.aspectRatio;
    return SizedBox(
      width: widget.size,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            // Stable key: changing the provider must not remount the Image
            // state, otherwise gaplessPlayback cannot retain the outgoing
            // frame while the next one decodes.
            key: ValueKey<String>('zen-animation-image-${package.name}'),
            image: _frameProvider(frame),
            width: widget.size,
            height: height,
            fit: widget.fit,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: SizedBox.shrink(
              // Preserve the established per-frame key for tests/tooling
              // without keying the Image itself.
              key: ValueKey<String>('zen-animation-${package.name}-$frame'),
            ),
          ),
        ],
      ),
    );
  }
}

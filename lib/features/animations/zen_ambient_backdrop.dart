/// T6 ambient scroll background.
///
/// Three transparent looping layers sit behind scrolling surfaces. Each layer
/// advances its own frame loop, translates by `scrollOffset × parallax_factor`,
/// wraps at its 512 px tile boundary, and applies the manifest opacity cap.
/// Ambient layers are omitted entirely when reduced motion is requested.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'zen_animation_package.dart';

/// Immutable ambient layer metadata mirroring the T6 manifests.
const double zenAmbientTileExtent = 512;

/// Builds the three-layer living background behind the app shell.
class ZenAmbientBackdrop extends StatelessWidget {
  /// Creates the ambient backdrop.
  const ZenAmbientBackdrop({super.key, required this.scrollOffset});

  /// Current vertical scroll position of the active top-level surface.
  final ValueListenable<double> scrollOffset;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return const SizedBox.shrink();
    return TickerMode(
      enabled: TickerMode.valuesOf(context).enabled,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final package in zenAmbientAnimations)
                _ZenAmbientLayer(
                  key: ValueKey<String>('zen-ambient-${package.name}'),
                  package: package,
                  scrollOffset: scrollOffset,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZenAmbientLayer extends StatefulWidget {
  const _ZenAmbientLayer({
    super.key,
    required this.package,
    required this.scrollOffset,
  });

  final ZenAnimationPackage package;
  final ValueListenable<double> scrollOffset;

  @override
  State<_ZenAmbientLayer> createState() => _ZenAmbientLayerState();
}

class _ZenAmbientLayerState extends State<_ZenAmbientLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _frameIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.package.totalDuration,
    )..addListener(_onTick);
    _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _ZenAmbientLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.package == widget.package) return;
    _frameIndex = 0;
    _controller
      ..stop()
      ..duration = widget.package.totalDuration
      ..repeat();
  }

  void _onTick() {
    final package = widget.package;
    final next = (_controller.value * package.frameCount).floor().clamp(
      0,
      package.frameCount - 1,
    );
    if (next == _frameIndex) return;
    setState(() => _frameIndex = next);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final package = widget.package;
    final factor = package.parallaxFactor ?? 0;
    final opacity = package.opacity ?? 1;
    return ValueListenableBuilder<double>(
      valueListenable: widget.scrollOffset,
      builder: (context, scroll, _) {
        final rawOffset = scroll.isFinite ? scroll * factor : 0.0;
        final wrapped = rawOffset % zenAmbientTileExtent;
        return ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewportWidth = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 0.0;
              final viewportHeight = constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 0.0;
              return OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                minHeight: 0,
                maxHeight: double.infinity,
                child: Transform.translate(
                  key: ValueKey<String>('zen-ambient-parallax-${package.name}'),
                  offset: Offset(0, -wrapped),
                  child: SizedBox(
                    width: viewportWidth + zenAmbientTileExtent,
                    height: viewportHeight + zenAmbientTileExtent,
                    child: Image.asset(
                      package.frameAsset(_frameIndex),
                      key: ValueKey<String>(
                        'zen-animation-${package.name}-$_frameIndex',
                      ),
                      fit: BoxFit.none,
                      alignment: Alignment.topLeft,
                      repeat: ImageRepeat.repeat,
                      gaplessPlayback: true,
                      // Apply the manifest's capped opacity in the image
                      // paint instead of a full-screen Opacity saveLayer.
                      opacity: AlwaysStoppedAnimation<double>(opacity),
                      // Decode these decorative layers at half resolution and
                      // compensate with the scale so the logical 512 px tile
                      // (and wrap bound) stays unchanged. This quarter-sized
                      // decoded image set avoids continuous cache eviction
                      // and keeps the living background GPU/CPU-light.
                      cacheWidth: 256,
                      scale: 0.5,
                      filterQuality: FilterQuality.low,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

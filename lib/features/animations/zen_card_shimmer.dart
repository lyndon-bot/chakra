/// T6 skeleton shimmer for loading cards.
///
/// Shows the 24-frame paper/sage skeleton sweep while card content loads. The
/// package's manifest fallback (`f0000`) is used as a still under reduced
/// motion, and the surrounding [Semantics] label preserves the loading message
/// that was previously announced by a spinner.
library;

import 'package:flutter/material.dart';

import 'zen_animation_package.dart';
import 'zen_frame_animation.dart';

/// A card-shaped loading placeholder with an accessible loading label.
class ZenCardShimmer extends StatelessWidget {
  /// Creates a loading card placeholder.
  const ZenCardShimmer({super.key, required this.label, this.maxWidth = 512});

  /// Semantics label announced while the card is loading.
  final String label;

  /// Maximum logical width of the skeleton asset (512x320 native).
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final available = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : maxWidth;
              final width = available.isFinite
                  ? available.clamp(1.0, maxWidth)
                  : maxWidth;
              return ZenFrameAnimation(
                package: zenCardShimmerAnimation,
                size: width,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                fit: BoxFit.contain,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// T6 gold-mist wipe played over the tab crossfade.
///
/// The 12-frame package is driven over the same 300 ms window as the incoming
/// tab's crossfade. It is decorative and ignores pointer events; reduced-motion
/// callers skip building it at all.
library;

import 'package:flutter/material.dart';

import 'zen_animation_package.dart';
import 'zen_frame_animation.dart';

/// One-shot mist overlay for a tab switch.
class ZenTabMistWipe extends StatelessWidget {
  /// Creates the wipe overlay.
  const ZenTabMistWipe({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: ZenFrameAnimation(
            package: zenTabWipeAnimation,
            size: 512,
            durationOverride: const Duration(milliseconds: 300),
            cacheWidth: 512,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

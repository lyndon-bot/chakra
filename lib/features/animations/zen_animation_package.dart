/// T5 interaction-animation package descriptions.
///
/// Each package mirrors a manifest delivered under `art/renders/anim/` and is
/// packaged under `assets/anim/`. Values are deliberately declared here so
/// widgets can show the first frame synchronously without an asset-manifest
/// round trip; `test/interaction_animation_assets_test.dart` keeps these
/// declarations aligned with the packaged manifest and frame files.
library;

/// One frame package used by a [ZenFrameAnimation] widget.
final class ZenAnimationPackage {
  /// Creates a package description.
  const ZenAnimationPackage({
    required this.name,
    required this.assetDirectory,
    required this.frameCount,
    required this.framesPerSecond,
    required this.loop,
    required this.reducedMotionFrame,
    this.posterFrame,
  });

  /// Manifest name (`loading_loop`, `gesture_tap`, ...).
  final String name;

  /// Directory containing `f0000.png`… frames and `manifest.json`.
  final String assetDirectory;

  /// Number of rendered frames.
  final int frameCount;

  /// Suggested playback rate from the manifest.
  final int framesPerSecond;

  /// Whether playback repeats.
  final bool loop;

  /// Frame shown when `MediaQuery.disableAnimations` is true, or `null` when
  /// the package is skipped under reduced motion (the surrounding UI keeps its
  /// static confirmation/state).
  final int? reducedMotionFrame;

  /// Optional poster frame advertised by the manifest.
  final int? posterFrame;

  /// Asset path for [index].
  String frameAsset(int index) {
    if (index < 0 || index >= frameCount) {
      throw RangeError.range(index, 0, frameCount - 1, 'index');
    }
    return '$assetDirectory/f${index.toString().padLeft(4, '0')}.png';
  }

  /// Full-cycle duration at the manifest rate.
  Duration get totalDuration => Duration(
    microseconds:
        (Duration.microsecondsPerSecond * frameCount / framesPerSecond).round(),
  );
}

/// Loading screen: breathing Still Seed monkey, blooming lotus, pulsing halo.
const ZenAnimationPackage zenLoadingAnimation = ZenAnimationPackage(
  name: 'loading_loop',
  assetDirectory: 'assets/anim/loading',
  frameCount: 48,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: 0,
);

/// Tutorial coach-mark tap ring.
const ZenAnimationPackage zenGestureTapAnimation = ZenAnimationPackage(
  name: 'gesture_tap',
  assetDirectory: 'assets/anim/gestures/tap',
  frameCount: 16,
  framesPerSecond: 16,
  loop: true,
  reducedMotionFrame: 0,
);

/// Tutorial coach-mark swipe trail.
const ZenAnimationPackage zenGestureSwipeAnimation = ZenAnimationPackage(
  name: 'gesture_swipe',
  assetDirectory: 'assets/anim/gestures/swipe',
  frameCount: 16,
  framesPerSecond: 16,
  loop: true,
  reducedMotionFrame: 0,
);

/// One-shot petal/spark burst for workout, meal, water, and sleep log adds.
const ZenAnimationPackage zenDataAddBurstAnimation = ZenAnimationPackage(
  name: 'data_add_burst',
  assetDirectory: 'assets/anim/burst',
  frameCount: 18,
  framesPerSecond: 24,
  loop: false,
  reducedMotionFrame: null,
  posterFrame: 4,
);

/// One-shot chakra bead ignition for D-07 Zen Coin reward grants.
const ZenAnimationPackage zenChakraIgniteAnimation = ZenAnimationPackage(
  name: 'chakra_ignite',
  assetDirectory: 'assets/anim/chakra/ignite',
  frameCount: 20,
  framesPerSecond: 24,
  loop: false,
  reducedMotionFrame: 19,
);

/// Subtle scoreboard coin idle glow.
const ZenAnimationPackage zenChakraIdleGlowAnimation = ZenAnimationPackage(
  name: 'chakra_idle_glow',
  assetDirectory: 'assets/anim/chakra/idle_glow',
  frameCount: 12,
  framesPerSecond: 24,
  loop: true,
  reducedMotionFrame: 0,
);

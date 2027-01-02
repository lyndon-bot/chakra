/// Interaction-motion package descriptions (T5/T6).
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
    this.aspectRatio = 1.0,
    this.parallaxFactor,
    this.opacity,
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

  /// Frame width divided by frame height. Most packages are square; the launch
  /// reveal (600x760) and card shimmer (512x320) are not.
  final double aspectRatio;

  /// Optional scroll-parallax factor (ambient layers only).
  final double? parallaxFactor;

  /// Optional opacity cap (ambient layers only).
  final double? opacity;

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

/// Compile-time A/B switch for loading-loop v2.
///
/// The owner approved enabling v2 by default for the v1.6.0 production release;
/// it remains the F-036 interactive-motion extension. The accepted v1 loop
/// stays packaged and can be selected with `--dart-define=ZEN_LOADING_V2=false`.
const bool kUseLoadingLoopV2 = bool.fromEnvironment(
  'ZEN_LOADING_V2',
  defaultValue: true,
);

/// Loading screen v1: breathing Still Seed monkey, blooming lotus, pulsing halo.
const ZenAnimationPackage zenLoadingAnimation = ZenAnimationPackage(
  name: 'loading_loop',
  assetDirectory: 'assets/anim/loading',
  frameCount: 48,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: 0,
);

/// Loading screen v2: one centered breathing subject with a breath-synced
/// halo and generous negative space. Source: companion commit `ca5183b`.
/// Selected by default in v1.6.0 and switchable for A/B through
/// [kUseLoadingLoopV2].
const ZenAnimationPackage zenLoadingAnimationV2 = ZenAnimationPackage(
  name: 'loading_loop_v2',
  assetDirectory: 'assets/anim/loading_v2',
  frameCount: 48,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: 0,
);

/// Loading loop selected by the [kUseLoadingLoopV2] review switch.
const ZenAnimationPackage zenActiveLoadingAnimation = kUseLoadingLoopV2
    ? zenLoadingAnimationV2
    : zenLoadingAnimation;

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

/// App-open garden reveal, silent and one-shot (3 s at 12 fps).
const ZenAnimationPackage zenLaunchAnimation = ZenAnimationPackage(
  name: 'app_launch_reveal',
  assetDirectory: 'assets/anim/launch',
  frameCount: 36,
  framesPerSecond: 12,
  loop: false,
  reducedMotionFrame: 35,
  aspectRatio: 600 / 760,
);

/// Far ambient stars, twinkling behind scrolling surfaces.
const ZenAnimationPackage zenAmbientFarAnimation = ZenAnimationPackage(
  name: 'ambient_far_stars',
  assetDirectory: 'assets/anim/ambient/far',
  frameCount: 48,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: null,
  parallaxFactor: 0.15,
  opacity: 0.5,
);

/// Mid ambient petals drifting behind scrolling surfaces.
const ZenAnimationPackage zenAmbientMidAnimation = ZenAnimationPackage(
  name: 'ambient_mid_petals',
  assetDirectory: 'assets/anim/ambient/mid',
  frameCount: 72,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: null,
  parallaxFactor: 0.4,
  opacity: 0.35,
);

/// Near ambient leaves behind scrolling surfaces.
const ZenAnimationPackage zenAmbientNearAnimation = ZenAnimationPackage(
  name: 'ambient_near_leaves',
  assetDirectory: 'assets/anim/ambient/near',
  frameCount: 72,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: null,
  parallaxFactor: 0.75,
  opacity: 0.22,
);

/// Ambient layers in back-to-front order.
const List<ZenAnimationPackage> zenAmbientAnimations = [
  zenAmbientFarAnimation,
  zenAmbientMidAnimation,
  zenAmbientNearAnimation,
];

/// Skeleton sweep shown while a card's content is loading.
const ZenAnimationPackage zenCardShimmerAnimation = ZenAnimationPackage(
  name: 'card_skeleton_shimmer',
  assetDirectory: 'assets/anim/card_shimmer',
  frameCount: 24,
  framesPerSecond: 12,
  loop: true,
  reducedMotionFrame: 0,
  aspectRatio: 512 / 320,
);

/// Gold mist wipe paired with the 300 ms tab crossfade.
const ZenAnimationPackage zenTabWipeAnimation = ZenAnimationPackage(
  name: 'tab_mist_wipe',
  assetDirectory: 'assets/anim/tab_wipe',
  frameCount: 12,
  framesPerSecond: 24,
  loop: false,
  reducedMotionFrame: null,
);

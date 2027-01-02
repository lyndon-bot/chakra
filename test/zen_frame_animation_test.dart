import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/animations/zen_animation_package.dart';
import 'package:zen_monkey/features/animations/zen_frame_animation.dart';

Widget _wrap(
  Widget child, {
  bool reduceMotion = false,
  bool tickerEnabled = true,
}) {
  return MaterialApp(
    home: TickerMode(
      enabled: tickerEnabled,
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(400, 600),
          disableAnimations: reduceMotion,
        ),
        child: Center(child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('loading loop advances at the manifest frame rate', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFrameAnimation(
          key: Key('loading-anim'),
          package: zenLoadingAnimation,
          size: 64,
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop-0')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop-1')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop-2')),
      findsOneWidget,
    );
  });

  testWidgets('proposed loading v2 loop advances at the manifest rate', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFrameAnimation(
          key: Key('loading-v2-anim'),
          package: zenLoadingAnimationV2,
          size: 64,
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop_v2-0')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop_v2-1')),
      findsOneWidget,
    );
  });

  testWidgets('reduced motion shows the static loading frame', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFrameAnimation(package: zenLoadingAnimation, size: 64),
        reduceMotion: true,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('zen-animation-loading_loop-1')),
      findsNothing,
    );
  });

  testWidgets('reduced motion keeps the static ignition bead', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFrameAnimation(package: zenChakraIgniteAnimation, size: 64),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('zen-animation-chakra_ignite-19')),
      findsOneWidget,
    );
  });

  testWidgets('reduced motion skips the add burst animation', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFrameAnimation(package: zenDataAddBurstAnimation, size: 64),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-0')),
      findsNothing,
    );
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('one-shot burst reaches its final frame and completes once', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _wrap(
        ZenFrameAnimation(
          key: const Key('burst-anim'),
          package: zenDataAddBurstAnimation,
          size: 64,
          onCompleted: () => completed++,
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-0')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-1')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-17')),
      findsOneWidget,
    );
    expect(completed, 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(completed, 1);
  });

  testWidgets('loop pauses while its ticker is disabled', (tester) async {
    var enabled = true;
    late StateSetter setOuterState;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setOuterState = setState;
          return _wrap(
            const ZenFrameAnimation(
              key: Key('tap-anim'),
              package: zenGestureTapAnimation,
              size: 48,
            ),
            tickerEnabled: enabled,
          );
        },
      ),
    );
    await tester.pump(const Duration(milliseconds: 70));
    expect(
      find.byKey(const ValueKey('zen-animation-gesture_tap-1')),
      findsOneWidget,
    );
    setOuterState(() => enabled = false);
    await tester.pump();
    final held = find.byKey(const ValueKey('zen-animation-gesture_tap-1'));
    expect(held, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(held, findsOneWidget);
    setOuterState(() => enabled = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.byKey(const ValueKey('zen-animation-gesture_tap-1')),
      findsNothing,
    );
  });

  testWidgets('frame swaps keep the Image mounted for gapless playback', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const ZenFrameAnimation(package: zenGestureTapAnimation, size: 48)),
    );
    final imageFinder = find.byKey(
      const ValueKey('zen-animation-image-gesture_tap'),
    );
    expect(imageFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('zen-animation-gesture_tap-0')),
      findsOneWidget,
    );
    final imageElement = tester.element(imageFinder);
    final firstProvider = tester.widget<Image>(imageFinder).image;

    await tester.pump(const Duration(milliseconds: 70));

    expect(
      find.byKey(const ValueKey('zen-animation-gesture_tap-1')),
      findsOneWidget,
    );
    expect(tester.element(imageFinder), same(imageElement));
    expect(tester.widget<Image>(imageFinder).image, isNot(firstProvider));
    expect(tester.widget<Image>(imageFinder).gaplessPlayback, isTrue);
  });
}

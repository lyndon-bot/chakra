import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/animations/app_launch_reveal.dart';
import 'package:zen_monkey/features/animations/zen_ambient_backdrop.dart';
import 'package:zen_monkey/features/animations/zen_card_shimmer.dart';
import 'package:zen_monkey/features/animations/zen_frame_animation.dart';
import 'package:zen_monkey/features/animations/zen_tab_wipe.dart';

Widget _wrap(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 600),
        disableAnimations: reduceMotion,
      ),
      child: child,
    ),
  );
}

void main() {
  testWidgets('launch reveal plays once, fades, and removes itself', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppLaunchReveal(
          duration: Duration(milliseconds: 600),
          fadeDuration: Duration(milliseconds: 200),
        ),
      ),
    );
    expect(find.byKey(const Key('app-launch-reveal')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('zen-animation-app_launch_reveal-0')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('app-launch-reveal')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle(const Duration(milliseconds: 10));

    expect(find.byKey(const Key('app-launch-reveal')), findsNothing);
    expect(find.byType(ZenFrameAnimation), findsNothing);
  });

  testWidgets('launch reveal shows the final frame under reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppLaunchReveal(duration: Duration(milliseconds: 300)),
        reduceMotion: true,
      ),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-app_launch_reveal-35')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byKey(const Key('app-launch-reveal')), findsNothing);
  });

  testWidgets('ambient backdrop applies capped opacities and wraps parallax', (
    tester,
  ) async {
    final scroll = ValueNotifier<double>(0);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 400,
          height: 600,
          child: ZenAmbientBackdrop(scrollOffset: scroll),
        ),
      ),
    );
    final ambientImages = tester.widgetList<Image>(find.byType(Image));
    expect(ambientImages, hasLength(3));
    expect(ambientImages.every((image) => image.gaplessPlayback), isTrue);
    expect(
      ambientImages.every((image) => image.repeat == ImageRepeat.repeat),
      isTrue,
    );
    expect(
      ambientImages.every(
        (image) =>
            image.image is ResizeImage &&
            (image.image as ResizeImage).width == 256,
      ),
      isTrue,
    );
    expect(ambientImages.map((image) => image.opacity!.value), [
      0.5,
      0.35,
      0.22,
    ]);
    final stableImageKeys = [
      'zen-animation-image-ambient_far_stars',
      'zen-animation-image-ambient_mid_petals',
      'zen-animation-image-ambient_near_leaves',
    ];
    final elementsBefore = [
      for (final key in stableImageKeys)
        tester.element(find.byKey(ValueKey<String>(key))),
    ];
    final providersBefore = [
      for (final key in stableImageKeys)
        tester.widget<Image>(find.byKey(ValueKey<String>(key))).image,
    ];

    await tester.pump(const Duration(milliseconds: 90));

    for (var i = 0; i < stableImageKeys.length; i++) {
      final imageFinder = find.byKey(ValueKey<String>(stableImageKeys[i]));
      expect(tester.element(imageFinder), same(elementsBefore[i]));
      expect(
        tester.widget<Image>(imageFinder).image,
        isNot(equals(providersBefore[i])),
      );
    }
    expect(
      find.byKey(const ValueKey('zen-animation-ambient_far_stars-1')),
      findsOneWidget,
    );

    scroll.value = 1000;
    await tester.pump();
    double offsetFor(String name) {
      return tester
          .widget<Transform>(
            find.byKey(ValueKey<String>('zen-ambient-parallax-$name')),
          )
          .transform
          .getTranslation()
          .y;
    }

    expect(offsetFor('ambient_far_stars'), closeTo(-150, 0.0001));
    expect(offsetFor('ambient_mid_petals'), closeTo(-400, 0.0001));
    expect(offsetFor('ambient_near_leaves'), closeTo(-238, 0.0001));
  });

  testWidgets('ambient backdrop is omitted entirely under reduced motion', (
    tester,
  ) async {
    final scroll = ValueNotifier<double>(0);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 400,
          height: 600,
          child: ZenAmbientBackdrop(scrollOffset: scroll),
        ),
        reduceMotion: true,
      ),
    );
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('ambient backdrop is skipped while its ticker mode is muted', (
    tester,
  ) async {
    final scroll = ValueNotifier<double>(0);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _wrap(
        TickerMode(
          enabled: false,
          child: SizedBox(
            width: 400,
            height: 600,
            child: ZenAmbientBackdrop(scrollOffset: scroll),
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('shimmer keeps 512:320 geometry and static fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Center(
          child: SizedBox(
            width: 320,
            child: ZenCardShimmer(label: 'Loading workouts'),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-card_skeleton_shimmer-0')),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(ZenFrameAnimation)),
      const Size(320, 200),
    );

    await tester.pumpWidget(
      _wrap(
        const Center(
          child: SizedBox(
            width: 320,
            child: ZenCardShimmer(label: 'Loading workouts'),
          ),
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(
      find.byKey(const ValueKey('zen-animation-card_skeleton_shimmer-0')),
      findsOneWidget,
    );
  });

  testWidgets('tab mist wipe runs its 12 frames in the 300 ms crossfade', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const SizedBox.expand(child: ZenTabMistWipe())),
    );
    expect(
      find.byKey(const ValueKey('zen-animation-tab_mist_wipe-0')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 320));
    expect(
      find.byKey(const ValueKey('zen-animation-tab_mist_wipe-11')),
      findsOneWidget,
    );
  });

  testWidgets('tab mist wipe is skipped under reduced motion', (tester) async {
    await tester.pumpWidget(
      _wrap(const SizedBox.expand(child: ZenTabMistWipe()), reduceMotion: true),
    );
    expect(find.byType(Image), findsNothing);
  });
}

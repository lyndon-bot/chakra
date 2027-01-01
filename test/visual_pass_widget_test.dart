import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/avatar/monkey_avatar_view.dart';
import 'package:zen_monkey/features/visuals/visual_pass_assets.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'avatar_test_support.dart';

Widget _avatar({required bool disableAnimations, bool tickerEnabled = true}) {
  return MaterialApp(
    theme: buildZenTheme(),
    home: TickerMode(
      enabled: tickerEnabled,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Center(
            child: MonkeyAvatarView(state: completeAvatarState(), size: 220),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('idle flipbook holds frame f0000 under reduced motion', (
    tester,
  ) async {
    if (!kUse3dVisualPasses) return;
    await tester.pumpWidget(_avatar(disableAnimations: true));
    await tester.pump();
    expect(find.byKey(const ValueKey('avatar-idle-4-0')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const ValueKey('avatar-idle-4-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-idle-4-1')), findsNothing);
  });

  testWidgets('idle flipbook advances at the renderer cadence', (tester) async {
    if (!kUse3dVisualPasses) return;
    await tester.pumpWidget(_avatar(disableAnimations: false));
    await tester.pump();
    expect(find.byKey(const ValueKey('avatar-idle-4-0')), findsOneWidget);

    await tester.pump(
      kAvatarIdleFrameDuration + const Duration(milliseconds: 1),
    );
    expect(find.byKey(const ValueKey('avatar-idle-4-1')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  testWidgets('idle flipbook pauses while offstage or TickerMode is disabled', (
    tester,
  ) async {
    if (!kUse3dVisualPasses) return;
    await tester.pumpWidget(
      _avatar(disableAnimations: false, tickerEnabled: false),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('avatar-idle-4-0')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('avatar-idle-4-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-idle-4-1')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('AvatarStageArt uses three staged raster passes', (tester) async {
    if (!kUse3dVisualPasses) return;
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 120,
          height: 152,
          child: AvatarStageArt(stageNumber: 1),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Image), findsNWidgets(3));
  });
}

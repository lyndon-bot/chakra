import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/avatar/monkey_appearance.dart';
import 'package:zen_monkey/features/avatar/monkey_avatar_module_page.dart';
import 'package:zen_monkey/features/avatar/muscle_coverage_image.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'avatar_test_support.dart';

void main() {
  testWidgets('coverage image is interactive and updates the selected group', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MonkeyAvatarModulePage(
          state: completeAvatarState(),
          appearanceSeed: 424242,
          activity: const MonkeyActivitySnapshot(
            workoutStreak: 7,
            completedPracticeCount: 12,
            strengthSessions: 3,
            cardioSessions: 2,
            mobilitySessions: 2,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MuscleCoverageBodyMap), findsOneWidget);
    expect(find.byKey(const Key('avatar-appearance-summary')), findsOneWidget);
    expect(find.byKey(const Key('avatar-appearance-form')), findsOneWidget);
    expect(find.byKey(const Key('avatar-appearance-palette')), findsOneWidget);
    expect(find.byKey(const Key('avatar-appearance-outfit')), findsOneWidget);
    expect(find.byKey(const Key('avatar-clothing-scarf')), findsNothing);
    expect(
      find.byKey(const Key('avatar-muscle-coverage-selected')),
      findsNothing,
    );

    final chest = find.byKey(const Key('avatar-muscle-group-chest'));
    await tester.ensureVisible(chest);
    await tester.pumpAndSettle();
    await tester.tap(chest);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('avatar-muscle-coverage-selected')),
      findsOneWidget,
    );
    expect(find.text('Chest'), findsWidgets);
    expect(find.text('100%'), findsOneWidget);
  });
}

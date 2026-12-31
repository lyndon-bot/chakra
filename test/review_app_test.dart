import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/review_app.dart';

void main() {
  testWidgets('Design review build walks the five stages and tabs', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenReviewApp());
    await tester.pumpAndSettle();

    expect(find.text('Still Seed'), findsOneWidget);
    expect(find.text('A practice in five blooms'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('First Breath'), findsOneWidget);

    await tester.tap(find.text('Journey'));
    await tester.pumpAndSettle();
    expect(find.text('Five seasons of practice'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Zen Bloom'),
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(find.text('Zen Bloom'), findsOneWidget);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(find.text('A quiet, legible foundation'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No calorie math'),
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(find.text('No calorie math'), findsOneWidget);
  });
}

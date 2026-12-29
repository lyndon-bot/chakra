import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/gate_review_app.dart';

void main() {
  testWidgets('Review gate shows the contract, taxonomy, and CI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenGateReviewApp());
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    await tester.tap(find.text('Contract'));
    await tester.pumpAndSettle();
    expect(find.text('The next approval'), findsOneWidget);
    expect(
      find.text(
        'P1.6 CI, the P1.11 Exercise Science Wiki contract, and the local review account preview.',
      ),
      findsOneWidget,
    );
    expect(find.text('Account'), findsOneWidget);

    await tester.tap(find.text('Taxonomy'));
    await tester.pumpAndSettle();
    expect(find.text('63 regions, one map'), findsOneWidget);
    expect(find.text('Showing 63 of 63 regions'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'lats');
    await tester.pumpAndSettle();
    expect(find.text('Latissimus dorsi'), findsOneWidget);
    expect(find.text('Showing 1 of 63 regions'), findsOneWidget);

    await tester.tap(find.text('CI'));
    await tester.pumpAndSettle();
    expect(find.text('Two CI jobs, one rule'), findsOneWidget);
    expect(find.text('Remote protection pending'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
  });
}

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
        'P1.4 local schema: one Drift database for daily logs, economy, exercise science, workout blocks, and opt-in usage context. The schema and migrations are real; production data is not migrated and the analytics/insight features remain later work.',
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

  testWidgets('Review gate opens the P1.13 visual-system preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenGateReviewApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open P1.13 visual system'));
    await tester.pumpAndSettle();

    expect(find.text('Color is a cue, never the only cue'), findsOneWidget);
    expect(find.text('Machine'), findsOneWidget);
    expect(find.text('Free weights'), findsWidgets);

    expect(find.text('EXERCISE CLASS SHAPES'), findsOneWidget);
    expect(find.text('E1 · Strong'), findsOneWidget);
    expect(find.text('E2 · Moderate'), findsWidgets);
    expect(find.text('ACCESSIBILITY AND CONFLICT CHECKS'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.13 visual system'), findsOneWidget);
  });

  testWidgets('Review gate opens the P1.10 analytics contract preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenGateReviewApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open accepted P1.10 analytics contract'));
    await tester.pumpAndSettle();

    expect(find.text('Analytics with a ledger of reasons'), findsOneWidget);
    expect(find.text('M-WRK-01'), findsWidgets);
    expect(find.text('M-NUT-04a'), findsOneWidget);
    expect(find.text('M-AV-01'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('LOCAL USAGE CONTEXT · D-24'),
      600,
    );
    expect(find.text('LOCAL USAGE CONTEXT · D-24'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('SCHEMA DELTA FOR P1.4'), 600);
    expect(find.text('SCHEMA DELTA FOR P1.4'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('synthetic contract preview'),
      600,
    );
    expect(find.textContaining('synthetic contract preview'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open accepted P1.10 analytics contract'), findsOneWidget);
  });

  testWidgets('Review gate opens the P1.4 schema review page', (tester) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenGateReviewApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contract'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open P1.4 local schema'));
    await tester.pumpAndSettle();

    expect(
      find.text('A local structure for the whole practice'),
      findsOneWidget,
    );
    expect(find.textContaining('34 tables'), findsWidgets);
    expect(find.text('SCHEMA SCOPE'), findsOneWidget);
    expect(find.text('PROFILE, SAFETY & DAILY LOGS'), findsOneWidget);
    expect(find.text('EXERCISE REFERENCE & WIKI'), findsOneWidget);
    expect(find.text('GUARANTEES IN V1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('MIGRATION & TESTS'), 600);
    expect(find.text('MIGRATION & TESTS'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('OPEN CONTRACT BOUNDARIES'), 600);
    expect(find.text('OPEN CONTRACT BOUNDARIES'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.4 local schema'), findsOneWidget);
  });

  testWidgets('Review gate opens the P1.8 quote library review page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 16000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ZenGateReviewApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contract'));
    await tester.pumpAndSettle();
    expect(find.text('Open P1.8 quote library'), findsOneWidget);
    await tester.tap(find.text('Open P1.8 quote library'));
    await tester.pumpAndSettle();

    expect(find.text('P1.8 quote library'), findsOneWidget);
    expect(
      find.text('PHASE 1 · P1.8 QUOTE LIBRARY REVIEW CANDIDATE'),
      findsOneWidget,
    );
    expect(
      find.textContaining('62 candidate quotes · 4 traditions'),
      findsOneWidget,
    );
    expect(find.textContaining('not wired into F-006/P2.6'), findsOneWidget);
    expect(find.textContaining('docs/QUOTES.md'), findsOneWidget);

    final firstCard = find.byKey(const ValueKey<String>('quote-Q-001-card'));
    expect(find.text('Q-001'), findsOneWidget);
    expect(
      find.descendant(
        of: firstCard,
        matching: find.textContaining('Dhammapada (Khuddakanikāya)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.text('Dhammapada 1–2 (Yamakavagga)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.textContaining('suttacentral.net/dhp1-20/pli/ms'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.textContaining('Pali root text: public domain'),
      ),
      findsOneWidget,
    );

    final englishQuote = tester.widget<Text>(
      find.byKey(const ValueKey<String>('quote-Q-001-text')),
    );
    expect(englishQuote.data, contains('Mind precedes all things'));
    final englishCommentary = tester.widget<Text>(
      find.byKey(const ValueKey<String>('quote-Q-001-commentary')),
    );
    expect(
      englishCommentary.data,
      contains('Before a session is logged or a meal is chosen'),
    );

    await tester.tap(find.byKey(const ValueKey<String>('quote-language-es')));
    await tester.pumpAndSettle();
    final spanishQuote = tester.widget<Text>(
      find.byKey(const ValueKey<String>('quote-Q-001-text')),
    );
    expect(spanishQuote.data, contains('La mente precede a todas las cosas'));
    expect(spanishQuote.data, isNot(englishQuote.data));
    final spanishCommentary = tester.widget<Text>(
      find.byKey(const ValueKey<String>('quote-Q-001-commentary')),
    );
    expect(
      spanishCommentary.data,
      contains('Antes de registrar una sesión o de elegir una comida'),
    );
    expect(spanishCommentary.data, isNot(englishCommentary.data));

    await tester.tap(find.byKey(const ValueKey<String>('quote-language-en')));
    await tester.pumpAndSettle();
    final englishQuoteAgain = tester.widget<Text>(
      find.byKey(const ValueKey<String>('quote-Q-001-text')),
    );
    expect(englishQuoteAgain.data, contains('Mind precedes all things'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.8 quote library'), findsOneWidget);
  });
}

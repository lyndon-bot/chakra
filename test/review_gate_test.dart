import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/gate_review_app.dart';

Future<void> expectNoStaleAcceptanceCopy(WidgetTester tester) async {
  const stalePhrases = <String>[
    'review candidate',
    'review-candidate',
    'not approved',
    'pending approval',
    'not yet merged',
    'still under review',
  ];

  final listView = find.byType(ListView);
  expect(listView, findsWidgets);
  // Walk the whole page from the top so lazily built rows are checked too.
  await tester.drag(listView.first, const Offset(0, 12000));
  await tester.pumpAndSettle();
  for (var i = 0; i < 24; i++) {
    for (final phrase in stalePhrases) {
      expect(
        find.textContaining(phrase),
        findsNothing,
        reason: 'stale review copy "$phrase" remains on the page',
      );
    }
    await tester.drag(listView.first, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
}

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
        'P1.4, P1.5, P1.7, P1.8, P1.9, P1.10, and P1.12 are accepted: the local Drift schema, repository interfaces, aggregate-only baseline report, 62-quote library, D-06/D-08 scoring decisions, analytics contract, and full EN/ES wiki dataset are merged to develop. P1.5, P1.7, and P1.9 were accepted on 2026-12-30 and merged as cc4f519 (release review-97a4d6d); the P1.9 schema v2 migration and P1.5 contract updates merged as 3f3fce4, and the P1.12 wiki dataset (897 exercises, 24 groups, 63 regions, 120 terms) merged as 9d3a18d. P2.12 runtime UI/search/hotlinks and production seeding remain pending and are not part of these acceptances.',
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

  testWidgets('Review gate marks accepted P1.9 migration and P1.12 dataset', (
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
    expect(
      find.text(
        'P1.4, P1.5, P1.7, P1.8, P1.9, P1.10, and P1.12 are accepted: the local Drift schema, repository interfaces, aggregate-only baseline report, 62-quote library, D-06/D-08 scoring decisions, analytics contract, and full EN/ES wiki dataset are merged to develop. P1.5, P1.7, and P1.9 were accepted on 2026-12-30 and merged as cc4f519 (release review-97a4d6d); the P1.9 schema v2 migration and P1.5 contract updates merged as 3f3fce4, and the P1.12 wiki dataset (897 exercises, 24 groups, 63 regions, 120 terms) merged as 9d3a18d. P2.12 runtime UI/search/hotlinks and production seeding remain pending and are not part of these acceptances.',
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('P1.9 D-06/D-08 decisions accepted'),
      600,
    );
    expect(find.text('P1.5 repository interfaces accepted'), findsOneWidget);
    expect(find.text('P1.7 baseline report accepted'), findsOneWidget);
    expect(find.text('P1.9 D-06/D-08 decisions accepted'), findsOneWidget);
    expect(find.textContaining('5 resolved Approver questions'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('P1.9 schema v2 migration accepted'),
      300,
    );
    expect(find.text('P1.9 schema v2 migration accepted'), findsOneWidget);
    expect(
      find.textContaining(
        'Accepted and merged as 3f3fce4: explicit v1 → v2 migration',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('P1.12 wiki dataset accepted'),
      300,
    );
    expect(find.text('P1.12 wiki dataset accepted'), findsOneWidget);
    expect(
      find.textContaining('Accepted and merged as 9d3a18d: 897 exercises'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Accepted and merged: the P1.9 schema v2 migration'),
      600,
    );
    expect(
      find.textContaining(
        'explicit v1 → v2 migration, snapshots v1/v2, and a migration test',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'P1.12 wiki dataset content slice (9d3a18d; 897 exercises, 24 groups, 63 regions, 120 terms)',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Pending deliverables: P2.12 UI/search/hotlink runtime and production seeding',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('P1.8 legal/credit plus Spanish review'),
      findsOneWidget,
    );
    expect(
      find.textContaining('P1.6: apply GitHub branch protection'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.textContaining('Review line: P1.5 + P1.7 + P1.9 accepted (cc4f519)'),
      600,
    );
    expect(
      find.textContaining(
        'P1.9 schema v2 migration (3f3fce4) and P1.12 wiki dataset (9d3a18d) accepted',
      ),
      findsOneWidget,
    );
    await expectNoStaleAcceptanceCopy(tester);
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
    await tester.scrollUntilVisible(find.text('DECISION BOUNDARY'), 600);
    expect(find.text('DECISION BOUNDARY'), findsOneWidget);
    expect(
      find.textContaining('are applied at schema v2 and merged as 3f3fce4'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'P1.12 wiki content and citations are accepted and merged as 9d3a18d',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('synthetic contract preview'),
      600,
    );
    expect(find.textContaining('synthetic contract preview'), findsWidgets);
    await expectNoStaleAcceptanceCopy(tester);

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
    expect(find.text('PHASE 1 · P1.4 ACCEPTED'), findsOneWidget);
    expect(find.textContaining('34 tables'), findsWidgets);
    expect(
      find.text('34 tables · 27 indexes · 2 append-only triggers · schema v2'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'v1 + P1.9 migrations · migration 1 → 2 · snapshots v1/v2 · migration test',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'The accepted P1.9 migration (v1 → v2) is applied at schema v2 and merged as 3f3fce4',
      ),
      findsOneWidget,
    );
    expect(find.text('SCHEMA SCOPE'), findsOneWidget);
    expect(find.text('PROFILE, SAFETY & DAILY LOGS'), findsOneWidget);
    expect(find.text('EXERCISE REFERENCE & WIKI'), findsOneWidget);
    expect(find.text('GUARANTEES IN V1/V2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('P1.9 recovery and goal migration'),
      400,
    );
    expect(find.text('P1.9 recovery and goal migration'), findsOneWidget);
    expect(
      find.textContaining('Schema v2 adds sleep_logs.recovery_feeling'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('MIGRATION & TESTS'), 600);
    expect(find.text('MIGRATION & TESTS'), findsOneWidget);
    expect(
      find.textContaining(
        'migrates v1 → v2 by rebuilding only sleep_logs and goals',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('test/drift_schemas/zen_monkey_v2.json'),
      findsWidgets,
    );
    expect(
      find.textContaining('test/database_migration_test.dart'),
      findsOneWidget,
    );
    expect(find.textContaining('7 tests'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('OPEN CONTRACT BOUNDARIES'), 600);
    expect(find.text('OPEN CONTRACT BOUNDARIES'), findsOneWidget);
    expect(
      find.textContaining('are applied at schema v2 and merged as 3f3fce4'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'P1.12 wiki content, claims, and citations are accepted and merged as 9d3a18d',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('P1.4 accepted · schema v2 (v1 → v2)'),
      600,
    );
    expect(
      find.textContaining('P1.9 migration accepted (3f3fce4)'),
      findsOneWidget,
    );
    await expectNoStaleAcceptanceCopy(tester);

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
      find.text('PHASE 1 · P1.8 QUOTE LIBRARY · ACCEPTED'),
      findsOneWidget,
    );
    expect(find.textContaining('62 quotes · 4 traditions'), findsOneWidget);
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

  testWidgets('Review gate opens the P1.5 repository interfaces page', (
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
    await tester.tap(find.text('Open P1.5 repository interfaces'));
    await tester.pumpAndSettle();

    expect(find.text('P1.5 repository interfaces'), findsOneWidget);
    expect(find.text('PHASE 1 · P1.5 ACCEPTED'), findsOneWidget);
    expect(
      find.text(
        '18 repository interfaces · 23 Dart libraries · interface-only contract',
      ),
      findsOneWidget,
    );
    expect(find.text('ProfileRepository'), findsOneWidget);
    expect(
      find.textContaining('Accepted 2026-12-30 and merged as cc4f519'),
      findsWidgets,
    );
    expect(find.textContaining('still interface-only'), findsOneWidget);
    expect(
      find.textContaining('No production Drift or SQL implementations yet'),
      findsWidgets,
    );
    expect(
      find.textContaining('schema v1 constraints are unaffected'),
      findsNothing,
    );
    expect(
      find.textContaining(
        'The Sleep, Goal, and AnalyticsSource contracts include the accepted P1.9 fields at schema v2',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'sleep/goal/analytics contracts align with the P1.9 schema v2 fields',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('SleepRepository'), 400);
    expect(
      find.textContaining(
        'schema v2 recoveryFeeling/recoveryScore fields align with sleep_logs',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('GoalRepository'), 400);
    expect(
      find.textContaining(
        'Goal types, period dates, metric key, recurrence, status, and completed date',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('AnalyticsSourceRepository'),
      600,
    );
    expect(find.text('AnalyticsSourceRepository'), findsOneWidget);
    expect(
      find.textContaining('schema v2 sleep rows expose recovery feeling/score'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('SCOPE BOUNDARY'), 600);
    expect(find.text('SCOPE BOUNDARY'), findsOneWidget);
    expect(find.textContaining('No schema changes'), findsOneWidget);
    expect(
      find.textContaining('P1.9 D-06/D-08 rules are confirmed'),
      findsOneWidget,
    );
    expect(
      find.textContaining('are applied at schema v2 (merged as 3f3fce4)'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('P1.5 accepted (cc4f519)'),
      600,
    );
    expect(find.textContaining('P1.5 accepted (cc4f519)'), findsOneWidget);
    expect(
      find.textContaining(
        'P1.9 fields aligned at schema v2 (accepted, 3f3fce4)',
      ),
      findsOneWidget,
    );
    await expectNoStaleAcceptanceCopy(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.5 repository interfaces'), findsOneWidget);
  });

  testWidgets('Review gate opens the accepted P1.12 wiki dataset page', (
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
    expect(find.text('Open P1.12 wiki dataset'), findsOneWidget);
    await tester.tap(find.text('Open P1.12 wiki dataset'));
    await tester.pumpAndSettle();

    expect(find.text('P1.12 wiki dataset'), findsOneWidget);
    expect(
      find.text('PHASE 1 · P1.12 WIKI DATASET · ACCEPTED'),
      findsOneWidget,
    );
    expect(find.text('A cited wiki layer, accepted'), findsOneWidget);
    expect(
      find.textContaining(
        'An accepted content slice for all 897 pinned exercises',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('accepted and merged as 9d3a18d'), findsWidgets);
    expect(
      find.text('897 exercises · 24 groups · 63 regions · 120 terms'),
      findsOneWidget,
    );
    expect(
      find.text(
        '2,691 exercise claims · 174 muscle claims · 120 term claims · 106 citations',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '7/7 equipment families and 66/66 subtypes · 359 hotlink-enabled aliases of 938',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Accepted and merged as 9d3a18d.'),
      findsOneWidget,
    );
    expect(find.textContaining('review candidate'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('COVERAGE & TECHNICAL FLAGS'),
      400,
    );
    expect(find.text('COVERAGE & TECHNICAL FLAGS'), findsOneWidget);
    expect(find.text('897/897 EN/ES names + prose'), findsOneWidget);
    expect(
      find.text('137/137 null equipment resolved with provenance'),
      findsOneWidget,
    );
    expect(
      find.text('3 unassociated regions / 2 groups preserved'),
      findsOneWidget,
    );
    expect(
      find.text(
        '28 other movement patterns · 37 medium-confidence calls flagged',
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('EVIDENCE HONESTY'), 400);
    expect(find.text('EVIDENCE HONESTY'), findsOneWidget);
    expect(find.text('Muscle claims: 96 E2 · 54 E3 · 24 E4'), findsOneWidget);
    expect(
      find.textContaining(
        'All 174 muscle claims are approved with 104 citations',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('150 E1–E3 claims are cited'), findsOneWidget);
    expect(find.text('Exercise claims: 2,691 E4 approved'), findsOneWidget);
    expect(
      find.textContaining('Three approved E4 claims per exercise'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '106 citations = 64 journal + 40 institutional + 2 reference-work',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Term claims: 120 E4 approved · 0 citations'),
      findsOneWidget,
    );
    expect(
      find.textContaining('One approved E4 definition claim per term'),
      findsOneWidget,
    );
    expect(find.textContaining('no term citations were added'), findsOneWidget);
    expect(
      find.text('No fabricated E1–E3 exercise/term claims'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'the muscle slice remains the only approved E1–E3 claim set',
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('ACCEPTANCE STATE & REMAINING GATES'),
      400,
    );
    expect(find.text('ACCEPTANCE STATE & REMAINING GATES'), findsOneWidget);
    expect(
      find.textContaining('All content is a review candidate.'),
      findsNothing,
    );
    expect(
      find.textContaining('Accepted and merged as 9d3a18d on 2026-12-30.'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'P2.12 UI/search/hotlink runtime and production seeding',
      ),
      findsWidgets,
    );
    expect(
      find.textContaining('do not seed production tables'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('GENERATORS & VALIDATION'), 400);
    expect(find.text('GENERATORS & VALIDATION'), findsOneWidget);
    expect(find.text('tool/build_exercise_wiki.py'), findsOneWidget);
    expect(find.text('tool/build_wiki_terms.py'), findsOneWidget);
    expect(find.textContaining('test/wiki_terms_test.dart'), findsOneWidget);
    expect(find.text('docs/EXERCISE_WIKI_COMPLETENESS.md'), findsOneWidget);
    expect(find.text('docs/MUSCLE_WIKI_COMPLETENESS.md'), findsOneWidget);
    expect(find.text('docs/EXERCISE_CATALOG_COMPLETENESS.md'), findsOneWidget);
    expect(find.text('docs/WIKI_TERMS_COMPLETENESS.md'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining(
        'P1.12 wiki dataset accepted (9d3a18d) · 897 exercises',
      ),
      400,
    );
    expect(
      find.textContaining(
        'P1.12 wiki dataset accepted (9d3a18d) · 897 exercises · 120 terms',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('no production seeding'), findsOneWidget);
    await expectNoStaleAcceptanceCopy(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.12 wiki dataset'), findsOneWidget);
  });

  testWidgets('Review gate opens the P1.7 baseline report page', (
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
    await tester.tap(find.text('Open P1.7 baseline report'));
    await tester.pumpAndSettle();

    expect(find.text('P1.7 baseline report'), findsOneWidget);
    expect(find.text('PHASE 1 · P1.7 ACCEPTED'), findsOneWidget);
    expect(
      find.text(
        '85 dated sessions · 18 inferred early sessions · 19/24 groups · 28/85 sessions with cardio · 428/957 parsed sets-reps-load · 10 weight readings, direction only',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Accepted 2026-12-30 and merged as cc4f519'),
      findsOneWidget,
    );
    expect(find.text('19/24'), findsOneWidget);
    expect(find.text('28/85'), findsOneWidget);
    expect(find.text('428/957'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);

    expect(find.text('July · full month'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('ribs'), findsOneWidget);
    expect(find.text('rotator-cuff'), findsOneWidget);
    expect(find.text('serratus'), findsOneWidget);
    expect(find.text('shins'), findsOneWidget);
    expect(find.text('tendons'), findsOneWidget);
    expect(find.textContaining('Presence only — not weakness'), findsOneWidget);
    expect(
      find.textContaining('Aggregate public starter only'),
      findsOneWidget,
    );
    expect(find.textContaining('no raw entries'), findsOneWidget);
    expect(find.textContaining('F-014 remains inactive'), findsOneWidget);
    expect(
      find.textContaining('not an ANALYTICS report or insight'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('D-08 band and arrow rules were confirmed'),
      600,
    );
    expect(
      find.textContaining('D-08 band and arrow rules were confirmed'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'starter unit inconsistency remains an open normalization issue',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('P1.7 accepted · aggregate-only public starter'),
      600,
    );
    expect(
      find.textContaining('P1.7 accepted · aggregate-only public starter'),
      findsOneWidget,
    );
    expect(find.textContaining('review candidate'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.7 baseline report'), findsOneWidget);
  });

  testWidgets('Review gate opens the P1.9 accepted decisions page', (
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
    await tester.tap(find.text('Open P1.9 accepted decisions'));
    await tester.pumpAndSettle();

    expect(find.text('P1.9 accepted decisions'), findsOneWidget);
    expect(find.text('PHASE 1 · P1.9 ACCEPTED DECISIONS'), findsOneWidget);
    expect(find.text('D-06 and D-08 confirmed'), findsOneWidget);
    expect(
      find.text(
        'Accepted 2026-12-30 and merged as cc4f519 (release review-97a4d6d). D-06/D-08 are confirmed; D-07 is untouched. The two accepted schema migrations — sleep_logs.recovery_feeling and goals metric_key/recurrence/status/completed_at — are implemented at schema v2 and merged as 3f3fce4. Every formula, threshold, default, and migration on this page is the accepted record in docs/SCORING.md; the migration is implemented in lib/data/app_database.dart.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '24 decision rows · 37 test cases · 2 accepted schema migrations implemented at schema v2 (merged as 3f3fce4) · 5 resolved Approver questions',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Zen Aura = GM'), findsOneWidget);
    expect(find.text('R=0.4D+0.35Q+0.25F'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('ACCEPTED SCHEMA MIGRATIONS'),
      600,
    );
    expect(find.text('ACCEPTED SCHEMA MIGRATIONS'), findsOneWidget);
    expect(
      find.textContaining(
        'Accepted as part of P1.9 — applied at schema v2 and merged as 3f3fce4 (2026-12-30)',
      ),
      findsOneWidget,
    );
    expect(
      find.text('RECOVERY · ACCEPTED MIGRATION · APPLIED AT SCHEMA V2'),
      findsOneWidget,
    );
    expect(
      find.text('GOALS · ACCEPTED MIGRATION · APPLIED AT SCHEMA V2'),
      findsOneWidget,
    );
    expect(
      find.textContaining('schema v2 also adds the recovery_score 0–100 check'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('sleep_logs.recovery_feeling'),
      400,
    );
    expect(find.text('sleep_logs.recovery_feeling'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('goals.metric_key'), 400);
    expect(find.text('goals.metric_key'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('goals.recurrence'), 400);
    expect(find.text('goals.recurrence'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('goals.status'), 400);
    expect(find.text('goals.status'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('goals.completed_at'), 400);
    expect(find.text('goals.completed_at'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('FIVE RESOLVED APPROVER QUESTIONS'),
      600,
    );
    expect(find.text('FIVE RESOLVED APPROVER QUESTIONS'), findsOneWidget);
    expect(
      find.textContaining('Approver accepted the recommended answer'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Stage feel confirmed: 20/40/60/80 with ±2 hysteresis'),
      400,
    );
    expect(
      find.text('Stage feel confirmed: 20/40/60/80 with ±2 hysteresis'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Posture Lightness: 90-minute default, weight excluded'),
      400,
    );
    expect(
      find.text('Posture Lightness: 90-minute default, weight excluded'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('One active goal with natural-period rollover'),
      400,
    );
    expect(
      find.text('One active goal with natural-period rollover'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('All three recovery inputs required; 20–100 mapping'),
      400,
    );
    expect(
      find.text('All three recovery inputs required; 20–100 mapping'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Weight display: 90-day IQR, ±1% guard, no weight goal'),
      400,
    );
    expect(
      find.text('Weight display: 90-day IQR, ±1% guard, no weight goal'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('P1.9 accepted decisions · D-06/D-08 confirmed'),
      400,
    );
    expect(
      find.textContaining('P1.9 accepted decisions · D-06/D-08 confirmed'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '2 accepted schema migrations applied at schema v2 (merged as 3f3fce4)',
      ),
      findsOneWidget,
    );
    await expectNoStaleAcceptanceCopy(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open P1.9 accepted decisions'), findsOneWidget);
  });
}

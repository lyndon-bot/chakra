import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' as db;
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/features/economy/economy_scoreboard_page.dart';
import 'package:zen_monkey/theme/zen_timeline.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/test_database.dart';

ZenLedgerEntryDraft _draft({
  required ZenTransactionKind kind,
  required int amount,
  required String sourceEventId,
  required LocalDate localDate,
  DateTime? occurredAtUtc,
  EffortTier? effort,
}) {
  return ZenLedgerEntryDraft(
    kind: kind,
    amount: amount,
    sourceEventId: sourceEventId,
    exerciseId: null,
    exerciseName: null,
    effort: effort,
    note: null,
    localDate: localDate,
    occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 30, 12),
  );
}

void main() {
  setUpAll(configureTestSqlite);

  late db.AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftEconomyRepository repository;
  late ZenEconomyService service;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    repository = DriftEconomyRepository(database);
    service = ZenEconomyService(
      economyRepository: repository,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await database.close();
  });

  Widget buildModule() {
    return MaterialApp(
      theme: buildZenTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: Scaffold(
        body: EconomyModuleView(
          economyRepository: repository,
          economyService: service,
          localDayService: localDay,
        ),
      ),
    );
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> disposeModule(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('empty state shows a zero scoreboard and no ledger entries', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('economy-module')), findsOneWidget);
    expect(find.byKey(const Key('economy-balance-card')), findsOneWidget);
    expect(
      (tester.widget<Text>(
        find.byKey(const Key('economy-balance-value')),
      )).data,
      '0',
    );
    expect(find.text('No Zen Coins yet'), findsOneWidget);
    expect(find.text('No ledger entries yet'), findsOneWidget);
    expect(
      (tester.widget<Text>(find.byKey(const Key('economy-streak-value')))).data,
      '0',
    );
    expect(
      (tester.widget<Text>(
        find.byKey(const Key('economy-practice-value')),
      )).data,
      '0',
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('economy-earned-value')))).data,
      '0',
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('economy-spent-value')))).data,
      '0',
    );
    expect(find.text('Used this week: 0 of 2'), findsOneWidget);
    expect(find.byKey(const Key('economy-idempotency-note')), findsOneWidget);
    expect(find.byKey(const Key('economy-rules-card')), findsOneWidget);
    expect(
      find.textContaining('Light +10, Steady +20, Hard +30'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('Zen Coin balance 0')), findsOneWidget);

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('economy-retroactive-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('You need 10 Zen Coins for this spend.'), findsOneWidget);
    await disposeModule(tester);
    semantics.dispose();
  });

  testWidgets(
    'populated scoreboard shows balance, streak, history, and labels',
    (tester) async {
      final semantics = tester.ensureSemantics();

      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: 20,
          sourceEventId: 'w:day1',
          localDate: LocalDate(2026, 12, 29),
          occurredAtUtc: DateTime.utc(2026, 12, 29, 9),
          effort: EffortTier.steady,
        ),
      );
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: 30,
          sourceEventId: 'w:day2',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          effort: EffortTier.hard,
        ),
      );
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.mealColors,
          amount: 5,
          sourceEventId: 'meal:day2',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
        ),
      );
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.spend,
          amount: -5,
          sourceEventId: 'spend:day2',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 11),
        ),
      );

      await tester.pumpWidget(buildModule());
      await tester.pumpAndSettle();

      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-balance-value')),
        )).data,
        '50',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-earned-value')),
        )).data,
        '55',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-spent-value')),
        )).data,
        '5',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-streak-value')),
        )).data,
        '2',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-practice-value')),
        )).data,
        '2',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('economy-last-practice-value')),
        )).data,
        '2026-12-30',
      );
      expect(find.text('Workout'), findsNWidgets(2));
      expect(find.text('Meal · 3+ colors'), findsOneWidget);
      expect(find.text('Spend'), findsOneWidget);
      expect(find.text('Steady'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('+20'), findsOneWidget);
      expect(find.text('+30'), findsOneWidget);
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('-5'), findsOneWidget);
      expect(find.byKey(const Key('economy-ledger-empty')), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Zen Coin balance 50')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Workout, Steady, 2026-12-29')),
        findsOneWidget,
      );
      await disposeModule(tester);
      semantics.dispose();
    },
  );

  testWidgets(
    'retroactive control confirms, spends, and enforces the weekly cap',
    (tester) async {
      final earned = await service.recordWorkoutCompletion(
        sourceEventId: 'seed',
        effort: EffortTier.hard,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
      );
      expect(earned.awarded, isTrue);

      await tester.pumpWidget(buildModule());
      await tester.pumpAndSettle();
      expect(find.text('Used this week: 0 of 2'), findsOneWidget);

      // Cancel keeps the ledger unchanged.
      await tapKey(tester, const Key('economy-retroactive-button'));
      expect(find.text('Record retroactive log?'), findsOneWidget);
      await tapKey(tester, const Key('economy-retroactive-cancel'));
      expect(find.text('Used this week: 0 of 2'), findsOneWidget);
      expect((await repository.readBalance()).balance, 30);

      await tapKey(tester, const Key('economy-retroactive-button'));
      await tapKey(tester, const Key('economy-retroactive-confirm'));
      expect(find.text('Used this week: 1 of 2'), findsOneWidget);
      expect(
        find.text('Retroactive log recorded. 10 coins spent.'),
        findsOneWidget,
      );
      expect(find.text('-10'), findsOneWidget);
      expect(find.text('Retroactive log'), findsWidgets);
      expect((await repository.readBalance()).balance, 20);

      await tapKey(tester, const Key('economy-retroactive-button'));
      await tapKey(tester, const Key('economy-retroactive-confirm'));
      expect(find.text('Used this week: 2 of 2'), findsOneWidget);
      expect((await repository.readBalance()).balance, 10);
      expect(find.textContaining('Weekly limit reached'), findsOneWidget);

      final button = tester.widget<FilledButton>(
        find.byKey(const Key('economy-retroactive-button')),
      );
      expect(button.onPressed, isNull);
      final entries = await repository.readEntries();
      expect(entries, hasLength(3));
      expect(
        entries.where(
          (entry) => entry.kind == ZenTransactionKind.retroactiveLog,
        ),
        hasLength(2),
      );

      await disposeModule(tester);
    },
  );

  testWidgets('retroactive control is disabled without enough coins', (
    tester,
  ) async {
    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 5,
        sourceEventId: 'small-reward',
        localDate: LocalDate(2026, 12, 30),
      ),
    );
    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();
    expect(find.text('Used this week: 0 of 2'), findsOneWidget);
    expect(find.text('You need 10 Zen Coins for this spend.'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('economy-retroactive-button')),
    );
    expect(button.onPressed, isNull);
    expect(await repository.readEntries(), hasLength(1));

    await disposeModule(tester);
  });

  testWidgets('scoreboard coin carries the T5 idle-glow package', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: EconomyModuleView(
            economyRepository: repository,
            economyService: service,
            localDayService: localDay,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey('economy-chakra-idle-glow')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('zen-animation-chakra_idle_glow-0')),
      findsOneWidget,
    );
    await disposeModule(tester);
  });

  testWidgets('standalone scoreboard page provides the app bar entrypoint', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: EconomyScoreboardPage(
          economyRepository: repository,
          economyService: service,
          localDayService: localDay,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Zen coins'), findsWidgets);
    expect(find.byKey(const Key('economy-module')), findsOneWidget);
    await disposeModule(tester);
  });

  testWidgets('recent ledger defaults to the latest five and expands all', (
    tester,
  ) async {
    for (var i = 0; i < 7; i++) {
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: i + 1,
          sourceEventId: 'ledger-limit-$i',
          localDate: LocalDate(2026, 12, 30 - i),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 18 - i),
        ),
      );
    }
    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('economy-ledger-timeline-card')),
      findsOneWidget,
    );
    expect(find.byType(ZenTimelineTextItem), findsNWidgets(5));
    expect(find.text('Show all 7 entries'), findsOneWidget);

    await tapKey(tester, const Key('economy-ledger-toggle'));
    expect(find.byType(ZenTimelineTextItem), findsNWidgets(7));
    expect(find.text('Show last 5'), findsOneWidget);

    await tapKey(tester, const Key('economy-ledger-toggle'));
    expect(find.byType(ZenTimelineTextItem), findsNWidgets(5));
    await disposeModule(tester);
  });
}

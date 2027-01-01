import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/features/feedback/activity_feedback_overlay.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

ZenRewardAppend _reward({
  int id = 7,
  int amount = 20,
  int balanceBefore = 30,
  int balanceAfter = 50,
  ZenTransactionKind kind = ZenTransactionKind.workout,
  String sourceEventId = 'workout_session:1',
}) {
  final entry = ZenLedgerEntry(
    id: id,
    kind: kind,
    amount: amount,
    sourceEventId: sourceEventId,
    exerciseId: null,
    exerciseName: null,
    effort: EffortTier.steady,
    note: null,
    localDate: LocalDate(2026, 12, 30),
    createdAtUtc: DateTime.utc(2026, 12, 30, 12),
    balanceAfter: balanceAfter,
  );
  return ZenRewardAppend(
    entry: entry,
    balanceBefore: balanceBefore,
    balanceAfter: balanceAfter,
  );
}

Future<FeedbackService> _feedback() async {
  final service = FeedbackService(
    store: InMemoryFeedbackSettingsStore(),
    platform: const NoopFeedbackPlatform(),
  );
  await service.load();
  return service;
}

void main() {
  testWidgets('logged confirmation appears once and auto-dismisses', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.byKey(const Key('activity-feedback-card')), findsOneWidget);
    expect(find.byKey(const Key('activity-feedback-logged')), findsOneWidget);
    expect(find.text('Logged'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('reward reveal uses ledger amount and balance count-up', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    rewards.add(_reward());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.text('+20 Zen Coins'), findsOneWidget);
    final midBalance = tester
        .widget<Text>(find.byKey(const Key('activity-feedback-balance')))
        .data;
    expect(midBalance, isNot('0'));
    expect(midBalance, isNotNull);

    await tester.pump(const Duration(milliseconds: 720));
    expect(
      tester
          .widget<Text>(find.byKey(const Key('activity-feedback-balance')))
          .data,
      '50',
    );

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('reward card replaces a plain logged card for the same save', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Logged'), findsOneWidget);

    rewards.add(_reward(amount: 5, balanceBefore: 30, balanceAfter: 35));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('Logged'), findsNothing);
    expect(find.text('+5 Zen Coins'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('reduced motion shows the final balance without count-up', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) {
          final media = MediaQuery.maybeOf(context) ?? const MediaQueryData();
          return MediaQuery(
            data: media.copyWith(disableAnimations: true),
            child: ActivityFeedbackOverlay(
              feedback: feedback,
              rewardAppends: rewards.stream,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    rewards.add(_reward(balanceBefore: 30, balanceAfter: 50));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(find.text('+20 Zen Coins'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('activity-feedback-balance')))
          .data,
      '50',
    );

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('overlay disposal cancels subscriptions and controller', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byKey(const Key('activity-feedback-card')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    // No pending timers/animations remain after disposal.
    rewards.add(_reward());
    await tester.pump();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });
  testWidgets('a second save is not lost while a logged card is showing', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Logged'), findsOneWidget);

    // A second zero-coin save while the first card is still visible must not
    // be silently dropped by the overlay.
    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.byKey(const Key('activity-feedback-card')), findsOneWidget);
    expect(find.text('Logged'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('a logged save queues behind a visible reward card', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    rewards.add(_reward());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('+20 Zen Coins'), findsOneWidget);

    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('activity-feedback-logged')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });
  testWidgets('a reward upgrades its queued logged card, not an earlier one', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards.stream,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: Text('Home'))),
      ),
    );
    await tester.pump();

    // Save A: plain logged card is currently visible. Save B's logged arrives
    // while A is still showing, so B is queued. B's reward must upgrade B's
    // queued card, leaving A's confirmation in place.
    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    feedback.confirmLogged();
    await tester.pump();
    rewards.add(_reward(id: 9, amount: 7, balanceBefore: 30, balanceAfter: 37));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('+7 Zen Coins'), findsNothing);
    expect(find.text('Logged'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('+7 Zen Coins'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });
}

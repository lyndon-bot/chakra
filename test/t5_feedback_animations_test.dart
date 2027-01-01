import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/features/animations/zen_animation_package.dart';
import 'package:zen_monkey/features/animations/zen_frame_animation.dart';
import 'package:zen_monkey/features/feedback/activity_feedback_overlay.dart';
import 'package:zen_monkey/features/feedback/feedback_service.dart';
import 'package:zen_monkey/features/feedback/feedback_settings.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

ZenRewardAppend _reward({int id = 7, int amount = 20}) {
  final entry = ZenLedgerEntry(
    id: id,
    kind: ZenTransactionKind.workout,
    amount: amount,
    sourceEventId: 'workout_session:$id',
    exerciseId: null,
    exerciseName: null,
    effort: EffortTier.steady,
    note: null,
    localDate: LocalDate(2026, 12, 30),
    createdAtUtc: DateTime.utc(2026, 12, 30, 12),
    balanceAfter: 50,
  );
  return ZenRewardAppend(entry: entry, balanceBefore: 30, balanceAfter: 50);
}

Future<FeedbackService> _feedback() async {
  final service = FeedbackService(
    store: InMemoryFeedbackSettingsStore(),
    platform: const NoopFeedbackPlatform(),
  );
  await service.load();
  return service;
}

Widget _overlayApp({
  required FeedbackService feedback,
  required Stream<ZenRewardAppend> rewards,
  bool reduceMotion = false,
}) {
  return MaterialApp(
    theme: buildZenTheme(),
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: ActivityFeedbackOverlay(
          feedback: feedback,
          rewardAppends: rewards,
          child: child ?? const SizedBox.shrink(),
        ),
      );
    },
    home: const Scaffold(body: Center(child: Text('Home'))),
  );
}

void main() {
  testWidgets('logging a save plays the one-shot T5 burst', (tester) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      _overlayApp(feedback: feedback, rewards: rewards.stream),
    );
    await tester.pump();
    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ZenFrameAnimation &&
            widget.package == zenDataAddBurstAnimation,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ZenFrameAnimation &&
            widget.package == zenChakraIgniteAnimation,
      ),
      findsNothing,
    );
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('a reward plays burst and chakra ignite once', (tester) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      _overlayApp(feedback: feedback, rewards: rewards.stream),
    );
    await tester.pump();
    rewards.add(_reward());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ZenFrameAnimation &&
            widget.package == zenDataAddBurstAnimation,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ZenFrameAnimation &&
            widget.package == zenChakraIgniteAnimation,
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });

  testWidgets('reduced motion skips burst and keeps the static bead', (
    tester,
  ) async {
    final feedback = await _feedback();
    addTearDown(feedback.dispose);
    final rewards = StreamController<ZenRewardAppend>.broadcast();
    addTearDown(rewards.close);

    await tester.pumpWidget(
      _overlayApp(
        feedback: feedback,
        rewards: rewards.stream,
        reduceMotion: true,
      ),
    );
    await tester.pump();
    feedback.confirmLogged();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-0')),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ZenFrameAnimation &&
            widget.package == zenDataAddBurstAnimation,
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);

    rewards.add(_reward());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(
      find.byKey(const ValueKey('zen-animation-chakra_ignite-19')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('zen-animation-data_add_burst-0')),
      findsNothing,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feedback-card')), findsNothing);
  });
}

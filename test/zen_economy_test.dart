import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/exercise_saves.dart';
import 'package:zen_monkey/review/zen_economy.dart';

void main() {
  test('final rules map workout effort to 10/20/30 Zen Coins', () {
    expect(ZenCoinRules.workoutReward(ExerciseIntensity.light), 10);
    expect(ZenCoinRules.workoutReward(ExerciseIntensity.steady), 20);
    expect(ZenCoinRules.workoutReward(ExerciseIntensity.hard), 30);
    expect(ZenCoinRules.mealWithThreeColors, 5);
    expect(ZenCoinRules.sleepTarget, 10);
    expect(ZenCoinRules.hydrationTarget, 5);
    expect(ZenCoinRules.weeklyFullAttendance, 50);
    expect(ZenCoinRules.blindSpotFreeWeek, 30);
  });

  test('workout completions append once and build a workout streak', () async {
    final directory = await Directory.systemTemp.createTemp('zen-ledger-');
    addTearDown(() => directory.delete(recursive: true));
    final store = ZenLedgerStore(directoryProvider: () async => directory);
    expect((await store.loadWallet()).balance, 0);

    await store.recordWorkout(
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
      intensity: ExerciseIntensity.light,
      at: DateTime(2026, 1, 1, 10),
    );
    await store.recordWorkout(
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
      intensity: ExerciseIntensity.steady,
      at: DateTime(2026, 1, 2, 10),
    );
    await store.recordWorkout(
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
      intensity: ExerciseIntensity.hard,
      at: DateTime(2026, 1, 3, 10),
    );

    var wallet = await store.loadWallet();
    expect(wallet.balance, 60);
    expect(wallet.totalEarned, 60);
    expect(wallet.completedPracticeCount, 3);
    expect(wallet.currentWorkoutStreak(now: DateTime(2026, 1, 3, 20)), 3);
    expect(wallet.recentEntries.first.localDate, '2026-01-03');
    expect(wallet.recentEntries.first.balanceAfter, 60);

    final duplicate = await store.recordWorkout(
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
      intensity: ExerciseIntensity.hard,
      at: DateTime(2026, 1, 4, 10),
      sourceEventId: 'workout:Leg_Press:duplicate',
    );
    await store.recordWorkout(
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
      intensity: ExerciseIntensity.hard,
      at: DateTime(2026, 1, 4, 11),
      sourceEventId: 'workout:Leg_Press:duplicate',
    );
    wallet = await store.loadWallet();
    expect(duplicate.balance, 90);
    expect(wallet.balance, 90);
    expect(wallet.completedPracticeCount, 4);
  });

  test(
    'negative balance is rejected and history is never auto-awarded',
    () async {
      final directory = await Directory.systemTemp.createTemp('zen-ledger-');
      addTearDown(() => directory.delete(recursive: true));
      final store = ZenLedgerStore(directoryProvider: () async => directory);
      final empty = await store.loadWallet();
      expect(empty.entries, isEmpty);
      expect(empty.balance, 0);

      await expectLater(
        store.append(
          const ZenCoinEntry(
            id: 'spend-1',
            kind: 'spend',
            amount: -10,
            sourceEventId: 'spend:philosophy-card',
            createdAt: '2026-01-01T00:00:00.000Z',
            localDate: '2026-01-01',
            note: 'Review spend',
          ),
        ),
        throwsStateError,
      );
      expect((await store.loadWallet()).entries, isEmpty);
    },
  );

  test('ledger persists as append-only JSON entries', () async {
    final directory = await Directory.systemTemp.createTemp('zen-ledger-');
    addTearDown(() => directory.delete(recursive: true));
    final store = ZenLedgerStore(directoryProvider: () async => directory);
    await store.recordWorkout(
      exerciseId: 'Ab_Crunch_Machine',
      exerciseName: 'Ab Crunch Machine',
      intensity: ExerciseIntensity.steady,
      at: DateTime(2026, 2, 1, 9),
    );
    final reloaded = ZenLedgerStore(directoryProvider: () async => directory);
    final wallet = await reloaded.loadWallet();
    expect(wallet.entries, hasLength(1));
    expect(wallet.entries.single.exerciseName, 'Ab Crunch Machine');
    expect(wallet.entries.single.effort, 'steady');
    expect(wallet.balance, 20);
    final file = File('${directory.path}/zen_ledger.json');
    expect(await file.exists(), isTrue);
  });
}

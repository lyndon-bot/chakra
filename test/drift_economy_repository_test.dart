import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' as db;
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';

import 'support/test_database.dart';

ZenLedgerEntryDraft _draft({
  required ZenTransactionKind kind,
  required int amount,
  required String sourceEventId,
  required LocalDate localDate,
  DateTime? occurredAtUtc,
  String? exerciseId,
  String? exerciseName,
  EffortTier? effort,
  String? note,
}) {
  return ZenLedgerEntryDraft(
    kind: kind,
    amount: amount,
    sourceEventId: sourceEventId,
    exerciseId: exerciseId,
    exerciseName: exerciseName,
    effort: effort,
    note: note,
    localDate: localDate,
    occurredAtUtc: occurredAtUtc ?? DateTime.utc(2026, 12, 30, 18),
  );
}

void main() {
  setUpAll(configureTestSqlite);

  late db.AppDatabase database;
  late DriftEconomyRepository repository;

  setUp(() {
    database = memoryDatabase();
    repository = DriftEconomyRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'appends a reward once, stores context, and returns the sum balance',
    () async {
      final occurred = DateTime.utc(2026, 12, 30, 17, 15);
      final result = await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: 20,
          sourceEventId: 'workout_session:7',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: occurred,
          exerciseId: 'Leg_Press',
          exerciseName: 'Leg Press',
          effort: EffortTier.steady,
          note: 'Workout completed',
        ),
      );
      expect(result, isA<ZenLedgerAppended>());
      final appended = result as ZenLedgerAppended;
      expect(appended.balance, 20);
      final entry = appended.entry;
      expect(entry.id, greaterThan(0));
      expect(entry.kind, ZenTransactionKind.workout);
      expect(entry.amount, 20);
      expect(entry.sourceEventId, 'workout_session:7');
      expect(entry.exerciseId, 'Leg_Press');
      expect(entry.exerciseName, 'Leg Press');
      expect(entry.effort, EffortTier.steady);
      expect(entry.note, 'Workout completed');
      expect(entry.localDate, LocalDate(2026, 12, 30));
      expect(entry.createdAtUtc, occurred);
      expect(entry.balanceAfter, 20);

      final found = await repository.findEntryBySourceEventId(
        'workout_session:7',
      );
      expect(found, isNotNull);
      expect(found!.id, entry.id);
      expect(found.amount, 20);

      final rows = await database.select(database.zenTransactions).get();
      expect(rows, hasLength(1));
      expect(rows.single.kind, 'workout');
      expect(rows.single.effort, 'steady');
      expect(rows.single.localDate, '2026-12-30');
    },
  );

  test(
    'duplicate source events are idempotent and never insert twice',
    () async {
      final first = await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.mealColors,
          amount: 5,
          sourceEventId: 'meal_colors:3',
          localDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(first, isA<ZenLedgerAppended>());
      final duplicate = await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.mealColors,
          amount: 5,
          sourceEventId: 'meal_colors:3',
          localDate: LocalDate(2026, 12, 31),
        ),
      );
      expect(duplicate, isA<ZenLedgerDuplicateSourceEvent>());
      final existing =
          (duplicate as ZenLedgerDuplicateSourceEvent).existingEntry;
      expect(existing.id, (first as ZenLedgerAppended).entry.id);
      expect(existing.localDate, LocalDate(2026, 12, 30));
      expect(await repository.readEntries(), hasLength(1));
      expect(await repository.readBalance(), isA<ZenLedgerBalance>());
      expect((await repository.readBalance()).balance, 5);
    },
  );

  test(
    'balance is the sum and through is an inclusive local-date endpoint',
    () async {
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: 10,
          sourceEventId: 'w:1',
          localDate: LocalDate(2026, 12, 29),
          occurredAtUtc: DateTime.utc(2026, 12, 29, 10),
        ),
      );
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.workout,
          amount: 20,
          sourceEventId: 'w:2',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
        ),
      );
      await repository.appendEntry(
        _draft(
          kind: ZenTransactionKind.spend,
          amount: -5,
          sourceEventId: 'spend:1',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 11),
        ),
      );

      final current = await repository.readBalance();
      expect(current.balance, 25);
      expect(current.totalEarned, 30);
      expect(current.totalSpent, 5);
      expect(current.through, isNull);

      final through29 = await repository.readBalance(
        through: LocalDate(2026, 12, 29),
      );
      expect(through29.balance, 10);
      expect(through29.totalEarned, 10);
      expect(through29.totalSpent, 0);
      expect(through29.through, LocalDate(2026, 12, 29));

      final through30 = await repository.readBalance(
        through: LocalDate(2026, 12, 30),
      );
      expect(through30.balance, 25);
      expect(through30.totalEarned, 30);
      expect(through30.totalSpent, 5);
    },
  );

  test('spending that would make the balance negative is rejected', () async {
    final rejected = await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.spend,
        amount: -10,
        sourceEventId: 'spend:empty',
        localDate: LocalDate(2026, 12, 30),
      ),
    );
    expect(rejected, isA<ZenLedgerInsufficientBalance>());
    final insufficient = rejected as ZenLedgerInsufficientBalance;
    expect(insufficient.balance, 0);
    expect(insufficient.requestedAmount, -10);
    expect(await repository.readEntries(), isEmpty);

    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 10,
        sourceEventId: 'w:10',
        localDate: LocalDate(2026, 12, 30),
      ),
    );
    final exact = await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.spend,
        amount: -10,
        sourceEventId: 'spend:exact',
        localDate: LocalDate(2026, 12, 30),
      ),
    );
    expect(exact, isA<ZenLedgerAppended>());
    expect((exact as ZenLedgerAppended).balance, 0);
    expect((exact.entry).balanceAfter, 0);

    final belowZero = await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.spend,
        amount: -1,
        sourceEventId: 'spend:below',
        localDate: LocalDate(2026, 12, 30),
      ),
    );
    expect(belowZero, isA<ZenLedgerInsufficientBalance>());
    expect((await repository.readBalance()).balance, 0);
    expect(await repository.readEntries(), hasLength(2));
  });

  test('invalid draft invariants fail before any write', () async {
    Future<void> expectInvariant(ZenLedgerEntryDraft draft, String code) async {
      await expectLater(
        repository.appendEntry(draft),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            code,
          ),
        ),
      );
    }

    final date = LocalDate(2026, 12, 30);
    await expectInvariant(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 10,
        sourceEventId: ' ',
        localDate: date,
      ),
      'source_event_id_required',
    );
    await expectInvariant(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 0,
        sourceEventId: 'zero',
        localDate: date,
      ),
      'amount_non_zero',
    );
    await expectInvariant(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: -10,
        sourceEventId: 'wrong-sign-reward',
        localDate: date,
      ),
      'amount_sign_mismatch',
    );
    await expectInvariant(
      _draft(
        kind: ZenTransactionKind.spend,
        amount: 10,
        sourceEventId: 'wrong-sign-spend',
        localDate: date,
      ),
      'amount_sign_mismatch',
    );
    expect(await repository.readEntries(), isEmpty);
  });

  test('watch streams are reactive and ordered newest first', () async {
    final balances = <int>[];
    final subscriptions = <StreamSubscription<int>>[];
    final subscription = repository.watchBalance().listen(balances.add);
    subscriptions.add(subscription);
    await pumpEventQueue();
    expect(balances, [0]);

    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 20,
        sourceEventId: 'w:stream',
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
      ),
    );
    await pumpEventQueue();
    expect(balances, [0, 20]);

    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.mealColors,
        amount: 5,
        sourceEventId: 'meal:stream',
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
      ),
    );
    await pumpEventQueue();
    expect(balances, [0, 20, 25]);

    final entries = await repository.watchEntries(limit: 1).first;
    expect(entries, hasLength(1));
    expect(entries.single.sourceEventId, 'meal:stream');
    final all = await repository.watchEntries(limit: 10).first;
    expect(all.map((entry) => entry.sourceEventId), [
      'meal:stream',
      'w:stream',
    ]);

    final rangeEntries = await repository.readEntries(
      range: LocalDateRange(
        start: LocalDate(2026, 12, 30),
        end: LocalDate(2026, 12, 30),
      ),
    );
    expect(rangeEntries.map((entry) => entry.sourceEventId), [
      'w:stream',
      'meal:stream',
    ]);

    for (final item in subscriptions) {
      await item.cancel();
    }
  });

  test('scoreboard read model delegates to the D-07 domain', () async {
    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 20,
        sourceEventId: 'w:day1',
        localDate: LocalDate(2026, 12, 29),
        occurredAtUtc: DateTime.utc(2026, 12, 29, 9),
      ),
    );
    await repository.appendEntry(
      _draft(
        kind: ZenTransactionKind.workout,
        amount: 30,
        sourceEventId: 'w:day2',
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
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

    final scoreboard = await repository.readScoreboard(
      today: LocalDate(2026, 12, 30),
    );
    expect(scoreboard.balance, 50);
    expect(scoreboard.totalEarned, 55);
    expect(scoreboard.totalSpent, 5);
    expect(scoreboard.completedPracticeCount, 2);
    expect(scoreboard.currentWorkoutStreak, 2);
    expect(scoreboard.lastWorkoutLocalDate, LocalDate(2026, 12, 30));

    final broken = await repository.readScoreboard(
      today: LocalDate(2027, 1, 5),
    );
    expect(broken.currentWorkoutStreak, 0);
    expect(broken.completedPracticeCount, 2);
    expect(broken.lastWorkoutLocalDate, LocalDate(2026, 12, 30));
  });
}

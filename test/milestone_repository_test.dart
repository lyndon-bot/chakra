import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/drift_milestone_repository.dart';
import 'package:zen_monkey/data/repositories/milestone_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/quote_test_support.dart';
import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late DriftMilestoneRepository repository;

  setUp(() async {
    database = memoryDatabase();
    repository = DriftMilestoneRepository(database);
    await insertMinimalQuote(database, 'Q-033');
    await insertMinimalQuote(database, 'Q-049');
  });

  tearDown(() async {
    await database.close();
  });

  test('recordMilestone is idempotent by stable key', () async {
    final triggeredAt = DateTime.utc(2026, 12, 30, 12);
    final first = await repository.recordMilestone(
      MilestoneDraft(
        milestoneKey: 'hundred_cumulative_workouts',
        triggeredAtUtc: triggeredAt,
        quoteId: 'Q-033',
      ),
    );
    expect(first, isA<MilestoneRecorded>());
    final recorded = (first as MilestoneRecorded).milestone;
    expect(recorded.milestoneKey, 'hundred_cumulative_workouts');
    expect(recorded.quoteId, 'Q-033');
    expect(recorded.triggeredAtUtc, triggeredAt);
    expect(recorded.seen, isFalse);

    final second = await repository.recordMilestone(
      MilestoneDraft(
        milestoneKey: 'hundred_cumulative_workouts',
        triggeredAtUtc: DateTime.utc(2026, 12, 31, 12),
        quoteId: 'Q-049',
      ),
    );
    expect(second, isA<MilestoneAlreadyRecorded>());
    final existing = (second as MilestoneAlreadyRecorded).milestone;
    expect(existing.id, recorded.id);
    expect(existing.quoteId, 'Q-033');
    expect(existing.triggeredAtUtc, triggeredAt);

    final rows = await database.select(database.milestones).get();
    expect(rows, hasLength(1));
  });

  test(
    'recordMilestone validates key and linked quote without writing',
    () async {
      await expectLater(
        repository.recordMilestone(
          MilestoneDraft(
            milestoneKey: '   ',
            triggeredAtUtc: DateTime.utc(2026, 12, 30),
            quoteId: 'Q-033',
          ),
        ),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'milestone_key_required',
          ),
        ),
      );
      await expectLater(
        repository.recordMilestone(
          MilestoneDraft(
            milestoneKey: 'hundred_cumulative_workouts',
            triggeredAtUtc: DateTime.utc(2026, 12, 30),
            quoteId: 'Q-999',
          ),
        ),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'milestone_quote_not_found',
          ),
        ),
      );
      expect(await database.select(database.milestones).get(), isEmpty);

      final noQuote = await repository.recordMilestone(
        MilestoneDraft(
          milestoneKey: 'seven_consecutive_four_dimension_targets',
          triggeredAtUtc: DateTime.utc(2026, 12, 30),
          quoteId: null,
        ),
      );
      expect(noQuote, isA<MilestoneRecorded>());
      expect((noQuote as MilestoneRecorded).milestone.quoteId, isNull);
    },
  );

  test('watch/find/markSeen/markAllSeen expose seen state', () async {
    final first = await repository.recordMilestone(
      MilestoneDraft(
        milestoneKey: 'hundred_cumulative_workouts',
        triggeredAtUtc: DateTime.utc(2026, 12, 30, 10),
        quoteId: 'Q-033',
      ),
    );
    final second = await repository.recordMilestone(
      MilestoneDraft(
        milestoneKey: 'seven_consecutive_four_dimension_targets',
        triggeredAtUtc: DateTime.utc(2026, 12, 30, 12),
        quoteId: 'Q-049',
      ),
    );
    final firstMilestone = (first as MilestoneRecorded).milestone;
    final secondMilestone = (second as MilestoneRecorded).milestone;

    final all = await repository.watchMilestones().first;
    expect(all.map((milestone) => milestone.id).toList(), [
      secondMilestone.id,
      firstMilestone.id,
    ]);
    final unseen = await repository.watchMilestones(unseenOnly: true).first;
    expect(unseen, hasLength(2));
    expect(await repository.watchMilestones(unseenOnly: false).first, isEmpty);
    expect(
      (await repository.findMilestone('hundred_cumulative_workouts'))!.id,
      firstMilestone.id,
    );
    expect(await repository.findMilestone('not-a-milestone'), isNull);

    await repository.markSeen(firstMilestone.id);
    expect(
      await repository.watchMilestones(unseenOnly: true).first,
      hasLength(1),
    );
    expect(
      await repository.watchMilestones(unseenOnly: false).first,
      hasLength(1),
    );
    await expectLater(
      repository.markSeen(9999),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'milestone_not_found',
        ),
      ),
    );

    await repository.markAllSeen();
    expect(await repository.watchMilestones(unseenOnly: true).first, isEmpty);
    expect(
      await repository.watchMilestones(unseenOnly: false).first,
      hasLength(2),
    );
  });
}

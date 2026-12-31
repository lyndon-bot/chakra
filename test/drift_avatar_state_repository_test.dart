import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/avatar_state_repository.dart';
import 'package:zen_monkey/data/repositories/drift_avatar_state_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late DriftAvatarStateRepository repository;

  setUp(() {
    database = memoryDatabase();
    repository = DriftAvatarStateRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  AvatarState sampleState({
    int? stage = 3,
    double? coatQuality = 75.0,
    double? postureScore = 75.0,
    double? auraLevel = 75.0,
    double? zenStability = 75.0,
    Map<String, Object?> dimensionState = const {
      'schema_version': 1,
      'nested': {'ok': true},
    },
    DateTime? lastComputedAtUtc,
  }) {
    return AvatarState(
      stage: stage,
      muscleProfile: const {'chest': 1.0, 'upper-back': 0.0},
      coatQuality: coatQuality,
      postureScore: postureScore,
      auraLevel: auraLevel,
      zenStability: zenStability,
      dimensionState: dimensionState,
      lastComputedAtUtc: lastComputedAtUtc ?? DateTime.utc(2026, 12, 30, 12),
    );
  }

  test('read is null and watch emits null before first compute', () async {
    expect(await repository.readAvatarState(), isNull);

    final emissions = <AvatarState?>[];
    final subscription = repository.watchAvatarState().listen(emissions.add);
    await pumpEventQueue();
    expect(emissions, [null]);

    final state = sampleState();
    await repository.saveAvatarState(state);
    await pumpEventQueue();
    expect(emissions.length, 2);
    expect(emissions.last?.stage, 3);
    expect(emissions.last?.dimensionState['schema_version'], 1);
    await subscription.cancel();
  });

  test('save and read preserve values and nullable unknown fields', () async {
    final computedAt = DateTime.utc(2026, 12, 30, 12, 30);
    await repository.saveAvatarState(
      AvatarState(
        stage: null,
        muscleProfile: const {},
        coatQuality: null,
        postureScore: null,
        auraLevel: null,
        zenStability: null,
        dimensionState: const {'schema_version': 1},
        lastComputedAtUtc: computedAt,
      ),
    );
    final read = await repository.readAvatarState();
    expect(read, isNotNull);
    expect(read!.stage, isNull);
    expect(read.coatQuality, isNull);
    expect(read.postureScore, isNull);
    expect(read.auraLevel, isNull);
    expect(read.zenStability, isNull);
    expect(read.muscleProfile, isEmpty);
    expect(read.dimensionState, {'schema_version': 1});
    expect(read.lastComputedAtUtc, computedAt);
    expect(read.lastComputedAtUtc!.isUtc, isTrue);

    await repository.saveAvatarState(
      sampleState(
        stage: 4,
        coatQuality: null,
        postureScore: 82.3,
        auraLevel: null,
        zenStability: null,
      ),
    );
    final updated = await repository.readAvatarState();
    expect(updated!.stage, 4);
    expect(updated.coatQuality, isNull);
    expect(updated.postureScore, 82.3);
    expect(updated.auraLevel, isNull);
    expect(updated.zenStability, isNull);
    expect(updated.muscleProfile, {'chest': 1.0, 'upper-back': 0.0});
  });

  test('save replaces the single logical derived-state row', () async {
    await repository.saveAvatarState(sampleState(stage: 2));
    await repository.saveAvatarState(sampleState(stage: 5));

    final rows = await database.select(database.monkeyState).get();
    expect(rows.length, 1);
    final read = await repository.readAvatarState();
    expect(read!.stage, 5);

    // If legacy/corrupt rows exist, save keeps one current row.
    await database
        .into(database.monkeyState)
        .insert(const MonkeyStateCompanion());
    final before = await database.select(database.monkeyState).get();
    expect(before.length, 2);
    await repository.saveAvatarState(sampleState(stage: 2));
    final after = await database.select(database.monkeyState).get();
    expect(after.length, 1);
    expect((await repository.readAvatarState())!.stage, 2);
  });

  test('rejects out-of-range stage and scores', () async {
    await expectLater(
      repository.saveAvatarState(sampleState(stage: 0)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'avatar_stage_range',
        ),
      ),
    );
    await expectLater(
      repository.saveAvatarState(sampleState(stage: 6)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'avatar_stage_range',
        ),
      ),
    );
    await expectLater(
      repository.saveAvatarState(sampleState(zenStability: double.nan)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'zen_stability_range',
        ),
      ),
    );
    await expectLater(
      repository.saveAvatarState(sampleState(coatQuality: 100.1)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'coat_quality_range',
        ),
      ),
    );
    await expectLater(
      repository.saveAvatarState(sampleState(postureScore: -0.1)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'posture_score_range',
        ),
      ),
    );
    await expectLater(
      repository.saveAvatarState(sampleState(auraLevel: 101)),
      throwsA(
        isA<RepositoryInvariantException>().having(
          (error) => error.code,
          'code',
          'aura_level_range',
        ),
      ),
    );
    expect(await repository.readAvatarState(), isNull);
  });

  test(
    'rejects non-serializable dimension state and invalid muscle profile',
    () async {
      await expectLater(
        repository.saveAvatarState(
          sampleState(dimensionState: {'bad': Object()}),
        ),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'avatar_dimension_state_not_serializable',
          ),
        ),
      );
      final invalidProfile = AvatarState(
        stage: null,
        muscleProfile: const {'': 1.0},
        coatQuality: null,
        postureScore: null,
        auraLevel: null,
        zenStability: null,
        dimensionState: const {},
        lastComputedAtUtc: null,
      );
      await expectLater(
        repository.saveAvatarState(invalidProfile),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'avatar_muscle_profile_invalid',
          ),
        ),
      );
    },
  );
}

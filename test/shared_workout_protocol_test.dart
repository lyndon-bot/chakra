import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/shared_workout/shared_workout_protocol.dart';

void main() {
  test('presence round-trips stage and minimal session summary', () {
    final presence = SharedWorkoutPresence(
      monkeyStage: 4,
      session: const SharedWorkoutSessionSummary(
        kind: WorkoutKind.strength,
        durationMin: 35,
        completedSets: 5,
        totalSets: 7,
      ),
      sentAtUtc: DateTime.utc(2026, 12, 31, 20, 15),
    );
    final encoded = encodeSharedWorkoutPresence(presence);
    final decoded = decodeSharedWorkoutMessage(encoded);
    expect(decoded, isA<SharedWorkoutPresenceMessage>());
    final value = (decoded as SharedWorkoutPresenceMessage).presence;
    expect(value.monkeyStage, 4);
    expect(value.session?.kind, WorkoutKind.strength);
    expect(value.session?.durationMin, 35);
    expect(value.session?.completedSets, 5);
    expect(value.session?.totalSets, 7);
    expect(value.sentAtUtc, DateTime.utc(2026, 12, 31, 20, 15));
  });

  test('cheer round-trips and malformed/unknown lines are ignored', () {
    final encoded = encodeSharedWorkoutCheer(
      const SharedWorkoutCheer(message: 'Strong set'),
    );
    final decoded = decodeSharedWorkoutMessage(encoded);
    expect(decoded, isA<SharedWorkoutCheerMessage>());
    expect((decoded as SharedWorkoutCheerMessage).cheer.message, 'Strong set');

    expect(decodeSharedWorkoutMessage('not json'), isNull);
    expect(
      decodeSharedWorkoutMessage('{"protocol":99,"type":"cheer"}'),
      isNull,
    );
    expect(
      decodeSharedWorkoutMessage(
        '{"protocol":1,"type":"presence","monkeyStage":2,"sentAtUtc":"2026-12-31T20:00:00Z"}',
      ),
      isA<SharedWorkoutPresenceMessage>(),
    );
  });

  test('protocol never includes notes or profile fields', () {
    final presence = SharedWorkoutPresence(
      monkeyStage: 2,
      session: const SharedWorkoutSessionSummary(
        kind: WorkoutKind.cardio,
        durationMin: 20,
        completedSets: 0,
        totalSets: 0,
      ),
      sentAtUtc: DateTime.utc(2026, 12, 31),
    );
    final json = encodeSharedWorkoutPresence(presence).toLowerCase();
    expect(json, isNot(contains('notes')));
    expect(json, isNot(contains('profile')));
    expect(json, isNot(contains('name')));
    expect(json, isNot(contains('weight')));
  });
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/shared_workout/shared_workout_protocol.dart';

SharedWorkoutLatestSet? _parseLatest(Map<String, Object?> raw) =>
    SharedWorkoutLatestSet.fromJson(raw);

SharedWorkoutQueue? _parseQueue(Map<String, Object?> raw) {
  final decoded = decodeSharedWorkoutMessage(
    jsonEncode({
      'protocol': sharedWorkoutProtocolVersion,
      'type': 'queue',
      ...raw,
    }),
  );
  return decoded is SharedWorkoutQueueMessage ? decoded.queue : null;
}

void main() {
  test('presence v2 round-trips summary, active item, and latest set', () {
    final presence = SharedWorkoutPresence(
      monkeyStage: 4,
      session: const SharedWorkoutSessionSummary(
        kind: WorkoutKind.strength,
        durationMin: 35,
        completedSets: 5,
        totalSets: 7,
      ),
      activeItem: const SharedWorkoutActiveItemSummary(
        queueItemId: 'item-1',
        completedSets: 3,
        latestSet: SharedWorkoutLatestSet(
          reps: 8,
          load: WorkoutLoad.external(value: 50, unit: WeightUnit.kg),
          rpe: 7.5,
        ),
      ),
      sentAtUtc: DateTime.utc(2027, 1, 1, 20, 15),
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
    expect(value.activeItem?.queueItemId, 'item-1');
    expect(value.activeItem?.completedSets, 3);
    expect(value.activeItem?.latestSet?.reps, 8);
    expect(value.activeItem?.latestSet?.load?.mode, LoadMode.external);
    expect(value.activeItem?.latestSet?.load?.value, 50);
    expect(value.activeItem?.latestSet?.load?.unit, WeightUnit.kg);
    expect(value.activeItem?.latestSet?.rpe, 7.5);
    expect(value.sentAtUtc, DateTime.utc(2027, 1, 1, 20, 15));
  });

  test(
    'cheer round-trips while v1, unknown, and malformed lines are rejected',
    () {
      final encoded = encodeSharedWorkoutCheer(
        const SharedWorkoutCheer(message: 'Strong set'),
      );
      final decoded = decodeSharedWorkoutMessage(encoded);
      expect(decoded, isA<SharedWorkoutCheerMessage>());
      expect(
        (decoded as SharedWorkoutCheerMessage).cheer.message,
        'Strong set',
      );

      expect(decodeSharedWorkoutMessage('not json'), isNull);
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 99, 'type': 'cheer', 'message': 'hi'}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 1, 'type': 'presence', 'monkeyStage': 2}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 1, 'type': 'hello', 'role': 'host'}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 1,
            'type': 'queue',
            'queueRevision': 0,
            'activeQueueItemId': null,
            'items': const [],
          }),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 1, 'type': 'consent', 'accepted': true}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 1, 'type': 'revoke'}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': '2', 'type': 'cheer', 'message': 'hi'}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({'protocol': 2, 'type': 'unknown'}),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 2,
            'type': 'presence',
            'monkeyStage': 2,
            'sentAtUtc': '2027-01-01T20:00:00Z',
            'session': 'not a summary',
          }),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 2,
            'type': 'presence',
            'monkeyStage': 2,
            'sentAtUtc': '2027-01-01T20:00:00Z',
            'session': {
              'kind': 'strength',
              'durationMin': 20,
              'completedSets': 3,
              'totalSets': 2,
            },
          }),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 2,
            'type': 'presence',
            'monkeyStage': 2,
            'sentAtUtc': '2027-01-01T20:00:00Z',
            'activeItem': {'queueItemId': 'item-1', 'completedSets': -1},
          }),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          '{"protocol":2,"type":"presence","monkeyStage":1e999,'
          '"sentAtUtc":"2027-01-01T20:00:00Z"}',
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 2,
            'type': 'presence',
            'monkeyStage': 0,
            'sentAtUtc': '2027-01-01T20:00:00Z',
          }),
        ),
        isNull,
      );
      expect(
        decodeSharedWorkoutMessage(
          jsonEncode({
            'protocol': 2,
            'type': 'presence',
            'monkeyStage': 2.5,
            'sentAtUtc': '2027-01-01T20:00:00Z',
          }),
        ),
        isNull,
      );
      expect(peekSharedWorkoutProtocolVersion('{"protocol":1,"type":"x"}'), 1);
      expect(peekSharedWorkoutProtocolVersion('{"protocol":99}'), 99);
      expect(peekSharedWorkoutProtocolVersion('{"protocol":"2"}'), isNull);
      expect(peekSharedWorkoutProtocolVersion('not json'), isNull);
    },
  );

  test('hello, consent, queue, and revoke round-trip', () {
    final hello = SharedWorkoutHello(role: SharedWorkoutRole.host);
    final helloDecoded = decodeSharedWorkoutMessage(
      encodeSharedWorkoutHello(hello),
    );
    expect(helloDecoded, isA<SharedWorkoutHelloMessage>());
    expect(
      (helloDecoded as SharedWorkoutHelloMessage).hello.role,
      SharedWorkoutRole.host,
    );
    expect(
      (decodeSharedWorkoutMessage(
                encodeSharedWorkoutHello(
                  const SharedWorkoutHello(role: SharedWorkoutRole.guest),
                ),
              )
              as SharedWorkoutHelloMessage)
          .hello
          .role,
      SharedWorkoutRole.guest,
    );

    final consent = decodeSharedWorkoutMessage(
      encodeSharedWorkoutConsent(const SharedWorkoutConsent(accepted: true)),
    );
    expect(consent, isA<SharedWorkoutConsentMessage>());
    expect((consent as SharedWorkoutConsentMessage).consent.accepted, isTrue);
    final declined = decodeSharedWorkoutMessage(
      encodeSharedWorkoutConsent(const SharedWorkoutConsent(accepted: false)),
    );
    expect(declined, isA<SharedWorkoutConsentMessage>());
    expect((declined as SharedWorkoutConsentMessage).consent.accepted, isFalse);

    final queue = SharedWorkoutQueue(
      queueRevision: 4,
      activeQueueItemId: 'q1',
      items: const [
        SharedWorkoutQueueItem(
          queueItemId: 'q1',
          exerciseId: 'Bench_Press',
          equipmentSubtypeId: 'barbell',
        ),
        SharedWorkoutQueueItem(queueItemId: 'q2', exerciseId: 'Chin-Up'),
      ],
    );
    final queueDecoded = decodeSharedWorkoutMessage(
      encodeSharedWorkoutQueue(queue),
    );
    expect(queueDecoded, isA<SharedWorkoutQueueMessage>());
    final queueValue = (queueDecoded as SharedWorkoutQueueMessage).queue;
    expect(queueValue.queueRevision, 4);
    expect(queueValue.activeQueueItemId, 'q1');
    expect(queueValue.items, hasLength(2));
    expect(queueValue.items.first.exerciseId, 'Bench_Press');
    expect(queueValue.items.first.equipmentSubtypeId, 'barbell');
    expect(queueValue.items.last.equipmentSubtypeId, isNull);
    expect(queueValue.activeItem?.queueItemId, 'q1');

    expect(
      decodeSharedWorkoutMessage(encodeSharedWorkoutRevoke()),
      isA<SharedWorkoutRevokeMessage>(),
    );
  });

  test(
    'queue rejects limits, duplicates, inconsistent active, and free text',
    () {
      List<Map<String, Object?>> items(int count) => [
        for (var i = 0; i < count; i++)
          {'queueItemId': 'q$i', 'exerciseId': 'Exercise_$i'},
      ];

      expect(_parseQueue({'queueRevision': 0, 'items': items(0)}), isNotNull);
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'q19',
          'items': items(sharedWorkoutMaxQueueItems),
        }),
        isNotNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'q0',
          'items': items(sharedWorkoutMaxQueueItems + 1),
        }),
        isNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'q1',
          'items': [
            {'queueItemId': 'q1', 'exerciseId': 'Bench_Press'},
            {'queueItemId': 'q1', 'exerciseId': 'Chin-Up'},
          ],
        }),
        isNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'missing',
          'items': [
            {'queueItemId': 'q1', 'exerciseId': 'Bench_Press'},
          ],
        }),
        isNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'q1',
          'items': [
            {'queueItemId': 'q1', 'exerciseId': 'Bench Press'},
          ],
        }),
        isNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'activeQueueItemId': 'q1',
          'items': [
            {
              'queueItemId': 'q1',
              'exerciseId': 'Bench_Press',
              'equipmentSubtypeId': 'free weights',
            },
          ],
        }),
        isNull,
      );
      expect(
        _parseQueue({
          'queueRevision': 0,
          'items': [
            {'queueItemId': '', 'exerciseId': 'Bench_Press'},
          ],
        }),
        isNull,
      );
      expect(_parseQueue({'queueRevision': -1, 'items': const []}), isNull);
      expect(
        _parseQueue({
          'queueRevision': 0,
          'items': [
            {'queueItemId': 'q1', 'exerciseId': 'Bench_Press'},
            {'queueItemId': 'q2', 'exerciseId': 'Bench_Press'},
          ],
        }),
        isNotNull,
      );
    },
  );

  test('latest set validates load modes/values and RPE range', () {
    final external = _parseLatest({
      'reps': 8,
      'load': {'mode': 'external', 'value': 50, 'unit': 'kg'},
      'rpe': 7.5,
    });
    expect(external?.reps, 8);
    expect(external?.load?.mode, LoadMode.external);
    expect(external?.load?.value, 50);
    expect(external?.load?.unit, WeightUnit.kg);
    expect(external?.rpe, 7.5);
    expect(external?.hasValues, isTrue);

    final added = _parseLatest({
      'load': {'mode': 'addedBodyweight', 'value': 10, 'unit': 'lb'},
    });
    expect(added?.load?.mode, LoadMode.addedBodyweight);
    expect(added?.load?.value, 10);
    expect(added?.load?.unit, WeightUnit.lb);

    final assisted = _parseLatest({
      'load': {'mode': 'assisted', 'value': 15.5, 'unit': 'kg'},
    });
    expect(assisted?.load?.mode, LoadMode.assisted);
    expect(assisted?.load?.value, 15.5);

    for (final mode in ['bodyweight', 'band', 'none']) {
      final value = _parseLatest({
        'load': {'mode': mode},
      });
      expect(value?.load?.mode.name, mode);
      expect(value?.load?.isNumeric, isFalse);
      final roundTrip = _parseLatest(value!.toJson());
      expect(roundTrip?.load?.mode.name, mode);
    }

    expect(
      _parseLatest({
        'load': {'mode': 'external', 'value': 50},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'external', 'unit': 'kg'},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'bodyweight', 'value': 5},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'bodyweight', 'unit': 'kg'},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'unknown'},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'external', 'value': -1, 'unit': 'kg'},
      }),
      isNull,
    );
    expect(
      _parseLatest({
        'load': {'mode': 'external', 'value': 5, 'unit': 'stone'},
      }),
      isNull,
    );
    expect(_parseLatest({'rpe': 0}), isNull);
    expect(_parseLatest({'rpe': 11}), isNull);
    expect(_parseLatest({'rpe': 7.3}), isNull);
    expect(_parseLatest({'reps': 1.5}), isNull);
    expect(_parseLatest({'reps': -1}), isNull);
    expect(_parseLatest({'reps': 'eight'}), isNull);
    expect(SharedWorkoutLatestSet.fromJson({'load': 'barbell'}), isNull);
    expect(
      SharedWorkoutActiveItemSummary.fromJson({'queueItemId': 'q1'}),
      isNull,
    );
    expect(
      SharedWorkoutActiveItemSummary.fromJson({
        'queueItemId': 'q1',
        'completedSets': 1,
        'latestSet': {'rpe': 99},
      }),
      isNull,
    );
  });

  test(
    'protocol never includes notes, profile, exercise names, or body data',
    () {
      final presence = SharedWorkoutPresence(
        monkeyStage: 2,
        session: const SharedWorkoutSessionSummary(
          kind: WorkoutKind.cardio,
          durationMin: 20,
          completedSets: 0,
          totalSets: 0,
        ),
        activeItem: const SharedWorkoutActiveItemSummary(
          queueItemId: 'q1',
          completedSets: 1,
          latestSet: SharedWorkoutLatestSet(
            reps: 8,
            load: WorkoutLoad.external(value: 40, unit: WeightUnit.kg),
            rpe: 7,
          ),
        ),
        sentAtUtc: DateTime.utc(2027, 1, 1),
      );
      final queue = SharedWorkoutQueue(
        queueRevision: 1,
        activeQueueItemId: 'q1',
        items: const [
          SharedWorkoutQueueItem(
            queueItemId: 'q1',
            exerciseId: 'Bench_Press',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      );
      final wire = [
        encodeSharedWorkoutPresence(presence),
        encodeSharedWorkoutCheer(
          const SharedWorkoutCheer(message: 'Strong set'),
        ),
        encodeSharedWorkoutHello(
          const SharedWorkoutHello(role: SharedWorkoutRole.host),
        ),
        encodeSharedWorkoutConsent(const SharedWorkoutConsent(accepted: true)),
        encodeSharedWorkoutQueue(queue),
        encodeSharedWorkoutRevoke(),
      ].join('\n').toLowerCase();
      expect(wire, isNot(contains('notes')));
      expect(wire, isNot(contains('profile')));
      expect(wire, isNot(contains('history')));
      expect(wire, isNot(contains('injury')));
      expect(wire, isNot(contains('password')));
      expect(wire, isNot(contains('bodyimage')));
      expect(wire, isNot(contains('exercisename')));
    },
  );
}

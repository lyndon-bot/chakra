import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_types.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/data/services/shared_workout_transport.dart';
import 'package:zen_monkey/domain/shared_workout/shared_workout_protocol.dart';
import 'package:zen_monkey/features/shared_workout/shared_workout_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/workout_test_support.dart';

final class _FakeTransport implements SharedWorkoutTransport {
  final _links = StreamController<SharedWorkoutLinkState>.broadcast();
  final _presence = StreamController<SharedWorkoutPresence>.broadcast();
  final _cheers = StreamController<SharedWorkoutCheer>.broadcast();
  final _controls = StreamController<SharedWorkoutControlMessage>.broadcast();
  final _problems = StreamController<SharedWorkoutProtocolProblem>.broadcast();

  final sentHello = <SharedWorkoutHello>[];
  final sentConsents = <SharedWorkoutConsent>[];
  final sentQueues = <SharedWorkoutQueue>[];
  final sentPresence = <SharedWorkoutPresence>[];
  final sentCheers = <SharedWorkoutCheer>[];
  int sentRevokes = 0;
  int disconnectCalls = 0;
  bool disposed = false;
  List<SharedWorkoutDevice> devices = const [
    SharedWorkoutDevice(address: 'AA:BB:CC:DD:EE:01', name: 'Partner phone'),
  ];

  @override
  Stream<SharedWorkoutLinkState> get linkStates => _links.stream;

  @override
  Stream<SharedWorkoutPresence> get presence => _presence.stream;

  @override
  Stream<SharedWorkoutCheer> get cheers => _cheers.stream;

  @override
  Stream<SharedWorkoutControlMessage> get controlMessages => _controls.stream;

  @override
  Stream<SharedWorkoutProtocolProblem> get protocolProblems => _problems.stream;

  void emitLink(SharedWorkoutLinkState state) => _links.add(state);

  void emitPresence(SharedWorkoutPresence presence) => _presence.add(presence);

  void emitCheer(String message) =>
      _cheers.add(SharedWorkoutCheer(message: message));

  void emitHello(SharedWorkoutRole role) =>
      _controls.add(SharedWorkoutHelloMessage(SharedWorkoutHello(role: role)));

  void emitConsent(bool accepted) => _controls.add(
    SharedWorkoutConsentMessage(SharedWorkoutConsent(accepted: accepted)),
  );

  void emitQueue(SharedWorkoutQueue queue) =>
      _controls.add(SharedWorkoutQueueMessage(queue));

  void emitProblem(SharedWorkoutProtocolProblem problem) =>
      _problems.add(problem);

  void emitRevoke() => _controls.add(const SharedWorkoutRevokeMessage());

  @override
  Future<String?> localAdapterName() async => 'Zen Host';

  @override
  Future<List<SharedWorkoutDevice>> pairedDevices() async => devices;

  @override
  Future<void> startHost() async => emitLink(SharedWorkoutLinkState.waiting);

  @override
  Future<void> join(SharedWorkoutDevice device) async =>
      emitLink(SharedWorkoutLinkState.connected);

  @override
  Future<void> sendHello(SharedWorkoutHello hello) async =>
      sentHello.add(hello);

  @override
  Future<void> sendConsent(SharedWorkoutConsent consent) async =>
      sentConsents.add(consent);

  @override
  Future<void> sendQueue(SharedWorkoutQueue queue) async =>
      sentQueues.add(queue);

  @override
  Future<void> sendRevoke() async => sentRevokes++;

  @override
  Future<void> sendPresence(SharedWorkoutPresence presence) async =>
      sentPresence.add(presence);

  @override
  Future<void> sendCheer(SharedWorkoutCheer cheer) async =>
      sentCheers.add(cheer);

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    emitLink(SharedWorkoutLinkState.disconnected);
  }

  @override
  Future<void> dispose() async {
    if (disposed) return;
    disposed = true;
    disconnectCalls++;
    await _links.close();
    await _presence.close();
    await _cheers.close();
    await _controls.close();
    await _problems.close();
  }
}

final class _FakeSessions implements WorkoutSessionRepository {
  final _sessions = StreamController<List<WorkoutSession>>.broadcast();
  final _detail = StreamController<WorkoutSessionDetail?>.broadcast();
  bool closed = false;

  void emitSessions(List<WorkoutSession> sessions) => _sessions.add(sessions);

  void emitDetail(WorkoutSessionDetail? detail) => _detail.add(detail);

  Future<void> close() async {
    if (closed) return;
    closed = true;
    await _sessions.close();
    await _detail.close();
  }

  @override
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  }) => _sessions.stream;

  @override
  Stream<WorkoutSessionDetail?> watchSession(int sessionId) => _detail.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeLibrary implements ExerciseLibraryRepository {
  _FakeLibrary(this.details);

  final Map<String, ExerciseDetail> details;

  @override
  Stream<List<ExerciseSummary>> watchExercises(ExerciseLibraryQuery query) {
    return Stream<List<ExerciseSummary>>.value(
      details.values.map((detail) => detail.summary).toList(growable: false),
    );
  }

  @override
  Future<ExerciseDetail?> readExercise(
    String exerciseId, {
    required String locale,
  }) async => details[exerciseId];
}

final class _UnusedPlans implements WorkoutPlanRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedLibrary implements ExerciseLibraryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _barbellName = LocalizedValue(
  key: 'equipment.barbell',
  text: 'Barbell',
  locale: 'en',
  usedFallback: false,
);
const _freeWeightsName = LocalizedValue(
  key: 'equipment.family.free_weights',
  text: 'Free weights',
  locale: 'en',
  usedFallback: false,
);
const _testCatalog = TaxonomyCatalog(
  muscleGroups: [],
  muscleRegions: [],
  regionIdsByGroupId: {},
  bodyAreas: [],
  bodyAreaIdsByGroupId: {},
  equipmentFamilies: [
    EquipmentFamily(
      id: 'free_weights',
      displayName: _freeWeightsName,
      sortOrder: 1,
    ),
  ],
  equipmentSubtypes: [
    EquipmentSubtype(
      id: 'barbell',
      familyId: 'free_weights',
      displayName: _barbellName,
      iconKey: null,
      sortOrder: 1,
    ),
  ],
);

late WorkoutVocabulary _vocabulary;

ExerciseSummary _summary(String id, String name) {
  return ExerciseSummary(
    id: id,
    name: LocalizedValue(
      key: 'exercise.$id',
      text: name,
      locale: 'en',
      usedFallback: false,
    ),
    summary: null,
    exerciseClass: ExerciseClass.compound,
    trainingCategory: TrainingCategory.strength,
    movementPattern: MovementPattern.horizontalPush,
    jointAction: null,
    primaryEquipmentSubtypeId: 'barbell',
    primaryEquipmentFamilyId: 'free_weights',
    equipmentSubtypeIds: const ['barbell'],
    bodyAreaIds: const [],
    targetMuscleGroupIds: const {},
    supportingMuscleGroupIds: const {},
    lastReviewed: null,
  );
}

ExerciseDetail _detail(ExerciseSummary summary) {
  return ExerciseDetail(
    summary: summary,
    techniqueSummary: LocalizedValue(
      key: 'technique.${summary.id}',
      text: 'Technique',
      locale: 'en',
      usedFallback: false,
    ),
    muscleContributions: const [],
    equipmentVariants: const [],
    sourceTokens: const [],
  );
}

WorkoutSession _session({required int id}) {
  return WorkoutSession(
    id: id,
    planId: null,
    kind: WorkoutKind.strength,
    localDate: LocalDate(2026, 12, 30),
    startedAtUtc: DateTime.utc(2026, 12, 30, 18),
    durationMin: 30,
    effortTier: null,
    rpe: null,
    notes: 'private note',
    origin: RecordOrigin.manual,
    createdAtUtc: DateTime.utc(2026, 12, 30, 18),
    updatedAtUtc: DateTime.utc(2026, 12, 30, 18, 30),
  );
}

WorkoutSet _set({
  required int id,
  required String exerciseId,
  required int setIndex,
  required DateTime? completedAtUtc,
  int? reps,
  WorkoutLoad load = const WorkoutLoad.external(value: 50, unit: WeightUnit.kg),
  double? rpe,
}) {
  return WorkoutSet(
    id: id,
    workoutLogId: 7,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: setIndex,
    localDate: LocalDate(2026, 12, 30),
    reps: reps,
    durationSeconds: null,
    load: load,
    rpe: rpe,
    completedAtUtc: completedAtUtc,
    origin: RecordOrigin.manual,
    createdAtUtc: DateTime.utc(2026, 12, 30, 18),
    updatedAtUtc: DateTime.utc(2026, 12, 30, 18),
  );
}

Future<void> _pumpSharedWorkout(
  WidgetTester tester, {
  required _FakeTransport transport,
  required WorkoutSessionRepository sessions,
  ExerciseLibraryRepository? library,
  TaxonomyCatalog catalog = _testCatalog,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      home: SharedWorkoutPage(
        sessionRepository: sessions,
        planRepository: _UnusedPlans(),
        library: library ?? _UnusedLibrary(),
        catalog: catalog,
        localDayService: FixedLocalDayService(),
        vocabulary: _vocabulary,
        locale: 'en',
        transport: transport,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _cleanupPage(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

Future<void> _connectGuest(
  WidgetTester tester,
  _FakeTransport transport,
) async {
  await tester.tap(find.byKey(const ValueKey('shared.join')));
  await tester.pump();
  await tester.pump();
  await tester.tap(
    find.byKey(const ValueKey('shared.device.AA:BB:CC:DD:EE:01')),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> _connectHost(WidgetTester tester, _FakeTransport transport) async {
  await tester.tap(find.byKey(const ValueKey('shared.host')));
  await tester.pump();
  transport.emitLink(SharedWorkoutLinkState.connected);
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

Future<void> _exchangeHello(
  WidgetTester tester,
  _FakeTransport transport, {
  required SharedWorkoutRole remoteRole,
}) async {
  expect(transport.sentHello, isNotEmpty);
  expect(transport.sentHello.last.role, isNot(remoteRole));
  transport.emitHello(remoteRole);
  await tester.pump();
  await tester.pump();
  expect(find.byKey(const ValueKey('shared.consent')), findsOneWidget);
}

Future<void> _acceptAndEnterRoom(
  WidgetTester tester,
  _FakeTransport transport,
) async {
  await tester.tap(find.byKey(const ValueKey('shared.consent.accept')));
  await tester.pump();
  await tester.pump();
  expect(transport.sentConsents.last.accepted, isTrue);
  transport.emitConsent(true);
  await tester.pump();
  await tester.pump();
  await tester.pump();
  expect(find.text('Connected over Bluetooth'), findsOneWidget);
}

Future<void> _pickExercise(WidgetTester tester, String exerciseId) async {
  final card = find.byKey(ValueKey('workout.exercise.$exerciseId'));
  if (card.evaluate().isEmpty) {
    final scrollable = find
        .descendant(
          of: find.byKey(const ValueKey('workout.library.scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: scrollable,
      maxScrolls: 80,
    );
  }
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    _vocabulary = await WorkoutVocabulary.load();
  });

  testWidgets('handshake and both-phone consent gate all workout data', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);

    expect(find.text('Work out together'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shared.host')));
    await tester.pump();
    expect(find.text('Waiting for your partner…'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shared.cancel')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Work out together'), findsOneWidget);

    await _connectGuest(tester, transport);
    expect(find.byKey(const ValueKey('shared.handshake')), findsOneWidget);
    expect(transport.sentHello.single.role, SharedWorkoutRole.guest);
    expect(transport.sentConsents, isEmpty);
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);

    await _exchangeHello(tester, transport, remoteRole: SharedWorkoutRole.host);
    expect(find.text('Share workout data with your partner?'), findsOneWidget);
    expect(find.textContaining('shared exercise queue'), findsOneWidget);
    expect(find.textContaining('completed-set count'), findsOneWidget);
    expect(find.textContaining('latest completed set'), findsOneWidget);
    expect(find.textContaining('reps, load, and RPE'), findsOneWidget);
    expect(find.textContaining('monkey stage'), findsOneWidget);
    expect(find.textContaining('Short cheers'), findsOneWidget);
    expect(
      find.textContaining(
        'Not shared: workout notes, your full set history, '
        'your profile, and body or injury data.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Each phone keeps its own local workout log and rewards.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('no accounts, cloud, or internet'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Stop sharing disconnects immediately.'),
      findsOneWidget,
    );
    expect(transport.sentConsents, isEmpty);
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);

    await tester.tap(find.byKey(const ValueKey('shared.consent.accept')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentConsents.single.accepted, isTrue);
    expect(
      find.byKey(const ValueKey('shared.consent.waiting')),
      findsOneWidget,
    );
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);

    // A partner bug/malicious peer sending data before both consent must not
    // fill the consent screen or the room.
    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 0,
        activeQueueItemId: 'item-1',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'item-1',
            exerciseId: 'Bench_Press',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      ),
    );
    transport.emitPresence(
      SharedWorkoutPresence(
        monkeyStage: 3,
        session: const SharedWorkoutSessionSummary(
          kind: WorkoutKind.strength,
          durationMin: 30,
          completedSets: 2,
          totalSets: 4,
        ),
        sentAtUtc: DateTime.utc(2026, 12, 31, 20),
      ),
    );
    transport.emitCheer('Keep going');
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsNothing,
    );
    expect(find.text('Partner: Keep going'), findsNothing);

    transport.emitConsent(true);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('Connected over Bluetooth'), findsOneWidget);
    expect(transport.sentPresence, isNotEmpty);
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsNothing,
    );
    expect(find.text('Partner: Keep going'), findsNothing);

    transport.emitPresence(
      SharedWorkoutPresence(
        monkeyStage: 3,
        session: const SharedWorkoutSessionSummary(
          kind: WorkoutKind.strength,
          durationMin: 30,
          completedSets: 2,
          totalSets: 4,
        ),
        sentAtUtc: DateTime.utc(2026, 12, 31, 20),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Rooted Balance'), findsOneWidget);
    expect(find.textContaining('2/4 sets'), findsOneWidget);
    expect(find.textContaining('30 min'), findsOneWidget);

    transport.emitCheer('Keep going');
    await tester.pump();
    await tester.pump();
    expect(find.text('Partner: Keep going'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shared.cheer.0')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentCheers.single.message, 'Keep going');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _cleanupPage(tester);
  });

  testWidgets('host owns queue add/select/remove and sees partner latest set', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    final library = _FakeLibrary({
      'Bench_Press': _detail(_summary('Bench_Press', 'Bench Press')),
      'Squat': _detail(_summary('Squat', 'Squat')),
    });
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(
      tester,
      transport: transport,
      sessions: sessions,
      library: library,
    );
    await _connectHost(tester, transport);
    await _exchangeHello(
      tester,
      transport,
      remoteRole: SharedWorkoutRole.guest,
    );
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentPresence, isEmpty);

    await _acceptAndEnterRoom(tester, transport);
    expect(transport.sentQueues, hasLength(1));
    expect(transport.sentQueues.last.queueRevision, 0);
    expect(transport.sentQueues.last.items, isEmpty);
    expect(transport.sentQueues.last.activeQueueItemId, isNull);

    // A guest-originated queue message cannot mutate the host queue.
    final queuedBeforeGuestAttempt = transport.sentQueues.length;
    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 9,
        activeQueueItemId: 'evil',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'evil',
            exerciseId: 'Squat',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      ),
    );
    await tester.pump();
    expect(transport.sentQueues.length, queuedBeforeGuestAttempt);
    expect(find.byKey(const ValueKey('shared.queue.item.evil')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('shared.queue.add')));
    await tester.pumpAndSettle();
    expect(find.text('Choose an exercise'), findsOneWidget);
    await _pickExercise(tester, 'Bench_Press');
    expect(transport.sentQueues.last.queueRevision, 1);
    final firstId = transport.sentQueues.last.items.single.queueItemId;
    expect(transport.sentQueues.last.items.single.exerciseId, 'Bench_Press');
    expect(
      transport.sentQueues.last.items.single.equipmentSubtypeId,
      'barbell',
    );
    expect(transport.sentQueues.last.activeQueueItemId, firstId);
    expect(find.byKey(ValueKey('shared.queue.item.$firstId')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shared.queue.add')));
    await tester.pumpAndSettle();
    await _pickExercise(tester, 'Squat');
    expect(transport.sentQueues.last.queueRevision, 2);
    expect(transport.sentQueues.last.items, hasLength(2));
    final secondId = transport.sentQueues.last.items.last.queueItemId;
    expect(transport.sentQueues.last.activeQueueItemId, firstId);

    await tester.tap(find.byKey(ValueKey('shared.queue.item.$secondId')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentQueues.last.activeQueueItemId, secondId);
    expect(transport.sentQueues.last.queueRevision, 3);

    transport.emitPresence(
      SharedWorkoutPresence(
        monkeyStage: 3,
        session: const SharedWorkoutSessionSummary(
          kind: WorkoutKind.strength,
          durationMin: 22,
          completedSets: 5,
          totalSets: 6,
        ),
        activeItem: SharedWorkoutActiveItemSummary(
          queueItemId: secondId,
          completedSets: 4,
          latestSet: const SharedWorkoutLatestSet(
            reps: 5,
            load: WorkoutLoad.external(value: 60, unit: WeightUnit.kg),
            rpe: 8.5,
          ),
        ),
        sentAtUtc: DateTime.utc(2027, 1, 1, 20),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.active.Partner')))
          .data,
      'Active: Squat · Barbell',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.sets.Partner')))
          .data,
      'Completed sets: 4',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.latest.Partner')))
          .data,
      'Latest set: 5 reps · 60 kg · External · RPE 8.5',
    );

    await tester.tap(find.byKey(ValueKey('shared.queue.remove.$firstId')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentQueues.last.queueRevision, 4);
    expect(transport.sentQueues.last.items, hasLength(1));
    expect(transport.sentQueues.last.items.single.queueItemId, secondId);
    expect(transport.sentQueues.last.activeQueueItemId, secondId);

    await tester.tap(find.byKey(ValueKey('shared.queue.remove.$secondId')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentQueues.last.queueRevision, 5);
    expect(transport.sentQueues.last.items, isEmpty);
    expect(transport.sentQueues.last.activeQueueItemId, isNull);
    expect(find.byKey(ValueKey('shared.queue.item.$secondId')), findsNothing);
    await _cleanupPage(tester);
  });

  testWidgets('guest queue is read-only and rejects unknown approval IDs', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    final library = _FakeLibrary({
      'Bench_Press': _detail(_summary('Bench_Press', 'Bench Press')),
    });
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(
      tester,
      transport: transport,
      sessions: sessions,
      library: library,
    );
    await _connectGuest(tester, transport);
    await _exchangeHello(tester, transport, remoteRole: SharedWorkoutRole.host);
    await _acceptAndEnterRoom(tester, transport);
    expect(transport.sentPresence, isNotEmpty);
    expect(transport.sentPresence.last.activeItem, isNull);
    expect(transport.sentQueues, isEmpty);

    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 0,
        activeQueueItemId: 'item-1',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'item-1',
            exerciseId: 'Not_Approved',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsNothing,
    );
    expect(find.textContaining('queue was rejected'), findsOneWidget);

    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 1,
        activeQueueItemId: 'item-1',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'item-1',
            exerciseId: 'Bench_Press',
            equipmentSubtypeId: 'unknown_machine',
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsNothing,
    );
    expect(find.textContaining('queue was rejected'), findsOneWidget);

    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 2,
        activeQueueItemId: 'item-1',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'item-1',
            exerciseId: 'Bench_Press',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsOneWidget,
    );
    expect(find.textContaining('queue was rejected'), findsNothing);
    expect(find.byKey(const ValueKey('shared.queue.add')), findsNothing);
    expect(
      find.byKey(const ValueKey('shared.queue.remove.item-1')),
      findsNothing,
    );
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentPresence.last.activeItem?.queueItemId, 'item-1');
    expect(transport.sentPresence.last.activeItem?.completedSets, 0);
    expect(transport.sentPresence.last.activeItem?.latestSet, isNull);

    transport.emitPresence(
      SharedWorkoutPresence(
        monkeyStage: 3,
        session: const SharedWorkoutSessionSummary(
          kind: WorkoutKind.strength,
          durationMin: 30,
          completedSets: 2,
          totalSets: 4,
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
        sentAtUtc: DateTime.utc(2026, 12, 31, 20),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.active.Partner')))
          .data,
      'Active: Bench Press · Barbell',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.sets.Partner')))
          .data,
      'Completed sets: 3',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('shared.latest.Partner')))
          .data,
      'Latest set: 8 reps · 50 kg · External · RPE 7.5',
    );
    await _cleanupPage(tester);
  });

  testWidgets('declining consent leaks nothing and returns to the lobby', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectGuest(tester, transport);
    await _exchangeHello(tester, transport, remoteRole: SharedWorkoutRole.host);

    await tester.tap(find.byKey(const ValueKey('shared.consent.decline')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(transport.sentConsents.single.accepted, isFalse);
    expect(transport.sentRevokes, 0);
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);
    expect(transport.disconnectCalls, greaterThanOrEqualTo(1));
    expect(find.text('Work out together'), findsOneWidget);
    expect(
      find.text('You declined to share workout data. Nothing was shared.'),
      findsOneWidget,
    );
    await _cleanupPage(tester);
  });

  testWidgets('remote decline before both accept shows an honest lobby error', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectGuest(tester, transport);
    await _exchangeHello(tester, transport, remoteRole: SharedWorkoutRole.host);
    await tester.tap(find.byKey(const ValueKey('shared.consent.accept')));
    await tester.pump();
    await tester.pump();
    expect(transport.sentPresence, isEmpty);

    transport.emitConsent(false);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);
    expect(find.text('Work out together'), findsOneWidget);
    expect(
      find.text(
        'Your partner declined to share workout data. Nothing was shared.',
      ),
      findsOneWidget,
    );
    await _cleanupPage(tester);
  });

  testWidgets('version mismatch reports an incompatible build without data', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectGuest(tester, transport);
    expect(find.byKey(const ValueKey('shared.handshake')), findsOneWidget);

    transport.emitProblem(SharedWorkoutProtocolProblem.incompatibleVersion);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(transport.sentHello.single.role, SharedWorkoutRole.guest);
    expect(transport.sentConsents, isEmpty);
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);
    expect(transport.sentRevokes, 1);
    expect(transport.disconnectCalls, greaterThanOrEqualTo(1));
    expect(find.text('Work out together'), findsOneWidget);
    expect(find.textContaining('incompatible app version'), findsOneWidget);
    await _cleanupPage(tester);
  });

  testWidgets('disconnect during handshake shows an honest lobby error', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectGuest(tester, transport);
    transport.emitLink(SharedWorkoutLinkState.disconnected);
    await tester.pump();
    await tester.pump();
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);
    expect(find.text('Work out together'), findsOneWidget);
    expect(
      find.textContaining('before the version check completed'),
      findsOneWidget,
    );
    await _cleanupPage(tester);
  });

  testWidgets(
    'stop sharing revokes, clears partner data, and does not reconnect',
    (tester) async {
      final transport = _FakeTransport();
      final sessions = _FakeSessions();
      final library = _FakeLibrary({
        'Bench_Press': _detail(_summary('Bench_Press', 'Bench Press')),
      });
      addTearDown(() async {
        if (!transport.disposed) await transport.dispose();
        await sessions.close();
      });
      await _pumpSharedWorkout(
        tester,
        transport: transport,
        sessions: sessions,
        library: library,
      );
      await _connectGuest(tester, transport);
      await _exchangeHello(
        tester,
        transport,
        remoteRole: SharedWorkoutRole.host,
      );
      await _acceptAndEnterRoom(tester, transport);
      transport.emitQueue(
        const SharedWorkoutQueue(
          queueRevision: 0,
          activeQueueItemId: 'item-1',
          items: [
            SharedWorkoutQueueItem(
              queueItemId: 'item-1',
              exerciseId: 'Bench_Press',
              equipmentSubtypeId: 'barbell',
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      transport.emitPresence(
        SharedWorkoutPresence(
          monkeyStage: 3,
          session: null,
          activeItem: const SharedWorkoutActiveItemSummary(
            queueItemId: 'item-1',
            completedSets: 2,
            latestSet: SharedWorkoutLatestSet(reps: 7),
          ),
          sentAtUtc: DateTime.utc(2026, 12, 31, 20),
        ),
      );
      transport.emitCheer('Keep going');
      await tester.pump();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('shared.queue.item.item-1')),
        findsOneWidget,
      );
      expect(find.text('Partner: Keep going'), findsOneWidget);
      expect(find.text('Completed sets: 2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('shared.disconnect')));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(transport.sentRevokes, 1);
      expect(transport.disconnectCalls, greaterThanOrEqualTo(1));
      expect(find.text('Work out together'), findsOneWidget);
      expect(find.text('Partner: Keep going'), findsNothing);
      expect(
        find.byKey(const ValueKey('shared.queue.item.item-1')),
        findsNothing,
      );
      final presenceAfterStop = transport.sentPresence.length;
      await tester.pump(const Duration(milliseconds: 100));
      expect(transport.sentPresence.length, presenceAfterStop);

      // A later room starts with no leftover partner queue, presence, or cheer.
      await _connectGuest(tester, transport);
      await _exchangeHello(
        tester,
        transport,
        remoteRole: SharedWorkoutRole.host,
      );
      await _acceptAndEnterRoom(tester, transport);
      expect(
        find.byKey(const ValueKey('shared.queue.item.item-1')),
        findsNothing,
      );
      expect(
        find.text('The host has not added an exercise yet.'),
        findsOneWidget,
      );
      expect(find.text('Partner: Keep going'), findsNothing);
      expect(transport.sentPresence.last.activeItem, isNull);
      await _cleanupPage(tester);
    },
  );

  testWidgets('handshake timeout reports an honest incompatible-build error', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectGuest(tester, transport);
    expect(find.byKey(const ValueKey('shared.handshake')), findsOneWidget);

    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    await tester.pump();
    expect(transport.sentConsents, isEmpty);
    expect(transport.sentPresence, isEmpty);
    expect(transport.sentQueues, isEmpty);
    expect(transport.sentCheers, isEmpty);
    expect(transport.sentRevokes, 1);
    expect(find.text('Work out together'), findsOneWidget);
    expect(
      find.textContaining('did not complete the version check'),
      findsOneWidget,
    );
    await _cleanupPage(tester);
  });

  testWidgets('partner revoke closes the room and clears shared state', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    final library = _FakeLibrary({
      'Bench_Press': _detail(_summary('Bench_Press', 'Bench Press')),
    });
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(
      tester,
      transport: transport,
      sessions: sessions,
      library: library,
    );
    await _connectGuest(tester, transport);
    await _exchangeHello(tester, transport, remoteRole: SharedWorkoutRole.host);
    await _acceptAndEnterRoom(tester, transport);
    transport.emitQueue(
      const SharedWorkoutQueue(
        queueRevision: 0,
        activeQueueItemId: 'item-1',
        items: [
          SharedWorkoutQueueItem(
            queueItemId: 'item-1',
            exerciseId: 'Bench_Press',
            equipmentSubtypeId: 'barbell',
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    transport.emitCheer('Keep going');
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsOneWidget,
    );
    expect(find.text('Partner: Keep going'), findsOneWidget);

    transport.emitRevoke();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(transport.sentRevokes, 0);
    expect(transport.disconnectCalls, greaterThanOrEqualTo(1));
    expect(find.text('Work out together'), findsOneWidget);
    expect(find.textContaining('Your partner stopped sharing'), findsOneWidget);
    expect(find.text('Partner: Keep going'), findsNothing);
    expect(
      find.byKey(const ValueKey('shared.queue.item.item-1')),
      findsNothing,
    );
    await _cleanupPage(tester);
  });

  testWidgets('disposing the page sends revoke and closes the transport', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(tester, transport: transport, sessions: sessions);
    await _connectHost(tester, transport);
    await _exchangeHello(
      tester,
      transport,
      remoteRole: SharedWorkoutRole.guest,
    );
    await _acceptAndEnterRoom(tester, transport);
    expect(transport.sentRevokes, 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump();
    expect(transport.sentRevokes, 1);
    expect(transport.disposed, isTrue);
    expect(transport.disconnectCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('local presence shares active-item set count and latest set', (
    tester,
  ) async {
    final transport = _FakeTransport();
    final sessions = _FakeSessions();
    final library = _FakeLibrary({
      'Bench_Press': _detail(_summary('Bench_Press', 'Bench Press')),
    });
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
      await sessions.close();
    });
    await _pumpSharedWorkout(
      tester,
      transport: transport,
      sessions: sessions,
      library: library,
    );
    await _connectHost(tester, transport);
    await _exchangeHello(
      tester,
      transport,
      remoteRole: SharedWorkoutRole.guest,
    );
    await _acceptAndEnterRoom(tester, transport);
    await tester.tap(find.byKey(const ValueKey('shared.queue.add')));
    await tester.pumpAndSettle();
    await _pickExercise(tester, 'Bench_Press');
    final queueItemId = transport.sentQueues.last.items.single.queueItemId;
    expect(transport.sentPresence.last.activeItem?.queueItemId, queueItemId);
    expect(transport.sentPresence.last.activeItem?.completedSets, 0);
    expect(transport.sentPresence.last.activeItem?.latestSet, isNull);

    sessions.emitSessions([_session(id: 7)]);
    await tester.pump();
    await tester.pump();
    sessions.emitDetail(
      WorkoutSessionDetail(
        session: _session(id: 7),
        sets: [
          _set(
            id: 1,
            exerciseId: 'Bench_Press',
            setIndex: 0,
            reps: 6,
            completedAtUtc: DateTime.utc(2026, 12, 30, 18, 5),
            load: const WorkoutLoad.external(value: 40, unit: WeightUnit.kg),
            rpe: 7,
          ),
          _set(
            id: 2,
            exerciseId: 'Bench_Press',
            setIndex: 1,
            reps: 8,
            completedAtUtc: DateTime.utc(2026, 12, 30, 18, 10),
            rpe: 7.5,
          ),
          _set(
            id: 3,
            exerciseId: 'Bench_Press',
            setIndex: 2,
            reps: 9,
            completedAtUtc: null,
          ),
          _set(
            id: 4,
            exerciseId: 'Squat',
            setIndex: 0,
            reps: 5,
            completedAtUtc: DateTime.utc(2026, 12, 30, 18, 12),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();

    final active = transport.sentPresence.last.activeItem;
    expect(active?.queueItemId, queueItemId);
    expect(active?.completedSets, 2);
    expect(active?.latestSet?.reps, 8);
    expect(active?.latestSet?.load?.mode, LoadMode.external);
    expect(active?.latestSet?.load?.value, 50);
    expect(active?.latestSet?.load?.unit, WeightUnit.kg);
    expect(active?.latestSet?.rpe, 7.5);
    expect(transport.sentPresence.last.session?.completedSets, 3);
    expect(transport.sentPresence.last.session?.totalSets, 4);
    await _cleanupPage(tester);
  });
}

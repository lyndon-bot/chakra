import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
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

  final sentPresence = <SharedWorkoutPresence>[];
  final sentCheers = <SharedWorkoutCheer>[];
  List<SharedWorkoutDevice> devices = const [
    SharedWorkoutDevice(address: 'AA:BB:CC:DD:EE:01', name: 'Partner phone'),
  ];
  bool disposed = false;

  @override
  Stream<SharedWorkoutLinkState> get linkStates => _links.stream;

  @override
  Stream<SharedWorkoutPresence> get presence => _presence.stream;

  @override
  Stream<SharedWorkoutCheer> get cheers => _cheers.stream;

  void emitLink(SharedWorkoutLinkState state) => _links.add(state);

  void emitPresence(SharedWorkoutPresence presence) => _presence.add(presence);

  void emitCheer(String message) =>
      _cheers.add(SharedWorkoutCheer(message: message));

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
  Future<void> sendPresence(SharedWorkoutPresence presence) async =>
      sentPresence.add(presence);

  @override
  Future<void> sendCheer(SharedWorkoutCheer cheer) async =>
      sentCheers.add(cheer);

  @override
  Future<void> disconnect() async =>
      emitLink(SharedWorkoutLinkState.disconnected);

  @override
  Future<void> dispose() async {
    if (disposed) return;
    disposed = true;
    await _links.close();
    await _presence.close();
    await _cheers.close();
  }
}

final class _FakeSessions implements WorkoutSessionRepository {
  @override
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  }) => Stream<List<WorkoutSession>>.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedPlans implements WorkoutPlanRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedLibrary implements ExerciseLibraryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorkoutVocabulary vocabulary;
  setUpAll(() async {
    vocabulary = await WorkoutVocabulary.load();
  });

  testWidgets('host/join flow, live partner presence, and cheers', (
    tester,
  ) async {
    final clock = FixedLocalDayService();
    final transport = _FakeTransport();
    addTearDown(() async {
      if (!transport.disposed) await transport.dispose();
    });
    const emptyCatalog = TaxonomyCatalog(
      muscleGroups: [],
      muscleRegions: [],
      regionIdsByGroupId: {},
      bodyAreas: [],
      bodyAreaIdsByGroupId: {},
      equipmentFamilies: [],
      equipmentSubtypes: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: SharedWorkoutPage(
          sessionRepository: _FakeSessions(),
          planRepository: _UnusedPlans(),
          library: _UnusedLibrary(),
          catalog: emptyCatalog,
          localDayService: clock,
          vocabulary: vocabulary,
          locale: 'en',
          transport: transport,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 30));

    expect(find.text('Work out together'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shared.host')));
    await tester.pump();
    expect(find.text('Waiting for your partner…'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shared.cancel')));
    await tester.pump();
    expect(find.text('Work out together'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shared.join')));
    await tester.pump();
    expect(find.text('Partner phone'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('shared.device.AA:BB:CC:DD:EE:01')),
    );
    await tester.pump();
    expect(find.text('Connected over Bluetooth'), findsOneWidget);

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
    expect(find.text('Rooted Balance'), findsOneWidget);
    expect(find.textContaining('2/4 sets'), findsOneWidget);
    expect(find.textContaining('30 min'), findsOneWidget);

    transport.emitCheer('Keep going');
    await tester.pump();
    expect(find.text('Partner: Keep going'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shared.cheer.0')));
    await tester.pump();
    expect(transport.sentCheers.single.message, 'Keep going');
    expect(transport.sentPresence, isNotEmpty);

    // Retire the local confirmation SnackBar and page before test completion.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  });
}

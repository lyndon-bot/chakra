import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';
import 'package:zen_monkey/data/repositories/weight_repository.dart';
import 'package:zen_monkey/features/progress/progress_page.dart';
import 'package:zen_monkey/features/progress/training_load_caution_copy.dart';
import 'package:zen_monkey/features/progress/workout_progress_tab.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'training_load_caution_test_support.dart';

final class _MutableLocalDayService implements LocalDayService {
  _MutableLocalDayService({
    required DateTime instantUtc,
    required LocalDate localDate,
  }) : _instantUtc = instantUtc,
       _localDate = localDate;

  DateTime _instantUtc;
  LocalDate _localDate;

  void set({required DateTime instantUtc, required LocalDate localDate}) {
    _instantUtc = instantUtc;
    _localDate = localDate;
  }

  @override
  DateTime nowUtc() => _instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => _localDate;
}

final class _FakeWorkoutSessionRepository implements WorkoutSessionRepository {
  _FakeWorkoutSessionRepository([this.details = const []]);

  final List<WorkoutSessionDetail> details;

  @override
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  }) {
    final sessions = <WorkoutSession>[];
    for (final detail in details) {
      final session = detail.session;
      if (!dateRange.contains(session.localDate)) continue;
      if (kind != null && session.kind != kind) continue;
      sessions.add(session);
    }
    return Stream.value(sessions);
  }

  @override
  Future<WorkoutSessionDetail?> readSession(int sessionId) async {
    for (final detail in details) {
      if (detail.session.id == sessionId) return detail;
    }
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _EmptyWeightRepository implements WeightRepository {
  @override
  Stream<List<WeightEntry>> watchEntries() => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

WorkoutSessionDetail _demoSession(LocalDate date) {
  final now = DateTime.utc(2026, 12, 31, 12);
  return WorkoutSessionDetail(
    session: WorkoutSession(
      id: 1,
      planId: null,
      kind: WorkoutKind.strength,
      localDate: date,
      startedAtUtc: now,
      durationMin: 30,
      effortTier: EffortTier.steady,
      rpe: null,
      notes: null,
      origin: RecordOrigin.manual,
      createdAtUtc: now,
      updatedAtUtc: now,
    ),
    sets: [
      WorkoutSet(
        id: 1,
        workoutLogId: 1,
        blockItemId: null,
        roundIndex: null,
        exerciseId: 'exercise-1',
        setIndex: 1,
        localDate: date,
        reps: 10,
        durationSeconds: null,
        load: const WorkoutLoad.external(value: 10, unit: WeightUnit.kg),
        rpe: null,
        completedAtUtc: now,
        origin: RecordOrigin.manual,
        createdAtUtc: now,
        updatedAtUtc: now,
      ),
    ],
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
  await tester.pumpAndSettle();
}

Future<void> _pumpWorkoutTab(
  WidgetTester tester, {
  required TrainingLoadFixture fixture,
  required LocalDayService localDay,
  List<WorkoutSessionDetail> details = const [],
  double textScale = 1,
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
            body: WorkoutProgressTab(
              sessionRepository: _FakeWorkoutSessionRepository(details),
              localDayService: localDay,
              analyticsEngine: fixture.engine,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await _settle(tester);
}

Future<void> _pumpProgressPage(
  WidgetTester tester, {
  required TrainingLoadFixture fixture,
  required LocalDayService localDay,
  required List<WorkoutSessionDetail> details,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      home: ProgressPage(
        weightRepository: _EmptyWeightRepository(),
        sessionRepository: _FakeWorkoutSessionRepository(details),
        localDayService: localDay,
        preferredWeightUnit: WeightUnit.kg,
        analyticsEngine: fixture.engine,
      ),
    ),
  );
  await tester.pump();
  await _settle(tester);
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  final today = LocalDate(2026, 12, 31);
  final nowUtc = DateTime.utc(2026, 12, 31, 18);

  testWidgets(
    'Progress → Workouts lazily loads the check above the weekly chart',
    (tester) async {
      final source = ControllableAnalyticsSource();
      addTearDown(source.close);
      final fixture = TrainingLoadFixture(today: today, source: source)
        ..seedCaution();
      final localDay = _MutableLocalDayService(
        instantUtc: nowUtc,
        localDate: today,
      );
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpProgressPage(
        tester,
        fixture: fixture,
        localDay: localDay,
        details: [_demoSession(today)],
      );

      expect(source.totalReads, 0);
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('progress.tab.workouts')));
      await tester.pumpAndSettle();
      await _settle(tester);

      expect(source.totalReads, greaterThan(0));
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsOneWidget,
      );
      expect(find.text(trainingLoadCautionTitle), findsOneWidget);
      expect(find.text(trainingLoadCautionBody), findsOneWidget);
      expect(find.text(trainingLoadCautionDetail), findsOneWidget);
      expect(find.text('250 kg vs 200 kg average'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('workout.progress.chart_card')),
        findsOneWidget,
      );

      final cardTop = tester
          .getTopLeft(find.byKey(const ValueKey('workout.training_load.card')))
          .dy;
      final chartTop = tester
          .getTopLeft(find.byKey(const ValueKey('workout.progress.chart_card')))
          .dy;
      expect(cardTop, lessThan(chartTop));

      await _dispose(tester);
    },
  );

  testWidgets('notTriggered renders no training-load card', (tester) async {
    final fixture = TrainingLoadFixture(today: today)
      ..seedCaution(currentLoadKg: 12);
    final localDay = _MutableLocalDayService(
      instantUtc: nowUtc,
      localDate: today,
    );

    await _pumpWorkoutTab(
      tester,
      fixture: fixture,
      localDay: localDay,
      details: [_demoSession(today)],
    );

    expect(
      find.byKey(const ValueKey('workout.training_load.card')),
      findsNothing,
    );
    expect(find.text(trainingLoadCautionTitle), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.progress.chart_card')),
      findsOneWidget,
    );

    await _dispose(tester);
  });

  testWidgets('insufficient state is explicit and neutral', (tester) async {
    final fixture = TrainingLoadFixture(today: today);
    final localDay = _MutableLocalDayService(
      instantUtc: nowUtc,
      localDate: today,
    );

    await _pumpWorkoutTab(
      tester,
      fixture: fixture,
      localDay: localDay,
      details: [_demoSession(today)],
    );

    expect(
      find.byKey(const ValueKey('workout.training_load.card')),
      findsOneWidget,
    );
    expect(find.text(trainingLoadCautionTitle), findsOneWidget);
    expect(find.text(trainingLoadCautionInsufficientBody), findsOneWidget);
    expect(find.text(trainingLoadCautionBody), findsNothing);
    expect(find.text(trainingLoadCautionDetail), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.training_load.value')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('workout.training_load.imported')),
      findsNothing,
    );

    await _dispose(tester);
  });

  testWidgets('imported history labels reflect mixed and imported-only data', (
    tester,
  ) async {
    final mixed = TrainingLoadFixture(today: today)
      ..seedCaution(
        currentOrigin: RecordOrigin.manual,
        baselineOrigin: RecordOrigin.imported,
      );
    final localDay = _MutableLocalDayService(
      instantUtc: nowUtc,
      localDate: today,
    );

    await _pumpWorkoutTab(tester, fixture: mixed, localDay: localDay);
    expect(find.text(trainingLoadCautionImportedIncludes), findsOneWidget);
    expect(find.text(trainingLoadCautionImportedBasedOn), findsNothing);

    await _dispose(tester);

    final importedOnly = TrainingLoadFixture(today: today)
      ..seedCaution(
        currentOrigin: RecordOrigin.imported,
        baselineOrigin: RecordOrigin.imported,
      );
    await _pumpWorkoutTab(tester, fixture: importedOnly, localDay: localDay);
    expect(find.text(trainingLoadCautionImportedBasedOn), findsOneWidget);
    expect(find.text(trainingLoadCautionImportedIncludes), findsNothing);

    await _dispose(tester);
  });

  testWidgets(
    'dismiss hides the card for the current local week only and reappears next week',
    (tester) async {
      final source = ControllableAnalyticsSource();
      addTearDown(source.close);
      final fixture = TrainingLoadFixture(today: today, source: source)
        ..seedCaution();
      // Next local week (Monday 4 January 2027): 280 kg vs 212.5 kg average.
      fixture.seedWeek(LocalDate(2027, 1, 4), loadKg: 14);
      final localDay = _MutableLocalDayService(
        instantUtc: nowUtc,
        localDate: today,
      );

      await _pumpWorkoutTab(
        tester,
        fixture: fixture,
        localDay: localDay,
        details: [_demoSession(today)],
      );
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('workout.training_load.dismiss')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsNothing,
      );

      // Same-week invalidation recomputes but the transient dismissal holds.
      source.emit();
      await _settle(tester);
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsNothing,
      );

      // The dismissal is in-memory only: rebuilding in the same week shows it.
      await _dispose(tester);
      await _pumpWorkoutTab(
        tester,
        fixture: fixture,
        localDay: localDay,
        details: [_demoSession(today)],
      );
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('workout.training_load.dismiss')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsNothing,
      );

      // Local-day change to the next week re-enables the check.
      localDay.set(
        instantUtc: DateTime.utc(2027, 1, 7, 18),
        localDate: LocalDate(2027, 1, 7),
      );
      await tester.pump(const Duration(minutes: 1));
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsOneWidget,
      );
      expect(find.text('280 kg vs 213 kg average'), findsOneWidget);

      await _dispose(tester);
    },
  );

  testWidgets('workout invalidation recomputes the check', (tester) async {
    final source = ControllableAnalyticsSource();
    addTearDown(source.close);
    final fixture = TrainingLoadFixture(today: today, source: source)
      ..seedCaution();
    final localDay = _MutableLocalDayService(
      instantUtc: nowUtc,
      localDate: today,
    );

    await _pumpWorkoutTab(tester, fixture: fixture, localDay: localDay);
    expect(
      find.byKey(const ValueKey('workout.training_load.card')),
      findsOneWidget,
    );

    // Lower current-week volume below the threshold and invalidate sets.
    fixture.source.workoutSets.clear();
    fixture.source.workoutSessions.clear();
    fixture.seedCaution(currentLoadKg: 12);
    source.emit(table: AnalyticsInvalidationTable.workoutSet);
    await _settle(tester);

    expect(
      find.byKey(const ValueKey('workout.training_load.card')),
      findsNothing,
    );

    await _dispose(tester);
  });

  testWidgets(
    'caution card handles 200% text and reduced motion without overflow',
    (tester) async {
      final fixture = TrainingLoadFixture(today: today)..seedCaution();
      final localDay = _MutableLocalDayService(
        instantUtc: nowUtc,
        localDate: today,
      );
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpWorkoutTab(
        tester,
        fixture: fixture,
        localDay: localDay,
        details: [_demoSession(today)],
        textScale: 2,
        disableAnimations: true,
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('workout.training_load.card')),
        findsOneWidget,
      );
      expect(find.text(trainingLoadCautionTitle), findsOneWidget);
      expect(find.text(trainingLoadCautionBody), findsOneWidget);

      await _dispose(tester);
    },
  );
}

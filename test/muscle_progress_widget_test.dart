import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';
import 'package:zen_monkey/features/progress/muscle_progress_copy.dart';
import 'package:zen_monkey/features/progress/muscle_progress_view.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'analytics_test_support.dart';

const _kgExternal20 = WorkoutLoad.external(value: 20, unit: WeightUnit.kg);
const _kgExternal10 = WorkoutLoad.external(value: 10, unit: WeightUnit.kg);
const _bodyweight = WorkoutLoad.bodyweight();
const _band = WorkoutLoad.band();

final _dec15 = LocalDate(2026, 12, 15);

class _Harness {
  _Harness({LocalDate? today}) : today = today ?? _dec15 {
    engine = buildAnalyticsEngine(source, domain: domain, today: this.today);
  }

  final LocalDate today;
  final FakeAnalyticsSource source = FakeAnalyticsSource();
  final FakeDomainOutputs domain = FakeDomainOutputs();
  late final AnalyticsEngine engine;

  void map(
    String exerciseId, {
    Set<String> target = const {},
    Set<String> supporting = const {},
  }) {
    domain.exerciseMappings[exerciseId] = AnalyticsExerciseMapping(
      exerciseId: exerciseId,
      targetGroupIds: target,
      supportingGroupIds: supporting,
    );
  }

  int session(int id, LocalDate date) {
    source.workoutSessions.add(
      workoutSession(id: id, localDate: date, kind: WorkoutKind.strength),
    );
    return id;
  }

  void set({
    required int id,
    required int sessionId,
    required LocalDate date,
    String exerciseId = 'ex',
    int? reps = 10,
    int? durationSeconds,
    WorkoutLoad load = _kgExternal10,
    bool completed = true,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    source.workoutSets.add(
      workoutSet(
        id: id,
        workoutLogId: sessionId,
        exerciseId: exerciseId,
        reps: reps,
        durationSeconds: durationSeconds,
        load: load,
        localDate: date,
        origin: origin,
        completed: completed,
      ),
    );
  }

  /// Ready current+baseline fixture: 400 kg this month vs 200 kg baseline.
  void seedReady({bool imported = false}) {
    final nov5 = LocalDate(2026, 11, 5);
    final nov10 = LocalDate(2026, 11, 10);
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    session(1, dec5);
    session(2, dec10);
    session(3, nov5);
    session(4, nov10);
    map('bench', target: {'chest', 'triceps'}, supporting: {'deltoids'});
    map('body', target: {'core'});
    final origin = imported ? RecordOrigin.imported : RecordOrigin.manual;
    set(
      id: 1,
      sessionId: 1,
      date: dec5,
      exerciseId: 'bench',
      load: _kgExternal20,
      origin: origin,
    );
    set(
      id: 2,
      sessionId: 2,
      date: dec10,
      exerciseId: 'bench',
      load: _kgExternal20,
      origin: origin,
    );
    set(
      id: 3,
      sessionId: 2,
      date: dec10,
      exerciseId: 'body',
      load: _bodyweight,
    );
    set(
      id: 4,
      sessionId: 3,
      date: nov5,
      exerciseId: 'bench',
      load: _kgExternal10,
    );
    set(
      id: 5,
      sessionId: 4,
      date: nov10,
      exerciseId: 'bench',
      load: _kgExternal10,
    );
  }
}

Future<void> _pumpView(
  WidgetTester tester,
  AnalyticsEngine engine, {
  double textScale = 1,
  bool disableAnimations = false,
  MuscleProgressRange initialRange = MuscleProgressRange.threeMonths,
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
            body: MuscleProgressView(
              engine: engine,
              initialRange: initialRange,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _expectNoForbiddenRenderedCopy(WidgetTester tester) {
  for (final widget in tester.widgetList<Text>(find.byType(Text))) {
    final data = widget.data ?? '';
    if (data == muscleProgressHeader) continue;
    final lower = data.toLowerCase();
    expect(lower, isNot(contains('hypertrophy')), reason: data);
    expect(lower, isNot(contains('neglect')), reason: data);
    expect(lower, isNot(contains('gain')), reason: data);
    expect(lower, isNot(contains('muscle size')), reason: data);
  }
}

void main() {
  test('copy helpers avoid forbidden claims outside required disclaimer', () {
    final values = <String>[
      muscleProgressTitle,
      for (final state in MuscleProgressViewState.values) ...[
        muscleStateTitle(state),
        muscleStateMessage(state),
      ],
      for (final range in MuscleProgressRange.values) ...[
        muscleRangeLabel(range),
        muscleRangeSemantics(range),
      ],
    ];
    for (final value in values) {
      final lower = value.toLowerCase();
      expect(lower, isNot(contains('hypertrophy')), reason: value);
      expect(lower, isNot(contains('neglect')), reason: value);
      expect(lower, isNot(contains('gain')), reason: value);
      expect(lower, isNot(contains('muscle size')), reason: value);
    }
    expect(muscleProgressHeader, contains('Not a measure of muscle size'));
  });

  testWidgets('header, summary, range labels, imported label, group rows', (
    tester,
  ) async {
    final h = _Harness()..seedReady(imported: true);
    await _pumpView(tester, h.engine);

    expect(find.byKey(const ValueKey('muscle.header')), findsOneWidget);
    expect(find.text(muscleProgressHeader), findsOneWidget);
    expect(find.byKey(const ValueKey('muscle.summary')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.summary.volume')),
        matching: find.text('400 kg'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.summary.sets')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.summary.mapping')),
        matching: find.text('100%'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('muscle.summary.imported')),
      findsOneWidget,
    );
    expect(find.text('Includes imported history (2 sets)'), findsOneWidget);
    expect(find.byKey(const ValueKey('muscle.summary.trend')), findsOneWidget);
    expect(find.textContaining('+200 kg'), findsOneWidget);
    expect(find.textContaining('Partial month'), findsOneWidget);

    for (final range in MuscleProgressRange.values) {
      expect(
        find.byKey(ValueKey('muscle.range.${range.token}')),
        findsOneWidget,
      );
    }

    // All 24 canonical group rows are present.
    for (final groupId in AnalyticsMetricRegistry.canonicalMuscleGroupIds) {
      expect(
        find.byKey(ValueKey('muscle.group.$groupId')),
        findsOneWidget,
        reason: groupId,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.chest')),
        matching: find.text('200 kg'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.deltoids')),
        matching: find.text('Sets recorded; volume not recorded'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.core')),
        matching: find.text('Sets recorded; volume not recorded'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.abductors')),
        matching: find.text('No mapped sets this month'),
      ),
      findsOneWidget,
    );
    _expectNoForbiddenRenderedCopy(tester);
  });

  testWidgets('group to exercise drill-down, monthly bars, partial month, '
      'table alternative and semantics', (tester) async {
    final h = _Harness()..seedReady();
    await _pumpView(tester, h.engine);

    await _tapKey(tester, const ValueKey('muscle.group.chest'));
    expect(find.byKey(const ValueKey('muscle.group.detail')), findsOneWidget);
    expect(find.text('Chest'), findsWidgets);
    expect(find.text('200 kg'), findsWidgets);
    final handle = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(RegExp('^Chest monthly training volume')),
      findsOneWidget,
    );

    // October has no mapped set, so it has no bar; November and December do.
    expect(
      find.byKey(const ValueKey('muscle.bar.chest.2026-10-01')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('muscle.bar.chest.2026-11-01')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('muscle.bar.chest.2026-12-01')),
      findsOneWidget,
    );
    expect(find.text('Dec 2026 (partial)'), findsOneWidget);

    await _tapKey(tester, const ValueKey('muscle.chart.toggle-table'));
    expect(find.byKey(const ValueKey('muscle.chart.table')), findsOneWidget);
    expect(find.text('Oct 2026'), findsOneWidget);
    expect(find.text('Nov 2026'), findsOneWidget);
    expect(find.text('Dec 2026 (partial)'), findsOneWidget);
    expect(find.text('Show chart'), findsOneWidget);

    await _tapKey(tester, const ValueKey('muscle.chart.toggle-table'));
    expect(find.byKey(const ValueKey('muscle.chart.table')), findsNothing);
    expect(find.text('Show table'), findsOneWidget);

    expect(
      find.byKey(const ValueKey('muscle.exercise.chest.bench')),
      findsOneWidget,
    );
    await _tapKey(tester, const ValueKey('muscle.exercise.chest.bench'));
    expect(
      find.byKey(const ValueKey('muscle.exercise.detail')),
      findsOneWidget,
    );
    expect(find.text('Bench'), findsWidgets);
    expect(
      find.textContaining('Chest · training volume by month'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('muscle.bar.chest.bench.2026-12-01')),
      findsOneWidget,
    );
    await _tapKey(tester, const ValueKey('muscle.exercise.back'));
    expect(find.byKey(const ValueKey('muscle.group.detail')), findsOneWidget);
    await _tapKey(tester, const ValueKey('muscle.group.back'));
    expect(find.byKey(const ValueKey('muscle.group.chest')), findsOneWidget);
    handle.dispose();
  });

  testWidgets(
    'range selector changes visible buckets and all-time has no delta',
    (tester) async {
      final h = _Harness()..seedReady();
      await _pumpView(tester, h.engine);

      await _tapKey(tester, const ValueKey('muscle.range.1m'));
      // The summary remains this month; only visible month buckets change.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('muscle.summary.volume')),
          matching: find.text('400 kg'),
        ),
        findsOneWidget,
      );
      await _tapKey(tester, const ValueKey('muscle.group.chest'));
      // One-month range has only the current partial month bucket.
      expect(find.text('Dec 2026 (partial)'), findsOneWidget);
      expect(find.text('Nov 2026'), findsNothing);
      await _tapKey(tester, const ValueKey('muscle.group.back'));

      await _tapKey(tester, const ValueKey('muscle.range.all'));
      expect(find.text('All-time training volume'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('muscle.summary.all-time-note')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('muscle.summary.trend')), findsNothing);
      // All-time visible range starts at the earliest completed strength set
      // month (November, from the baseline sets) and includes December.
      await _tapKey(tester, const ValueKey('muscle.group.chest'));
      expect(find.text('Nov 2026'), findsOneWidget);
      expect(find.text('Dec 2026 (partial)'), findsOneWidget);
      expect(find.text('Oct 2026'), findsNothing);
    },
  );

  testWidgets('empty state and no-volume state with icon and text', (
    tester,
  ) async {
    final empty = _Harness();
    await _pumpView(tester, empty.engine);
    expect(find.byKey(const ValueKey('muscle.state.empty')), findsOneWidget);
    expect(find.text('No completed strength sets'), findsOneWidget);
    expect(find.byKey(const ValueKey('muscle.summary')), findsNothing);

    final noVolume = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    noVolume.session(1, dec5);
    noVolume.session(2, dec10);
    noVolume.map('body', target: {'core'});
    noVolume.set(
      id: 1,
      sessionId: 1,
      date: dec5,
      exerciseId: 'body',
      load: _bodyweight,
    );
    noVolume.set(
      id: 2,
      sessionId: 2,
      date: dec10,
      exerciseId: 'body',
      load: _band,
    );
    await _pumpView(tester, noVolume.engine);
    expect(
      find.byKey(const ValueKey('muscle.state.no_volume')),
      findsOneWidget,
    );
    expect(find.text('Volume not recorded'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.summary.volume')),
        matching: find.text('—'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.core')),
        matching: find.text('Sets recorded; volume not recorded'),
      ),
      findsOneWidget,
    );
    _expectNoForbiddenRenderedCopy(tester);
  });

  testWidgets('insufficient mapping hides groups and reports coverage', (
    tester,
  ) async {
    final h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('mapped', target: {'chest'});
    var id = 1;
    for (var i = 0; i < 7; i++) {
      h.set(
        id: id++,
        sessionId: i.isEven ? 1 : 2,
        date: i.isEven ? dec5 : dec10,
        exerciseId: 'mapped',
      );
    }
    for (var i = 0; i < 3; i++) {
      h.set(
        id: id++,
        sessionId: i.isEven ? 1 : 2,
        date: i.isEven ? dec5 : dec10,
        exerciseId: 'unknown-$i',
      );
    }
    await _pumpView(tester, h.engine);
    expect(
      find.byKey(const ValueKey('muscle.state.insufficient_mapping')),
      findsOneWidget,
    );
    expect(find.text('Mapping coverage is too low'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    expect(find.byKey(const ValueKey('muscle.group.chest')), findsNothing);
    _expectNoForbiddenRenderedCopy(tester);
  });

  testWidgets('insufficient volume keeps sets visible without volume', (
    tester,
  ) async {
    final h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('ex', target: {'chest'});
    h.set(
      id: 1,
      sessionId: 1,
      date: dec5,
      exerciseId: 'ex',
      reps: null,
      durationSeconds: 30,
    );
    h.set(
      id: 2,
      sessionId: 2,
      date: dec10,
      exerciseId: 'ex',
      reps: 8,
      durationSeconds: 45,
      load: _kgExternal10,
    );
    await _pumpView(tester, h.engine);
    expect(
      find.byKey(const ValueKey('muscle.state.insufficient_volume')),
      findsOneWidget,
    );
    expect(find.text('Volume coverage is too low'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.chest')),
        matching: find.text('Volume not shown: coverage too low'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.group.chest')),
        matching: find.text('2 sets'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no-baseline state shows current month without a direction', (
    tester,
  ) async {
    final h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('ex', target: {'chest'});
    h.set(id: 1, sessionId: 1, date: dec5, exerciseId: 'ex');
    h.set(id: 2, sessionId: 2, date: dec10, exerciseId: 'ex');
    await _pumpView(tester, h.engine);
    expect(
      find.byKey(const ValueKey('muscle.state.no_baseline')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('muscle.summary.trend')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('muscle.summary.volume')),
        matching: find.text('200 kg'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('muscle.group.chest')), findsOneWidget);
  });

  testWidgets('source-unreadable state has retry', (tester) async {
    final source = _ThrowingSource();
    final engine = AnalyticsEngine(
      source: source,
      localDayService: FixedLocalDayService(
        instantUtc: analyticsNowUtc,
        localDate: _dec15,
      ),
      domainOutputs: FakeDomainOutputs(),
    );
    await _pumpView(tester, engine);
    expect(
      find.byKey(const ValueKey('muscle.state.source_unreadable')),
      findsOneWidget,
    );
    expect(find.text('Muscle progress is unavailable'), findsOneWidget);
    expect(find.byKey(const ValueKey('muscle.retry')), findsOneWidget);
    await _tapKey(tester, const ValueKey('muscle.retry'));
    expect(
      find.byKey(const ValueKey('muscle.state.source_unreadable')),
      findsOneWidget,
    );
  });

  testWidgets('unmapped sets area is collapsed and expands on demand', (
    tester,
  ) async {
    final h = _Harness();
    final dec5 = LocalDate(2026, 12, 5);
    final dec10 = LocalDate(2026, 12, 10);
    h.session(1, dec5);
    h.session(2, dec10);
    h.map('mapped', target: {'chest'});
    var id = 1;
    for (var i = 0; i < 8; i++) {
      h.set(
        id: id++,
        sessionId: i.isEven ? 1 : 2,
        date: i.isEven ? dec5 : dec10,
        exerciseId: 'mapped',
      );
    }
    for (var i = 0; i < 2; i++) {
      h.set(
        id: id++,
        sessionId: i.isEven ? 1 : 2,
        date: i.isEven ? dec5 : dec10,
        exerciseId: 'missing_$i',
      );
    }
    await _pumpView(tester, h.engine);
    expect(find.byKey(const ValueKey('muscle.unmapped')), findsOneWidget);
    expect(find.text('Missing 0'), findsNothing);
    await _tapKey(tester, const ValueKey('muscle.unmapped.toggle'));
    expect(find.text('Missing 0'), findsOneWidget);
    expect(find.text('Missing 1'), findsOneWidget);
    expect(find.text('Hide unmapped sets'), findsOneWidget);
  });

  testWidgets('large text and reduced motion render without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = _Harness()..seedReady();
    await _pumpView(tester, h.engine, textScale: 2, disableAnimations: true);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('muscle.summary')), findsOneWidget);
    await _tapKey(tester, const ValueKey('muscle.group.chest'));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('muscle.group.detail')), findsOneWidget);
    await _tapKey(tester, const ValueKey('muscle.chart.toggle-table'));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('muscle.chart.table')), findsOneWidget);
    _expectNoForbiddenRenderedCopy(tester);
  });
}

final class _ThrowingSource extends FakeAnalyticsSource {
  @override
  Future<List<AnalyticsWorkoutSessionRow>> readWorkoutSessions({
    required LocalDateRange range,
  }) async {
    throw StateError('source unavailable');
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/features/workout/set_editor_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/workout_test_support.dart';

final class _FakeSessions implements WorkoutSessionRepository {
  final Map<String, List<Completer<WorkoutSet?>>> queued = {};
  final Map<String, WorkoutSet?> immediate = {};
  List<RecentCompletedExercise> recent = const [];
  final List<String> previousCalls = [];
  int recentCalls = 0;
  int? recentLimit;
  int? recentExcludeSessionId;
  final List<WorkoutSetDraft> loggedSets = [];
  final Map<int, WorkoutSetDraft> updatedSets = {};

  void queuePrevious(String exerciseId, Completer<WorkoutSet?> completer) {
    queued.putIfAbsent(exerciseId, () => []).add(completer);
  }

  @override
  Future<WorkoutSet?> latestCompletedSetForExercise({
    required String exerciseId,
    LoadMode? preferredLoadMode,
    int? excludeSessionId,
  }) {
    previousCalls.add(
      '$exerciseId|${preferredLoadMode?.name}|$excludeSessionId',
    );
    final pending = queued[exerciseId];
    if (pending != null && pending.isNotEmpty) {
      return pending.removeAt(0).future;
    }
    return Future.value(immediate[exerciseId]);
  }

  @override
  Future<List<RecentCompletedExercise>> recentCompletedExercises({
    int limit = 3,
    int? excludeSessionId,
  }) async {
    recentCalls++;
    recentLimit = limit;
    recentExcludeSessionId = excludeSessionId;
    return recent;
  }

  @override
  Future<int> logSet(WorkoutSetDraft draft) async {
    loggedSets.add(draft);
    return 90 + loggedSets.length;
  }

  @override
  Future<void> updateSet(int setId, WorkoutSetDraft draft) async {
    updatedSets[setId] = draft;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('fake session repository');
  }
}

WorkoutSet _previousSet({
  int id = 100,
  int workoutLogId = 900,
  String exerciseId = 'Leg_Press',
  int? reps = 10,
  int? durationSeconds,
  WorkoutLoad load = const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
  double? rpe = 8,
  LocalDate? localDate,
  DateTime? completedAtUtc,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? startedAtUtc,
  int? activeSeconds,
  bool incomplete = false,
}) {
  final date = localDate ?? LocalDate(2026, 12, 20);
  final timestamp =
      completedAtUtc ?? DateTime.utc(date.year, date.month, date.day, 12, 30);
  final completed = incomplete ? null : timestamp;
  return WorkoutSet(
    id: id,
    workoutLogId: workoutLogId,
    blockItemId: null,
    roundIndex: null,
    exerciseId: exerciseId,
    setIndex: 0,
    localDate: date,
    reps: reps,
    durationSeconds: durationSeconds,
    load: load,
    rpe: rpe,
    completedAtUtc: completed,
    origin: origin,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
    startedAtUtc: startedAtUtc,
    activeSeconds: activeSeconds,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;
  late AssetExerciseDataSource library;
  late TaxonomyCatalog catalog;
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    library = AssetExerciseDataSource(preloadedData: catalogData);
    catalog = await library.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
  });

  Future<void> settleAsync(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    if (tester.binding.hasScheduledFrame) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> pumpEditor(
    WidgetTester tester,
    _FakeSessions sessions, {
    int sessionId = 1,
    String? fixedExerciseId = 'Leg_Press',
    WorkoutSet? existingSet,
    double textScale = 1,
    FixedLocalDayService? clock,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: SetEditorPage(
              sessionRepository: sessions,
              library: library,
              catalog: catalog,
              localDayService: clock ?? FixedLocalDayService(),
              vocabulary: vocabulary,
              locale: 'en',
              sessionId: sessionId,
              localDate: LocalDate(2026, 12, 31),
              existingSet: existingSet,
              fixedExerciseId: fixedExerciseId,
            ),
          ),
        ),
      ),
    );
    await settleAsync(tester);
  }

  String fieldText(WidgetTester tester, String key) {
    final field = tester.widget<TextField>(find.byKey(ValueKey(key)));
    return field.controller!.text;
  }

  Future<void> enterField(WidgetTester tester, String key, String text) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, text);
    await tester.pump();
  }

  Future<void> selectDropdown(
    WidgetTester tester,
    String key,
    String label,
  ) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  LoadMode displayedMode(WidgetTester tester) {
    return tester
        .state<FormFieldState<LoadMode>>(
          find.byKey(const ValueKey('workout.set.load_mode')),
        )
        .value!;
  }

  WeightUnit displayedUnit(WidgetTester tester) {
    return tester
        .state<FormFieldState<WeightUnit>>(
          find.byKey(const ValueKey('workout.set.load_unit')),
        )
        .value!;
  }

  testWidgets(
    'new set for a fixed exercise auto-fills empty fields and shows a manual '
    'previous card',
    (tester) async {
      final sessions = _FakeSessions()
        ..immediate['Leg_Press'] = _previousSet(
          localDate: LocalDate(2026, 12, 20),
          reps: 10,
          load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
          rpe: 8,
        );

      await pumpEditor(tester, sessions);

      expect(find.text('Log set'), findsOneWidget);
      expect(fieldText(tester, 'workout.set.reps'), '10');
      expect(fieldText(tester, 'workout.set.duration'), '');
      expect(fieldText(tester, 'workout.set.rpe'), '8');
      expect(fieldText(tester, 'workout.set.load_value'), '20');
      expect(displayedMode(tester), LoadMode.external);
      expect(displayedUnit(tester), WeightUnit.kg);

      expect(
        find.byKey(const ValueKey('workout.set.previous_card')),
        findsOneWidget,
      );
      expect(find.text('Last time'), findsOneWidget);
      expect(
        find.text('2026-12-20 · 10 reps · 20 kg · RPE 8 · Manual'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.set.apply_last')),
        findsOneWidget,
      );
      expect(sessions.previousCalls, ['Leg_Press|null|1']);
      expect(sessions.recentCalls, 0);
      expect(find.text('Recently logged exercises'), findsNothing);
    },
  );

  testWidgets('no previous history keeps the new form unchanged', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    await pumpEditor(tester, sessions);

    expect(fieldText(tester, 'workout.set.reps'), '');
    expect(fieldText(tester, 'workout.set.duration'), '');
    expect(fieldText(tester, 'workout.set.rpe'), '');
    expect(displayedMode(tester), LoadMode.none);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('workout.set.apply_last')), findsNothing);
    expect(find.text('Last time'), findsNothing);
    expect(find.byKey(const ValueKey('workout.set.error')), findsNothing);
  });

  testWidgets(
    'imported duration/bodyweight previous set is labelled and fills duration',
    (tester) async {
      final sessions = _FakeSessions()
        ..immediate['Plank'] = _previousSet(
          exerciseId: 'Plank',
          reps: null,
          durationSeconds: 45,
          load: const WorkoutLoad.bodyweight(),
          rpe: null,
          origin: RecordOrigin.imported,
        );

      await pumpEditor(tester, sessions, fixedExerciseId: 'Plank');

      expect(fieldText(tester, 'workout.set.duration'), '45');
      expect(fieldText(tester, 'workout.set.reps'), '');
      expect(fieldText(tester, 'workout.set.rpe'), '');
      expect(displayedMode(tester), LoadMode.bodyweight);
      expect(
        find.text('2026-12-20 · 45 s · Bodyweight · Imported'),
        findsOneWidget,
      );
    },
  );

  testWidgets('auto-fill does not overwrite values the user already typed', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final completer = Completer<WorkoutSet?>();
    sessions.queuePrevious('Leg_Press', completer);

    await pumpEditor(tester, sessions);
    await selectDropdown(tester, 'workout.set.load_mode', 'External');
    await enterField(tester, 'workout.set.reps', '12');
    await enterField(tester, 'workout.set.load_value', '30');
    await enterField(tester, 'workout.set.rpe', '9');

    completer.complete(
      _previousSet(
        reps: 10,
        load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        rpe: 8,
      ),
    );
    await settleAsync(tester);

    expect(fieldText(tester, 'workout.set.reps'), '12');
    expect(fieldText(tester, 'workout.set.load_value'), '30');
    expect(fieldText(tester, 'workout.set.rpe'), '9');
    expect(displayedMode(tester), LoadMode.external);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
  });

  testWidgets('auto-fill does not overwrite a user-selected load mode', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final completer = Completer<WorkoutSet?>();
    sessions.queuePrevious('Leg_Press', completer);

    await pumpEditor(tester, sessions);
    await selectDropdown(tester, 'workout.set.load_mode', 'Bodyweight');

    completer.complete(
      _previousSet(
        reps: 10,
        load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        rpe: 8,
      ),
    );
    await settleAsync(tester);

    expect(displayedMode(tester), LoadMode.bodyweight);
    expect(fieldText(tester, 'workout.set.reps'), '10');
    expect(fieldText(tester, 'workout.set.rpe'), '8');
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
  });

  testWidgets('apply last values explicitly overrides edits and load mode', (
    tester,
  ) async {
    final sessions = _FakeSessions()
      ..immediate['Leg_Press'] = _previousSet(
        reps: 10,
        load: const WorkoutLoad.external(value: 20, unit: WeightUnit.kg),
        rpe: 8,
      );

    await pumpEditor(tester, sessions);
    expect(fieldText(tester, 'workout.set.reps'), '10');

    await enterField(tester, 'workout.set.reps', '12');
    await enterField(tester, 'workout.set.load_value', '30');
    await enterField(tester, 'workout.set.rpe', '9');
    await selectDropdown(tester, 'workout.set.load_mode', 'Bodyweight');
    expect(displayedMode(tester), LoadMode.bodyweight);

    final apply = find.byKey(const ValueKey('workout.set.apply_last'));
    await tester.ensureVisible(apply);
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(displayedMode(tester), LoadMode.external);
    expect(displayedUnit(tester), WeightUnit.kg);
    expect(fieldText(tester, 'workout.set.reps'), '10');
    expect(fieldText(tester, 'workout.set.load_value'), '20');
    expect(fieldText(tester, 'workout.set.rpe'), '8');
  });

  testWidgets('stale previous result is ignored after the exercise changes', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final legPress = Completer<WorkoutSet?>();
    final curl = Completer<WorkoutSet?>();
    sessions.queuePrevious('Leg_Press', legPress);
    sessions.queuePrevious('Barbell_Curl', curl);

    await pumpEditor(tester, sessions, fixedExerciseId: 'Leg_Press');
    await pumpEditor(tester, sessions, fixedExerciseId: 'Barbell_Curl');
    expect(sessions.previousCalls, hasLength(2));

    legPress.complete(_previousSet(exerciseId: 'Leg_Press', reps: 10));
    await settleAsync(tester);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsNothing,
    );
    expect(fieldText(tester, 'workout.set.reps'), '');

    curl.complete(
      _previousSet(
        exerciseId: 'Barbell_Curl',
        reps: 6,
        load: const WorkoutLoad.external(value: 15, unit: WeightUnit.kg),
        rpe: 7,
      ),
    );
    await settleAsync(tester);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
    expect(fieldText(tester, 'workout.set.reps'), '6');
    expect(fieldText(tester, 'workout.set.load_value'), '15');
    expect(fieldText(tester, 'workout.set.rpe'), '7');
  });

  testWidgets('stale previous result is ignored after the session changes', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final first = Completer<WorkoutSet?>();
    final second = Completer<WorkoutSet?>();
    sessions.queuePrevious('Leg_Press', first);
    sessions.queuePrevious('Leg_Press', second);

    await pumpEditor(tester, sessions, sessionId: 1);
    await pumpEditor(tester, sessions, sessionId: 2);
    expect(sessions.previousCalls, ['Leg_Press|null|1', 'Leg_Press|null|2']);

    first.complete(_previousSet(reps: 10));
    await settleAsync(tester);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsNothing,
    );
    expect(fieldText(tester, 'workout.set.reps'), '');

    second.complete(_previousSet(reps: 4));
    await settleAsync(tester);
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
    expect(fieldText(tester, 'workout.set.reps'), '4');
  });

  testWidgets(
    'recent suggestion tap selects the exercise and triggers autofill',
    (tester) async {
      final sessions = _FakeSessions()
        ..recent = [
          RecentCompletedExercise(
            exerciseId: 'Leg_Press',
            lastLocalDate: LocalDate(2026, 12, 20),
            lastCompletedAtUtc: DateTime.utc(2026, 12, 20, 12),
          ),
          RecentCompletedExercise(
            exerciseId: 'Barbell_Curl',
            lastLocalDate: LocalDate(2026, 12, 18),
            lastCompletedAtUtc: DateTime.utc(2026, 12, 18, 12),
          ),
        ]
        ..immediate['Leg_Press'] = _previousSet(reps: 10);

      await pumpEditor(tester, sessions, fixedExerciseId: null);

      expect(sessions.recentCalls, 1);
      expect(sessions.recentLimit, 3);
      expect(sessions.recentExcludeSessionId, 1);
      expect(find.text('Recently logged exercises'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('workout.set.suggestion.Leg_Press')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.set.suggestion.Barbell_Curl')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.set.previous_card')),
        findsNothing,
      );

      final chip = find.byKey(
        const ValueKey('workout.set.suggestion.Leg_Press'),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await settleAsync(tester);

      expect(find.text('Leg Press'), findsOneWidget);
      expect(find.text('Recently logged exercises'), findsNothing);
      expect(
        find.byKey(const ValueKey('workout.set.previous_card')),
        findsOneWidget,
      );
      expect(fieldText(tester, 'workout.set.reps'), '10');
      expect(fieldText(tester, 'workout.set.load_value'), '20');
      expect(fieldText(tester, 'workout.set.rpe'), '8');
      expect(sessions.previousCalls.last, 'Leg_Press|null|1');
    },
  );

  testWidgets('choosing an exercise from the picker triggers autofill', (
    tester,
  ) async {
    final sessions = _FakeSessions()
      ..immediate['Leg_Press'] = _previousSet(reps: 10);

    await pumpEditor(tester, sessions, fixedExerciseId: null);
    expect(sessions.recentCalls, 1);
    expect(find.text('Recently logged exercises'), findsNothing);

    await selectDropdown(tester, 'workout.set.load_mode', 'External');
    await tester.tap(find.byKey(const ValueKey('workout.set.choose_exercise')));
    await settleAsync(tester);
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      'leg press',
    );
    await settleAsync(tester);
    final card = find.byKey(const ValueKey('workout.exercise.Leg_Press'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await settleAsync(tester);

    expect(sessions.previousCalls.last, 'Leg_Press|external|1');
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
    expect(fieldText(tester, 'workout.set.reps'), '10');
    expect(fieldText(tester, 'workout.set.load_value'), '20');
    expect(fieldText(tester, 'workout.set.rpe'), '8');
  });

  testWidgets('fixed exercise hides chooser suggestions', (tester) async {
    final sessions = _FakeSessions()
      ..recent = [
        RecentCompletedExercise(
          exerciseId: 'Leg_Press',
          lastLocalDate: LocalDate(2026, 12, 20),
          lastCompletedAtUtc: DateTime.utc(2026, 12, 20, 12),
        ),
      ]
      ..immediate['Leg_Press'] = _previousSet(reps: 10);

    await pumpEditor(tester, sessions, fixedExerciseId: 'Leg_Press');
    expect(sessions.recentCalls, 0);
    expect(find.text('Recently logged exercises'), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.set.suggestion.Leg_Press')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsOneWidget,
    );
  });

  testWidgets('editing an existing set stays unchanged', (tester) async {
    final sessions = _FakeSessions()
      ..recent = [
        RecentCompletedExercise(
          exerciseId: 'Leg_Press',
          lastLocalDate: LocalDate(2026, 12, 20),
          lastCompletedAtUtc: DateTime.utc(2026, 12, 20, 12),
        ),
      ]
      ..immediate['Leg_Press'] = _previousSet(reps: 10);
    final existing = _previousSet(
      id: 7,
      workoutLogId: 55,
      exerciseId: 'Leg_Press',
      reps: 5,
      load: const WorkoutLoad.none(),
      rpe: null,
      localDate: LocalDate(2026, 12, 30),
    );

    await pumpEditor(
      tester,
      sessions,
      fixedExerciseId: null,
      existingSet: existing,
    );

    expect(find.text('Edit set'), findsOneWidget);
    expect(sessions.previousCalls, isEmpty);
    expect(sessions.recentCalls, 0);
    expect(find.text('Recently logged exercises'), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.set.suggestion.Leg_Press')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('workout.set.previous_card')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('workout.set.apply_last')), findsNothing);
    expect(fieldText(tester, 'workout.set.reps'), '5');
    expect(displayedMode(tester), LoadMode.none);
    expect(fieldText(tester, 'workout.set.rpe'), '');
  });

  testWidgets(
    'large text keeps suggestions, previous card, and apply action usable',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final semantics = tester.ensureSemantics();
      final sessions = _FakeSessions()
        ..recent = [
          RecentCompletedExercise(
            exerciseId: 'Leg_Press',
            lastLocalDate: LocalDate(2026, 12, 20),
            lastCompletedAtUtc: DateTime.utc(2026, 12, 20, 12),
          ),
        ]
        ..immediate['Leg_Press'] = _previousSet(reps: 10);

      try {
        await pumpEditor(tester, sessions, fixedExerciseId: null, textScale: 2);
        expect(tester.takeException(), isNull);

        final chip = find.byKey(
          const ValueKey('workout.set.suggestion.Leg_Press'),
        );
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        final chipNode = tester.getSemantics(chip);
        expect(chipNode.label, contains('Leg Press'));
        expect(chipNode.getSemanticsData().flagsCollection.isButton, isTrue);

        await tester.tap(chip);
        await settleAsync(tester);
        expect(tester.takeException(), isNull);

        final card = find.byKey(const ValueKey('workout.set.previous_card'));
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        expect(card, findsOneWidget);

        final apply = find.byKey(const ValueKey('workout.set.apply_last'));
        await tester.ensureVisible(apply);
        await tester.pumpAndSettle();
        final applyNode = tester.getSemantics(apply);
        expect(applyNode.label, contains('Apply last values'));
        expect(applyNode.getSemanticsData().flagsCollection.isButton, isTrue);
        await tester.tap(apply);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets('stopwatch stop copies elapsed seconds into duration', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final clock = FixedLocalDayService(
      nowUtc: DateTime.utc(2026, 12, 31, 12),
      localDate: LocalDate(2026, 12, 31),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: SetEditorPage(
          sessionRepository: sessions,
          library: library,
          catalog: catalog,
          localDayService: clock,
          vocabulary: vocabulary,
          locale: 'en',
          sessionId: 1,
          localDate: LocalDate(2026, 12, 31),
          fixedExerciseId: 'Leg_Press',
        ),
      ),
    );
    await settleAsync(tester);
    final repController = tester
        .widget<TextField>(find.byKey(const ValueKey('workout.set.reps')))
        .controller!;
    repController.text = '10';

    final stopwatch = find.byKey(const ValueKey('workout.set.stopwatch'));
    await tester.ensureVisible(stopwatch);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('workout.stopwatch.start')));
    await tester.pump();
    clock.set(
      nowUtc: clock.nowUtc().add(const Duration(seconds: 3, milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('workout.stopwatch.stop')));
    await tester.pump();
    final durationField = tester
        .widget<TextField>(find.byKey(const ValueKey('workout.set.duration')))
        .controller!;
    expect(durationField.text, '4');

    // The copied value is the same value _save reads when no manual
    // duration was typed; Stop's field contract is the integration point.
  });
  testWidgets(
    'save while the set stopwatch is running uses its live seconds only when duration is empty',
    (tester) async {
      final sessions = _FakeSessions();
      final clock = FixedLocalDayService(
        nowUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildZenTheme(),
          home: SetEditorPage(
            sessionRepository: sessions,
            library: library,
            catalog: catalog,
            localDayService: clock,
            vocabulary: vocabulary,
            locale: 'en',
            sessionId: 1,
            localDate: LocalDate(2026, 12, 31),
            fixedExerciseId: 'Leg_Press',
          ),
        ),
      );
      await settleAsync(tester);
      await tester.enterText(
        find.byKey(const ValueKey('workout.set.reps')),
        '10',
      );
      final stopwatch = find.byKey(const ValueKey('workout.set.stopwatch'));
      await tester.ensureVisible(stopwatch);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workout.stopwatch.start')));
      await tester.pump();
      clock.set(
        nowUtc: clock.nowUtc().add(
          const Duration(seconds: 3, milliseconds: 200),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final save = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleAsync(tester);
      expect(sessions.loggedSets, hasLength(1));
      expect(sessions.loggedSets.single.durationSeconds, 4);
      // The stopwatch was disposed with the route, so no ticker remains.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'completed new set save captures automatic timing independently of the '
    'manual duration stopwatch',
    (tester) async {
      final sessions = _FakeSessions();
      final clock = FixedLocalDayService(
        nowUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
      await pumpEditor(tester, sessions, clock: clock);

      expect(
        find.byKey(const ValueKey('workout.set.auto_timing_hint')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Set timing is captured automatically and pauses while the app is '
          'in the background.',
        ),
        findsOneWidget,
      );

      await enterField(tester, 'workout.set.reps', '10');
      clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 4));
      final save = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleAsync(tester);

      expect(sessions.loggedSets, hasLength(1));
      final draft = sessions.loggedSets.single;
      expect(draft.completedAtUtc, isNotNull);
      expect(draft.startedAtUtc, DateTime.utc(2026, 12, 31, 12));
      expect(draft.activeSeconds, 4);
      expect(
        draft.durationSeconds,
        isNull,
        reason: 'automatic timing must not populate the manual duration field',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'editing an incomplete set starts automatic timing and captures it on '
    'completion',
    (tester) async {
      final sessions = _FakeSessions();
      final clock = FixedLocalDayService(
        nowUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
      final existing = _previousSet(
        id: 7,
        workoutLogId: 55,
        exerciseId: 'Leg_Press',
        reps: 5,
        load: const WorkoutLoad.none(),
        rpe: null,
        localDate: LocalDate(2026, 12, 30),
        incomplete: true,
      );
      await pumpEditor(tester, sessions, existingSet: existing, clock: clock);

      clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 3));
      final toggle = find.byKey(const ValueKey('workout.set.completed'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pump();
      final save = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleAsync(tester);

      expect(sessions.loggedSets, isEmpty);
      final draft = sessions.updatedSets[7]!;
      expect(draft.completedAtUtc, isNotNull);
      expect(draft.startedAtUtc, DateTime.utc(2026, 12, 31, 12));
      expect(draft.activeSeconds, 3);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('editing a completed set preserves its automatic timing', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final clock = FixedLocalDayService(
      nowUtc: DateTime.utc(2026, 12, 31, 12),
      localDate: LocalDate(2026, 12, 31),
    );
    final startedAt = DateTime.utc(2026, 12, 20, 12, 30);
    final existing = _previousSet(
      id: 7,
      workoutLogId: 55,
      exerciseId: 'Leg_Press',
      reps: 5,
      load: const WorkoutLoad.none(),
      rpe: null,
      localDate: LocalDate(2026, 12, 30),
      startedAtUtc: startedAt,
      activeSeconds: 77,
    );
    await pumpEditor(tester, sessions, existingSet: existing, clock: clock);

    clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 30));
    final save = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await settleAsync(tester);

    expect(sessions.loggedSets, isEmpty);
    final draft = sessions.updatedSets[7]!;
    expect(draft.startedAtUtc, startedAt);
    expect(draft.activeSeconds, 77);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('changing a completed set to incomplete clears its timing', (
    tester,
  ) async {
    final sessions = _FakeSessions();
    final clock = FixedLocalDayService(
      nowUtc: DateTime.utc(2026, 12, 31, 12),
      localDate: LocalDate(2026, 12, 31),
    );
    final existing = _previousSet(
      id: 7,
      workoutLogId: 55,
      exerciseId: 'Leg_Press',
      reps: 5,
      load: const WorkoutLoad.none(),
      rpe: null,
      localDate: LocalDate(2026, 12, 30),
      startedAtUtc: DateTime.utc(2026, 12, 20, 12, 30),
      activeSeconds: 77,
    );
    await pumpEditor(tester, sessions, existingSet: existing, clock: clock);

    final toggle = find.byKey(const ValueKey('workout.set.completed'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pump();
    final save = find.byKey(const ValueKey('workout.set.save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await settleAsync(tester);

    final draft = sessions.updatedSets[7]!;
    expect(draft.completedAtUtc, isNull);
    expect(draft.startedAtUtc, isNull);
    expect(draft.activeSeconds, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets(
    'automatic set timing pauses while the app is not resumed and resumes '
    'when it returns',
    (tester) async {
      final sessions = _FakeSessions();
      final clock = FixedLocalDayService(
        nowUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEditor(tester, sessions, clock: clock);

      clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 12));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      clock.set(nowUtc: DateTime.utc(2026, 12, 31, 12, 0, 13));

      await enterField(tester, 'workout.set.reps', '10');
      final save = find.byKey(const ValueKey('workout.set.save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await settleAsync(tester);

      final draft = sessions.loggedSets.single;
      expect(draft.startedAtUtc, DateTime.utc(2026, 12, 31, 12));
      expect(
        draft.activeSeconds,
        3,
        reason: 'two active seconds before background plus one after resume',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}

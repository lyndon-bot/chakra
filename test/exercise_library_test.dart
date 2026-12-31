import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/exercise_library_data.dart';
import 'package:zen_monkey/review/exercise_saves.dart';
import 'package:zen_monkey/review/muscle_progress.dart';
import 'package:zen_monkey/review/profile_store.dart';

Map<String, dynamic> _profileJson() {
  return {
    'meta': {'title': 'Synthetic growth'},
    'sessions': [
      {
        'date_label': 'Jan 1',
        'date_iso': '2026-01-01',
        'focus': 'Push',
        'entries': [
          {
            'raw': 'Bench press 50 kg 10 x 2',
            'name': 'Bench press',
            'kind': 'exercise',
            'groups': ['chest'],
            'sets': 2,
            'reps': 10,
            'load_kg': 50,
          },
          {
            'raw': 'Leg raise 10',
            'name': 'Leg raise',
            'kind': 'exercise',
            'groups': ['abs'],
            'tags': [],
          },
        ],
      },
      {
        'date_label': 'Jan 3',
        'date_iso': '2026-01-03',
        'focus': 'Push',
        'entries': [
          {
            'raw': 'Bench press 50 kg 10 x 3',
            'name': 'Bench press',
            'kind': 'exercise',
            'groups': ['chest'],
            'sets': 3,
            'reps': 10,
            'load_kg': 50,
          },
        ],
      },
    ],
    'undated_entries': [
      {
        'raw': 'Synthetic',
        'name': '',
        'kind': 'note',
        'groups': [],
        'tags': [],
      },
    ],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reference exercise library has all 897 mapped exercises', () async {
    final library = await ExerciseMuscleLibrary.load();
    expect(library.exercises.length, 897);
    expect(library.groupMeta.length, 24);
    expect(
      library.groupMeta.values.where((group) => group.hasLayer).length,
      21,
    );
    final legPress = library.byId('Leg_Press');
    expect(legPress, isNotNull);
    expect(
      legPress!.targetGroupIds,
      containsAll(['quadriceps', 'hip-flexors']),
    );
    expect(legPress.supporting.map((group) => group.id), contains('glutes'));
    expect(library.search('leg press').any((e) => e.id == 'Leg_Press'), isTrue);
  });

  test(
    'how-to guides cover every exercise and label licensed diagrams',
    () async {
      final library = await ExerciseMuscleLibrary.load();
      expect(library.howTos.length, 897);
      expect(
        library.howTos.values.where((guide) => guide.diagram != null).length,
        304,
      );
      expect(
        library.howTos.values.where((guide) => guide.steps.isNotEmpty).length,
        897,
      );
      final sitUp = library.howToFor('3_4_Sit-Up')!;
      expect(sitUp.steps, hasLength(5));
      expect(sitUp.diagram, isNotNull);
      expect(sitUp.diagram!.isBaseMovement, isTrue);
      expect(sitUp.diagram!.name, 'Sit-Ups');
      expect(sitUp.diagram!.images, hasLength(2));
      final legPress = library.howToFor('Leg_Press')!;
      expect(legPress.diagram!.isBaseMovement, isFalse);
      expect(legPress.diagram!.name, 'Leg Press');
      final ironCross = library.howToFor('Iron_Cross')!;
      expect(ironCross.steps, hasLength(6));
      expect(ironCross.hasReviewAuthoredSteps, isTrue);
      expect(
        library.howToFor('Ab_Crunch_Machine')!.diagram!.isBaseMovement,
        isTrue,
      );
    },
  );

  test(
    'hot swap keeps target groups and does not return the current exercise',
    () async {
      final library = await ExerciseMuscleLibrary.load();
      final legPress = library.byId('Leg_Press')!;
      final swaps = library.hotSwapCandidates(legPress);
      expect(swaps, isNotEmpty);
      expect(swaps.any((e) => e.id == legPress.id), isFalse);
      expect(swaps.first.targetGroupIds, containsAll(legPress.targetGroupIds));
    },
  );

  test('training progress compares latest and previous parsed group loads', () {
    final profile = ReviewProfileData.fromJson(_profileJson());
    final progress = buildGroupTrainingProgress(profile);
    final chest = progress['chest'];
    expect(chest, isNotNull);
    expect(chest!.state, GroupProgressState.ready);
    expect(chest.previousLoad, 1000);
    expect(chest.lastLoad, 1500);
    expect(chest.deltaPercent, closeTo(50, 0.001));
    expect(chest.lastComparable, DateTime(2026, 1, 3));
    final abs = progress['abs'];
    expect(abs, isNotNull);
    expect(abs!.state, GroupProgressState.exposedNoLoad);
    expect(abs.lastExposure, DateTime(2026, 1, 1));
  });

  test('saved exercises persist, update, replace, and remove', () async {
    final directory = await Directory.systemTemp.createTemp('zen-save-');
    addTearDown(() => directory.delete(recursive: true));
    final store = ExerciseSaveStore(directoryProvider: () async => directory);
    await store.save('Leg_Press', ExerciseIntensity.light);
    await store.save('Leg_Press', ExerciseIntensity.hard);
    var saved = await store.load();
    expect(saved.single.intensity, ExerciseIntensity.hard);

    await store.replace('Leg_Press', 'Squat');
    saved = await store.load();
    expect(saved.single.exerciseId, 'Squat');
    expect(saved.single.intensity, ExerciseIntensity.hard);

    await store.remove('Squat');
    expect(await store.load(), isEmpty);
  });
}

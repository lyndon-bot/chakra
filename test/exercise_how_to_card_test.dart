import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_how_to_repository.dart';
import 'package:zen_monkey/features/workout/widgets/exercise_how_to_card.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorkoutVocabulary vocabulary;

  setUpAll(() async {
    vocabulary = await WorkoutVocabulary.load();
  });

  testWidgets('Spanish how-to position labels localize Position and Hold', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await loadExerciseHowToGuide('Air_Bike');
      await loadExerciseHowToGuide('Cat_Stretch');
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                ExerciseHowToCard(
                  exerciseId: 'Air_Bike',
                  exerciseName: 'Air Bike',
                  vocabulary: vocabulary,
                  locale: 'es',
                ),
                ExerciseHowToCard(
                  exerciseId: 'Cat_Stretch',
                  exerciseName: 'Cat Stretch',
                  vocabulary: vocabulary,
                  locale: 'es',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('POSICIÓN'), findsOneWidget);
    expect(find.text('SOSTÉN'), findsOneWidget);
    expect(find.text('POSITION'), findsNothing);
    expect(find.text('HOLD'), findsNothing);
  });
}

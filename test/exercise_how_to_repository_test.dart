import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_how_to_repository.dart';
import 'package:zen_monkey/features/visuals/visual_pass_assets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads approved how-to steps and illustration metadata', () async {
    final guide = await loadExerciseHowToGuide('Barbell_Curl');
    expect(guide, isNotNull);
    expect(guide!.steps, hasLength(5));
    expect(guide.steps.first, contains('Stand up with your torso upright'));
    expect(guide.hasReviewAuthoredSteps, isFalse);
    final diagram = guide.diagram;
    expect(diagram, isNotNull);
    expect(diagram!.isBaseMovement, isFalse);
    expect(diagram.images, hasLength(2));
    expect(diagram.images.map((image) => image.label), ['Start', 'Peak']);
    for (final image in diagram.images) {
      expect(
        File(exerciseDiagramDisplayAsset(image.asset)).existsSync(),
        isTrue,
        reason: image.asset,
      );
    }
    expect(await loadExerciseHowToGuide('Not_A_Real_Exercise'), isNull);
  });

  test('preserves base-movement labels and single-frame guides', () async {
    final guide = await loadExerciseHowToGuide('3_4_Sit-Up');
    expect(guide?.diagram?.isBaseMovement, isTrue);
    expect(guide?.diagram?.images, isNotEmpty);
    final single = await loadExerciseHowToGuide('Rope_Climb');
    expect(single?.diagram?.images, hasLength(1));
    expect(single?.diagram?.images.single.label, 'Position');
  });
}

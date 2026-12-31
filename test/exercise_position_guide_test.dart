import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_position_guide.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads curated positional families and finds a current variant',
    () async {
      final guide = await ExercisePositionGuide.load();
      expect(guide.families, isNotEmpty);
      final bench = guide.familyFor(
        'Barbell_Incline_Bench_Press_-_Medium_Grip',
      );
      expect(bench, isNotNull);
      expect(bench!.title, 'Bench press: angle and grip');
      expect(bench.variants.length, greaterThanOrEqualTo(4));
      expect(
        guide.positionFor(bench, 'Barbell_Incline_Bench_Press_-_Medium_Grip'),
        contains('Incline'),
      );
      final calf = guide.familyFor('Seated_Calf_Raise');
      expect(calf?.id, 'calf_raise');
      expect(guide.familyFor('Not_A_Real_Exercise'), isNull);
    },
  );
}

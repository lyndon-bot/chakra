import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/exercise_video_links.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads verified direct links and builds a search fallback', () async {
    final links = await ExerciseVideoLinks.load();
    final direct = links.directFor('Barbell_Bench_Press_-_Medium_Grip');
    expect(direct, isNotNull);
    expect(direct!.url, 'https://www.youtube.com/watch?v=ukDEXCXJxdM');
    expect(direct.channel, 'Bodybuilding.com');

    final fallback = links.uriFor(
      exerciseId: 'Not_A_Real_Exercise',
      exerciseName: 'Incline Press',
    );
    expect(fallback.host, 'www.youtube.com');
    expect(fallback.path, '/results');
    expect(
      fallback.queryParameters['search_query'],
      'Incline Press exercise tutorial',
    );
  });

  test(
    'direct links match approved exercise IDs and unique video IDs',
    () async {
      final links = await ExerciseVideoLinks.load();
      expect(links.directFor('Barbell_Deadlift')?.url, contains('a5zhnubunoE'));
      expect(links.directFor('Leg_Press')?.url, contains('3R0SOJ3alTA'));
      expect(links.directFor('Plank')?.channel, 'ScottHermanFitness');
      expect(links.directFor('No_Such_Exercise'), isNull);
    },
  );
}

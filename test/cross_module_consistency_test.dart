import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// F-035 static guards that keep approved cross-module interactions wired.
void main() {
  test('haptics and system sounds are centralized in the feedback service', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in files) {
      if (file.path.endsWith('lib/features/feedback/feedback_service.dart')) {
        continue;
      }
      final source = file.readAsStringSync();
      expect(
        source,
        isNot(contains('HapticFeedback')),
        reason: 'direct HapticFeedback in ${file.path}',
      );
      expect(
        source,
        isNot(contains('SystemSound')),
        reason: 'direct SystemSound in ${file.path}',
      );
    }
  });

  test(
    'every reward source save emits logged confirmation before reward flush',
    () {
      final rewardSavePaths = [
        'lib/features/nutrition/meal_editor_page.dart',
        'lib/features/workout/set_editor_page.dart',
        'lib/features/workout/workout_session_page.dart',
        'lib/features/sleep_water/sleep_night_editor_page.dart',
        'lib/features/sleep_water/sleep_water_module_page.dart',
        'lib/app/app_shell.dart',
      ];
      for (final path in rewardSavePaths) {
        final source = File(path).readAsStringSync();
        expect(source, contains('withExplicitActivity'), reason: path);
        expect(
          source,
          contains('onSaved: activity!.feedback.confirmLogged'),
          reason: path,
        );
      }
      final progress = File(
        'lib/features/progress/progress_page.dart',
      ).readAsStringSync();
      expect(progress, contains('feedback.confirmLogged'));
    },
  );

  test('approved feature seams stay wired across modules', () {
    final quick = File(
      'lib/features/workout/workout_session_page.dart',
    ).readAsStringSync();
    expect(quick, contains('quickPlan'));
    expect(quick, contains('workout.session.quick_list'));
    final planner = File(
      'lib/features/workout/quick_workout_sheet.dart',
    ).readAsStringSync();
    expect(planner, contains('showQuickWorkoutSheet'));
    final caution = File(
      'lib/features/progress/workout_progress_tab.dart',
    ).readAsStringSync();
    expect(caution, contains('TrainingLoadCautionCard'));
    final settings = File(
      'lib/features/profile/profile_settings_page.dart',
    ).readAsStringSync();
    expect(settings, contains('DailyWisdomNotificationSection'));
    expect(settings, contains('feedback-haptics-switch'));
    expect(settings, contains('profile-replay-tutorial'));
    expect(
      File('lib/features/tutorial/first_use_tutorial.dart').existsSync(),
      isTrue,
    );
  });
}

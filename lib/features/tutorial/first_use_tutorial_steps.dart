import 'package:flutter/material.dart';

import '../../theme/zen_tokens.dart';

/// Local illustration used by a first-use tutorial page.
///
/// Every visual is built from built-in Material icons, text labels, and the
/// Zen palette; the tutorial uses no network assets or bundled fonts.
enum FirstUseTutorialVisual { home, training, plate, wellbeing }

/// One page of the F-033 first-use guided tutorial.
///
/// Copy is centralized here so the walkthrough remains self-contained and
/// easy to externalize. The copy contains no medical claims, technique
/// certification, calorie numbers, or permission requests.
@immutable
class FirstUseTutorialStep {
  /// Creates a tutorial step.
  const FirstUseTutorialStep({
    required this.id,
    required this.module,
    required this.title,
    required this.body,
    required this.highlights,
    required this.accent,
    required this.visual,
  });

  /// Stable identifier for keys and tests.
  final String id;

  /// Top-level destination introduced by the step.
  final String module;

  /// Short page heading.
  final String title;

  /// Main explanatory copy.
  final String body;

  /// Three concise takeaways shown in a soft Zen card.
  final List<String> highlights;

  /// Zen palette accent used for decoration.
  final Color accent;

  /// Illustration variant.
  final FirstUseTutorialVisual visual;
}

/// The four owner-approved pages shown by `FirstUseTutorial`.
///
/// The pages cover Home/daily reflection and today, Training → Start
/// workout/Gym Mode, Nutrition plate colors (never calorie numbers), and
/// Wellbeing sleep/water.
const List<FirstUseTutorialStep> firstUseTutorialSteps = <FirstUseTutorialStep>[
  FirstUseTutorialStep(
    id: 'home',
    module: 'Home',
    title: 'Your day, at a glance',
    body:
        'Home opens with today: a daily reflection, quick actions, and the '
        'habits you have logged. Everything stays on this device.',
    highlights: <String>[
      'Daily reflection for today',
      'Quick actions for workouts, meals, and water',
      'Local-only progress and Zen Coins',
    ],
    accent: ZenColors.gold,
    visual: FirstUseTutorialVisual.home,
  ),
  FirstUseTutorialStep(
    id: 'training',
    module: 'Training',
    title: 'Start a workout in Gym Mode',
    body:
        'Open Training, then tap Start workout. Gym Mode keeps your session '
        'timer, pause, rest timer, and Finish in one focused screen.',
    highlights: <String>[
      'Start workout from Training',
      'Session and rest timers in one place',
      'Finish saves the minutes you trained',
    ],
    accent: ZenColors.brand,
    visual: FirstUseTutorialVisual.training,
  ),
  FirstUseTutorialStep(
    id: 'nutrition',
    module: 'Nutrition',
    title: 'Color your plate, never count',
    body:
        'Log meals by the colors on your plate: red, orange, green, purple, '
        'and brown. Zen Monkey uses colors, never calorie numbers.',
    highlights: <String>[
      'Five plate colors, always labeled',
      'One-tap meal color logging',
      'No calorie numbers, ever',
    ],
    accent: ZenColors.clay,
    visual: FirstUseTutorialVisual.plate,
  ),
  FirstUseTutorialStep(
    id: 'wellbeing',
    module: 'Wellbeing',
    title: 'Sleep and water, side by side',
    body:
        'Wellbeing keeps two gentle check-ins: sleep from last night and '
        'water for today. Add a cup with one tap and log your night in '
        'seconds.',
    highlights: <String>[
      'Log sleep from last night',
      'One tap adds a cup of water',
      'Your own targets, your own pace',
    ],
    accent: ZenColors.info,
    visual: FirstUseTutorialVisual.wellbeing,
  ),
];

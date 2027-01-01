import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/tutorial/first_use_tutorial.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

const _rootKey = Key('first-use-tutorial');
const _progressKey = Key('first-use-tutorial-progress');
const _skipKey = Key('first-use-tutorial-skip');
const _backKey = Key('first-use-tutorial-back');
const _nextKey = Key('first-use-tutorial-next');
const _beginKey = Key('first-use-tutorial-begin');
const _titleKey = Key('first-use-tutorial-title');
const _handleKey = Key('first-use-tutorial-drag-handle');

Widget _tutorialApp({
  required VoidCallback onDone,
  required VoidCallback onSkip,
  double textScale = 1,
  bool reduceMotion = true,
}) {
  return MaterialApp(
    theme: buildZenTheme(),
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      );
    },
    home: FirstUseTutorial(onDone: onDone, onSkip: onSkip),
  );
}

Future<void> _pumpTutorial(
  WidgetTester tester, {
  required VoidCallback onDone,
  required VoidCallback onSkip,
  double textScale = 1,
  bool reduceMotion = true,
}) async {
  await tester.pumpWidget(
    _tutorialApp(
      onDone: onDone,
      onSkip: onSkip,
      textScale: textScale,
      reduceMotion: reduceMotion,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester tester) async {
  await tester.tap(find.byKey(_nextKey));
  await tester.pumpAndSettle();
}

void main() {
  test('the four pages cover the approved surfaces with safe copy', () {
    expect(firstUseTutorialSteps, hasLength(4));
    expect(firstUseTutorialSteps.map((step) => step.id).toList(), <String>[
      'home',
      'training',
      'nutrition',
      'wellbeing',
    ]);

    final home = firstUseTutorialSteps[0];
    expect(home.title, 'Your day, at a glance');
    expect(home.body.toLowerCase(), contains('daily reflection'));
    expect(home.body.toLowerCase(), contains('today'));

    final training = firstUseTutorialSteps[1];
    expect(training.title, contains('Gym Mode'));
    expect(training.body, contains('Training'));
    expect(training.body, contains('Start workout'));

    final nutrition = firstUseTutorialSteps[2];
    for (final color in <String>['red', 'orange', 'green', 'purple', 'brown']) {
      expect(nutrition.body, contains(color));
    }
    expect(nutrition.body.toLowerCase(), contains('never calorie numbers'));

    final wellbeing = firstUseTutorialSteps[3];
    expect(wellbeing.body.toLowerCase(), contains('sleep'));
    expect(wellbeing.body.toLowerCase(), contains('water'));

    final allCopy = firstUseTutorialSteps
        .map(
          (step) => '${step.title} ${step.body} ${step.highlights.join(' ')}',
        )
        .join(' ')
        .toLowerCase();
    expect(allCopy, isNot(contains('notification')));
    expect(allCopy, isNot(contains('permission')));
    expect(allCopy, isNot(contains('medical')));
    expect(allCopy, isNot(contains('diagnos')));
    expect(allCopy, isNot(contains('injury')));
    expect(allCopy, isNot(contains('technique')));
    expect(RegExp(r'\d+\s*(kcal|calorie|calories)').hasMatch(allCopy), isFalse);
  });

  testWidgets('walks through the four pages in order with progress text', (
    tester,
  ) async {
    var done = 0;
    var skip = 0;
    await _pumpTutorial(tester, onDone: () => done++, onSkip: () => skip++);

    expect(find.byKey(_rootKey), findsOneWidget);
    expect(find.text('1 of 4'), findsOneWidget);
    expect(find.byKey(_progressKey), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[0].title), findsOneWidget);
    expect(find.textContaining('daily reflection'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Begin'), findsNothing);
    expect(
      tester.widget<OutlinedButton>(find.byKey(_backKey)).onPressed,
      isNull,
    );
    expect(
      find.byKey(const Key('first-use-tutorial-coach-swipe')),
      findsOneWidget,
    );

    await _tapNext(tester);
    expect(find.text('2 of 4'), findsOneWidget);
    expect(
      find.byKey(const Key('first-use-tutorial-coach-tap')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('first-use-tutorial-coach-swipe')),
      findsNothing,
    );
    expect(find.text(firstUseTutorialSteps[1].title), findsOneWidget);
    expect(find.textContaining('Gym Mode'), findsWidgets);
    expect(find.textContaining('Start workout'), findsWidgets);

    await _tapNext(tester);
    expect(find.text('3 of 4'), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[2].title), findsOneWidget);
    expect(
      find.textContaining('red, orange, green, purple, and brown'),
      findsOneWidget,
    );
    expect(find.textContaining('never calorie numbers'), findsOneWidget);

    await _tapNext(tester);
    expect(find.text('4 of 4'), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[3].title), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[3].body), findsOneWidget);
    expect(find.textContaining('sleep from last night'), findsWidgets);
    expect(find.textContaining('water for today'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Begin'), findsOneWidget);
    expect(done, 0);
    expect(skip, 0);
  });

  testWidgets('Skip dismisses once and never calls onDone', (tester) async {
    var done = 0;
    var skip = 0;
    await _pumpTutorial(tester, onDone: () => done++, onSkip: () => skip++);

    await _tapNext(tester);
    await tester.tap(find.byKey(_skipKey));
    await tester.pump();
    expect(skip, 1);
    expect(done, 0);

    // A second tap cannot fire the callback again.
    await tester.tap(find.byKey(_skipKey));
    await tester.pump();
    expect(skip, 1);
    expect(done, 0);
  });

  testWidgets('Back returns to the previous page without dismissing', (
    tester,
  ) async {
    var done = 0;
    var skip = 0;
    await _pumpTutorial(tester, onDone: () => done++, onSkip: () => skip++);

    await _tapNext(tester);
    await _tapNext(tester);
    expect(find.text('3 of 4'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byKey(_backKey)).onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(_backKey));
    await tester.pumpAndSettle();
    expect(find.text('2 of 4'), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[1].title), findsOneWidget);

    await tester.tap(find.byKey(_backKey));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4'), findsOneWidget);
    expect(find.byKey(_progressKey), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[0].title), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byKey(_backKey)).onPressed,
      isNull,
    );
    expect(done, 0);
    expect(skip, 0);
  });

  testWidgets('final Begin calls onDone once and not onSkip', (tester) async {
    var done = 0;
    var skip = 0;
    await _pumpTutorial(tester, onDone: () => done++, onSkip: () => skip++);

    await _tapNext(tester);
    await _tapNext(tester);
    await _tapNext(tester);
    expect(find.byKey(_beginKey), findsOneWidget);

    await tester.tap(find.byKey(_beginKey));
    await tester.pump();
    expect(done, 1);
    expect(skip, 0);

    // A second tap cannot complete twice.
    await tester.tap(find.byKey(_beginKey));
    await tester.pump();
    expect(done, 1);
    expect(skip, 0);
  });

  testWidgets('does not auto-advance and leaves no pending timers', (
    tester,
  ) async {
    var done = 0;
    var skip = 0;
    await _pumpTutorial(tester, onDone: () => done++, onSkip: () => skip++);

    await tester.pump(const Duration(seconds: 30));
    expect(find.text('1 of 4'), findsOneWidget);
    expect(find.byKey(_progressKey), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[0].title), findsOneWidget);
    expect(done, 0);
    expect(skip, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('supports 200% text on a small phone without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var done = 0;
    await _pumpTutorial(
      tester,
      onDone: () => done++,
      onSkip: () {},
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);

    for (var page = 1; page <= 3; page++) {
      expect(find.byKey(_nextKey), findsOneWidget);
      await _tapNext(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('${page + 1} of 4'), findsOneWidget);
    }

    expect(find.byKey(_beginKey), findsOneWidget);
    await tester.tap(find.byKey(_beginKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(done, 1);
  });

  testWidgets('reduced motion switches pages instantly', (tester) async {
    await _pumpTutorial(
      tester,
      onDone: () {},
      onSkip: () {},
      reduceMotion: true,
    );
    final root = find.byKey(_rootKey);
    expect(
      find.descendant(of: root, matching: find.byType(AnimatedSwitcher)),
      findsNothing,
    );
    for (final segment in tester.widgetList<AnimatedContainer>(
      find.descendant(of: root, matching: find.byType(AnimatedContainer)),
    )) {
      expect(segment.duration, Duration.zero);
    }
    expect(find.text(firstUseTutorialSteps[0].title), findsOneWidget);

    await tester.tap(find.byKey(_nextKey));
    await tester.pump();
    expect(find.text('2 of 4'), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[1].title), findsOneWidget);
    expect(find.text(firstUseTutorialSteps[0].title), findsNothing);
  });

  testWidgets('semantics labels the step, heading, and controls', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _pumpTutorial(tester, onDone: () {}, onSkip: () {});

      expect(find.bySemanticsLabel('Step 1 of 4'), findsOneWidget);
      expect(
        find.bySemanticsLabel(firstUseTutorialSteps[0].title),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Skip'), findsOneWidget);
      expect(find.bySemanticsLabel('Next'), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      final titleNode = tester.getSemantics(find.byKey(_titleKey));
      expect(titleNode.flagsCollection.isHeader, isTrue);

      await _tapNext(tester);
      expect(find.bySemanticsLabel('Step 2 of 4'), findsOneWidget);
      expect(
        find.bySemanticsLabel(firstUseTutorialSteps[1].title),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(firstUseTutorialSteps[0].title),
        findsNothing,
      );

      await _tapNext(tester);
      await _tapNext(tester);
      expect(find.bySemanticsLabel('Step 4 of 4'), findsOneWidget);
      expect(find.bySemanticsLabel('Begin'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('announces initial step and each step change exactly once', (
    tester,
  ) async {
    await _pumpTutorial(tester, onDone: () {}, onSkip: () {});

    final initial = tester.takeAnnouncements();
    expect(initial, hasLength(1));
    expect(initial.single.message, contains('Step 1 of 4'));
    expect(initial.single.message, contains('Home'));

    await _tapNext(tester);
    final second = tester.takeAnnouncements();
    expect(second, hasLength(1));
    expect(second.single.message, contains('Step 2 of 4'));
    expect(second.single.message, contains('Training'));

    await tester.pump();
    expect(tester.takeAnnouncements(), isEmpty);
  });

  testWidgets('gesture coach-marks play their manifest frame loops', (
    tester,
  ) async {
    await tester.pumpWidget(
      _tutorialApp(onDone: () {}, onSkip: () {}, reduceMotion: false),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('zen-animation-gesture_swipe-0')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 70));
    expect(
      find.byKey(const ValueKey('zen-animation-gesture_swipe-1')),
      findsOneWidget,
    );

    // Move to Training; page transition is finite, the coach-mark loop is not
    // settled so use bounded pumps.
    await tester.tap(find.byKey(_nextKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('first-use-tutorial-coach-tap')),
      findsOneWidget,
    );
    String tapFrame() {
      final finder = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'zen-animation-gesture_tap-',
            ),
      );
      expect(finder, findsOneWidget);
      return (tester.widget<Image>(finder).key! as ValueKey<String>).value;
    }

    final firstTapFrame = tapFrame();
    await tester.pump(const Duration(milliseconds: 70));
    expect(tapFrame(), isNot(firstTapFrame));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('route helper dismisses via skip, back, swipe, and Begin', (
    tester,
  ) async {
    var done = 0;
    var skip = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  key: const Key('open-tutorial'),
                  onPressed: () {
                    showFirstUseTutorial(
                      context,
                      onDone: () => done++,
                      onSkip: () => skip++,
                    );
                  },
                  child: const Text('Open tutorial'),
                ),
              ),
            );
          },
        ),
      ),
    );

    Future<void> open() async {
      await tester.tap(find.byKey(const Key('open-tutorial')));
      await tester.pumpAndSettle();
      expect(find.byKey(_rootKey), findsOneWidget);
    }

    Future<void> expectClosed() async {
      expect(find.byKey(_rootKey), findsNothing);
      expect(find.text('Open tutorial'), findsOneWidget);
    }

    await open();
    await tester.tap(find.byKey(_skipKey));
    await tester.pumpAndSettle();
    await expectClosed();
    expect(skip, 1);
    expect(done, 0);

    await open();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await expectClosed();
    expect(skip, 2);
    expect(done, 0);

    await open();
    await tester.drag(find.byKey(_handleKey), const Offset(0, 140));
    await tester.pumpAndSettle();
    await expectClosed();
    expect(skip, 3);
    expect(done, 0);

    await open();
    await _tapNext(tester);
    await _tapNext(tester);
    await _tapNext(tester);
    await tester.tap(find.byKey(_beginKey));
    await tester.pumpAndSettle();
    await expectClosed();
    expect(done, 1);
    expect(skip, 3);
  });
}

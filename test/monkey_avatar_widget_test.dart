import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';
import 'package:zen_monkey/features/avatar/monkey_avatar_module_page.dart';
import 'package:zen_monkey/features/avatar/monkey_avatar_view.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'avatar_test_support.dart';

Future<void> _pumpModule(
  WidgetTester tester, {
  required AvatarDerivedState? state,
  bool loading = false,
  Object? error,
  Future<void> Function()? onRefresh,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: MonkeyAvatarModulePage(
        state: state,
        loading: loading,
        error: error,
        onRefresh: onRefresh,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('no state shows Stage 1 base and honest unknown details', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await _pumpModule(tester, state: null);

    expect(find.text('Still Seed'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.text('Not enough data'), findsWidgets);
    expect(find.byKey(const ValueKey('avatar-stage-1')), findsOneWidget);
    expect(find.byKey(const Key('avatar-layer-aura')), findsNothing);
    expect(find.byKey(const Key('avatar-layer-muscle')), findsNothing);
    expect(find.textContaining('Coverage appears after'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Zen Monkey avatar, neutral Still Seed base, not enough data yet',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('complete state renders stage, layers, dimensions, and groups', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await _pumpModule(tester, state: completeAvatarState());

    expect(find.text('Clear Radiance'), findsOneWidget);
    expect(find.text('All four domains have enough data'), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-stage-4')), findsOneWidget);
    for (final layer in [
      'avatar-layer-aura',
      'avatar-layer-muscle',
      'avatar-layer-posture',
      'avatar-layer-coat',
      'avatar-layer-mental',
    ]) {
      expect(find.byKey(Key(layer)), findsOneWidget);
    }

    expect(
      find.descendant(
        of: find.byKey(const Key('avatar-dimension-muscle_definition')),
        matching: find.text('75.0 · Level 4 of 5'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('avatar-dimension-mental_vitality')),
        matching: find.text('75.0 · Level 4 of 5'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('avatar-score-zen_stability')),
        matching: find.text('75.0 · Level 4 of 5'),
      ),
      findsOneWidget,
    );

    // Canonical 24-group IDs/body areas are exposed as chips under areas.
    expect(
      find.byKey(const Key('avatar-body-area-upper_body')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('avatar-body-area-lower_body')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('avatar-body-area-core')), findsOneWidget);
    for (final info in avatarMuscleGroupInfosForTest) {
      expect(find.byKey(Key('avatar-muscle-group-$info')), findsOneWidget);
    }
    expect(
      find.bySemanticsLabel('Chest, Upper body, covered this week'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Upper back, Upper body, not covered this week'),
      findsOneWidget,
    );

    // Avatar art has no text/numeric score/stage number.
    expect(
      find.descendant(
        of: find.byType(MonkeyAvatarView),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    expect(find.textContaining('Stage 4'), findsNothing);
    final avatarNode = tester.getSemantics(find.byType(MonkeyAvatarView));
    expect(avatarNode.label, 'Zen Monkey avatar, Clear Radiance');
    expect(avatarNode.label.contains(RegExp(r'\d')), isFalse);
    semantics.dispose();
  });

  testWidgets('retained stage keeps layers while details are unknown', (
    tester,
  ) async {
    final state = avatarStateFromInputs(
      inputs: missingAvatarInputs(),
      previousStage: AvatarStageState(
        confirmed: 3,
        lastEvalLocalDate: LocalDate(2026, 12, 29),
        lastChangeLocalDate: LocalDate(2026, 12, 20),
      ),
      previousVisual: const AvatarVisualLevels(
        muscleDefinition: 4,
        postureLightness: 4,
        coatLuster: 4,
        mentalVitality: 4,
        zenAura: 4,
      ),
    );

    await _pumpModule(tester, state: state);

    expect(find.text('Rooted Balance'), findsOneWidget);
    expect(find.text('Not enough data for some details'), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-stage-3')), findsOneWidget);
    expect(find.byKey(const Key('avatar-layer-aura')), findsOneWidget);
    expect(find.byKey(const Key('avatar-layer-muscle')), findsOneWidget);
    expect(find.text('Not enough data'), findsWidgets);
    expect(
      find.textContaining('Not enough data in the last 7 days'),
      findsWidgets,
    );
  });

  testWidgets('cleared stage returns to the neutral base and drops layers', (
    tester,
  ) async {
    final state = avatarStateFromInputs(
      inputs: missingAvatarInputs(),
      previousStage: AvatarStageState(
        confirmed: 3,
        lastEvalLocalDate: LocalDate(2026, 12, 29),
        lastChangeLocalDate: LocalDate(2026, 12, 20),
      ),
      previousVisual: const AvatarVisualLevels(
        muscleDefinition: 4,
        postureLightness: 4,
        coatLuster: 4,
        mentalVitality: 4,
        zenAura: 4,
      ),
      evidenceRemoved: true,
    );

    await _pumpModule(tester, state: state);

    expect(find.text('Still Seed'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-stage-1')), findsOneWidget);
    expect(find.byKey(const Key('avatar-layer-aura')), findsNothing);
    expect(find.byKey(const Key('avatar-layer-muscle')), findsNothing);
  });

  testWidgets('missing target is shown as not enough data with no target', (
    tester,
  ) async {
    final state = avatarStateFromInputs(
      inputs: avatarInputs(),
      targets: avatarTargets(sleepTargetMin: null, sleepTargetMax: null),
    );
    await _pumpModule(tester, state: state);

    expect(find.text('Still Seed'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('avatar-dimension-mental_vitality')),
        matching: find.text('Not enough data'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('avatar-dimension-mental_vitality')),
        matching: find.text('No target set.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('refresh action invokes the injected recompute callback', (
    tester,
  ) async {
    var refreshed = false;
    await _pumpModule(
      tester,
      state: null,
      onRefresh: () async {
        refreshed = true;
      },
    );
    final refresh = find.byKey(const Key('avatar-refresh'));
    expect(refresh, findsOneWidget);
    await tester.ensureVisible(refresh);
    await tester.pumpAndSettle();
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(refreshed, isTrue);
  });

  testWidgets('loading refreshes keep state visible and disable refresh', (
    tester,
  ) async {
    await _pumpModule(
      tester,
      state: completeAvatarState(),
      loading: true,
      onRefresh: () async {},
      settle: false,
    );
    expect(find.text('Clear Radiance'), findsOneWidget);
    expect(find.text('Refreshing'), findsOneWidget);
    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Refreshing'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(button.onPressed, isNull);
  });
}

/// Every canonical muscle group ID used by the module chips.
const List<String> avatarMuscleGroupInfosForTest = [
  'abductors',
  'abs',
  'adductors',
  'biceps',
  'calves',
  'chest',
  'core',
  'deltoids',
  'forearms',
  'glutes',
  'hamstrings',
  'hip-flexors',
  'lower-back',
  'neck',
  'obliques',
  'quadriceps',
  'ribs',
  'rotator-cuff',
  'serratus',
  'shins',
  'tendons',
  'trapezius',
  'triceps',
  'upper-back',
];

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/avatar/monkey_appearance.dart';
import 'package:zen_monkey/features/avatar/avatar_accessory_assets.dart';
import 'package:zen_monkey/features/avatar/monkey_avatar_view.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'avatar_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every 3D accessory layer is bundled', () async {
    for (final kind in MonkeyClothingKind.values) {
      final base = avatarAccessoryBaseAsset(kind);
      expect(base, contains('assets/avatars/3d/accessories/'));
      final data = await rootBundle.load(base);
      expect(data.lengthInBytes, greaterThan(500), reason: base);
      final accent = avatarAccessoryAccentAsset(kind);
      if (accent != null) {
        expect(await rootBundle.load(accent), isNotNull);
      }
    }
  });

  testWidgets('worn accessories render as tinted 3D image layers', (
    tester,
  ) async {
    final state = completeAvatarState();
    const activity = MonkeyActivitySnapshot(
      workoutStreak: 7,
      completedPracticeCount: 12,
      strengthSessions: 5,
      cardioSessions: 4,
      mobilitySessions: 4,
    );
    int? seed;
    List<MonkeyClothingItem>? clothing;
    for (var candidate = 0; candidate < 2000; candidate++) {
      final appearance = MonkeyAppearance.derive(
        seed: candidate,
        levels: state.visualLevels,
        stageNumber: state.displayStageNumber,
        activity: activity,
      );
      if (appearance.clothing.isNotEmpty) {
        seed = candidate;
        clothing = appearance.clothing;
        break;
      }
    }
    expect(clothing, isNotNull, reason: 'expected a seed that wears an item');
    final worn = clothing!;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: MonkeyAvatarView(
              state: state,
              appearanceSeed: seed!,
              activity: activity,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.byKey(
        ValueKey('avatar-clothing-${worn.map((item) => item.id).join('-')}'),
      ),
      findsOneWidget,
    );
    for (final item in worn) {
      final layer = find.byKey(ValueKey('avatar-accessory-${item.id}-base'));
      expect(layer, findsOneWidget);
      expect(
        find.descendant(of: layer, matching: find.byType(ColorFiltered)),
        findsOneWidget,
      );
      final image = tester.widget<Image>(
        find.descendant(of: layer, matching: find.byType(Image)),
      );
      expect(
        (image.image as AssetImage).assetName,
        avatarAccessoryBaseAsset(item.kind),
      );
      final accentAsset = avatarAccessoryAccentAsset(item.kind);
      if (accentAsset != null) {
        final accent = find.byKey(
          ValueKey('avatar-accessory-${item.id}-accent'),
        );
        expect(accent, findsOneWidget);
        final accentImage = tester.widget<Image>(
          find.descendant(of: accent, matching: find.byType(Image)),
        );
        expect((accentImage.image as AssetImage).assetName, accentAsset);
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

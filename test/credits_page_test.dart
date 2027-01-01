import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/profile/credits_page.dart';
import 'package:zen_monkey/features/profile/profile_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('content notice assets are bundled for the license page', () async {
    for (final asset in contentNoticeAssets.keys) {
      final text = await rootBundle.loadString(asset);
      expect(text.trim(), isNotEmpty, reason: asset);
    }
  });

  test('registered content notices appear in the license stream', () async {
    await registerContentNotices();
    final entry = await LicenseRegistry.licenses
        .firstWhere(
          (entry) => entry.packages.any(
            (package) => package.startsWith('Zen Monkey — RepDB'),
          ),
        )
        .timeout(const Duration(seconds: 10));
    expect(entry.paragraphs, isNotEmpty);
  });

  testWidgets('credits page shows required visible credits', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CreditsPage()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('credits-page')), findsOneWidget);
    expect(find.text('Built on others’ work'), findsOneWidget);
    expect(
      find.textContaining('Exercise data by RepDB (repdb.co)'),
      findsOneWidget,
    );
    expect(find.textContaining('Ryan Graves'), findsOneWidget);
    expect(find.textContaining('Humanome / founden-bot'), findsOneWidget);
    expect(find.textContaining('yuhonas/free-exercise-db'), findsWidgets);
    expect(find.textContaining('OpenStax CC BY 4.0'), findsOneWidget);
    expect(find.textContaining('62 quotes'), findsOneWidget);
    expect(find.text('Open notices & software licenses'), findsOneWidget);
    expect(find.byKey(const Key('credits-open-licenses')), findsOneWidget);
    expect(find.byKey(const Key('credits-translation-note')), findsOneWidget);
  });

  testWidgets('credits page switches to Spanish chrome', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CreditsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('credits-locale-es')));
    await tester.pumpAndSettle();

    expect(find.text('Fuentes y licencias'), findsWidgets);
    expect(
      find.text('Construido sobre el trabajo de otras personas'),
      findsOneWidget,
    );
    expect(find.textContaining('No es consejo médico'), findsOneWidget);
    expect(find.textContaining('revisión nativa'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Español'), findsOneWidget);
    expect(
      find.textContaining('Exercise data by RepDB (repdb.co)'),
      findsOneWidget,
    );
  });

  testWidgets('Profile tab opens the credits page', (tester) async {
    final profile = UserProfile(
      id: 1,
      name: 'Owner',
      weightUnit: WeightUnit.kg,
      heightCm: null,
      sleepTargetMin: null,
      sleepTargetMax: null,
      waterTargetCups: null,
      cupMl: 240,
      timeZone: 'local',
      usageEventsOptIn: false,
      createdAtUtc: DateTime.utc(2026, 12, 31),
      updatedAtUtc: DateTime.utc(2026, 12, 31),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(profile: profile, onEdit: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final creditsButton = find.byKey(const Key('open-credits-page'));
    await tester.ensureVisible(creditsButton);
    await tester.pumpAndSettle();
    await tester.tap(creditsButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('credits-page')), findsOneWidget);
    expect(
      find.textContaining('Exercise data by RepDB (repdb.co)'),
      findsOneWidget,
    );
  });
  testWidgets('Spanish F-036 credit uses final project-generated wording', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreditsPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('credits-locale-es')));
    await tester.pumpAndSettle();
    expect(find.text('Pases visuales 3D (F-036)'), findsOneWidget);
    expect(
      find.textContaining('Renders 3D generados por el proyecto'),
      findsOneWidget,
    );
    expect(find.textContaining('diagrama SVG 2D aceptado'), findsOneWidget);
    expect(
      find.textContaining('Propuesta de revisión generada por el proyecto'),
      findsNothing,
    );
  });
}

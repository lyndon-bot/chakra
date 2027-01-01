import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' show AppDatabase;
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/domain/reference/formula_reference.dart';
import 'package:zen_monkey/features/profile/formula_reference_page.dart';
import 'package:zen_monkey/features/profile/profile_settings_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/test_database.dart';

bool _isEditableOrActionControl(Widget widget) {
  return widget is EditableText ||
      widget is TextField ||
      widget is TextFormField ||
      widget is Switch ||
      widget is SwitchListTile ||
      widget is Slider ||
      widget is Checkbox ||
      widget is CheckboxListTile ||
      widget is Radio ||
      widget is RadioListTile ||
      widget is DropdownButton ||
      widget is SegmentedButton ||
      widget is ElevatedButton ||
      widget is FilledButton ||
      widget is OutlinedButton ||
      widget is TextButton ||
      widget is IconButton ||
      widget is FloatingActionButton ||
      widget is PopupMenuButton;
}

Finder _item(String sectionId, String itemId) =>
    find.byKey(ValueKey('formula-item-$sectionId-$itemId'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late DriftProfileRepository profileRepository;
  late DriftUsageEventRepository usageEventRepository;
  late UserProfile profile;

  setUp(() async {
    database = memoryDatabase();
    final localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2027, 1, 1, 18),
      localDate: LocalDate(2027, 1, 1),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    profile = (await profileRepository.readProfile())!;
    usageEventRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: const <String>{},
    );
  });

  tearDown(() async {
    await database.close();
  });

  Widget app(Widget home) {
    return MaterialApp(theme: buildZenTheme(), home: home);
  }

  ProfileSettingsPage settingsPage() {
    return ProfileSettingsPage(
      profile: profile,
      profileRepository: profileRepository,
      usageEventRepository: usageEventRepository,
      profileReset: profileRepository,
    );
  }

  testWidgets(
    'Profile & settings exposes the formula reference and opens the full read-only page',
    (tester) async {
      final before = (await profileRepository.readProfile())!;

      await tester.pumpWidget(app(settingsPage()));
      await tester.pumpAndSettle();

      final entry = find.byKey(const Key('open-formula-reference'));
      expect(entry, findsOneWidget);
      expect(find.text('Formula reference'), findsOneWidget);
      expect(find.text('How Zen Monkey calculates things'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(entry).onPressed, isNotNull);

      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();

      expect(find.byType(FormulaReferencePage), findsOneWidget);
      final page = find.byKey(const Key('formula-reference-page'));
      expect(page, findsOneWidget);
      expect(
        find.descendant(
          of: page,
          matching: find.text('How Zen Monkey calculates things'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('formula-reference-readonly')),
        findsOneWidget,
      );

      for (final section in formulaReferenceSections()) {
        final sectionFinder = find.byKey(
          ValueKey('formula-section-${section.id}'),
        );
        expect(sectionFinder, findsOneWidget, reason: section.id);
        expect(
          find.descendant(
            of: sectionFinder,
            matching: find.text(section.title),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sectionFinder,
            matching: find.text(section.summary),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sectionFinder,
            matching: find.text(section.source),
          ),
          findsOneWidget,
        );
        for (final item in section.items) {
          final itemFinder = find.byKey(
            ValueKey('formula-item-${section.id}-${item.id}'),
          );
          expect(itemFinder, findsOneWidget);
          expect(
            find.descendant(of: itemFinder, matching: find.text(item.label)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: itemFinder, matching: find.text(item.detail)),
            findsOneWidget,
          );
        }
      }

      expect(
        find.descendant(
          of: _item('zen-coins', 'workout-reward'),
          matching: find.textContaining('Light +10 · Steady +20 · Hard +30'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('zen-coins', 'weekly-attendance'),
          matching: find.textContaining(
            'at least 3 distinct local dates contain a completed manual set',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('zen-coins', 'spending-caps'),
          matching: find.textContaining('Retroactive log: 10 Zen Coins'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('cardio-points', 'points-formula'),
          matching: find.textContaining(
            'Cardio minutes × effort multiplier: Light ×1, Steady ×1.5',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('strength-volume', 'volume-formula'),
          matching: find.textContaining('1 lb = 0.45359237 kg'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('muscle-attribution', 'supporting-groups'),
          matching: find.textContaining(
            'Supporting groups show set counts only',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('muscle-attribution', 'not-muscle-size'),
          matching: find.textContaining(
            'not a measure of muscle size, activation, or recovery',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('load-check', 'threshold'),
          matching: find.textContaining(
            'at least 1.25× the average of the 4 baseline windows',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('weekly-streak', 'streak-role'),
          matching: find.textContaining(
            'The streak is display-only and never adds Zen Coins.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('daily-quote', 'day-index'),
          matching: find.textContaining(
            'Example: 2027-01-01 has day index 20819.',
          ),
        ),
        findsOneWidget,
      );

      final after = (await profileRepository.readProfile())!;
      expect(after.name, before.name);
      expect(after.waterTargetCups, before.waterTargetCups);
      expect(after.updatedAtUtc, before.updatedAtUtc);
    },
  );

  testWidgets('formula reference page has no input, switch, or edit controls', (
    tester,
  ) async {
    await tester.pumpWidget(app(const FormulaReferencePage()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('formula-reference-readonly')), findsOneWidget);
    expect(find.byWidgetPredicate(_isEditableOrActionControl), findsNothing);
    expect(find.byType(EditableText), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Slider), findsNothing);
  });

  test('formula reference is wired only from Profile & settings, not Home', () {
    final settings = File(
      'lib/features/profile/profile_settings_page.dart',
    ).readAsStringSync();
    expect(settings, contains('FormulaReferencePage'));
    expect(settings, contains('open-formula-reference'));
    final home = File('lib/app/home_page.dart').readAsStringSync();
    expect(home, isNot(contains('FormulaReferencePage')));
    expect(home, isNot(contains('open-formula-reference')));
    final shell = File('lib/app/app_shell.dart').readAsStringSync();
    expect(shell, isNot(contains('FormulaReferencePage')));
    expect(shell, isNot(contains('open-formula-reference')));
  });
}

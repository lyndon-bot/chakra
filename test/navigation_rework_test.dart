import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/app_navigation.dart';
import 'package:zen_monkey/app/quick_log_sheet.dart';
import 'package:zen_monkey/theme/zen_segmented_tabs.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

Widget _surface(
  Widget child, {
  bool reduceMotion = true,
  double textScale = 1,
  Size size = const Size(390, 844),
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildZenTheme(),
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        backgroundColor: ZenColors.paper,
        body: Center(
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    ),
  );
}

class _QuickLogHarness extends StatefulWidget {
  const _QuickLogHarness();

  @override
  State<_QuickLogHarness> createState() => _QuickLogHarnessState();
}

class _QuickLogHarnessState extends State<_QuickLogHarness> {
  QuickLogAction? _result;
  bool _opened = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('result: ${_result?.name ?? 'none'}'),
            FilledButton(
              key: const Key('open-quick-log'),
              onPressed: () async {
                final result = await showQuickLogSheet(context);
                if (!mounted) return;
                setState(() {
                  _result = result;
                  _opened = true;
                });
              },
              child: const Text('Open quick log'),
            ),
            if (_opened) const Text('closed'),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('dock exposes four labelled destinations and reports taps', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _surface(
        ZenDock(
          destinations: zenDockDestinations,
          selectedIndex: 1,
          onSelected: (index) => selected = index,
        ),
      ),
    );

    expect(find.byKey(const Key('zen-dock-indicator')), findsOneWidget);
    for (final destination in zenDockDestinations) {
      expect(find.text(destination.label), findsOneWidget);
      expect(
        find.byKey(ValueKey<String>('zen-dock-${destination.id}')),
        findsOneWidget,
      );
    }
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Training'))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('zen-dock-wellbeing')));
    expect(selected, 3);
  });

  testWidgets('dock fades its selection pill when Profile is active', (
    tester,
  ) async {
    await tester.pumpWidget(
      _surface(
        ZenDock(
          destinations: zenDockDestinations,
          selectedIndex: -1,
          onSelected: (_) {},
        ),
      ),
    );
    final indicator = tester.widget<AnimatedOpacity>(
      find.byKey(const Key('zen-dock-indicator')),
    );
    expect(indicator.opacity, 0);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Wellbeing'), findsOneWidget);
  });

  testWidgets('top bar profile avatar opens Profile and exposes selection', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _surface(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZenTopBar(
              profileName: 'River',
              profileSelected: false,
              onProfileTap: () => taps++,
            ),
            const SizedBox(height: 8),
            ZenTopBar(
              profileName: 'River',
              profileSelected: true,
              onProfileTap: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('Zen Monkey'), findsNWidgets(2));
    expect(find.text('R'), findsNWidgets(2));
    expect(find.byKey(const Key('app-profile-avatar')), findsNWidgets(2));
    expect(find.byTooltip('Profile'), findsNWidgets(2));
    final profileSemantics = find
        .bySemanticsLabel('Profile')
        .evaluate()
        .toList();
    expect(profileSemantics, hasLength(2));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Profile').last)
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    await tester.tap(find.byKey(const Key('app-profile-avatar')).first);
    expect(taps, 1);
  });

  testWidgets('quick-log bubble is a separate action and handles presses', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _surface(ZenQuickLogButton(onPressed: () => taps++)),
    );

    expect(find.byKey(const Key('zen-quick-log')), findsOneWidget);
    expect(find.byTooltip('Quick log'), findsOneWidget);
    expect(find.bySemanticsLabel('Quick log'), findsOneWidget);
    await tester.tap(find.byKey(const Key('zen-quick-log')));
    expect(taps, 1);
  });

  testWidgets(
    'quick-log sheet returns the chosen action and can be dismissed',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: _QuickLogHarness(),
        ),
      );

      await tester.tap(find.byKey(const Key('open-quick-log')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quick-log-sheet')), findsOneWidget);
      expect(find.byKey(const Key('quick-log-workout')), findsOneWidget);
      expect(find.byKey(const Key('quick-log-meal')), findsOneWidget);
      expect(find.byKey(const Key('quick-log-water')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quick-log-water')));
      await tester.pumpAndSettle();
      expect(find.text('result: water'), findsOneWidget);
      expect(find.byKey(const Key('quick-log-sheet')), findsNothing);

      await tester.tap(find.byKey(const Key('open-quick-log')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick-log-close')));
      await tester.pumpAndSettle();
      expect(find.text('result: none'), findsOneWidget);
    },
  );

  testWidgets('segmented tabs select and expose selected semantics', (
    tester,
  ) async {
    var selected = 'plans';
    await tester.pumpWidget(
      _surface(
        StatefulBuilder(
          builder: (context, setState) => ZenSegmentedTabs<String>(
            options: const [
              ZenSegmentOption(
                value: 'plans',
                label: 'Plans',
                icon: Icons.checklist_outlined,
              ),
              ZenSegmentOption(
                value: 'library',
                label: 'Library',
                icon: Icons.menu_book_outlined,
              ),
              ZenSegmentOption(value: 'log', label: 'Log', icon: Icons.history),
            ],
            selected: selected,
            onChanged: (value) => setState(() => selected = value),
          ),
        ),
      ),
    );

    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Plans'))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    await tester.tap(find.text('Library'));
    await tester.pump();
    expect(selected, 'library');
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Library'))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
  });

  testWidgets('navigation chrome survives 200 percent text on a small phone', (
    tester,
  ) async {
    await tester.pumpWidget(
      _surface(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZenTopBar(
              profileName: 'River',
              profileSelected: false,
              onProfileTap: () {},
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ZenDock(
                    destinations: zenDockDestinations,
                    selectedIndex: 3,
                    onSelected: (_) {},
                  ),
                ),
                const SizedBox(width: 10),
                ZenQuickLogButton(onPressed: _noop),
              ],
            ),
          ],
        ),
        textScale: 2,
        size: const Size(320, 640),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}

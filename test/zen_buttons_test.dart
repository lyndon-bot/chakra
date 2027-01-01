import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/theme/zen_buttons.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

Widget _wrap(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    theme: buildZenTheme(),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(800, 800),
        disableAnimations: reduceMotion,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

double _scale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.byKey(zenButtonPressScaleKey),
  );
  // Transform.scale keeps the z-axis scale at 1, so read the x-axis scale.
  return transform.transform.entry(0, 0);
}

void main() {
  testWidgets('wrappers preserve inner Material buttons, keys, and callbacks', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      _wrap(
        SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZenFilledButton(
                key: const Key('f'),
                onPressed: () => taps.add('f'),
                child: const Text('Filled'),
              ),
              ZenFilledButton.icon(
                key: const Key('fi'),
                onPressed: () => taps.add('fi'),
                icon: const Icon(Icons.add),
                label: const Text('Filled icon'),
              ),
              ZenFilledButton.tonal(
                key: const Key('ft'),
                onPressed: () => taps.add('ft'),
                child: const Text('Tonal'),
              ),
              ZenFilledButton.tonalIcon(
                key: const Key('fti'),
                onPressed: () => taps.add('fti'),
                icon: const Icon(Icons.add),
                label: const Text('Tonal icon'),
              ),
              ZenOutlinedButton(
                key: const Key('o'),
                onPressed: () => taps.add('o'),
                child: const Text('Outlined'),
              ),
              ZenOutlinedButton.icon(
                key: const Key('oi'),
                onPressed: () => taps.add('oi'),
                icon: const Icon(Icons.add),
                label: const Text('Outlined icon'),
              ),
              ZenTextButton(
                key: const Key('t'),
                onPressed: () => taps.add('t'),
                child: const Text('Text'),
              ),
              ZenTextButton.icon(
                key: const Key('ti'),
                onPressed: () => taps.add('ti'),
                icon: const Icon(Icons.add),
                label: const Text('Text icon'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('f')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('f'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('fi'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('ft'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('fti'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('o'))), isA<OutlinedButton>());
    expect(tester.widget(find.byKey(const Key('oi'))), isA<OutlinedButton>());
    expect(tester.widget(find.byKey(const Key('t'))), isA<TextButton>());
    expect(tester.widget(find.byKey(const Key('ti'))), isA<TextButton>());
    // The standard Material ripple widget remains inside the real button.
    expect(
      find.descendant(
        of: find.byKey(const Key('f')),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );

    for (final key in ['f', 'fi', 'ft', 'fti', 'o', 'oi', 't', 'ti']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pump();
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }
    expect(taps, ['f', 'fi', 'ft', 'fti', 'o', 'oi', 't', 'ti']);
    await tester.pumpAndSettle();
  });

  testWidgets('press and release follow 100 ms easeIn / 150 ms easeOut scale', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        ZenFilledButton(
          key: const Key('go'),
          onPressed: () => taps++,
          child: const Text('Go'),
        ),
      ),
    );
    expect(_scale(tester), 1.0);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('go'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    final pressing = _scale(tester);
    expect(pressing, greaterThan(0.97));
    expect(pressing, lessThan(1.0));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(_scale(tester), closeTo(0.97, 0.0001));

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    await tester.pump();
    final releasing = _scale(tester);
    expect(releasing, greaterThan(0.97));
    expect(releasing, lessThan(1.0));
    await tester.pump(const Duration(milliseconds: 75));
    await tester.pump();
    expect(_scale(tester), closeTo(1.0, 0.0001));
    expect(taps, 1);
  });

  testWidgets('wrappers preserve button semantics and labels', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZenFilledButton(
                key: const Key('sem-filled'),
                onPressed: () {},
                child: const Text('Filled label'),
              ),
              ZenOutlinedButton(
                key: const Key('sem-outlined'),
                onPressed: () {},
                child: const Text('Outlined label'),
              ),
              ZenTextButton(
                key: const Key('sem-text'),
                onPressed: () {},
                child: const Text('Text label'),
              ),
            ],
          ),
        ),
      );
      for (final (key, label) in [
        ('sem-filled', 'Filled label'),
        ('sem-outlined', 'Outlined label'),
        ('sem-text', 'Text label'),
      ]) {
        final node = tester.getSemantics(find.byKey(Key(key)));
        expect(node.label, contains(label));
        expect(
          node.getSemanticsData().flagsCollection.isButton,
          isTrue,
          reason: label,
        );
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('reduced motion keeps the button static while still tapping', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        ZenOutlinedButton(
          key: const Key('go'),
          onPressed: () => taps++,
          child: const Text('Go'),
        ),
        reduceMotion: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('go'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), 1.0);
    await gesture.up();
    await tester.pump();
    expect(_scale(tester), 1.0);
    expect(taps, 1);
  });

  testWidgets('disabled buttons never animate', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ZenFilledButton(
          key: Key('disabled'),
          onPressed: null,
          child: Text('Disabled'),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('disabled'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), 1.0);
    await gesture.up();
    await tester.pump();
    expect(_scale(tester), 1.0);
  });
}

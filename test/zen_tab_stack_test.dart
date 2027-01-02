import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/zen_tab_stack.dart';

class _TabPage extends StatefulWidget {
  const _TabPage({super.key, required this.label});

  final String label;

  @override
  State<_TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<_TabPage> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.label),
            Text('state: $count'),
            TextButton(
              key: ValueKey('increment-${widget.label}'),
              onPressed: () => setState(() => count++),
              child: const Text('Increment'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StackHarness extends StatefulWidget {
  const _StackHarness({
    required this.builders,
    this.reduceMotion = false,
    this.showTabWipe = false,
  });

  final List<WidgetBuilder> builders;
  final bool reduceMotion;
  final bool showTabWipe;

  @override
  State<_StackHarness> createState() => _StackHarnessState();
}

class _StackHarnessState extends State<_StackHarness> {
  int index = 0;

  void select(int value) => setState(() => index = value);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: widget.reduceMotion),
        child: Scaffold(
          body: ZenTabStack(
            index: index,
            builders: widget.builders,
            showTabWipe: widget.showTabWipe,
          ),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('builds tabs lazily and preserves their state once visited', (
    tester,
  ) async {
    final called = [false, false, false];
    final builders = <WidgetBuilder>[
      (_) {
        called[0] = true;
        return const _TabPage(key: ValueKey('tab-zero'), label: 'Zero');
      },
      (_) {
        called[1] = true;
        return const _TabPage(key: ValueKey('tab-one'), label: 'One');
      },
      (_) {
        called[2] = true;
        return const _TabPage(key: ValueKey('tab-two'), label: 'Two');
      },
    ];
    await tester.pumpWidget(_StackHarness(builders: builders));

    expect(called, [true, false, false]);
    expect(find.byKey(const ValueKey('tab-one')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('increment-Zero')));
    await tester.pump();
    expect(find.text('state: 1'), findsOneWidget);

    final state = tester.state<_StackHarnessState>(find.byType(_StackHarness));
    state.select(1);
    await tester.pump();
    expect(called, [true, true, false]);
    expect(find.byKey(const ValueKey('tab-one')), findsOneWidget);
    // The outgoing page stays onstage for the crossfade, then goes offstage.
    expect(find.byKey(const ValueKey('tab-zero')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const ValueKey('tab-zero')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tab-zero')), findsNothing);
    expect(
      find.byKey(const ValueKey('tab-zero'), skipOffstage: false),
      findsOneWidget,
    );

    state.select(0);
    await tester.pumpAndSettle();
    expect(find.text('state: 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('tab-two')), findsNothing);
    expect(called[2], isFalse);
  });

  testWidgets('reduced motion switches tabs without a transition', (
    tester,
  ) async {
    final builders = <WidgetBuilder>[
      (_) => const _TabPage(key: ValueKey('tab-zero'), label: 'Zero'),
      (_) => const _TabPage(key: ValueKey('tab-one'), label: 'One'),
    ];
    await tester.pumpWidget(
      _StackHarness(builders: builders, reduceMotion: true, showTabWipe: true),
    );
    final state = tester.state<_StackHarnessState>(find.byType(_StackHarness));
    state.select(1);
    await tester.pump();
    expect(find.byKey(const ValueKey('tab-one')), findsOneWidget);
    expect(find.byKey(const ValueKey('tab-zero')), findsNothing);
    expect(
      find.byKey(const ValueKey('tab-zero'), skipOffstage: false),
      findsOneWidget,
    );
  });
}

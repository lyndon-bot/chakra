import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/main.dart';

void main() {
  testWidgets('Zen Monkey scaffold renders', (tester) async {
    await tester.pumpWidget(const ZenMonkeyApp());

    expect(find.text('Zen Monkey'), findsOneWidget);
    expect(find.text('Zen Monkey Wellness Simulator'), findsOneWidget);
  });
}

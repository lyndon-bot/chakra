import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scrolls the lazy Home view until [key] is mounted and visible.
///
/// Pass [up] when moving back toward an earlier section. Sections are mounted
/// only as they approach the viewport, so tests that inspect them must scroll
/// instead of assuming the old eager tree.
Future<void> scrollHomeTo(
  WidgetTester tester,
  Key key, {
  bool up = false,
}) async {
  final home = find.byKey(const Key('home-dashboard'));
  expect(home, findsOneWidget);
  final scrollable = find
      .descendant(of: home, matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(
    find.byKey(key),
    up ? -280 : 280,
    scrollable: scrollable,
    maxScrolls: 40,
  );
  // Lazy sections start local database reads when they first mount. Give
  // those real async reads a short turn, then settle their reveal animations.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

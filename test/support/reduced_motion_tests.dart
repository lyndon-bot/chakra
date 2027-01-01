import 'package:flutter_test/flutter_test.dart';

/// Full-shell tests pump the Home avatar, whose F-036 idle loop runs for the
/// lifetime of the app. Keep those tests deterministic with the same reduced-
/// motion path a user can enable; dedicated motion tests set their own
/// `MediaQuery` instead.
void useReducedMotionInTests() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

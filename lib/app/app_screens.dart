/// Allowlisted local screen IDs for D-24 usage context (F-012 shell).
///
/// Only screens the app actually records are listed. New screens must be added
/// to this registry explicitly; free-text screen IDs are never accepted.
final class AppScreens {
  const AppScreens._();

  /// Home tab.
  static const String home = 'home';

  /// Training tab (P2.1 workout module).
  static const String training = 'training';

  /// Nutrition tab (P2.2 meal module).
  static const String nutrition = 'nutrition';

  /// Wellbeing tab (P2.3 sleep and hydration module).
  static const String wellbeing = 'wellbeing';

  /// Profile tab.
  static const String profile = 'profile';

  /// The complete P2.0 shell screen allowlist.
  static const Set<String> allowed = {
    home,
    training,
    nutrition,
    wellbeing,
    profile,
  };
}

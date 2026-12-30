/// Localized-text read contract with explicit EN/ES fallback.
library;

/// Default fallback locale for v1.0 (D-28).
const String kDefaultLocale = 'en';

/// Resolved display text without a localization key (for example quote text).
final class LocalizedString {
  /// Creates resolved text with its effective locale.
  const LocalizedString({
    required this.text,
    required this.locale,
    required this.usedFallback,
  });

  /// Resolved text.
  final String text;

  /// Locale that supplied [text] (not necessarily the requested locale).
  final String locale;

  /// True when the requested locale was unavailable and the fallback was used.
  ///
  /// The UI must mark content shown in a fallback language (D-28).
  final bool usedFallback;
}

/// Resolved text for a stable localization key.
final class LocalizedValue {
  /// Creates a keyed localized value.
  const LocalizedValue({
    required this.key,
    required this.text,
    required this.locale,
    required this.usedFallback,
  });

  /// Stable localization key from the schema contract.
  final String key;

  /// Resolved text.
  final String text;

  /// Locale that supplied [text].
  final String locale;

  /// True when the requested locale was unavailable and the fallback was used.
  final bool usedFallback;
}

/// Resolves localized text under the accepted review and fallback rules.
///
/// Reads only `localized_text` rows in [ReviewState.reviewed] or
/// [ReviewState.approved] state. The resolution order is the requested locale
/// followed by [kDefaultLocale] (`en`); missing content returns `null` and is
/// never fabricated. Callers must surface [LocalizedValue.usedFallback] so the
/// UI can mark English fallback content.
abstract interface class LocalizationRepository {
  /// Resolves [key] for [locale], falling back to [fallbackLocale].
  Future<LocalizedValue?> resolve(
    String key, {
    required String locale,
    String fallbackLocale = kDefaultLocale,
  });

  /// Resolves every key that has displayable text; missing keys are omitted.
  Future<Map<String, LocalizedValue>> resolveAll(
    Iterable<String> keys, {
    required String locale,
    String fallbackLocale = kDefaultLocale,
  });

  /// Returns keys with no displayable text in the requested or fallback locale.
  Future<List<String>> findMissingKeys(
    Iterable<String> keys, {
    required String locale,
    String fallbackLocale = kDefaultLocale,
  });
}

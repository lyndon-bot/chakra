/// Shared locale resolution and search normalization for approved content.
library;

import 'localization_repository.dart';

/// Resolves approved localized labels with explicit EN fallback markers.
final class LocalizedLabels {
  const LocalizedLabels._();

  /// Resolves [labels] for [locale], falling back to [fallbackLocale] (`en`).
  ///
  /// The requested locale is matched by exact language-region token first and
  /// then by its primary language subtag (for example `es-MX` → `es`). If that
  /// text is absent, [fallbackLocale] is used and [LocalizedValue.usedFallback]
  /// is true. Missing text in both returns null; nothing is fabricated.
  static LocalizedValue? resolve({
    required String key,
    required Map<String, String> labels,
    required String locale,
    String fallbackLocale = kDefaultLocale,
  }) {
    if (labels.isEmpty) return null;
    final requested = locale.trim().toLowerCase();
    final language = _languageSubtag(requested);
    final fallbackLanguage = _languageSubtag(
      fallbackLocale.trim().toLowerCase(),
    );

    final exact = _nonEmpty(labels[requested]);
    if (exact != null) {
      return LocalizedValue(
        key: key,
        text: exact,
        locale: requested,
        usedFallback: false,
      );
    }
    final byLanguage = _nonEmpty(labels[language]);
    if (byLanguage != null) {
      return LocalizedValue(
        key: key,
        text: byLanguage,
        locale: language,
        usedFallback: false,
      );
    }
    final fallback = _nonEmpty(labels[fallbackLanguage]);
    if (fallback != null) {
      return LocalizedValue(
        key: key,
        text: fallback,
        locale: fallbackLanguage,
        usedFallback: true,
      );
    }
    return null;
  }

  /// Lower-cases, strips common diacritics, and collapses whitespace for local
  /// search. This is a display/search helper only, never an ID normalizer.
  static String normalizeSearch(String value) {
    final buffer = StringBuffer();
    for (final rune in value.toLowerCase().runes) {
      final character = String.fromCharCode(rune);
      buffer.write(_foldDiacritic[character] ?? character);
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Normalizes an alias or phrase for local alias search/matching.
  ///
  /// Lower-cases, strips common diacritics, replaces non-alphanumeric
  /// separators with single spaces, and collapses whitespace. This mirrors the
  /// accepted `wiki_terms.json` alias normalization and is display/search only.
  static String normalizeSearchPhrase(String value) {
    final folded = normalizeSearch(value);
    final buffer = StringBuffer();
    var pendingSpace = false;
    for (final rune in folded.runes) {
      final character = String.fromCharCode(rune);
      final isToken = RegExp(r'[a-z0-9]').hasMatch(character);
      if (isToken) {
        if (pendingSpace && buffer.isNotEmpty) buffer.write(' ');
        pendingSpace = false;
        buffer.write(character);
      } else {
        pendingSpace = true;
      }
    }
    return buffer.toString().trim();
  }

  static String _languageSubtag(String locale) {
    final separator = locale.indexOf(RegExp(r'[-_]'));
    return separator < 0 ? locale : locale.substring(0, separator);
  }

  static String? _nonEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static const Map<String, String> _foldDiacritic = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
}

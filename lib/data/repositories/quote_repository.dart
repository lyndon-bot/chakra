/// Zen Awakening quote read/unlock-state contract.
///
/// Quotes are localized P1.8 content with EN/ES text and commentary and an
/// explicit fallback marker. Unlock spending is coordinated by the application
/// service with [EconomyRepository]; this repository only stores and exposes
/// the unlock state/cost and never awards or spends coins itself.
library;

import 'localization_repository.dart';

/// A localized quote card.
final class QuoteCard {
  /// Creates a quote card.
  const QuoteCard({
    required this.id,
    required this.source,
    required this.attribution,
    required this.tradition,
    required this.originalText,
    required this.originalLanguage,
    required this.text,
    required this.commentary,
    required this.license,
    required this.provenanceUrl,
    required this.translationStatus,
    required this.themes,
    required this.unlocked,
    required this.unlockCost,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable quote ID.
  final String id;

  /// Source/work attribution.
  final String source;

  /// Optional author/attribution detail.
  final String? attribution;

  /// Optional tradition/tone grouping.
  final String? tradition;

  /// Optional original-language excerpt.
  final String? originalText;

  /// Optional original language.
  final String? originalLanguage;

  /// Localized quote text with EN fallback marker.
  final LocalizedString text;

  /// Localized commentary with EN fallback marker.
  final LocalizedString commentary;

  /// License/attribution text.
  final String license;

  /// Optional provenance URL for explicit browser hand-off.
  final String? provenanceUrl;

  /// Optional translation-status note.
  final String? translationStatus;

  /// Themes parsed from the schema's themes JSON.
  final List<String> themes;

  /// Whether the quote is unlocked.
  final bool unlocked;

  /// Unlock cost in Zen Coins.
  final int unlockCost;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Quote repository (aggregate root: `quotes`).
///
/// Reads are localized with requested locale → `en` fallback and only expose
/// displayable quotes. P1.8's JSON carries extra provenance fields (author/work/
/// locator/source edition/tone note) beyond schema v1; P2.6 must map them or add
/// a migration before seeding. `setQuoteUnlocked` changes state only; any
/// unlock spend must be an append-only ledger entry coordinated by the
/// application service.
abstract interface class QuoteRepository {
  /// Watches quotes for [locale], optionally only unlocked ones.
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  });

  /// Reads one quote card.
  Future<QuoteCard?> readQuote(String quoteId, {required String locale});

  /// Sets the stored unlock state of a quote.
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked);
}

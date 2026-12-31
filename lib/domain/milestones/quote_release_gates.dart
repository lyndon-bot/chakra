/// P1.8 quote release gates and local card notice copy.
///
/// D-49 accepted the 62-quote library for v1.0, but release credits, legal
/// review (including Perseus CC BY-SA/authorization terms), and Spanish
/// localization review remain open gates. A local quote card must keep the
/// recorded attribution/license visible and must not claim final legal or
/// Spanish approval while those gates are open.
library;

/// Release-gate state for the accepted P1.8 quote library.
final class QuoteReleaseGates {
  /// Creates a gate snapshot.
  const QuoteReleaseGates({
    required this.legalReviewPending,
    required this.releaseCreditsPending,
    required this.spanishLocalizationPending,
  });

  /// Whether commercial-use/legal review remains open.
  final bool legalReviewPending;

  /// Whether release-credit attribution remains to be published in-app.
  final bool releaseCreditsPending;

  /// Whether Spanish localization review remains open.
  final bool spanishLocalizationPending;

  /// Whether any P1.8 release gate is still open.
  bool get hasOpenGates =>
      legalReviewPending || releaseCreditsPending || spanishLocalizationPending;
}

/// Current P1.8 gate state (open at P2.6; see docs/QUOTES.md and docs/PLAN.md
/// D-49). Update only with an accepted review record.
const QuoteReleaseGates kP18QuoteReleaseGates = QuoteReleaseGates(
  legalReviewPending: true,
  releaseCreditsPending: true,
  spanishLocalizationPending: true,
);

/// Source families requiring release credits (P1.8 accepted provenance).
const List<String> kQuoteRequiredCreditSources = [
  'SuttaCentral',
  'Chinese Wikisource',
  'Perseus Digital Library',
  'The Latin Library',
];

/// Short attribution/credit line surfaced on local quote cards.
const String kQuoteRequiredAttributionLine =
    'Source attribution: SuttaCentral · Chinese Wikisource · Perseus Digital '
    'Library · The Latin Library. Keep attribution with any excerpt.';

/// Builds the local gate notice shown on a quote card.
///
/// The notice names the open P1.8 gates and explicitly avoids claiming final
/// legal or Spanish approval. When Spanish content is being shown (or is
/// pending review), the Spanish localization gate is called out.
String quoteGateNotice({
  QuoteReleaseGates gates = kP18QuoteReleaseGates,
  bool showingSpanish = false,
}) {
  if (!gates.hasOpenGates) {
    return 'P1.8 release gates are recorded as closed. Attribution and license '
        'remain shown with this card.';
  }
  final pending = <String>[];
  if (gates.legalReviewPending) pending.add('legal review');
  if (gates.releaseCreditsPending) pending.add('release credits');
  if (gates.spanishLocalizationPending) {
    pending.add('Spanish localization review');
  }
  final spanishNote = showingSpanish && gates.spanishLocalizationPending
      ? ' The Spanish rendering and commentary are original project copy '
            'pending that localization review.'
      : '';
  return 'P1.8 gates still open: ${pending.join(', ')}. Attribution and license '
      'are recorded with this card; no final legal or Spanish approval is '
      'claimed.$spanishNote';
}

/// Notice for content shown through the EN fallback.
String quoteFallbackNotice({required String requestedLocale}) =>
    'Requested language ($requestedLocale) is unavailable for this field; '
    'showing English fallback.';

import 'package:flutter/material.dart';

import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/quote_release_gates.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';

/// Production Zen Awakening quote card (F-006 / P2.6).
///
/// Renders the localized quote text and commentary resolved by
/// [QuoteRepository], marks English fallback where used, preserves the
/// original-language/source-edition/license/attribution provenance, and shows
/// the open P1.8 legal/credit/Spanish gate notice without claiming final
/// approval. It is read-only and makes no network or browser request.
class QuoteCardView extends StatelessWidget {
  /// Creates a quote card.
  const QuoteCardView({
    super.key,
    required this.quote,
    this.requestedLocale = 'en',
  });

  /// Localized quote read model.
  final QuoteCard quote;

  /// Locale requested by the caller; used for fallback and gate copy.
  final String requestedLocale;

  static const String _serif = 'serif';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showingSpanish =
        _languageOf(requestedLocale) == 'es' ||
        quote.text.locale == 'es' ||
        quote.commentary.locale == 'es';
    final hasFallback =
        quote.text.usedFallback || quote.commentary.usedFallback;

    return Semantics(
      container: true,
      label: 'Zen Awakening quote card ${quote.id}',
      child: ZenCard(
        key: ValueKey<String>('quote-${quote.id}-card'),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const _Tag(label: 'ZEN AWAKENING', emphasized: true),
                if (quote.tradition != null &&
                    quote.tradition!.trim().isNotEmpty)
                  _Tag(label: quote.tradition!),
                if (quote.originalLanguage != null &&
                    quote.originalLanguage!.trim().isNotEmpty)
                  _Tag(label: quote.originalLanguage!),
                _Tag(label: quote.id),
              ],
            ),
            const SizedBox(height: 12),
            if (quote.attribution != null &&
                quote.attribution!.trim().isNotEmpty)
              Text(
                quote.attribution!,
                key: ValueKey<String>('quote-${quote.id}-attribution'),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
            if (quote.source.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                quote.source,
                key: ValueKey<String>('quote-${quote.id}-source'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.ink,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Semantics(
              label: 'Quote text',
              child: Text(
                quote.text.text,
                key: ValueKey<String>('quote-${quote.id}-text'),
                style: const TextStyle(
                  fontFamily: _serif,
                  fontSize: 20,
                  height: 1.45,
                  color: ZenColors.ink,
                ),
              ),
            ),
            if (quote.text.usedFallback) ...[
              const SizedBox(height: 6),
              Text(
                quoteFallbackNotice(requestedLocale: requestedLocale),
                key: ValueKey<String>('quote-${quote.id}-text-fallback'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.warning,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 14),
            _FieldLabel(
              'COMMENTARY · ${quote.commentary.locale.toUpperCase()}',
            ),
            const SizedBox(height: 4),
            Text(
              quote.commentary.text,
              key: ValueKey<String>('quote-${quote.id}-commentary'),
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.ink,
                height: 1.45,
              ),
            ),
            if (quote.commentary.usedFallback) ...[
              const SizedBox(height: 6),
              Text(
                quoteFallbackNotice(requestedLocale: requestedLocale),
                key: ValueKey<String>('quote-${quote.id}-commentary-fallback'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.warning,
                  height: 1.35,
                ),
              ),
            ],
            if (quote.originalText != null &&
                quote.originalText!.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              _FieldLabel(
                'ORIGINAL · ${quote.originalLanguage ?? 'SOURCE LANGUAGE'}',
              ),
              const SizedBox(height: 3),
              Text(
                quote.originalText!,
                key: ValueKey<String>('quote-${quote.id}-original'),
                style: textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            if (quote.themes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const _FieldLabel('THEMES'),
              const SizedBox(height: 3),
              Text(
                quote.themes.join(' · '),
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1, color: ZenColors.line),
            const SizedBox(height: 12),
            const _FieldLabel('LICENSE'),
            const SizedBox(height: 3),
            Text(
              quote.license,
              key: ValueKey<String>('quote-${quote.id}-license'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            if (quote.provenanceUrl != null &&
                quote.provenanceUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              const _FieldLabel('PROVENANCE URL (TEXT ONLY · NO NETWORK)'),
              const SizedBox(height: 3),
              SelectableText(
                quote.provenanceUrl!,
                key: ValueKey<String>('quote-${quote.id}-provenance'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.brandDeep,
                  height: 1.4,
                ),
              ),
            ],
            if (quote.translationStatus != null &&
                quote.translationStatus!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              const _FieldLabel('RENDERING STATUS'),
              const SizedBox(height: 3),
              Text(
                quote.translationStatus!,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            if (hasFallback) ...[
              const SizedBox(height: 8),
              Text(
                'English fallback content is labelled above.',
                key: ValueKey<String>('quote-${quote.id}-fallback-summary'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              key: ValueKey<String>('quote-${quote.id}-gate-note'),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: ZenColors.surfaceWarm,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ZenColors.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: ZenColors.brand,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kQuoteRequiredAttributionLine,
                          key: ValueKey<String>(
                            'quote-${quote.id}-attribution-credit',
                          ),
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: ZenColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          quoteGateNotice(showingSpanish: showingSpanish),
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: ZenColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _languageOf(String locale) {
    final normalized = locale.trim().toLowerCase().replaceAll('_', '-');
    if (normalized.isEmpty) return '';
    return normalized.split('-').first;
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: ZenColors.brand,
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.emphasized = false});

  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: emphasized ? ZenColors.surfaceWarm : ZenColors.paper,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: emphasized ? ZenColors.brandDeep : ZenColors.ink,
        ),
      ),
    );
  }
}

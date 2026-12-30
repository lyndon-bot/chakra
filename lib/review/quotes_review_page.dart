import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/zen_tokens.dart';

const _serif = 'serif';

const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);

const _display = TextStyle(
  fontSize: 29,
  height: 1.08,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.4,
  color: ZenColors.ink,
);

const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);
const _bodySmall = TextStyle(fontSize: 12, height: 1.4, color: ZenColors.muted);

const _quotesAsset = 'assets/data/quotes.json';

enum _QuoteLanguage { english, spanish }

class _QuoteLibrary {
  const _QuoteLibrary({
    required this.prepared,
    required this.reviewState,
    required this.libraryId,
    required this.traditionCounts,
    required this.quotes,
  });

  final String prepared;
  final String reviewState;
  final String libraryId;
  final Map<String, int> traditionCounts;
  final List<_Quote> quotes;

  factory _QuoteLibrary.fromJson(Map<String, dynamic> json) {
    final rawQuotes = json['quotes'];
    if (rawQuotes is! List) {
      throw const FormatException('Quote library has no quotes list.');
    }

    final quotes = rawQuotes
        .map((item) {
          if (item is! Map) {
            throw const FormatException('Quote entry is not a JSON object.');
          }
          return _Quote.fromJson(Map<String, dynamic>.from(item));
        })
        .toList(growable: false);

    final counts = <String, int>{};
    final rawCounts = json['tradition_counts'];
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        final value = entry.value;
        if (value is num) {
          counts['${entry.key}'] = value.toInt();
        }
      }
    }

    return _QuoteLibrary(
      prepared: _asString(json['prepared']),
      reviewState: _asString(json['review_state']),
      libraryId: _asString(json['library_id']),
      traditionCounts: counts,
      quotes: quotes,
    );
  }
}

class _Quote {
  const _Quote({
    required this.id,
    required this.tradition,
    required this.author,
    required this.work,
    required this.locator,
    required this.originalLanguage,
    required this.originalText,
    required this.textEn,
    required this.textEs,
    required this.sourceEdition,
    required this.provenanceUrl,
    required this.license,
    required this.themes,
    required this.commentaryEn,
    required this.commentaryEs,
    required this.toneReview,
    required this.reviewState,
  });

  final String id;
  final String tradition;
  final String author;
  final String work;
  final String locator;
  final String originalLanguage;
  final String originalText;
  final String textEn;
  final String textEs;
  final String sourceEdition;
  final String provenanceUrl;
  final String license;
  final List<String> themes;
  final String commentaryEn;
  final String commentaryEs;
  final String toneReview;
  final String reviewState;

  String textFor(_QuoteLanguage language) =>
      language == _QuoteLanguage.english ? textEn : textEs;

  String commentaryFor(_QuoteLanguage language) =>
      language == _QuoteLanguage.english ? commentaryEn : commentaryEs;

  factory _Quote.fromJson(Map<String, dynamic> json) {
    return _Quote(
      id: _asString(json['id']),
      tradition: _asString(json['tradition']),
      author: _asString(json['author']),
      work: _asString(json['work']),
      locator: _asString(json['locator']),
      originalLanguage: _asString(json['original_language']),
      originalText: _asString(json['original_text']),
      textEn: _asString(json['text_en']),
      textEs: _asString(json['text_es']),
      sourceEdition: _asString(json['source_edition']),
      provenanceUrl: _asString(json['provenance_url']),
      license: _asString(json['license']),
      themes: _asStringList(json['themes']),
      commentaryEn: _asString(json['commentary_en']),
      commentaryEs: _asString(json['commentary_es']),
      toneReview: _asString(json['tone_review']),
      reviewState: _asString(json['review_state']),
    );
  }
}

String _asString(dynamic value) => value is String ? value : '';

List<String> _asStringList(dynamic value) {
  if (value is! List) return const <String>[];
  return value.whereType<String>().toList(growable: false);
}

class QuotesReviewPage extends StatefulWidget {
  const QuotesReviewPage({super.key});

  @override
  State<QuotesReviewPage> createState() => _QuotesReviewPageState();
}

class _QuotesReviewPageState extends State<QuotesReviewPage> {
  late Future<_QuoteLibrary> _libraryFuture;
  _QuoteLanguage _language = _QuoteLanguage.english;

  @override
  void initState() {
    super.initState();
    _libraryFuture = _loadLibrary();
  }

  Future<_QuoteLibrary> _loadLibrary() async {
    final data = await rootBundle.load(_quotesAsset);
    final raw = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Quotes file is not a JSON object.');
    }
    return _QuoteLibrary.fromJson(Map<String, dynamic>.from(decoded));
  }

  void _retry() {
    setState(() {
      _libraryFuture = _loadLibrary();
    });
  }

  void _setLanguage(_QuoteLanguage language) {
    if (language == _language) return;
    setState(() {
      _language = language;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.8 quote library')),
      backgroundColor: ZenColors.paper,
      body: FutureBuilder<_QuoteLibrary>(
        future: _libraryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _LoadingState();
          }
          if (snapshot.hasError) {
            return _ErrorState(onRetry: _retry);
          }
          final library = snapshot.data;
          if (library == null) {
            return _ErrorState(onRetry: _retry);
          }
          return _QuoteLibraryView(
            library: library,
            language: _language,
            onLanguageChanged: _setLanguage,
          );
        },
      ),
    );
  }
}

class _QuoteLibraryView extends StatelessWidget {
  const _QuoteLibraryView({
    required this.library,
    required this.language,
    required this.onLanguageChanged,
  });

  final _QuoteLibrary library;
  final _QuoteLanguage language;
  final ValueChanged<_QuoteLanguage> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final quotes = library.quotes;
    final languageName = language == _QuoteLanguage.english
        ? 'English'
        : 'Spanish';

    return CustomScrollView(
      key: const PageStorageKey<String>('quotes-review-scroll'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PHASE 1 · P1.8 QUOTE LIBRARY REVIEW CANDIDATE',
                  style: _eyebrow,
                ),
                const SizedBox(height: 6),
                const Text(
                  'A quiet library, opened for review',
                  style: _display,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Candidate quotes for Zen Awakening cards, shown with their source editions, licenses, original-language provenance, commentary, and tone notes. Nothing on this page is shipped content or an approval.',
                  style: _body,
                ),
                const SizedBox(height: 14),
                _SummaryCard(library: library),
                const SizedBox(height: 14),
                const _ReviewNote(),
                const SizedBox(height: 22),
                const _SectionTitle('Reading language'),
                const SizedBox(height: 8),
                _LanguageToggle(
                  language: language,
                  onChanged: onLanguageChanged,
                ),
                const SizedBox(height: 8),
                Text(
                  'Showing ${quotes.length} of ${quotes.length} candidate quotes in $languageName.',
                  style: _bodySmall,
                ),
                const SizedBox(height: 22),
                const _SectionTitle('Candidate quotes'),
                const SizedBox(height: 4),
                Text(
                  'All ${quotes.length} entries are in the review candidate state. Each card keeps the original-language text and tone review next to the selected EN/ES rendering.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverList.builder(
            itemCount: quotes.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _QuoteCard(quote: quotes[index], language: language),
              );
            },
          ),
        ),
        SliverToBoxAdapter(child: _LibraryFooter(quoteCount: quotes.length)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.library});

  final _QuoteLibrary library;

  @override
  Widget build(BuildContext context) {
    final breakdown = library.traditionCounts.entries
        .map((entry) => '${entry.key} ${entry.value}')
        .join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('LIBRARY SCOPE', style: _eyebrow),
          const SizedBox(height: 6),
          Text(
            '${library.quotes.length} candidate quotes · ${library.traditionCounts.length} traditions · English + Spanish renderings/comments',
            style: const TextStyle(
              fontFamily: _serif,
              fontSize: 19,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(breakdown, style: _bodySmall),
          ],
          const SizedBox(height: 10),
          Text(
            'Prepared ${library.prepared} · review state ${library.reviewState} · ${library.libraryId}',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: ZenColors.brand),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Review candidate only: this library is not wired into F-006/P2.6 yet, and it is EN/ES on this page (original-language texts are shown for provenance). SuttaCentral, Chinese Wikisource, Perseus Digital Library, and The Latin Library attribution plus a commercial-use legal review remain open points; see docs/QUOTES.md for the recorded source and license caveats. No legal conclusion is drawn here.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: ZenColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.language, required this.onChanged});

  final _QuoteLanguage language;
  final ValueChanged<_QuoteLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LanguageOption(
            key: const ValueKey<String>('quote-language-en'),
            label: 'English',
            selected: language == _QuoteLanguage.english,
            onTap: () => onChanged(_QuoteLanguage.english),
          ),
          const SizedBox(width: 4),
          _LanguageOption(
            key: const ValueKey<String>('quote-language-es'),
            label: 'Spanish',
            selected: language == _QuoteLanguage.spanish,
            onTap: () => onChanged(_QuoteLanguage.spanish),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Show $label quotes and commentary',
      child: Material(
        color: selected ? ZenColors.brand : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? ZenColors.surface : ZenColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: _eyebrow.copyWith(color: ZenColors.ink, letterSpacing: 1.3),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.language});

  final _Quote quote;
  final _QuoteLanguage language;

  @override
  Widget build(BuildContext context) {
    final languageLabel = language == _QuoteLanguage.english ? 'EN' : 'ES';
    final quoteText = quote.textFor(language);
    final commentary = quote.commentaryFor(language);

    return Container(
      key: ValueKey<String>('quote-${quote.id}-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Tag(label: quote.id, emphasized: true),
              if (quote.tradition.isNotEmpty) _Tag(label: quote.tradition),
              if (quote.reviewState.isNotEmpty)
                _Tag(label: quote.reviewState.toUpperCase()),
              if (quote.originalLanguage.isNotEmpty)
                _Tag(label: quote.originalLanguage),
            ],
          ),
          const SizedBox(height: 10),
          if (quote.author.isNotEmpty)
            Text(
              quote.author,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
          if (quote.work.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              quote.work,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: ZenColors.ink,
              ),
            ),
          ],
          if (quote.locator.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(quote.locator, style: _bodySmall),
          ],
          const SizedBox(height: 12),
          Text(
            quoteText,
            key: ValueKey<String>('quote-${quote.id}-text'),
            style: const TextStyle(
              fontFamily: _serif,
              fontSize: 17,
              height: 1.45,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          _FieldLabel('COMMENTARY · $languageLabel'),
          const SizedBox(height: 4),
          Text(
            commentary,
            key: ValueKey<String>('quote-${quote.id}-commentary'),
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: ZenColors.ink,
            ),
          ),
          if (quote.originalText.isNotEmpty) ...[
            const SizedBox(height: 12),
            _FieldLabel('ORIGINAL · ${quote.originalLanguage}'),
            const SizedBox(height: 3),
            Text(
              quote.originalText,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                fontStyle: FontStyle.italic,
                color: ZenColors.muted,
              ),
            ),
          ],
          if (quote.toneReview.isNotEmpty) ...[
            const SizedBox(height: 12),
            const _FieldLabel('TONE REVIEW'),
            const SizedBox(height: 3),
            Text(quote.toneReview, style: _bodySmall),
          ],
          if (quote.themes.isNotEmpty) ...[
            const SizedBox(height: 10),
            const _FieldLabel('THEMES'),
            const SizedBox(height: 3),
            Text(quote.themes.join(' · '), style: _bodySmall),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 10),
          const _FieldLabel('SOURCE EDITION'),
          const SizedBox(height: 3),
          Text(quote.sourceEdition, style: _bodySmall),
          const SizedBox(height: 8),
          const _FieldLabel('LICENSE'),
          const SizedBox(height: 3),
          Text(quote.license, style: _bodySmall),
          if (quote.provenanceUrl.isNotEmpty) ...[
            const SizedBox(height: 8),
            const _FieldLabel('PROVENANCE URL'),
            const SizedBox(height: 3),
            SelectableText(
              quote.provenanceUrl,
              key: ValueKey<String>('quote-${quote.id}-provenance'),
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: ZenColors.brandDeep,
              ),
            ),
          ],
        ],
      ),
    );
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

class _LibraryFooter extends StatelessWidget {
  const _LibraryFooter({required this.quoteCount});

  final int quoteCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Text(
        'P1.8 quote library review candidate · F-006 · not wired into P2.6 · $quoteCount quotes',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 10.5, color: ZenColors.muted),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Loading 62 candidate quotes…', style: _bodySmall),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text(
          'PHASE 1 · P1.8 QUOTE LIBRARY REVIEW CANDIDATE',
          style: _eyebrow,
        ),
        const SizedBox(height: 6),
        const Text('A quiet library, opened for review', style: _display),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ZenColors.surfaceWarm,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ZenColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: ZenColors.error,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'The quote library could not be loaded from assets/data/quotes.json. This is a review-build asset failure, not an empty library.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: ZenColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry loading quotes'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

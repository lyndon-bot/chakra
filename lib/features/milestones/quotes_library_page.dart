/// Browse the accepted local quote library.
///
/// The library is seeded locally from assets/data/quotes.json. This page lets a
/// local reader search and open any quote, switch EN/ES display, and inspect
/// the full source/license/provenance card. It performs no network request.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/quote_release_gates.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_card_shimmer.dart';
import '../../theme/zen_widgets.dart';
import 'quote_card_view.dart';

/// Full-screen quote library route.
class QuotesLibraryPage extends StatelessWidget {
  /// Creates the quote library page.
  const QuotesLibraryPage({
    super.key,
    required this.quoteRepository,
    this.initialLocale = 'en',
  });

  /// Local quote repository.
  final QuoteRepository quoteRepository;

  /// Initial display locale (`en` or `es`).
  final String initialLocale;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quote library'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.menu_book_outlined, color: ZenColors.brand),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _QuotesLibraryBody(
          quoteRepository: quoteRepository,
          initialLocale: initialLocale,
        ),
      ),
    );
  }
}

class _QuotesLibraryBody extends StatefulWidget {
  const _QuotesLibraryBody({
    required this.quoteRepository,
    required this.initialLocale,
  });

  final QuoteRepository quoteRepository;
  final String initialLocale;

  @override
  State<_QuotesLibraryBody> createState() => _QuotesLibraryBodyState();
}

class _QuotesLibraryBodyState extends State<_QuotesLibraryBody> {
  final _search = TextEditingController();
  late String _locale;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _locale = _normalizeLocale(widget.initialLocale);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setLocale(String locale) {
    final normalized = _normalizeLocale(locale);
    if (normalized == _locale) return;
    setState(() => _locale = normalized);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StreamBuilder<List<QuoteCard>>(
      stream: widget.quoteRepository.watchQuotes(locale: _locale),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: ZenInfoCard(
                key: ValueKey('quotes-library-error'),
                icon: Icons.menu_book_outlined,
                title: 'The quote library is unavailable',
                message:
                    'The local quote library could not be read. Your other '
                    'data is unaffected.',
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: ZenCardShimmer(label: 'Loading reflections'),
          );
        }
        final all = snapshot.data!;
        final query = _query.trim().toLowerCase();
        final quotes = query.isEmpty
            ? all
            : all
                  .where((quote) {
                    final haystack = [
                      quote.text.text,
                      quote.attribution ?? '',
                      quote.source,
                      quote.tradition ?? '',
                      quote.themes.join(' '),
                      quote.id,
                    ].join(' ').toLowerCase();
                    return haystack.contains(query);
                  })
                  .toList(growable: false);
        return LayoutBuilder(
          builder: (context, constraints) {
            return ListView(
              key: const ValueKey('quotes-library-list'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${all.length} sourced reflections',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: ZenColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Read slowly. Every quote keeps its source, '
                            'license, and open review notice with it.',
                            style: textTheme.bodySmall?.copyWith(
                              color: ZenColors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SegmentedButton<String>(
                      key: const ValueKey('quotes-library-locale'),
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('EN')),
                        ButtonSegment(value: 'es', label: Text('ES')),
                      ],
                      selected: {_locale},
                      onSelectionChanged: (selection) {
                        if (selection.isEmpty) return;
                        _setLocale(selection.first);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('quotes-library-search'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: 'Search quotes, authors, sources, or themes',
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 10),
                Container(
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
                        child: Text(
                          '$kQuoteRequiredAttributionLine '
                          '${quoteGateNotice(showingSpanish: _locale == 'es')}',
                          style: textTheme.labelSmall?.copyWith(
                            color: ZenColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (all.isEmpty)
                  const ZenInfoCard(
                    key: ValueKey('quotes-library-empty'),
                    icon: Icons.menu_book_outlined,
                    title: 'No reflections yet',
                    message:
                        'The local quote library is empty on this device. '
                        'Restart Zen Monkey with the approved quote asset to '
                        'seed it locally.',
                  )
                else if (quotes.isEmpty)
                  const ZenInfoCard(
                    key: ValueKey('quotes-library-no-results'),
                    icon: Icons.search_off_rounded,
                    title: 'No matching reflections',
                    message: 'Try a shorter search, or clear the search field.',
                  )
                else
                  for (var index = 0; index < quotes.length; index++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ZenReveal(
                        delay: Duration(milliseconds: (index % 4) * 35),
                        child: _QuoteListItem(
                          key: ValueKey(
                            'quote-library-item-${quotes[index].id}',
                          ),
                          quote: quotes[index],
                          onTap: () => _openQuote(quotes[index]),
                        ),
                      ),
                    ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openQuote(QuoteCard quote) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: ZenColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              QuoteCardView(
                key: ValueKey('quote-library-detail-${quote.id}'),
                quote: quote,
                requestedLocale: _locale,
              ),
            ],
          ),
        );
      },
    );
  }

  static String _normalizeLocale(String locale) {
    final normalized = locale.trim().toLowerCase().replaceAll('_', '-');
    return normalized.startsWith('es') ? 'es' : 'en';
  }
}

class _QuoteListItem extends StatelessWidget {
  const _QuoteListItem({super.key, required this.quote, required this.onTap});

  final QuoteCard quote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quote.attribution == null ||
                                quote.attribution!.trim().isEmpty
                            ? quote.source
                            : quote.attribution!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: ZenColors.brandDeep,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      quote.id,
                      style: textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: ZenColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  quote.text.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 17,
                    height: 1.4,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quote.source,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                    ),
                    if (quote.tradition != null &&
                        quote.tradition!.trim().isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        quote.tradition!,
                        style: textTheme.labelSmall?.copyWith(
                          color: ZenColors.brandDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

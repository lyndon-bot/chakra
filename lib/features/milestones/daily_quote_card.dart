/// Daily reflection card backed by the accepted local quote library.
///
/// Selection is deterministic from the local calendar date, but the user can
/// step through neighbouring quotes and open the full library. Attribution,
/// license, and the open P1.8 gate notice remain visible; no network or
/// link-preview request is made.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/quote_day_index.dart';
import '../../domain/milestones/quote_release_gates.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Home dashboard daily reflection card.
class DailyQuoteCard extends StatefulWidget {
  /// Creates the daily reflection card.
  const DailyQuoteCard({
    super.key,
    required this.quoteRepository,
    required this.localDayService,
    this.locale = 'en',
    this.onBrowseAll,
  });

  /// Local quote repository over the seeded accepted library.
  final QuoteRepository quoteRepository;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Requested locale (`en` or `es`).
  final String locale;

  /// Opens the full quote library when provided.
  final VoidCallback? onBrowseAll;

  @override
  State<DailyQuoteCard> createState() => _DailyQuoteCardState();
}

class _DailyQuoteCardState extends State<DailyQuoteCard> {
  int _offset = 0;
  bool _showCommentary = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = widget.localDayService.nowUtc();
    final today = widget.localDayService.localDateAt(now);
    final dayIndex = localCalendarDayIndex(
      DateTime(today.year, today.month, today.day),
    );
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZenSectionTitle(
          'Daily reflection',
          trailing: widget.onBrowseAll == null
              ? null
              : ZenTextButton.icon(
                  key: const ValueKey('daily-quote-browse'),
                  onPressed: widget.onBrowseAll,
                  icon: const Icon(Icons.library_books_outlined, size: 17),
                  label: const Text('Browse all'),
                ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<QuoteCard>>(
          stream: widget.quoteRepository.watchQuotes(locale: widget.locale),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const ZenInfoCard(
                key: ValueKey('daily-quote-error'),
                icon: Icons.menu_book_outlined,
                title: 'The quote library is unavailable',
                message:
                    'The local quote library could not be read. Your other '
                    'data is unaffected.',
              );
            }
            if (!snapshot.hasData) {
              return ZenCard(
                key: const ValueKey('daily-quote-loading'),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Loading a reflection…',
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              );
            }
            final quotes = snapshot.data!;
            if (quotes.isEmpty) {
              return const ZenInfoCard(
                key: ValueKey('daily-quote-empty'),
                icon: Icons.menu_book_outlined,
                title: 'No reflections yet',
                message:
                    'The local quote library is empty on this device. '
                    'Start Zen Monkey once with the approved quote asset to '
                    'seed it locally.',
              );
            }
            final index = dailyQuoteIndexForDay(
              dayIndex: dayIndex + _offset,
              quoteCount: quotes.length,
            );
            final quote = quotes[index];
            return AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.035),
                      end: Offset.zero,
                    ).animate(curved),
                    child: child,
                  ),
                );
              },
              child: _DailyQuoteBody(
                key: ValueKey('daily-quote-${quote.id}'),
                quote: quote,
                requestedLocale: widget.locale,
                showCommentary: _showCommentary,
                onToggleCommentary: () =>
                    setState(() => _showCommentary = !_showCommentary),
                onNext: () => setState(() => _offset++),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DailyQuoteBody extends StatelessWidget {
  const _DailyQuoteBody({
    super.key,
    required this.quote,
    required this.requestedLocale,
    required this.showCommentary,
    required this.onToggleCommentary,
    required this.onNext,
  });

  final QuoteCard quote;
  final String requestedLocale;
  final bool showCommentary;
  final VoidCallback onToggleCommentary;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showingSpanish = requestedLocale == 'es';
    return Semantics(
      container: true,
      label: 'Daily reflection ${quote.id}',
      child: DecoratedBox(
        key: const ValueKey('daily-quote-card'),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFBF3E4), Color(0xFFFFFCF7)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: ZenColors.line.withValues(alpha: 0.8)),
          boxShadow: const [
            BoxShadow(
              color: ZenColors.shadow,
              blurRadius: 28,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -16,
              right: 10,
              child: ExcludeSemantics(
                child: Text(
                  '“',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 128,
                    height: 1,
                    color: ZenColors.gold.withValues(alpha: 0.15),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ExcludeSemantics(
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: ZenColors.gold,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          quote.tradition == null ||
                                  quote.tradition!.trim().isEmpty
                              ? 'TODAY’S REFLECTION'
                              : 'TODAY’S REFLECTION · ${quote.tradition!.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: ZenColors.brandDeep,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('daily-quote-next'),
                        tooltip: 'Show another reflection',
                        onPressed: onNext,
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        color: ZenColors.brandDeep,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    quote.text.text,
                    key: ValueKey('daily-quote-${quote.id}-text'),
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 21,
                      height: 1.45,
                      color: ZenColors.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (quote.attribution != null &&
                      quote.attribution!.trim().isNotEmpty)
                    Text(
                      quote.attribution!,
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (quote.source.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      quote.source,
                      style: textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ZenTextButton.icon(
                        key: const ValueKey('daily-quote-commentary'),
                        onPressed: onToggleCommentary,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: Icon(
                          showCommentary
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 18,
                        ),
                        label: Text(
                          showCommentary
                              ? 'Hide commentary'
                              : 'Read commentary',
                        ),
                      ),
                    ],
                  ),
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        quote.commentary.text,
                        key: ValueKey('daily-quote-${quote.id}-commentary'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.ink,
                          height: 1.45,
                        ),
                      ),
                    ),
                    crossFadeState: showCommentary
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration:
                        (MediaQuery.maybeOf(context)?.disableAnimations ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    sizeCurve: Curves.easeOutCubic,
                  ),
                  if (quote.text.usedFallback ||
                      quote.commentary.usedFallback) ...[
                    const SizedBox(height: 6),
                    Text(
                      quoteFallbackNotice(requestedLocale: requestedLocale),
                      style: textTheme.labelSmall?.copyWith(
                        color: ZenColors.warning,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    quote.license,
                    style: textTheme.labelSmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: ZenColors.surface.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: ZenColors.line.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kQuoteRequiredAttributionLine,
                          style: textTheme.labelSmall?.copyWith(
                            color: ZenColors.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          quoteGateNotice(showingSpanish: showingSpanish),
                          style: textTheme.labelSmall?.copyWith(
                            color: ZenColors.muted,
                            height: 1.3,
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
}

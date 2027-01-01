import 'package:flutter/material.dart';

import '../../data/repositories/milestone_repository.dart';
import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/milestone_definitions.dart';
import '../../domain/milestones/quote_release_gates.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'quote_card_view.dart';
import 'quotes_library_page.dart';
import '../../theme/zen_buttons.dart';

/// Standalone integration entrypoint for P2.6 milestone and quote cards.
///
/// Wraps [MilestonesQuotesView] in a Scaffold for route/testing. The P2.0
/// shell can embed [MilestonesQuotesView] in Profile or Home without a nested
/// app bar; this module deliberately does not modify `lib/main.dart` or
/// `app_shell.dart`.
class MilestonesQuotesPage extends StatelessWidget {
  /// Creates the standalone page.
  const MilestonesQuotesPage({
    super.key,
    required this.milestoneRepository,
    required this.quoteRepository,
    this.initialLocale = 'en',
  });

  /// Local milestone repository.
  final MilestoneRepository milestoneRepository;

  /// Local quote repository (seeded from the accepted P1.8 asset).
  final QuoteRepository quoteRepository;

  /// Initial quote/commentary locale (`en` or `es`).
  final String initialLocale;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.spa_outlined, size: 20, color: ZenColors.brand),
            SizedBox(width: 8),
            Text(
              'Zen Awakening',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: MilestonesQuotesView(
          milestoneRepository: milestoneRepository,
          quoteRepository: quoteRepository,
          initialLocale: initialLocale,
        ),
      ),
    );
  }
}

/// Embeddable P2.6 milestone/quote card view.
///
/// Watches local milestone rows and the localized quote library. The user can
/// switch quote/commentary between English and Spanish, mark one milestone or
/// all milestones as seen, and read the open P1.8 attribution/legal/Spanish
/// gate notice. Empty and error states are local and non-punitive.
class MilestonesQuotesView extends StatefulWidget {
  /// Creates the embeddable view.
  const MilestonesQuotesView({
    super.key,
    required this.milestoneRepository,
    required this.quoteRepository,
    this.initialLocale = 'en',
    this.embedded = false,
  });

  /// Local milestone repository.
  final MilestoneRepository milestoneRepository;

  /// Local quote repository.
  final QuoteRepository quoteRepository;

  /// Initial quote/commentary locale (`en` or `es`).
  final String initialLocale;

  /// When true the view renders its content directly (no nested scroll view
  /// or page padding) so a host such as the Profile tab can embed it inside
  /// its own scrollable layout.
  final bool embedded;

  @override
  State<MilestonesQuotesView> createState() => _MilestonesQuotesViewState();
}

class _MilestonesQuotesViewState extends State<MilestonesQuotesView> {
  late String _locale;
  late Stream<List<Milestone>> _milestonesStream;
  late Stream<List<QuoteCard>> _quotesStream;
  String? _actionError;
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _locale = _normalizeLocale(widget.initialLocale);
    _subscribeMilestones();
    _subscribeQuotes();
  }

  @override
  void didUpdateWidget(covariant MilestonesQuotesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.milestoneRepository != widget.milestoneRepository) {
      _subscribeMilestones();
    }
    if (oldWidget.quoteRepository != widget.quoteRepository) {
      _subscribeQuotes();
    }
  }

  void _subscribeMilestones() {
    _milestonesStream = widget.milestoneRepository.watchMilestones();
  }

  void _subscribeQuotes() {
    _quotesStream = widget.quoteRepository.watchQuotes(locale: _locale);
  }

  void _retryMilestones() {
    setState(() {
      _actionError = null;
      _subscribeMilestones();
    });
  }

  void _retryQuotes() {
    setState(() {
      _actionError = null;
      _subscribeQuotes();
    });
  }

  void _setLocale(String locale) {
    final normalized = _normalizeLocale(locale);
    if (normalized == _locale) return;
    setState(() {
      _locale = normalized;
      _subscribeQuotes();
    });
  }

  Future<void> _markSeen(Milestone milestone) async {
    try {
      await widget.milestoneRepository.markSeen(milestone.id);
      if (!mounted) return;
      setState(() => _actionError = null);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _actionError =
            'Could not mark this awakening as seen on this device. Please try '
            'again.',
      );
    }
  }

  Future<void> _markAllSeen() async {
    if (_markingAll) return;
    setState(() {
      _markingAll = true;
      _actionError = null;
    });
    try {
      await widget.milestoneRepository.markAllSeen();
    } catch (_) {
      if (mounted) {
        setState(
          () => _actionError =
              'Could not mark all awakenings as seen on this device. Please '
              'try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Zen Awakening',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Milestones awaken a quiet card: a sourced quote and commentary '
          'from the accepted P1.8 library, plus a direction from a wisdom '
          'tradition. Progress comes only from days you log here; nothing '
          'is backdated from imported or starter history.',
          style: textTheme.bodyLarge?.copyWith(
            color: ZenColors.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: ZenOutlinedButton.icon(
            key: const Key('milestones-browse-quotes'),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => QuotesLibraryPage(
                    quoteRepository: widget.quoteRepository,
                    initialLocale: _locale,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.library_books_outlined, size: 18),
            label: const Text('Browse quote library'),
          ),
        ),
        const SizedBox(height: 16),
        _LanguageToggle(locale: _locale, onChanged: _setLocale),
        const SizedBox(height: 12),
        Container(
          key: const Key('milestone-gate-summary'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: ZenColors.surfaceWarm,
            borderRadius: BorderRadius.circular(18),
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
                  '${quoteGateNotice(showingSpanish: _locale == 'es')} '
                  'Quotes, attribution, licenses, and source languages stay '
                  'on this device; provenance URLs are shown as text only.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.ink,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_actionError != null) ...[
          const SizedBox(height: 12),
          _InlineError(
            message: _actionError!,
            key: const Key('milestone-action-error'),
          ),
        ],
        const SizedBox(height: 16),
        StreamBuilder<List<Milestone>>(
          stream: _milestonesStream,
          builder: (context, milestoneSnapshot) {
            final milestones = milestoneSnapshot.data ?? const <Milestone>[];
            final loading =
                milestoneSnapshot.connectionState == ConnectionState.waiting &&
                !milestoneSnapshot.hasData;
            if (loading) {
              return const _LoadingCard(
                key: Key('milestones-loading'),
                message: 'Loading milestones',
              );
            }
            if (milestoneSnapshot.hasError) {
              return _ErrorCard(
                key: const Key('milestones-error'),
                title: 'Milestones could not be loaded',
                message:
                    'This device could not read the local milestone rows. '
                    'Nothing was changed; try again.',
                retryKey: const Key('retry-milestones'),
                onRetry: _retryMilestones,
              );
            }
            if (milestones.isEmpty) {
              return const _EmptyMilestonesCard();
            }
            return StreamBuilder<List<QuoteCard>>(
              key: ValueKey<String>('quotes-$_locale'),
              stream: _quotesStream,
              builder: (context, quoteSnapshot) {
                final quotes = quoteSnapshot.data ?? const <QuoteCard>[];
                final quoteLoading =
                    quoteSnapshot.connectionState == ConnectionState.waiting &&
                    !quoteSnapshot.hasData;
                if (quoteLoading) {
                  return const _LoadingCard(
                    key: Key('quotes-loading'),
                    message: 'Loading quote cards',
                  );
                }
                if (quoteSnapshot.hasError) {
                  return _ErrorCard(
                    key: const Key('quotes-error'),
                    title: 'Quote cards could not be loaded',
                    message:
                        'The local quote library could not be read. Seed '
                        'the approved P1.8 library on this device and try '
                        'again.',
                    retryKey: const Key('retry-quotes'),
                    onRetry: _retryQuotes,
                  );
                }
                final quotesById = {
                  for (final quote in quotes) quote.id: quote,
                };
                final unseenCount = milestones.where((m) => !m.seen).length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ZenSectionTitle(
                            'Awakenings · ${milestones.length}',
                          ),
                        ),
                        if (unseenCount > 0)
                          ZenTextButton(
                            key: const Key('mark-all-milestones-seen'),
                            onPressed: _markingAll ? null : _markAllSeen,
                            child: const Text('Mark all as seen'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unseenCount == 0
                          ? 'All awakenings are marked as seen.'
                          : '$unseenCount new awakening'
                                '${unseenCount == 1 ? '' : 's'} waiting.',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final milestone in milestones)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _MilestoneUnlockCard(
                          milestone: milestone,
                          definition: MilestoneDefinitions.definitionFor(
                            milestone.milestoneKey,
                          ),
                          quote: milestone.quoteId == null
                              ? null
                              : quotesById[milestone.quoteId],
                          requestedLocale: _locale,
                          onMarkSeen: () => _markSeen(milestone),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
    if (widget.embedded) {
      return KeyedSubtree(
        key: const Key('milestones-quotes-scroll'),
        child: content,
      );
    }
    return SingleChildScrollView(
      key: const Key('milestones-quotes-scroll'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: content,
    );
  }

  static String _normalizeLocale(String locale) {
    final normalized = locale.trim().toLowerCase().replaceAll('_', '-');
    return normalized.startsWith('es') ? 'es' : 'en';
  }
}

class _MilestoneUnlockCard extends StatelessWidget {
  const _MilestoneUnlockCard({
    required this.milestone,
    required this.definition,
    required this.quote,
    required this.requestedLocale,
    required this.onMarkSeen,
  });

  final Milestone milestone;
  final MilestoneDefinition? definition;
  final QuoteCard? quote;
  final String requestedLocale;
  final VoidCallback onMarkSeen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = definition?.title ?? milestone.milestoneKey;
    final requirement =
        definition?.requirement ??
        'This local milestone has no catalogue entry.';
    final direction = definition?.direction;

    return ZenCard(
      key: ValueKey<String>('milestone-${milestone.milestoneKey}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: ZenColors.surfaceWarm,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.self_improvement,
                    size: 21,
                    color: ZenColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        key: ValueKey<String>(
                          'milestone-${milestone.milestoneKey}-title',
                        ),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ZenColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      requirement,
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(seen: milestone.seen),
            ],
          ),
          if (direction != null) ...[
            const SizedBox(height: 10),
            Text(
              direction,
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.brandDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (quote != null)
            QuoteCardView(quote: quote!, requestedLocale: requestedLocale)
          else
            Container(
              key: ValueKey<String>(
                'milestone-${milestone.milestoneKey}-quote-missing',
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ZenColors.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ZenColors.line),
              ),
              child: Text(
                milestone.quoteId == null
                    ? 'No quote is linked to this milestone.'
                    : 'The linked quote is not in the local quote library. '
                          'Seed the approved P1.8 library on this device before '
                          'enabling milestones.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (!milestone.seen)
            ZenOutlinedButton.icon(
              key: ValueKey<String>('mark-milestone-seen-${milestone.id}'),
              onPressed: onMarkSeen,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.done_all_outlined, size: 18),
              label: const Text('Mark as seen'),
            )
          else
            Text(
              'Seen · this card stays in your local history',
              key: ValueKey<String>(
                'milestone-${milestone.milestoneKey}-seen-label',
              ),
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.seen});

  final bool seen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: seen ? 'Seen milestone' : 'New milestone',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: seen ? ZenColors.paper : ZenColors.surfaceWarm,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: ZenColors.line),
        ),
        child: Text(
          seen ? 'Seen' : 'New',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: seen ? ZenColors.muted : ZenColors.brandDeep,
          ),
        ),
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.locale, required this.onChanged});

  final String locale;
  final ValueChanged<String> onChanged;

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
            key: const Key('milestones-language-en'),
            label: 'English',
            selected: locale == 'en',
            semanticsLabel: 'Show English quote cards',
            onTap: () => onChanged('en'),
          ),
          const SizedBox(width: 4),
          _LanguageOption(
            key: const Key('milestones-language-es'),
            label: 'Español',
            selected: locale == 'es',
            semanticsLabel: 'Show Spanish quote cards',
            onTap: () => onChanged('es'),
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
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: Material(
        color: selected ? ZenColors.brand : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Center(
                widthFactor: 1,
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
        ),
      ),
    );
  }
}

class _EmptyMilestonesCard extends StatelessWidget {
  const _EmptyMilestonesCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const Key('milestones-empty'),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.spa_outlined, size: 34, color: ZenColors.brand),
          ),
          const SizedBox(height: 10),
          Text(
            'No milestones yet',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Milestones awaken quietly from days you log yourself. Nothing is '
            'backdated from imported or starter history, and cards stay on '
            'this device.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Semantics(
          label: message,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    super.key,
    required this.title,
    required this.message,
    required this.retryKey,
    required this.onRetry,
  });

  final String title;
  final String message;
  final Key retryKey;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 22,
                  color: ZenColors.error,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton(
            key: retryKey,
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ZenColors.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: ZenColors.error,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: ZenColors.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

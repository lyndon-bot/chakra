/// Real-boot quote loading view (F-032).
///
/// Shown by the root profile gate only while the local profile stream has not
/// emitted yet. It reads the already-seeded local approved quote library
/// through [QuoteRepository] and renders the deterministic quote for the
/// current D-07 local day, including its recorded attribution, license,
/// text-only provenance URL, required source-attribution line, and open P1.8
/// gate notice. No network, review UI, timer, or artificial minimum duration
/// is involved: as soon as the profile gate resolves, this view is replaced
/// by onboarding or the app shell.
///
/// Quote-library loading, empty, and error states keep the local profile
/// loading indicator and semantics as an honest fallback. The root loading
/// row plays the active T5 loading loop (v1 by default, or the gated v2
/// proposal; static f0000 under reduced motion), and the quote uses a finite
/// [ZenReveal] entrance that never blocks profile resolution.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/quote_day_index.dart';
import '../../domain/milestones/quote_release_gates.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../animations/zen_animation_package.dart';
import '../animations/zen_frame_animation.dart';

/// Boot-time loading scaffold that surfaces today's approved local quote.
class BootQuoteLoadingView extends StatelessWidget {
  /// Creates the boot quote loading view.
  const BootQuoteLoadingView({
    super.key,
    required this.quoteRepository,
    required this.localDayService,
    this.locale = kDefaultLocale,
  });

  /// Local approved quote repository (never a network source).
  final QuoteRepository quoteRepository;

  /// Shared D-07 local-day service used for deterministic quote selection.
  final LocalDayService localDayService;

  /// Requested quote locale; defaults to the app's English default.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Zen Monkey',
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: ZenColors.brandDeep,
                    ),
                  ),
                  const SizedBox(height: 18),
                  StreamBuilder<List<QuoteCard>>(
                    stream: quoteRepository.watchQuotes(locale: locale),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const ZenInfoCard(
                          key: ValueKey('boot-quote-error'),
                          icon: Icons.menu_book_outlined,
                          title: 'The quote library is unavailable',
                          message:
                              'The local quote library could not be read. '
                              'Your other data is unaffected.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return ZenCard(
                          key: const ValueKey('boot-quote-loading'),
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TODAY’S REFLECTION',
                                style: textTheme.labelSmall?.copyWith(
                                  color: ZenColors.brandDeep,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Finding today’s reflection…',
                                key: const ValueKey('boot-quote-loading-copy'),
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
                          key: ValueKey('boot-quote-empty'),
                          icon: Icons.menu_book_outlined,
                          title: 'No reflections yet',
                          message:
                              'The local quote library is empty on this device. '
                              'Start Zen Monkey once with the approved quote '
                              'asset to seed it locally.',
                        );
                      }
                      final today = localDayService.localDateAt(
                        localDayService.nowUtc(),
                      );
                      final index = dailyQuoteIndexForDay(
                        dayIndex: localCalendarDayIndex(
                          DateTime(today.year, today.month, today.day),
                        ),
                        quoteCount: quotes.length,
                      );
                      return _BootQuoteCard(
                        key: ValueKey<String>('boot-quote-${quotes[index].id}'),
                        quote: quotes[index],
                        requestedLocale: locale,
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  const _BootLoadingRow(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BootLoadingRow extends StatefulWidget {
  const _BootLoadingRow();

  @override
  State<_BootLoadingRow> createState() => _BootLoadingRowState();
}

class _BootLoadingRowState extends State<_BootLoadingRow> {
  ZenSoundHandler? _sounds;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sounds = ZenSoundScope.maybeRead(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (identical(sounds, _sounds) && reduceMotion == _reduceMotion) return;
    _sounds?.setLoadingLoopVisible(false, reduceMotion: _reduceMotion);
    _sounds = sounds;
    _reduceMotion = reduceMotion;
    _sounds?.setLoadingLoopVisible(true, reduceMotion: _reduceMotion);
  }

  @override
  void dispose() {
    _sounds?.setLoadingLoopVisible(false, reduceMotion: _reduceMotion);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'Loading local profile',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const ZenFrameAnimation(
              key: ValueKey('boot-loading-animation'),
              package: zenActiveLoadingAnimation,
              size: 64,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Opening your local profile…',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BootQuoteCard extends StatelessWidget {
  const _BootQuoteCard({
    super.key,
    required this.quote,
    required this.requestedLocale,
  });

  final QuoteCard quote;
  final String requestedLocale;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showingSpanish =
        _languageOf(requestedLocale) == 'es' ||
        quote.text.locale == 'es' ||
        quote.commentary.locale == 'es';
    final tradition = quote.tradition?.trim();
    final hasTradition = tradition != null && tradition.isNotEmpty;
    return ZenReveal(
      duration: const Duration(milliseconds: 320),
      beginOffset: Offset.zero,
      beginScale: 0.98,
      child: Semantics(
        container: true,
        label: 'Opening reflection ${quote.id}',
        child: ZenCard(
          key: const ValueKey('boot-quote-card'),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                hasTradition
                    ? 'TODAY’S REFLECTION · ${tradition.toUpperCase()}'
                    : 'TODAY’S REFLECTION',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.brandDeep,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                quote.text.text,
                key: ValueKey<String>('boot-quote-${quote.id}-text'),
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 19,
                  height: 1.45,
                  color: ZenColors.ink,
                ),
              ),
              if (quote.text.usedFallback) ...[
                const SizedBox(height: 6),
                Text(
                  quoteFallbackNotice(requestedLocale: requestedLocale),
                  key: ValueKey<String>(
                    'boot-quote-${quote.id}-fallback-notice',
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.warning,
                    height: 1.35,
                  ),
                ),
              ],
              if (quote.attribution != null &&
                  quote.attribution!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  quote.attribution!,
                  key: ValueKey<String>('boot-quote-${quote.id}-attribution'),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (quote.source.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  quote.source,
                  key: ValueKey<String>('boot-quote-${quote.id}-source'),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                quote.license,
                key: ValueKey<String>('boot-quote-${quote.id}-license'),
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              if (quote.provenanceUrl != null &&
                  quote.provenanceUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Provenance (text only): ${quote.provenanceUrl!.trim()}',
                  key: ValueKey<String>('boot-quote-${quote.id}-provenance'),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.brandDeep,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                key: ValueKey<String>('boot-quote-${quote.id}-gate-note'),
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
      ),
    );
  }

  static String _languageOf(String locale) {
    final normalized = locale.trim().toLowerCase().replaceAll('_', '-');
    if (normalized.isEmpty) return '';
    return normalized.split('-').first;
  }
}

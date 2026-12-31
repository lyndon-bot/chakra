/// Embeddable inline insight-card surface (P2.11 / F-016).
///
/// Loads configured metrics through the P2.10 analytics engine via
/// [InsightPresentationService] and renders localized [InsightCardView] cards.
/// It owns no navigation, performs no metric computation, and never writes
/// logs or usage events.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'insight_card_view.dart';
import 'insight_copy.dart';
import 'insight_data.dart';
import 'insight_presentation_service.dart';
import 'insight_support_widgets.dart';

/// Embeddable list of inline insight cards.
class InsightCardsView extends StatefulWidget {
  /// Creates an inline-card view over [engine].
  const InsightCardsView({
    super.key,
    required this.engine,
    this.locale = 'en',
    this.config = const InsightCardsConfig(),
    this.showHeading = true,
    this.onOpenAction,
  });

  /// P2.10 local analytics engine.
  final AnalyticsEngine engine;

  /// Locale for insight copy (`en`, `es`, or a variant).
  final String locale;

  /// Card configuration (metric IDs/grains).
  final InsightCardsConfig config;

  /// Whether to show the section heading above the cards.
  final bool showHeading;

  /// Optional host deep-link callback for contributor rows.
  final ValueChanged<InsightActionRecord>? onOpenAction;

  @override
  State<InsightCardsView> createState() => _InsightCardsViewState();
}

class _InsightCardsViewState extends State<InsightCardsView> {
  late InsightPresentationService _service;
  late Future<InsightCardsData> _future;

  @override
  void initState() {
    super.initState();
    _service = InsightPresentationService(engine: widget.engine);
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant InsightCardsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      _service = InsightPresentationService(engine: widget.engine);
    }
    if (oldWidget.engine != widget.engine ||
        oldWidget.config != widget.config ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<InsightCardsData> _load() {
    return _service.loadCards(config: widget.config);
  }

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = InsightCopy(widget.locale);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey<String>('insight-cards-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          ZenSectionTitle(copy.text('insights.section.title')),
          const SizedBox(height: 4),
          Text(
            copy.text('insights.section.subtitle'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
        ],
        FutureBuilder<InsightCardsData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return InsightLoadingCard(copy: copy);
            }
            if (snapshot.hasError || snapshot.data == null) {
              return InsightErrorCard(
                copy: copy,
                onRetry: _retry,
                retryKey: const Key('insights-retry-button'),
              );
            }
            final cards = snapshot.data!.cards;
            if (cards.isEmpty) {
              return ZenInfoCard(
                icon: Icons.inbox_outlined,
                title: copy.text('insights.state.empty'),
                message: copy.text('insights.empty.message'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < cards.length; index++) ...[
                  if (index > 0) const SizedBox(height: 16),
                  InsightCardView(
                    data: cards[index],
                    copy: copy,
                    contributorLoader: _service.loadContributors,
                    onOpenAction: widget.onOpenAction,
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Weekly recap card/surface (P2.11 / F-016).
///
/// Uses the P2.10 engine's `queryWeeklyRecap` selection (up to three ready
/// week-grain insights in the fixed contract priority order). It never
/// re-ranks metrics, invents content, or recomputes values.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'insight_card_view.dart';
import 'insight_copy.dart';
import 'insight_data.dart';
import 'insight_formatters.dart';
import 'insight_presentation_service.dart';
import 'insight_support_widgets.dart';

/// Embeddable weekly recap section.
class WeeklyRecapView extends StatefulWidget {
  /// Creates a weekly recap view over [engine].
  const WeeklyRecapView({
    super.key,
    required this.engine,
    this.locale = 'en',
    this.maxInsights = 3,
    this.showHeading = true,
    this.onOpenAction,
  });

  /// P2.10 local analytics engine.
  final AnalyticsEngine engine;

  /// Locale for insight copy (`en`, `es`, or a variant).
  final String locale;

  /// Maximum ready insights selected by the engine (default 3).
  final int maxInsights;

  /// Whether to show the section heading above the recap.
  final bool showHeading;

  /// Optional host deep-link callback for contributor rows.
  final ValueChanged<InsightActionRecord>? onOpenAction;

  @override
  State<WeeklyRecapView> createState() => _WeeklyRecapViewState();
}

class _WeeklyRecapViewState extends State<WeeklyRecapView> {
  late InsightPresentationService _service;
  late Future<WeeklyRecapData> _future;

  @override
  void initState() {
    super.initState();
    _service = InsightPresentationService(engine: widget.engine);
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant WeeklyRecapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      _service = InsightPresentationService(engine: widget.engine);
    }
    if (oldWidget.engine != widget.engine ||
        oldWidget.locale != widget.locale ||
        oldWidget.maxInsights != widget.maxInsights) {
      _future = _load();
    }
  }

  Future<WeeklyRecapData> _load() {
    return _service.loadWeeklyRecap(maxInsights: widget.maxInsights);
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
      key: const ValueKey<String>('weekly-recap-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          ZenSectionTitle(copy.text('insights.recap.title')),
          const SizedBox(height: 4),
          Text(
            copy.text('insights.recap.subtitle'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
        ],
        FutureBuilder<WeeklyRecapData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return InsightLoadingCard(copy: copy);
            }
            if (snapshot.hasError || snapshot.data == null) {
              return InsightErrorCard(
                copy: copy,
                onRetry: _retry,
                retryKey: const Key('weekly-recap-retry-button'),
              );
            }
            final data = snapshot.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  label: weeklyRecapSemantics(data, copy),
                  child: ZenCard(
                    key: const ValueKey<String>('weekly-recap-card'),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!widget.showHeading) ...[
                          Semantics(
                            header: true,
                            child: Text(
                              copy.text('insights.recap.title'),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: ZenColors.brandDeep,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            copy.text('insights.recap.subtitle'),
                            style: textTheme.bodySmall?.copyWith(
                              color: ZenColors.muted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _RecapChip(
                              icon: Icons.date_range,
                              label: formatInsightWindow(
                                data.window,
                                copy,
                                includePartial: true,
                              ),
                            ),
                            if (data.window.partial)
                              _RecapChip(
                                icon: Icons.timelapse,
                                label: copy.text('insights.partial'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          copy.recapCount(data.cards.length),
                          style: textTheme.bodyMedium?.copyWith(
                            color: ZenColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (data.cards.isEmpty) ...[
                          const SizedBox(height: 10),
                          _RecapEmpty(
                            title: copy.text('insights.recap.emptyTitle'),
                            message: copy.text('insights.recap.emptyMessage'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (data.cards.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (var index = 0; index < data.cards.length; index++) ...[
                    if (index > 0) const SizedBox(height: 16),
                    InsightCardView(
                      data: data.cards[index],
                      copy: copy,
                      contributorLoader: _service.loadContributors,
                      onOpenAction: widget.onOpenAction,
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RecapChip extends StatelessWidget {
  const _RecapChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 15, color: ZenColors.muted)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecapEmpty extends StatelessWidget {
  const _RecapEmpty({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.insights_outlined, color: ZenColors.brandDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

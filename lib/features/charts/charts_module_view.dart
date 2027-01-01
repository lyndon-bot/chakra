/// Embeddable P2.7 chart dashboard (F-007).
///
/// Construct it with the P2.10 analytics engine and the canonical taxonomy
/// repository, then place it inside the existing Home/Profile scroll views.
/// It owns no shell/navigation, performs no writes, and makes no network
/// calls. The current P2.0 shell does not wire the analytics engine yet;
/// individual chart cards can also be embedded with precomputed engine data.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'chart_copy.dart';
import 'chart_data.dart';
import 'charts_dashboard_loader.dart';
import 'comparison_bar_chart.dart';
import 'dimension_radar_chart.dart';
import 'muscle_heatmap.dart';
import 'trend_line_chart.dart';
import '../../theme/zen_buttons.dart';

/// Embeddable dashboard with heatmap, radar, trend, and comparison charts.
class ChartsModuleView extends StatefulWidget {
  /// Creates a chart dashboard.
  const ChartsModuleView({
    super.key,
    required this.engine,
    required this.taxonomyRepository,
    this.locale = 'en',
    this.config = const ChartsDashboardConfig(),
    this.showHeading = true,
    this.onOpenMuscleGroup,
  });

  /// P2.10 local analytics engine.
  final AnalyticsEngine engine;

  /// Canonical taxonomy repository (body areas and group labels).
  final ExerciseTaxonomyRepository taxonomyRepository;

  /// Locale for chart copy/taxonomy labels (`en`, `es`, or a variant).
  final String locale;

  /// Trend/comparison metric configuration.
  final ChartsDashboardConfig config;

  /// Whether to show the section heading above the cards.
  final bool showHeading;

  /// Optional local callback to open a canonical muscle-group wiki entry.
  final ValueChanged<String>? onOpenMuscleGroup;

  @override
  State<ChartsModuleView> createState() => _ChartsModuleViewState();
}

class _ChartsModuleViewState extends State<ChartsModuleView> {
  late Future<ChartsDashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ChartsModuleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine ||
        oldWidget.taxonomyRepository != widget.taxonomyRepository ||
        oldWidget.locale != widget.locale ||
        oldWidget.config != widget.config) {
      _future = _load();
    }
  }

  Future<ChartsDashboardData> _load() {
    return ChartsDashboardLoader(
      engine: widget.engine,
      taxonomyRepository: widget.taxonomyRepository,
    ).loadDashboard(locale: widget.locale, config: widget.config);
  }

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ChartCopy(widget.locale);
    return Column(
      key: const ValueKey('charts-module-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          ZenSectionTitle(copy.text('charts.section.title')),
          const SizedBox(height: 4),
          Text(
            copy.text('charts.section.subtitle'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
        ],
        FutureBuilder<ChartsDashboardData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _LoadingCard(copy: copy);
            }
            if (snapshot.hasError || snapshot.data == null) {
              return _ErrorCard(copy: copy, onRetry: _retry);
            }
            final data = snapshot.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MuscleHeatmapCard(
                  data: data.heatmap,
                  copy: copy,
                  onOpenMuscleGroup: widget.onOpenMuscleGroup,
                ),
                const SizedBox(height: 16),
                DimensionRadarCard(data: data.radar, copy: copy),
                const SizedBox(height: 16),
                TrendLineChartCard(data: data.trend, copy: copy),
                const SizedBox(height: 16),
                ComparisonBarChartCard(data: data.comparison, copy: copy),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.copy});

  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    return ZenCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.hourglass_empty, color: ZenColors.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              copy.text('charts.loading'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.copy, required this.onRetry});

  final ChartCopy copy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.info_outline, color: ZenColors.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.text('charts.error.title'),
                      style: textTheme.titleSmall?.copyWith(
                        color: ZenColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      copy.text('charts.error.message'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton.icon(
            key: const Key('charts-retry-button'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(copy.text('charts.retry')),
          ),
        ],
      ),
    );
  }
}

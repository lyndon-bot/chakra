/// Current-versus-baseline comparison bar card (P2.7 / F-007).
///
/// Uses `fl_chart` to compare the engine's current value with its previous
/// equal-length baseline. Bar fills differ by fill/outline/dashed pattern and
/// are always paired with visible labels, a direction chip, coverage, and
/// accessible text. Values, baselines, direction, and coverage come from the
/// P2.10 insight; missing data is never shown as zero.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'chart_copy.dart';
import 'chart_data.dart';
import 'chart_formatters.dart';
import 'chart_support_widgets.dart';

/// Card comparing a current engine window with its baseline.
class ComparisonBarChartCard extends StatelessWidget {
  /// Creates a comparison bar card.
  const ComparisonBarChartCard({
    super.key,
    required this.data,
    required this.copy,
  });

  /// Comparison mapping built from one engine insight.
  final ComparisonBarData data;

  /// Localized chart copy.
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title =
        '${copy.metricLabel(data.metricId)} · '
        '${copy.grainLabel(data.window.grain)}';
    final subtitle = formatChartWindow(data.window, copy);
    final hasChart = data.hasCurrentBar;
    final spec = AnalyticsMetricRegistry.byId[data.metricId];
    final showNoBaseline =
        !data.hasBaselineBar &&
        (data.displayState == AnalyticsDisplayState.noBaseline ||
            (spec?.requiresBaseline ?? true));

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: comparisonSemantics(data, copy),
      child: ZenCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChartCardHeader(
              title: title,
              subtitle: subtitle,
              copy: copy,
              window: data.window,
              coverage: data.coverage,
              direction: data.direction,
            ),
            const SizedBox(height: 10),
            Text(
              copy.text('charts.comparison.description'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            if (hasChart) ...[
              if (showNoBaseline)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ChartNotice(
                    message: copy.text('charts.comparison.noBaseline'),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: ZenChartReveal(
                  child: ExcludeSemantics(
                    child: BarChart(
                      _barData(),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _ComparisonSummary(data: data, copy: copy),
            ] else ...[
              const SizedBox(height: 14),
              ChartStatePanel(
                icon: Icons.bar_chart,
                title: copy.text('charts.comparison.emptyTitle'),
                message: _emptyMessage(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _emptyMessage() {
    if (data.displayState == AnalyticsDisplayState.insufficientData &&
        data.reasonCode != null) {
      return copy.reasonMessage(data.reasonCode);
    }
    return copy.text('charts.comparison.emptyMessage');
  }

  BarChartData _barData() {
    final spec = AnalyticsMetricRegistry.byId[data.metricId];
    final decimals = spec?.displayDecimalPlaces ?? 1;
    final maxValue = [data.currentValue, data.baselineValue]
        .whereType<double>()
        .fold<double>(0, (max, value) => value > max ? value : max);
    final scale = chartAxisScale(maxValue: maxValue, decimalPlaces: decimals);
    final groups = <BarChartGroupData>[
      BarChartGroupData(
        x: 0,
        barRods: [
          BarChartRodData(
            toY: data.currentValue!,
            color: ZenColors.brand,
            width: 46,
            borderRadius: BorderRadius.circular(8),
            label: BarChartRodLabel(
              show: true,
              text: formatChartMetricValue(
                data.currentValue!,
                data.metricId,
                copy,
              ),
              style: const TextStyle(
                fontSize: 10,
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
              ),
              offset: const Offset(0, 6),
            ),
          ),
        ],
      ),
    ];
    if (data.baselineValue != null) {
      groups.add(
        BarChartGroupData(
          x: 1,
          barRods: [
            BarChartRodData(
              toY: data.baselineValue!,
              color: ZenColors.surfaceWarm,
              width: 46,
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: ZenColors.clay, width: 1.5),
              borderDashArray: const [5, 4],
              label: BarChartRodLabel(
                show: true,
                text: formatChartMetricValue(
                  data.baselineValue!,
                  data.metricId,
                  copy,
                ),
                style: const TextStyle(
                  fontSize: 10,
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w600,
                ),
                offset: const Offset(0, 6),
              ),
            ),
          ],
        ),
      );
    }
    return BarChartData(
      minY: 0,
      maxY: scale.maxY,
      alignment: BarChartAlignment.spaceEvenly,
      barTouchData: const BarTouchData(enabled: true),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: scale.interval,
        getDrawingHorizontalLine: (value) =>
            const FlLine(color: ZenColors.line, strokeWidth: 1),
      ),
      borderData: FlBorderData(
        show: true,
        border: const Border(
          left: BorderSide(color: ZenColors.line),
          bottom: BorderSide(color: ZenColors.line),
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 46,
            interval: scale.interval,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > scale.maxY + 1e-6) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  formatChartNumber(value, decimals, copy),
                  style: const TextStyle(fontSize: 10, color: ZenColors.muted),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if ((value - index).abs() > 0.001) {
                return const SizedBox.shrink();
              }
              final label = switch (index) {
                0 => copy.text('charts.current'),
                1 when data.hasBaselineBar => copy.text('charts.previous'),
                _ => null,
              };
              if (label == null) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      barGroups: groups,
    );
  }
}

class _ComparisonSummary extends StatelessWidget {
  const _ComparisonSummary({required this.data, required this.copy});

  final ComparisonBarData data;
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final target = data.target == null
        ? ''
        : formatChartTarget(data.target, copy);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (data.currentValue != null)
          ChartChip(
            icon: Icons.circle,
            iconColor: ZenColors.brand,
            label:
                '${copy.text('charts.current')}: '
                '${formatChartMetricValue(data.currentValue!, data.metricId, copy)}',
          ),
        if (data.baselineValue != null)
          ChartChip(
            icon: Icons.change_history,
            iconColor: ZenColors.clay,
            label:
                '${copy.text('charts.previous')}: '
                '${formatChartMetricValue(data.baselineValue!, data.metricId, copy)}',
          ),
        if (target.isNotEmpty)
          ChartChip(
            icon: Icons.flag_outlined,
            label: '${copy.text('charts.target')}: $target',
          ),
      ],
    );
  }
}

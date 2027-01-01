/// Four-dimension avatar radar card (P2.7 / F-007).
///
/// Draws the P2.10 M-AV-01 four-dimension values with `fl_chart` only when all
/// four dimensions are known. Unknown dimensions are listed as "Not enough
/// data" and are never drawn as zero. Values come straight from the engine
/// components; the card does not recompute avatar/domain scores.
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
import 'chart_visuals.dart';

/// Card showing the M-AV-01 four-dimension radar.
class DimensionRadarCard extends StatelessWidget {
  /// Creates a radar card.
  const DimensionRadarCard({super.key, required this.data, required this.copy});

  /// Radar mapping built from an M-AV-01 insight.
  final DimensionRadarData data;

  /// Localized chart copy.
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final value = data.value;
    final subtitle = [
      copy.metricLabel(data.metricId),
      if (value != null) formatChartMetricValue(value, data.metricId, copy),
      formatChartWindow(data.window, copy),
    ].join(' · ');
    final hasRadar = data.hasCompleteDimensions;
    final stateMessage = chartStateMessage(
      data.displayState,
      data.reasonCode,
      copy,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: radarSemantics(data, copy),
      child: ZenCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChartCardHeader(
              title: copy.text('charts.radar.title'),
              subtitle: subtitle,
              copy: copy,
              window: data.window,
              coverage: data.coverage,
            ),
            const SizedBox(height: 10),
            Text(
              copy.text('charts.radar.description'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            if (data.displayState != AnalyticsDisplayState.ready &&
                stateMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ChartNotice(message: stateMessage),
              ),
            if (hasRadar) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 250,
                child: ZenChartReveal(
                  child: ExcludeSemantics(
                    child: RadarChart(
                      _radarData(),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                copy.text('charts.radar.scale'),
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
              const SizedBox(height: 12),
              _DimensionList(data: data, copy: copy),
            ] else ...[
              const SizedBox(height: 14),
              ChartStatePanel(
                icon: Icons.track_changes,
                title: copy.text('charts.radar.unknownTitle'),
                message: copy.text('charts.radar.unknownMessage'),
              ),
              const SizedBox(height: 12),
              _DimensionList(data: data, copy: copy),
            ],
          ],
        ),
      ),
    );
  }

  RadarChartData _radarData() {
    final entries = <RadarEntry>[
      for (final key in kRadarDimensionKeys)
        RadarEntry(
          value: data.dimensions
              .firstWhere((dimension) => dimension.key == key)
              .value!,
        ),
    ];
    return RadarChartData(
      // Transparent 100-point axis keeps the radar scale fixed at 0–100.
      dataSets: [
        RadarDataSet(
          dataEntries: [
            for (var i = 0; i < kRadarDimensionKeys.length; i++)
              const RadarEntry(value: 100),
          ],
          fillColor: Colors.transparent,
          borderColor: Colors.transparent,
          borderWidth: 0,
          entryRadius: 0,
        ),
        RadarDataSet(
          dataEntries: entries,
          fillColor: ZenColors.brand.withValues(alpha: 0.16),
          borderColor: ZenColors.brand,
          borderWidth: 2,
          entryRadius: 3.5,
        ),
      ],
      radarBackgroundColor: Colors.transparent,
      radarBorderData: const BorderSide(color: ZenColors.line, width: 1),
      radarShape: RadarShape.polygon,
      getTitle: (index, angle) => RadarChartTitle(
        text: index >= 0 && index < kRadarDimensionKeys.length
            ? copy.radarShortLabel(kRadarDimensionKeys[index])
            : '',
        angle: angle,
      ),
      titleTextStyle: const TextStyle(
        color: ZenColors.ink,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
      titlePositionPercentageOffset: 0.18,
      tickCount: 4,
      ticksTextStyle: const TextStyle(fontSize: 0, color: Colors.transparent),
      tickBorderData: BorderSide(
        color: ZenColors.line.withValues(alpha: 0.65),
        width: 1,
      ),
      gridBorderData: const BorderSide(color: ZenColors.line, width: 1),
      radarTouchData: RadarTouchData(enabled: false),
      isMinValueAtCenter: true,
    );
  }
}

class _DimensionList extends StatelessWidget {
  const _DimensionList({required this.data, required this.copy});

  final DimensionRadarData data;
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final dimension in data.dimensions) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      radarDimensionVisual(dimension.key).icon,
                      size: 16,
                      color: radarDimensionVisual(dimension.key).color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    copy.radarDimensionLabel(dimension.key),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.ink,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  dimension.value == null
                      ? copy.text('charts.radar.unknownValue')
                      : '${formatChartNumber(dimension.value!, 1, copy)} / 100',
                  style: textTheme.labelMedium?.copyWith(
                    color: dimension.value == null
                        ? ZenColors.muted
                        : ZenColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

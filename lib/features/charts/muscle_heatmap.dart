/// Muscle heatmap card (P2.7 / F-007).
///
/// Renders the P2.10 M-WRK-03 group coverage insight as canonical muscle
/// groups grouped by canonical body area, using a custom-painted heat/pattern
/// cell per group. States, ids, labels, and body areas come from the engine
/// and taxonomy catalog; the chart never computes frequency, volume, or
/// muscle-group formulas itself.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'chart_copy.dart';
import 'chart_data.dart';
import 'chart_formatters.dart';
import 'chart_support_widgets.dart';
import 'chart_visuals.dart';

/// Card showing the M-WRK-03 muscle-group heatmap.
class MuscleHeatmapCard extends StatelessWidget {
  /// Creates a muscle heatmap card.
  const MuscleHeatmapCard({
    super.key,
    required this.data,
    required this.copy,
    this.onOpenMuscleGroup,
  });

  /// Heatmap mapping built from an M-WRK-03 insight.
  final MuscleHeatmapData data;

  /// Localized chart copy.
  final ChartCopy copy;

  /// Optional local callback to open the canonical group wiki entry.
  final ValueChanged<String>? onOpenMuscleGroup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasGrid = data.showsGroupGrid && data.groups.isNotEmpty;
    final metricLabel = copy.metricLabel(data.metricId);
    final value = data.value;
    final subtitle = [
      metricLabel,
      if (value != null) formatChartMetricValue(value, data.metricId, copy),
      formatChartWindow(data.window, copy),
    ].join(' · ');

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: muscleHeatmapSemantics(data, copy),
      child: ZenCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChartCardHeader(
              title: copy.text('charts.heatmap.title'),
              subtitle: subtitle,
              copy: copy,
              window: data.window,
              coverage: data.coverage,
              direction: data.direction,
            ),
            const SizedBox(height: 10),
            Text(
              copy.text('charts.heatmap.description'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            if (hasGrid) ...[
              if (data.displayState == AnalyticsDisplayState.insufficientData)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ChartNotice(
                    message: copy.text('charts.heatmap.insufficientMessage'),
                  ),
                ),
              if (data.displayState == AnalyticsDisplayState.noBaseline)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ChartNotice(
                    message: copy.text('charts.state.noBaseline'),
                  ),
                ),
              if (data.unresolvedEntries != null && data.unresolvedEntries! > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ChartNotice(
                    icon: Icons.help_outline,
                    message: copy.heatmapUnresolved(data.unresolvedEntries!),
                  ),
                ),
              for (final area in data.areas) ...[
                const SizedBox(height: 16),
                _BodyAreaSection(
                  area: area,
                  copy: copy,
                  onOpenMuscleGroup: onOpenMuscleGroup,
                ),
              ],
              const SizedBox(height: 18),
              _HeatLegend(copy: copy),
              if (data.importedSourceRowCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ChartNotice(
                    message: copy.importedExcluded(data.importedSourceRowCount),
                  ),
                ),
            ] else ...[
              const SizedBox(height: 16),
              _buildStatePanel(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatePanel() {
    if (data.displayState == AnalyticsDisplayState.empty) {
      return ChartStatePanel(
        icon: Icons.fitness_center,
        title: copy.text('charts.heatmap.emptyTitle'),
        message: copy.text('charts.heatmap.emptyMessage'),
      );
    }
    if (data.reasonCode == 'source_unreadable') {
      return ChartStatePanel(
        title: copy.text('charts.heatmap.unavailableTitle'),
        message: copy.text('charts.heatmap.unavailableMessage'),
      );
    }
    final unresolved = data.unresolvedEntries ?? 0;
    final base = data.reasonCode == null
        ? copy.text('charts.heatmap.insufficientMessage')
        : copy.reasonMessage(data.reasonCode);
    return ChartStatePanel(
      title: copy.text('charts.heatmap.insufficientTitle'),
      message: unresolved > 0
          ? '$base ${copy.heatmapUnresolved(unresolved)}'
          : base,
    );
  }
}

class _BodyAreaSection extends StatelessWidget {
  const _BodyAreaSection({
    required this.area,
    required this.copy,
    this.onOpenMuscleGroup,
  });

  final MuscleHeatmapAreaData area;
  final ChartCopy copy;
  final ValueChanged<String>? onOpenMuscleGroup;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: ChartChip(
            icon: bodyAreaIcon(area.id),
            label: area.label,
            iconColor: ZenColors.brand,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 600
                ? 4
                : width >= 420
                ? 3
                : 2;
            const spacing = 8.0;
            final cellWidth = (width - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final group in area.groups)
                  SizedBox(
                    width: cellWidth,
                    child: _MuscleHeatmapCell(
                      group: group,
                      copy: copy,
                      onTap: onOpenMuscleGroup == null
                          ? null
                          : () => onOpenMuscleGroup!(group.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MuscleHeatmapCell extends StatelessWidget {
  const _MuscleHeatmapCell({
    required this.group,
    required this.copy,
    this.onTap,
  });

  final MuscleHeatmapGroupData group;
  final ChartCopy copy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final visual = heatStateVisual(group.state);
    final stateLabel = copy.heatmapStateLabel(group.state);
    final textTheme = Theme.of(context).textTheme;
    final content = ExcludeSemantics(
      child: CustomPaint(
        painter: _HeatCellPainter(group.state),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(visual.icon, size: 16, color: visual.iconColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      group.displayName,
                      style: textTheme.labelMedium?.copyWith(
                        color: visual.ink,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                stateLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: visual.ink,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final keyed = KeyedSubtree(
      key: ValueKey('charts.heatmap.group.${group.id}'),
      child: content,
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: '${group.displayName}. $stateLabel',
      child: onTap == null
          ? keyed
          : InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: keyed,
            ),
    );
  }
}

class _HeatLegend extends StatelessWidget {
  const _HeatLegend({required this.copy});

  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    const states = [
      MuscleHeatmapGroupState.target,
      MuscleHeatmapGroupState.supporting,
      MuscleHeatmapGroupState.notLogged,
      MuscleHeatmapGroupState.unknown,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            copy.text('charts.heatmap.legendTitle'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            for (final state in states)
              _HeatLegendItem(state: state, copy: copy),
          ],
        ),
      ],
    );
  }
}

class _HeatLegendItem extends StatelessWidget {
  const _HeatLegendItem({required this.state, required this.copy});

  final MuscleHeatmapGroupState state;
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final visual = heatStateVisual(state);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: const Size(22, 16),
              painter: _HeatCellPainter(state),
            ),
          ),
          const SizedBox(width: 6),
          ExcludeSemantics(
            child: Icon(visual.icon, size: 14, color: ZenColors.ink),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              copy.heatmapStateLabel(state),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: ZenColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeatCellPainter extends CustomPainter {
  const _HeatCellPainter(this.state);

  final MuscleHeatmapGroupState state;

  @override
  void paint(Canvas canvas, Size size) {
    final visual = heatStateVisual(state);
    final radius = math.min(12.0, size.shortestSide / 2);
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(Offset.zero & size, Paint()..color = visual.fill);
    if (visual.hatch) {
      final hatchPaint = Paint()
        ..color = ZenColors.brand.withValues(alpha: 0.28)
        ..strokeWidth = 1.4;
      const step = 8.0;
      for (var x = -size.height; x < size.width + size.height; x += step) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          hatchPaint,
        );
      }
    }
    canvas.restore();
    final borderPaint = Paint()
      ..color = visual.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    if (visual.dotted) {
      _drawDashedRRect(canvas, rrect, borderPaint);
    } else {
      canvas.drawRRect(rrect, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeatCellPainter oldDelegate) =>
      oldDelegate.state != state;
}

void _drawDashedRRect(Canvas canvas, RRect rrect, Paint paint) {
  final path = Path()..addRRect(rrect);
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + 3.0, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance += 6.0;
    }
  }
}

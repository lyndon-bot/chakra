/// Shared chrome for P2.7 chart cards.
///
/// These widgets render localized titles, coverage/partial/direction chips,
/// notices, and calm empty/insufficient panels. Every semantic state is shown
/// with text and an icon, never color alone.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'chart_copy.dart';
import 'chart_formatters.dart';
import 'chart_visuals.dart';

/// Small label + icon chip used for chart metadata.
class ChartChip extends StatelessWidget {
  /// Creates a metadata chip.
  const ChartChip({
    super.key,
    required this.icon,
    required this.label,
    this.iconColor = ZenColors.muted,
  });

  /// Decorative icon paired with [label].
  final IconData icon;

  /// Visible label.
  final String label;

  /// Semantic icon tint (text remains ink on the warm chip).
  final Color iconColor;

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
          ExcludeSemantics(child: Icon(icon, size: 15, color: iconColor)),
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

/// Coverage chip with observed/expected text and status glyph.
class ChartCoverageChip extends StatelessWidget {
  /// Creates a coverage chip.
  const ChartCoverageChip({
    super.key,
    required this.coverage,
    required this.copy,
  });

  /// Engine coverage summary.
  final AnalyticsCoverage coverage;

  /// Localized chart copy.
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    return ChartChip(
      icon: coverageStatusIcon(coverage.status),
      label: formatChartCoverage(coverage, copy),
      iconColor: coverageStatusColor(coverage.status),
    );
  }
}

/// Direction chip using an arrow plus localized text.
class ChartDirectionChip extends StatelessWidget {
  /// Creates a direction chip.
  const ChartDirectionChip({
    super.key,
    required this.direction,
    required this.copy,
  });

  /// Engine-observed direction.
  final AnalyticsDirection direction;

  /// Localized chart copy.
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    return ChartChip(
      icon: directionIcon(direction),
      label:
          '${copy.directionLabel(direction)} · '
          '${copy.text('charts.vsPrevious')}',
      iconColor: ZenColors.ink,
    );
  }
}

/// Standard chart-card heading with metadata chips.
class ChartCardHeader extends StatelessWidget {
  /// Creates a chart header.
  const ChartCardHeader({
    super.key,
    required this.title,
    required this.copy,
    required this.window,
    required this.coverage,
    this.subtitle,
    this.direction,
  });

  /// Visible card title.
  final String title;

  /// Optional supporting line (metric/context).
  final String? subtitle;

  /// Localized copy.
  final ChartCopy copy;

  /// Engine window.
  final AnalyticsWindow window;

  /// Engine coverage.
  final AnalyticsCoverage coverage;

  /// Optional engine direction to display as an arrow + text chip.
  final AnalyticsDirection? direction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final direction = this.direction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.brandDeep,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChartCoverageChip(coverage: coverage, copy: copy),
            if (window.partial)
              ChartChip(
                icon: Icons.timelapse,
                label: copy.text('charts.partial'),
              ),
            if (direction != null)
              ChartDirectionChip(direction: direction, copy: copy),
          ],
        ),
      ],
    );
  }
}

/// Compact informational notice inside a chart card.
class ChartNotice extends StatelessWidget {
  /// Creates a notice.
  const ChartNotice({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
  });

  /// Visible message.
  final String message;

  /// Decorative icon.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: ZenColors.muted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// Calm empty/insufficient/unknown panel (never a zero or failure display).
class ChartStatePanel extends StatelessWidget {
  /// Creates a state panel.
  const ChartStatePanel({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.info_outline,
  });

  /// Short panel title.
  final String title;

  /// Neutral explanation.
  final String message;

  /// Panel icon.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: ZenInfoCard(icon: icon, title: title, message: message),
    );
  }
}

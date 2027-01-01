/// Inline P2.11 insight card (F-016).
///
/// Renders one P2.10 insight using engine-provided values, windows, baselines,
/// coverage, display states, action refs, context refs, and copy key. The
/// widget never computes a metric, baseline, coverage ratio, or domain score.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'insight_contributor_sheet.dart';
import 'insight_copy.dart';
import 'insight_data.dart';
import 'insight_formatters.dart';
import 'insight_visuals.dart';
import '../../theme/zen_buttons.dart';

/// Read-only inline card for one insight.
class InsightCardView extends StatelessWidget {
  /// Creates an insight card.
  const InsightCardView({
    super.key,
    required this.data,
    required this.copy,
    this.contributorLoader,
    this.onOpenAction,
  });

  /// Engine-derived card data.
  final InsightCardData data;

  /// Localized insight copy.
  final InsightCopy copy;

  /// Optional provenance loader; production views inject the service.
  final InsightContributorLoader? contributorLoader;

  /// Optional host deep-link callback for a contributor row.
  final ValueChanged<InsightActionRecord>? onOpenAction;

  void _openDetails(BuildContext context, {AnalyticsSourceRef? focusRef}) {
    showInsightContributorSheet(
      context: context,
      data: data,
      copy: copy,
      contributorLoader: contributorLoader,
      focusRef: focusRef,
      onOpenAction: onOpenAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final value = data.value;
    final baseline = data.baseline;
    final target = data.target;
    final hasValue = value != null;
    final isStatePanel =
        data.displayState == AnalyticsDisplayState.empty ||
        data.displayState == AnalyticsDisplayState.insufficientData ||
        (data.displayState == AnalyticsDisplayState.ready && !hasValue);
    final visibleActionRefs = data.actionRefs.take(3).toList(growable: false);
    final visibleContextRefs = data.contextRefs.take(3).toList(growable: false);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: insightSemantics(data, copy),
      child: ZenCard(
        key: ValueKey<String>('insight-card-${data.metricId}'),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          copy.metricLabel(data.metricId),
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ZenColors.brandDeep,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatInsightDescriptor(data, copy),
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InsightChip(
                  icon: insightCoverageIcon(data.coverage.status),
                  iconColor: insightCoverageColor(data.coverage.status),
                  label:
                      '${copy.text('insights.coverage')}: '
                      '${formatInsightCoverage(data.coverage, copy)}',
                ),
                if (data.isPartial)
                  _InsightChip(
                    icon: Icons.timelapse,
                    label: copy.text('insights.partial'),
                  ),
                if (data.direction != null)
                  _InsightChip(
                    icon: insightDirectionIcon(data.direction!),
                    label: copy.directionLabel(data.direction!),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (isStatePanel)
              _StatePanel(
                title: data.displayState == AnalyticsDisplayState.empty
                    ? copy.text('insights.state.empty')
                    : data.displayState == AnalyticsDisplayState.ready
                    ? copy.text('insights.state.unknown')
                    : copy.stateLabel(data.displayState),
                message: data.displayState == AnalyticsDisplayState.ready
                    ? copy.text('insights.reason.generic')
                    : formatInsightStateMessage(data, copy),
                icon: data.displayState == AnalyticsDisplayState.empty
                    ? Icons.remove_circle_outline
                    : Icons.info_outline,
              )
            else ...[
              if (hasValue) ...[
                Text(
                  copy.text('insights.current'),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                ZenAnimatedNumber(
                  value: value,
                  formatter: (animated) => formatInsightMetricValue(
                    animated.toDouble(),
                    data.metricId,
                    copy,
                  ),
                  textKey: ValueKey<String>('insight-value-${data.metricId}'),
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                    height: 1.1,
                  ),
                ),
              ],
              if (baseline != null) ...[
                const SizedBox(height: 10),
                _ComparisonLine(
                  label:
                      '${copy.text('insights.previous')} · '
                      '${formatInsightWindow(baseline.window, copy)}',
                  value: formatInsightMetricValue(
                    baseline.value,
                    data.metricId,
                    copy,
                  ),
                ),
              ],
              if (target != null) ...[
                const SizedBox(height: 6),
                _ComparisonLine(
                  label: copy.text('insights.target'),
                  value: formatInsightTarget(target, copy),
                ),
              ],
              if (data.displayState == AnalyticsDisplayState.noBaseline) ...[
                const SizedBox(height: 10),
                _InsightNotice(
                  icon: Icons.timelapse,
                  message: copy.text('insights.noBaseline.message'),
                ),
              ],
            ],
            if (data.importedSourceRowCount > 0) ...[
              const SizedBox(height: 10),
              _InsightNotice(
                icon: Icons.call_split,
                message: copy.importedExcluded(data.importedSourceRowCount),
              ),
            ],
            if (data.actionRefCount > 0) ...[
              const SizedBox(height: 14),
              Text(
                copy.text('insights.contributors.title'),
                style: textTheme.labelLarge?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (data.actionRefs.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ref in visibleActionRefs)
                      ActionChip(
                        key: ValueKey<String>(
                          'insight-action-chip-${ref.type.name}-${ref.sourceId}',
                        ),
                        avatar: ExcludeSemantics(
                          child: Icon(
                            insightActionIcon(ref.type),
                            size: 16,
                            color: ZenColors.brandDeep,
                          ),
                        ),
                        label: Text(
                          copy.actionRefLabel(ref.type, ref.sourceId),
                        ),
                        backgroundColor: ZenColors.surfaceWarm,
                        side: const BorderSide(color: ZenColors.line),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onPressed: () => _openDetails(context, focusRef: ref),
                      ),
                  ],
                ),
              ],
              if (data.actionRefCount > visibleActionRefs.length) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ZenTextButton.icon(
                    key: ValueKey<String>(
                      'insight-view-contributors-${data.metricId}',
                    ),
                    onPressed: () => _openDetails(context),
                    icon: const Icon(Icons.list_alt_outlined, size: 18),
                    label: Text(
                      copy.viewContributorsLabel(data.actionRefCount),
                    ),
                  ),
                ),
              ],
            ],
            if (data.contextRefs.isNotEmpty && data.contextConsentEnabled) ...[
              const SizedBox(height: 14),
              Text(
                copy.text('insights.context.title'),
                style: textTheme.labelLarge?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                copy.text('insights.context.note'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ref in visibleContextRefs)
                    ActionChip(
                      key: ValueKey<String>(
                        'insight-context-chip-${ref.screenId}-${ref.eventId}',
                      ),
                      avatar: const ExcludeSemantics(
                        child: Icon(
                          Icons.touch_app_outlined,
                          size: 16,
                          color: ZenColors.muted,
                        ),
                      ),
                      label: Text(
                        formatInsightContextRecord(
                          InsightContextRecord(
                            eventId: ref.eventId,
                            screenId: ref.screenId,
                            localDate: ref.localDate,
                            occurredAtUtc: null,
                          ),
                          copy,
                        ),
                      ),
                      backgroundColor: ZenColors.surface,
                      side: const BorderSide(color: ZenColors.line),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onPressed: () => _openDetails(context),
                    ),
                ],
              ),
              if (data.contextRefs.length > visibleContextRefs.length) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ZenTextButton(
                    onPressed: () => _openDetails(context),
                    child: Text(copy.text('insights.context.view')),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: ZenTextButton.icon(
                key: ValueKey<String>('insight-details-${data.metricId}'),
                onPressed: () => _openDetails(context),
                icon: const Icon(Icons.info_outline, size: 18),
                label: Text(copy.text('insights.details')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightChip extends StatelessWidget {
  const _InsightChip({
    required this.icon,
    required this.label,
    this.iconColor = ZenColors.muted,
  });

  final IconData icon;
  final String label;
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

class _ComparisonLine extends StatelessWidget {
  const _ComparisonLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            color: ZenColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _InsightNotice extends StatelessWidget {
  const _InsightNotice({required this.message, this.icon = Icons.info_outline});

  final String message;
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

class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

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
          ExcludeSemantics(
            child: Icon(icon, size: 20, color: ZenColors.brandDeep),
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

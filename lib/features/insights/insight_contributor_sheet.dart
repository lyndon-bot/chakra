/// Contributor detail sheet for one P2.11 insight.
///
/// Shows the engine's metric/window/coverage/copy-key provenance, resolved
/// contributing action refs, and opt-in local usage context in separate
/// sections. It reads source provenance through the injected loader only; it
/// never writes usage events or health logs.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/analytics_source_repository.dart';
import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'insight_copy.dart';
import 'insight_data.dart';
import 'insight_formatters.dart';
import 'insight_visuals.dart';
import '../../theme/zen_buttons.dart';

/// Opens the contributor detail bottom sheet for [data].
Future<void> showInsightContributorSheet({
  required BuildContext context,
  required InsightCardData data,
  required InsightCopy copy,
  InsightContributorLoader? contributorLoader,
  AnalyticsSourceRef? focusRef,
  ValueChanged<InsightActionRecord>? onOpenAction,
}) {
  ZenSoundScope.play(context, ZenSoundEvent.cardExpand);
  final loader =
      contributorLoader ??
      (card) async => InsightContributorData.unresolvedFromCard(card);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZenColors.paper,
    builder: (sheetContext) => _InsightContributorSheet(
      data: data,
      copy: copy,
      loader: loader,
      focusRef: focusRef,
      onOpenAction: onOpenAction,
    ),
  );
}

class _InsightContributorSheet extends StatefulWidget {
  const _InsightContributorSheet({
    required this.data,
    required this.copy,
    required this.loader,
    required this.focusRef,
    required this.onOpenAction,
  });

  final InsightCardData data;
  final InsightCopy copy;
  final InsightContributorLoader loader;
  final AnalyticsSourceRef? focusRef;
  final ValueChanged<InsightActionRecord>? onOpenAction;

  @override
  State<_InsightContributorSheet> createState() =>
      _InsightContributorSheetState();
}

class _InsightContributorSheetState extends State<_InsightContributorSheet> {
  late Future<InsightContributorData> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader(widget.data);
  }

  void _retry() {
    setState(() {
      _future = widget.loader(widget.data);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final data = widget.data;
    final copy = widget.copy;
    final media = MediaQuery.of(context);
    return SafeArea(
      key: const ValueKey<String>('insight-contributor-sheet'),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ZenColors.brandDeep,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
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
                  const SizedBox(width: 8),
                  IconButton(
                    key: const Key('insight-contributor-close'),
                    tooltip: copy.text('insights.close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaChip(
                    icon: insightCoverageIcon(data.coverage.status),
                    iconColor: insightCoverageColor(data.coverage.status),
                    label:
                        '${copy.text('insights.coverage')}: '
                        '${formatInsightCoverage(data.coverage, copy)}',
                  ),
                  if (data.isPartial)
                    _MetaChip(
                      icon: Icons.timelapse,
                      label: copy.text('insights.partial'),
                    ),
                  if (data.direction != null)
                    _MetaChip(
                      icon: insightDirectionIcon(data.direction!),
                      label: copy.directionLabel(data.direction!),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ZenCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        copy.text('insights.about.title'),
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ZenColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _DetailLine(
                      label: copy.text('insights.about.metricId'),
                      value: data.metricId,
                    ),
                    _DetailLine(
                      label: copy.text('insights.about.window'),
                      value: formatInsightWindow(
                        data.window,
                        copy,
                        includePartial: true,
                      ),
                    ),
                    _DetailLine(
                      label: copy.text('insights.about.coverage'),
                      value: formatInsightCoverage(data.coverage, copy),
                    ),
                    _DetailLine(
                      label: copy.text('insights.about.actions'),
                      value: copy.actionCount(data.actionRefCount),
                    ),
                    _DetailLine(
                      label: copy.text('insights.about.context'),
                      value: data.contextConsentEnabled
                          ? copy.contextCount(data.contextRefs.length)
                          : copy.text('insights.context.consentOff'),
                    ),
                    _DetailLine(
                      label: copy.text('insights.about.copyKey'),
                      value: data.copyKey,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      copy.text('insights.methodNote'),
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ZenCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        copy.text('insights.contributors.title'),
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ZenColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      copy.text('insights.contributors.subtitle'),
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<InsightContributorData>(
                      future: _future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return _LoadingRow(
                            label: copy.text('insights.contributors.loading'),
                          );
                        }
                        if (snapshot.hasError || snapshot.data == null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                copy.text('insights.contributors.error'),
                                style: textTheme.bodyMedium?.copyWith(
                                  color: ZenColors.error,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ZenOutlinedButton.icon(
                                key: const Key('insight-contributors-retry'),
                                onPressed: _retry,
                                icon: const Icon(Icons.refresh),
                                label: Text(copy.text('insights.retry')),
                              ),
                            ],
                          );
                        }
                        final result = snapshot.data!;
                        return _ContributorsList(
                          result: result,
                          copy: copy,
                          focusRef: widget.focusRef,
                          onOpenAction: widget.onOpenAction,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _ContextSection(
                data: data,
                copy: copy,
                future: _future,
                onRetry: _retry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContributorsList extends StatelessWidget {
  const _ContributorsList({
    required this.result,
    required this.copy,
    required this.focusRef,
    required this.onOpenAction,
  });

  final InsightContributorData result;
  final InsightCopy copy;
  final AnalyticsSourceRef? focusRef;
  final ValueChanged<InsightActionRecord>? onOpenAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final records = result.actionRecords;
    final children = <Widget>[];
    if (records.isEmpty) {
      if (result.actionRefCount > 0) {
        children.add(
          Text(
            copy.actionCount(result.actionRefCount),
            style: textTheme.labelLarge?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
        if (result.isCapped) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                copy.cappedContributors(
                  result.listedActionRefs,
                  result.actionRefCount,
                ),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ),
          );
        }
        if (result.missingActionRefs > 0) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                copy.missingContributors(result.missingActionRefs),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ),
          );
        }
        children.add(const SizedBox(height: 6));
      }
      children.add(
        Text(
          copy.text('insights.contributors.empty'),
          key: const ValueKey<String>('insight-contributors-empty'),
          style: textTheme.bodyMedium?.copyWith(
            color: ZenColors.muted,
            height: 1.4,
          ),
        ),
      );
    } else {
      children.add(
        Text(
          copy.actionCount(result.actionRefCount),
          style: textTheme.labelLarge?.copyWith(
            color: ZenColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      const SizedBox(height: 4);
      if (result.isCapped) {
        children.add(
          Text(
            copy.cappedContributors(
              result.listedActionRefs,
              result.actionRefCount,
            ),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        );
      }
      if (result.missingActionRefs > 0) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              copy.missingContributors(result.missingActionRefs),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
          ),
        );
      }
      children.add(const SizedBox(height: 6));
      for (final record in records) {
        final selected = focusRef == record.ref;
        final date = formatInsightActionRecord(record, copy);
        final row = _ActionRow(
          key: ValueKey<String>(
            'insight-action-${record.ref.type.name}-${record.ref.sourceId}',
          ),
          record: record,
          title: copy.actionRefLabel(record.ref.type, record.ref.sourceId),
          subtitle: date,
          selected: selected,
          selectedLabel: copy.text('insights.contributors.selected'),
        );
        if (onOpenAction != null) {
          children.add(
            InkWell(
              onTap: () => onOpenAction!(record),
              borderRadius: BorderRadius.circular(12),
              child: row,
            ),
          );
        } else {
          children.add(row);
        }
      }
    }
    return Column(
      key: const ValueKey<String>('insight-contributor-actions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.record,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.selectedLabel,
  });

  final InsightActionRecord record;
  final String title;
  final String subtitle;
  final bool selected;
  final String selectedLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? ZenColors.surfaceWarm : ZenColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: selected ? ZenColors.brand : ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              insightActionIcon(record.ref.type),
              size: 18,
              color: ZenColors.brandDeep,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (selected)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                selectedLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.brandDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ContextSection extends StatelessWidget {
  const _ContextSection({
    required this.data,
    required this.copy,
    required this.future,
    required this.onRetry,
  });

  final InsightCardData data;
  final InsightCopy copy;
  final Future<InsightContributorData> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const ValueKey<String>('insight-contributor-context'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              copy.text('insights.context.title'),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.text('insights.context.subtitle'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.text('insights.context.note'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          FutureBuilder<InsightContributorData>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return _LoadingRow(
                  label: copy.text('insights.context.loading'),
                );
              }
              if (snapshot.hasError || snapshot.data == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.text('insights.contributors.error'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ZenOutlinedButton.icon(
                      key: const Key('insight-context-retry'),
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: Text(copy.text('insights.retry')),
                    ),
                  ],
                );
              }
              final result = snapshot.data!;
              if (!result.contextConsentEnabled) {
                return Text(
                  copy.text('insights.context.consentOff'),
                  key: const ValueKey<String>('insight-context-consent-off'),
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                );
              }
              if (result.contextRecords.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.text('insights.context.empty'),
                      key: const ValueKey<String>('insight-context-empty'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                    if (result.missingContextRefs > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          copy.missingContext(result.missingContextRefs),
                          style: textTheme.bodySmall?.copyWith(
                            color: ZenColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.contextCount(result.contextRecords.length),
                    style: textTheme.labelLarge?.copyWith(
                      color: ZenColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (result.missingContextRefs > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        copy.missingContext(result.missingContextRefs),
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  for (final record in result.contextRecords)
                    _ContextRow(record: record, copy: copy),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ContextRow extends StatelessWidget {
  const _ContextRow({required this.record, required this.copy});

  final InsightContextRecord record;
  final InsightCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.touch_app_outlined,
              size: 18,
              color: ZenColors.muted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              formatInsightContextRecord(record, copy),
              style: textTheme.bodyMedium?.copyWith(color: ZenColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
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

class _LoadingRow extends StatelessWidget {
  const _LoadingRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
          ),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.ink,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

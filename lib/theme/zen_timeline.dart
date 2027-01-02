import 'package:flutter/material.dart';

import 'zen_animations.dart';
import 'zen_tokens.dart';

/// One event on a [ZenTimeline].
///
/// The host supplies [child] so timelines can render compact ledger rows,
/// richer log rows, or interactive session entries while sharing the same rail,
/// node, spacing, and staggered entrance.
class ZenTimelineEntry {
  /// Creates a timeline entry.
  const ZenTimelineEntry({
    this.key,
    required this.icon,
    required this.accent,
    required this.child,
    this.semanticsLabel,
  });

  /// Stable key for the entry row.
  final Key? key;

  /// Node icon.
  final IconData icon;

  /// Node accent color.
  final Color accent;

  /// Entry content, rendered to the right of the rail.
  final Widget child;

  /// Optional accessible summary. When supplied, the visual child is excluded
  /// from semantics so the event is announced once with a complete sentence.
  final String? semanticsLabel;
}

/// A vertical event timeline with a thin rail, icon nodes, and a quiet
/// staggered entrance.
///
/// The rail is decorative and excluded from semantics. Entries are optional
/// interactive; a supplied [ZenTimelineEntry.semanticsLabel] wraps the content
/// in one labelled semantics container. Reduced motion renders immediately.
class ZenTimeline extends StatelessWidget {
  /// Creates a timeline.
  const ZenTimeline({
    super.key,
    required this.entries,
    this.nodeSize = 30,
    this.railWidth = 36,
    this.bottomPadding = 18,
    this.animateEntrance = true,
  });

  /// Entries in display order.
  final List<ZenTimelineEntry> entries;

  /// Diameter of each icon node.
  final double nodeSize;

  /// Width reserved for the rail and node.
  final double railWidth;

  /// Space between entries.
  final double bottomPadding;

  /// Whether entries stagger in on first build.
  final bool animateEntrance;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < entries.length; index++)
          _ZenTimelineRow(
            key: entries[index].key,
            entry: entries[index],
            first: index == 0,
            last: index == entries.length - 1,
            index: index,
            nodeSize: nodeSize,
            railWidth: railWidth,
            bottomPadding: bottomPadding,
            animateEntrance: animateEntrance,
          ),
      ],
    );
  }
}

class _ZenTimelineRow extends StatelessWidget {
  const _ZenTimelineRow({
    super.key,
    required this.entry,
    required this.first,
    required this.last,
    required this.index,
    required this.nodeSize,
    required this.railWidth,
    required this.bottomPadding,
    required this.animateEntrance,
  });

  final ZenTimelineEntry entry;
  final bool first;
  final bool last;
  final int index;
  final double nodeSize;
  final double railWidth;
  final double bottomPadding;
  final bool animateEntrance;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Widget content = entry.semanticsLabel == null
        ? entry.child
        : Semantics(
            container: true,
            label: entry.semanticsLabel,
            child: ExcludeSemantics(child: entry.child),
          );
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: railWidth,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (!first)
                    Positioned(
                      top: 0,
                      bottom: null,
                      height: 4 + nodeSize / 2,
                      child: Container(width: 1.5, color: ZenColors.line),
                    ),
                  if (!last)
                    Positioned(
                      top: 4 + nodeSize / 2,
                      bottom: 0,
                      child: Container(width: 1.5, color: ZenColors.line),
                    ),
                  Positioned(
                    top: 4,
                    child: Container(
                      width: nodeSize,
                      height: nodeSize,
                      decoration: BoxDecoration(
                        color: entry.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: entry.accent.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Icon(
                        entry.icon,
                        size: nodeSize * 0.54,
                        color: entry.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomPadding),
              child: content,
            ),
          ),
        ],
      ),
    );
    if (!animateEntrance || reduceMotion) return row;
    return ZenReveal(
      duration: const Duration(milliseconds: 360),
      delay: Duration(milliseconds: 40 * index.clamp(0, 7)),
      beginOffset: const Offset(0, 0.02),
      beginScale: 1,
      child: row,
    );
  }
}

/// Compact title/detail/meta row with an optional right-aligned [trailing].
///
/// Use inside [ZenTimeline] entries for ledger and log previews.
class ZenTimelineTextItem extends StatelessWidget {
  /// Creates a timeline text row.
  const ZenTimelineTextItem({
    super.key,
    required this.title,
    this.detail,
    this.meta,
    this.trailing,
    this.titleMaxLines = 1,
  });

  /// Primary event label.
  final String title;

  /// Optional supporting detail.
  final String? detail;

  /// Optional date/time context, placed below the title/detail.
  final String? meta;

  /// Optional trailing value or action.
  final Widget? trailing;

  /// Maximum lines for the primary label.
  final int titleMaxLines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: titleMaxLines,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  detail!,
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
              if (meta != null) ...[
                const SizedBox(height: 4),
                Text(
                  meta!,
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.muted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          Padding(padding: const EdgeInsets.only(top: 1), child: trailing!),
        ],
      ],
    );
  }
}

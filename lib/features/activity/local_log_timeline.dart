import 'package:flutter/material.dart';

import '../../theme/zen_timeline.dart';
import '../../theme/zen_tokens.dart';
import 'local_logs.dart';

/// Maps local log families to their timeline node icon.
IconData localLogKindIcon(LocalLogKind kind) => switch (kind) {
  LocalLogKind.workout => Icons.fitness_center_rounded,
  LocalLogKind.meal => Icons.restaurant_rounded,
  LocalLogKind.sleep => Icons.bedtime_rounded,
  LocalLogKind.water => Icons.water_drop_rounded,
};

/// Maps local log families to their timeline node accent.
Color localLogKindAccent(LocalLogKind kind) => switch (kind) {
  LocalLogKind.workout => ZenColors.brand,
  LocalLogKind.meal => ZenColors.clay,
  LocalLogKind.sleep => ZenColors.vitality,
  LocalLogKind.water => ZenColors.info,
};

/// Timeline presentation for [LocalLogEntry] rows.
class LocalLogTimeline extends StatelessWidget {
  /// Creates a local log timeline.
  const LocalLogTimeline({
    super.key,
    required this.entries,
    this.animateEntrance = true,
  });

  /// Entries already sorted newest first.
  final List<LocalLogEntry> entries;

  /// Whether rows stagger in on first build.
  final bool animateEntrance;

  @override
  Widget build(BuildContext context) {
    return ZenTimeline(
      animateEntrance: animateEntrance,
      entries: [
        for (final entry in entries)
          ZenTimelineEntry(
            key: ValueKey<String>('local-log${entry.id}'),
            icon: localLogKindIcon(entry.kind),
            accent: localLogKindAccent(entry.kind),
            semanticsLabel:
                '${entry.title}. ${entry.detail}. ${entry.dayLabel}.',
            child: ZenTimelineTextItem(
              title: entry.title,
              detail: entry.detail,
              meta: entry.dayLabel,
            ),
          ),
      ],
    );
  }
}

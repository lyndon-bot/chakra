import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../theme/zen_timeline.dart';
import '../../theme/zen_tokens.dart';
import 'economy_format.dart';

/// Icon for a ledger transaction kind in the recent-ledger timeline.
IconData zenTransactionKindIcon(ZenTransactionKind kind) => switch (kind) {
  ZenTransactionKind.workout => Icons.fitness_center_rounded,
  ZenTransactionKind.mealColors => Icons.restaurant_rounded,
  ZenTransactionKind.sleepTarget => Icons.bedtime_rounded,
  ZenTransactionKind.hydrationTarget => Icons.water_drop_rounded,
  ZenTransactionKind.weeklyAttendance => Icons.calendar_month_rounded,
  ZenTransactionKind.blindSpotFreeWeek => Icons.visibility_rounded,
  ZenTransactionKind.retroactiveLog => Icons.history_rounded,
  ZenTransactionKind.philosophyCard => Icons.auto_stories_rounded,
  ZenTransactionKind.decoration => Icons.spa_rounded,
  ZenTransactionKind.spend => Icons.remove_circle_outline_rounded,
};

/// Accent for a ledger transaction kind in the recent-ledger timeline.
Color zenTransactionKindAccent(ZenTransactionKind kind) => switch (kind) {
  ZenTransactionKind.workout => ZenColors.brand,
  ZenTransactionKind.mealColors => ZenColors.clay,
  ZenTransactionKind.sleepTarget => ZenColors.vitality,
  ZenTransactionKind.hydrationTarget => ZenColors.info,
  ZenTransactionKind.weeklyAttendance => ZenColors.gold,
  ZenTransactionKind.blindSpotFreeWeek => ZenColors.posture,
  ZenTransactionKind.retroactiveLog => ZenColors.muted,
  ZenTransactionKind.philosophyCard => ZenColors.gold,
  ZenTransactionKind.decoration => ZenColors.brand,
  ZenTransactionKind.spend => ZenColors.error,
};

/// Recent ledger entries rendered as a compact vertical timeline.
///
/// Entries are expected newest first (the repository's normal watch order).
/// The host controls the number of rows and the show-all affordance.
class ZenLedgerTimeline extends StatelessWidget {
  /// Creates a ledger timeline.
  const ZenLedgerTimeline({
    super.key,
    required this.entries,
    this.animateEntrance = true,
  });

  /// Ledger entries in display order.
  final List<ZenLedgerEntry> entries;

  /// Whether entries stagger in on first build.
  final bool animateEntrance;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenTimeline(
      animateEntrance: animateEntrance,
      entries: [
        for (final entry in entries)
          ZenTimelineEntry(
            key: ValueKey<int>(entry.id),
            icon: zenTransactionKindIcon(entry.kind),
            accent: zenTransactionKindAccent(entry.kind),
            semanticsLabel:
                '${zenTransactionKindLabel(entry.kind)}'
                '${zenLedgerEntryDetail(entry) == null ? '' : ', ${zenLedgerEntryDetail(entry)}'}'
                ', ${zenLocalDateLabel(entry.localDate)}, '
                '${zenLedgerAmountSemantics(entry.amount)}',
            child: ZenTimelineTextItem(
              title: zenTransactionKindLabel(entry.kind),
              detail: zenLedgerEntryDetail(entry),
              meta: zenLocalDateLabel(entry.localDate),
              trailing: Text(
                zenLedgerAmountText(entry.amount),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: entry.amount > 0 ? ZenColors.success : ZenColors.error,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

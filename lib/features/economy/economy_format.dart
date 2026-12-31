/// Display helpers for the P2.5 economy scoreboard.
///
/// These helpers format already-decided ledger kinds and amounts. They never
/// compute rewards, streaks, balances, or target hits; those come from the
/// approved D-07 domain and repository read models.
library;

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/workout_types.dart';

/// User-facing label for a D-07 transaction kind.
String zenTransactionKindLabel(ZenTransactionKind kind) {
  return switch (kind) {
    ZenTransactionKind.workout => 'Workout',
    ZenTransactionKind.mealColors => 'Meal · 3+ colors',
    ZenTransactionKind.sleepTarget => 'Sleep target',
    ZenTransactionKind.hydrationTarget => 'Hydration target',
    ZenTransactionKind.weeklyAttendance => 'Weekly full attendance',
    ZenTransactionKind.blindSpotFreeWeek => 'Blind-spot-free week',
    ZenTransactionKind.retroactiveLog => 'Retroactive log',
    ZenTransactionKind.philosophyCard => 'Philosophy card',
    ZenTransactionKind.decoration => 'Monkey decoration',
    ZenTransactionKind.spend => 'Spend',
  };
}

/// User-facing label for an effort tier.
String zenEffortLabel(EffortTier effort) {
  return switch (effort) {
    EffortTier.light => 'Light',
    EffortTier.steady => 'Steady',
    EffortTier.hard => 'Hard',
  };
}

/// Signed ledger amount text, always showing the sign.
String zenLedgerAmountText(int amount) {
  if (amount > 0) return '+$amount';
  if (amount < 0) return '-${-amount}';
  return '0';
}

/// Spoken description of a signed amount in Zen Coins.
String zenLedgerAmountSemantics(int amount) {
  if (amount > 0) return '$amount Zen Coins earned';
  if (amount < 0) return '${-amount} Zen Coins spent';
  return 'zero Zen Coins';
}

/// Secondary entry detail from optional exercise/effort context.
String? zenLedgerEntryDetail(ZenLedgerEntry entry) {
  final parts = <String>[];
  final exerciseName = entry.exerciseName;
  if (exerciseName != null && exerciseName.trim().isNotEmpty) {
    parts.add(exerciseName);
  } else {
    final exerciseId = entry.exerciseId;
    if (exerciseId != null && exerciseId.trim().isNotEmpty) {
      parts.add(_humanizeIdentifier(exerciseId));
    }
  }
  final effort = entry.effort;
  if (effort != null) parts.add(zenEffortLabel(effort));
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}

/// Local date display in the stable civil `YYYY-MM-DD` form.
String zenLocalDateLabel(LocalDate date) => date.iso8601;

/// Week-range display label.
String zenWeekRangeLabel(LocalDate start, LocalDate end) {
  return '${start.iso8601} – ${end.iso8601}';
}

String _humanizeIdentifier(String value) {
  final parts = value.split('_').where((part) => part.isNotEmpty);
  if (parts.isEmpty) return value;
  return parts
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

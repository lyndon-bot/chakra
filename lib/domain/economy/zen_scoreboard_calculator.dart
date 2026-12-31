/// D-07 scoreboard computations from the append-only ledger.
///
/// The balance is always the sum of ledger entries; `balance_after` is never
/// authoritative. Completed-practice count, the workout streak, and the last
/// workout local date derive only from positive `workout` ledger entries,
/// which are created exclusively by explicit in-app completions with a known
/// Light/Steady/Hard effort tag. Imported/starter history never creates ledger
/// entries, so it can never contribute here. This is the approved domain
/// output consumed by `EconomyRepository.readScoreboard`; repositories and
/// widgets do not recompute the formula.
library;

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/local_day.dart';
import 'zen_coin_rules.dart';

/// Computes the D-07 scoreboard from ledger entries.
final class ZenScoreboardCalculator {
  /// Creates the stateless calculator.
  const ZenScoreboardCalculator();

  /// Builds the scoreboard at [today] from [entries].
  ZenScoreboard compute({
    required Iterable<ZenLedgerEntry> entries,
    required LocalDate today,
  }) {
    var balance = 0;
    var totalEarned = 0;
    var totalSpent = 0;
    var completedPracticeCount = 0;
    final workoutDates = <LocalDate>{};
    LocalDate? lastWorkoutLocalDate;

    for (final entry in entries) {
      balance += entry.amount;
      if (entry.amount > 0) {
        totalEarned += entry.amount;
      } else if (entry.amount < 0) {
        totalSpent += -entry.amount;
      }
      if (entry.kind == ZenTransactionKind.workout && entry.amount > 0) {
        completedPracticeCount++;
        workoutDates.add(entry.localDate);
        if (lastWorkoutLocalDate == null ||
            entry.localDate.isAfter(lastWorkoutLocalDate)) {
          lastWorkoutLocalDate = entry.localDate;
        }
      }
    }

    return ZenScoreboard(
      balance: balance,
      totalEarned: totalEarned,
      totalSpent: totalSpent,
      completedPracticeCount: completedPracticeCount,
      currentWorkoutStreak: zenWorkoutStreak(
        workoutDates: workoutDates,
        today: today,
      ),
      lastWorkoutLocalDate: lastWorkoutLocalDate,
    );
  }
}

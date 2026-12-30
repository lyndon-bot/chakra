/// Local hydration progress domain for F-011.
///
/// This is a read model for the current local day only: it sums manual cup
/// rows, compares them with the current profile water target, and exposes
/// progress for the sleep/water module UI. It is not the analytics M-HYD-01
/// metric and it never awards Zen Coins, streaks, or milestones. D-07 target
/// hits belong to the economy domain (P2.5); imported rows are excluded from
/// manual progress, matching the imported-history rule.
library;

import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';

/// One local day's hydration progress from source rows and the current target.
final class HydrationProgress {
  const HydrationProgress({
    required this.localDate,
    required this.manualCups,
    required this.importedCups,
    required this.targetCups,
    required this.cupMl,
  });

  /// Builds the progress snapshot. A missing or zero water target means
  /// "no target" and never a zero-cup failure.
  factory HydrationProgress.fromDay(HydrationDay day, UserProfile? profile) {
    var manualCups = 0;
    var importedCups = 0;
    for (final log in day.logs) {
      switch (log.origin) {
        case RecordOrigin.manual:
          manualCups += log.cups;
        case RecordOrigin.imported:
          importedCups += log.cups;
      }
    }
    final rawTarget = profile?.waterTargetCups;
    final targetCups = rawTarget != null && rawTarget > 0 ? rawTarget : null;
    return HydrationProgress(
      localDate: day.localDate,
      manualCups: manualCups,
      importedCups: importedCups,
      targetCups: targetCups,
      cupMl: profile?.cupMl,
    );
  }

  /// The local day represented by this snapshot.
  final LocalDate localDate;

  /// Cups logged with manual origin for the day.
  final int manualCups;

  /// Imported cups kept separate from manual progress.
  final int importedCups;

  /// Current valid daily target, or `null` when absent/invalid.
  final int? targetCups;

  /// Configured cup volume in millilitres, when the profile is available.
  final int? cupMl;

  /// Whether a valid daily target exists.
  bool get hasTarget => targetCups != null;

  /// Whether the manual cup total meets or exceeds the target; `null` when no
  /// valid target exists (unknown is not false or zero).
  bool? get targetMet {
    final target = targetCups;
    if (target == null) return null;
    return manualCups >= target;
  }

  /// Clamped 0–1 progress ratio, or `null` when there is no valid target.
  double? get progressRatio {
    final target = targetCups;
    if (target == null) return null;
    final ratio = manualCups / target;
    return ratio > 1 ? 1.0 : ratio;
  }

  /// Cups still below the target, clamped at zero; `null` when no valid target.
  int? get remainingCups {
    final target = targetCups;
    if (target == null) return null;
    final remaining = target - manualCups;
    return remaining < 0 ? 0 : remaining;
  }
}

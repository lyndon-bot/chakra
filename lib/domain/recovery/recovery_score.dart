/// D-08 per-night recovery score domain.
///
/// This is the single implementation of the accepted D-08 formula:
///
/// ```text
/// D = 100 × min(1, duration / target_min, target_max / duration)
/// Q = 20 × quality_score
/// F = 20 × recovery_feeling
/// R = 0.4 × D + 0.35 × Q + 0.25 × F
/// ```
///
/// All three components are required. Missing or invalid inputs produce a
/// `null` score with a reason; they never zero-fill or renormalize the
/// weights. The final score is rounded half-up to one decimal using exact
/// rational arithmetic so binary floating-point ties cannot round down.
///
/// Target bounds come from the current local profile (`sleep_target_min` and
/// `sleep_target_max` in minutes) at evaluation time; there is no fixed
/// 8-hour default and no target-history table. Imported nights are excluded
/// from scoring in v1.0.
library;

import '../../data/repositories/repository_types.dart';

/// Maximum accepted sleep duration in minutes (24 hours).
const int maxSleepDurationMinutes = 1440;

/// A valid personal sleep target range in minutes.
///
/// Both bounds are required, `minMinutes > 0`, and `maxMinutes >= minMinutes`.
final class SleepTargetRange {
  const SleepTargetRange({required this.minMinutes, required this.maxMinutes})
    : assert(minMinutes > 0),
      assert(maxMinutes >= minMinutes);

  /// Returns a valid range, or `null` when either bound is absent or invalid.
  static SleepTargetRange? tryCreate({
    required int? minMinutes,
    required int? maxMinutes,
  }) {
    if (minMinutes == null || maxMinutes == null) return null;
    if (minMinutes <= 0 || maxMinutes < minMinutes) return null;
    return SleepTargetRange(minMinutes: minMinutes, maxMinutes: maxMinutes);
  }

  /// Lower bound of the accepted nightly target, in minutes.
  final int minMinutes;

  /// Upper bound of the accepted nightly target, in minutes.
  final int maxMinutes;

  /// Whether [durationMinutes] is inside the inclusive target range.
  bool contains(int durationMinutes) =>
      durationMinutes >= minMinutes && durationMinutes <= maxMinutes;

  @override
  bool operator ==(Object other) =>
      other is SleepTargetRange &&
      other.minMinutes == minMinutes &&
      other.maxMinutes == maxMinutes;

  @override
  int get hashCode => Object.hash(minMinutes, maxMinutes);
}

/// Why a recovery score is unknown (`null`) for a night.
enum RecoveryUnknownReason {
  /// Imported rows are excluded from D-08 recovery scoring in v1.0.
  imported,

  /// One or both current profile sleep target bounds are absent.
  noTarget,

  /// Both bounds are present but invalid (`min <= 0` or `max < min`).
  invalidTarget,

  /// No stored duration and the sleep timestamps cannot produce a positive
  /// rounded duration, or the stored duration is outside `0 < d <= 1440`.
  invalidDuration,

  /// Sleep quality was not provided.
  missingQuality,

  /// Sleep quality is outside 1–5.
  invalidQuality,

  /// Recovery feeling was not provided.
  missingFeeling,

  /// Recovery feeling is outside 1–5.
  invalidFeeling,
}

/// The D-08 evaluation result for one night.
///
/// [score], [durationComponent], [qualityComponent], and [feelingComponent]
/// are `null` when [unknownReason] is set. Null means unknown, never zero.
final class RecoveryEvaluation {
  const RecoveryEvaluation._({
    required this.score,
    required this.durationComponent,
    required this.qualityComponent,
    required this.feelingComponent,
    required this.unknownReason,
  });

  /// A known recovery score, rounded half-up to one decimal (0–100).
  const RecoveryEvaluation.known({
    required double score,
    required double durationComponent,
    required double qualityComponent,
    required double feelingComponent,
  }) : this._(
         score: score,
         durationComponent: durationComponent,
         qualityComponent: qualityComponent,
         feelingComponent: feelingComponent,
         unknownReason: null,
       );

  /// An unknown recovery score with an explicit reason.
  const RecoveryEvaluation.unknown(RecoveryUnknownReason reason)
    : this._(
        score: null,
        durationComponent: null,
        qualityComponent: null,
        feelingComponent: null,
        unknownReason: reason,
      );

  /// Final recovery score 0–100 (one decimal), or `null` when unknown.
  final double? score;

  /// Duration component D (0–100) before the weighted combination.
  final double? durationComponent;

  /// Quality component Q = 20 × quality (20–100).
  final double? qualityComponent;

  /// Feeling component F = 20 × recovery feeling (20–100).
  final double? feelingComponent;

  /// Reason the score is unknown; `null` when [score] is known.
  final RecoveryUnknownReason? unknownReason;

  /// Whether the night has a valid recovery score.
  bool get isKnown => score != null;
}

/// Pure D-08 recovery score evaluator.
///
/// Widgets, repositories, and analytics consume this domain output; they never
/// reimplement the formula.
final class RecoveryScoreCalculator {
  /// Creates the stateless calculator.
  const RecoveryScoreCalculator();

  /// Evaluates one night.
  ///
  /// Uses [durationMin] when present; otherwise derives elapsed minutes from
  /// the UTC [sleepStartUtc]/[sleepEndUtc] instants with
  /// [deriveSleepDurationMinutes]. Validation order is origin, target,
  /// duration, quality, then recovery feeling.
  RecoveryEvaluation evaluate({
    required DateTime sleepStartUtc,
    required DateTime sleepEndUtc,
    required int? durationMin,
    required int? qualityScore,
    required int? recoveryFeeling,
    required int? targetMinMinutes,
    required int? targetMaxMinutes,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    if (origin == RecordOrigin.imported) {
      return const RecoveryEvaluation.unknown(RecoveryUnknownReason.imported);
    }
    if (targetMinMinutes == null || targetMaxMinutes == null) {
      return const RecoveryEvaluation.unknown(RecoveryUnknownReason.noTarget);
    }
    if (targetMinMinutes <= 0 || targetMaxMinutes < targetMinMinutes) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.invalidTarget,
      );
    }

    final duration =
        durationMin ?? deriveSleepDurationMinutes(sleepStartUtc, sleepEndUtc);
    if (duration == null ||
        duration <= 0 ||
        duration > maxSleepDurationMinutes) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.invalidDuration,
      );
    }
    if (qualityScore == null) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.missingQuality,
      );
    }
    if (qualityScore < 1 || qualityScore > 5) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.invalidQuality,
      );
    }
    if (recoveryFeeling == null) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.missingFeeling,
      );
    }
    if (recoveryFeeling < 1 || recoveryFeeling > 5) {
      return const RecoveryEvaluation.unknown(
        RecoveryUnknownReason.invalidFeeling,
      );
    }

    // Exact integer representation of the accepted formula. Inside the target
    // range D = 100; below target_min D = 100 × duration / target_min; above
    // target_max D = 100 × target_max / duration. With Q = 20q and F = 20f:
    //   R = (2/5) × D + 7q + 5f
    //     = (2 × D_num + (7q + 5f) × 5 × D_den) / (5 × D_den).
    final int durationNumerator;
    final int durationDenominator;
    if (duration < targetMinMinutes) {
      durationNumerator = 100 * duration;
      durationDenominator = targetMinMinutes;
    } else if (duration > targetMaxMinutes) {
      durationNumerator = 100 * targetMaxMinutes;
      durationDenominator = duration;
    } else {
      durationNumerator = 100;
      durationDenominator = 1;
    }

    final ratingBase = 7 * qualityScore + 5 * recoveryFeeling;
    final numerator =
        2 * durationNumerator + ratingBase * 5 * durationDenominator;

    // R × 10 = 2 × numerator / durationDenominator. Half-up rounding of
    // R × 10 is floor(R × 10 + 1/2) = (4 × numerator + durationDenominator)
    // ~/ (2 × durationDenominator).
    final roundedTenths =
        (4 * numerator + durationDenominator) ~/ (2 * durationDenominator);

    return RecoveryEvaluation.known(
      score: roundedTenths / 10.0,
      durationComponent: durationNumerator / durationDenominator,
      qualityComponent: 20.0 * qualityScore,
      feelingComponent: 20.0 * recoveryFeeling,
    );
  }
}

/// Derives elapsed sleep minutes from UTC instants, rounded half-up to the
/// nearest minute. Returns `null` when the end is not after the start.
///
/// This is the shared duration function required by D-08; local wall-clock
/// subtraction is never used.
int? deriveSleepDurationMinutes(DateTime sleepStartUtc, DateTime sleepEndUtc) {
  final start = sleepStartUtc.toUtc();
  final end = sleepEndUtc.toUtc();
  final elapsedMicros =
      end.microsecondsSinceEpoch - start.microsecondsSinceEpoch;
  if (elapsedMicros <= 0) return null;
  const microsPerMinute = 60 * 1000 * 1000;
  return (elapsedMicros + microsPerMinute ~/ 2) ~/ microsPerMinute;
}

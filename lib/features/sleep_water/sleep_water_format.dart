/// Neutral display-format helpers for the sleep/water feature.
///
/// Formatting only; no formula lives here. Recovery values and reasons come
/// from the D-08 domain and hydration progress from the hydration domain.
library;

import '../../domain/recovery/recovery_score.dart';
import '../../domain/sleep_water/local_time.dart';

/// Formats minutes as `h`/`min` without decimal hours.
String formatSleepDurationMinutes(int minutes) {
  if (minutes < 0) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  if (hours == 0) return '$remainder min';
  if (remainder == 0) return '$hours h';
  return '$hours h $remainder min';
}

/// Formats a valid personal sleep target range, or `Not set`.
String formatSleepTarget(SleepTargetRange? target) {
  if (target == null) return 'Not set';
  return '${formatSleepDurationMinutes(target.minMinutes)} – '
      '${formatSleepDurationMinutes(target.maxMinutes)}';
}

/// Formats a recovery score with the approved 1-decimal display.
String formatRecoveryScore(double score) => score.toStringAsFixed(1);

/// Formats a 1–5 self-report rating, where `null` means not provided.
String formatRating(int? rating) => rating == null ? 'Not set' : '$rating / 5';

/// Formats a clock time as `HH:MM`.
String formatClockTime(LocalClockTime time) => time.label;

/// Formats cups with a singular/plural noun.
String formatCups(int cups) => cups == 1 ? '1 cup' : '$cups cups';

/// Neutral, non-medical copy for an unknown recovery reason.
String recoveryUnknownCopy(RecoveryUnknownReason reason) {
  switch (reason) {
    case RecoveryUnknownReason.imported:
      return 'Imported nights stay separate and are not scored.';
    case RecoveryUnknownReason.noTarget:
      return 'Set both sleep target bounds in Profile to see a recovery score.';
    case RecoveryUnknownReason.invalidTarget:
      return 'Your sleep target range needs a valid minimum and maximum.';
    case RecoveryUnknownReason.invalidDuration:
      return 'Sleep duration is not available for this night.';
    case RecoveryUnknownReason.missingQuality:
      return 'Add a sleep quality rating (1–5).';
    case RecoveryUnknownReason.invalidQuality:
      return 'Sleep quality must be between 1 and 5.';
    case RecoveryUnknownReason.missingFeeling:
      return 'Add a recovery feeling rating (1–5).';
    case RecoveryUnknownReason.invalidFeeling:
      return 'Recovery feeling must be between 1 and 5.';
  }
}

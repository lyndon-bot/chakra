/// EN copy for the F-028 neutral non-medical training-load/pace caution.
///
/// Copy is the implementation default pending owner approval and legal/
/// Exercise Scientist review. ES localization is pending (P1.8/Spanish copy
/// review); this file intentionally contains EN only for now. The only allowed
/// occurrence of "medical advice" is the disclaimer sentence in
/// [trainingLoadCautionBody]. No safety, severity, injury-risk, warning, or
/// monitoring language is used.
library;

/// Card title for both caution and insufficient-data states.
const String trainingLoadCautionTitle = 'Training load check';

/// Required caution body from the F-028 contract.
const String trainingLoadCautionBody =
    'Strength volume for this week so far is above the same days of your '
    'recent four weeks. Pace yourself and adjust to how you feel. General '
    'activity information, not medical advice.';

/// Required secondary detail for the caution state.
const String trainingLoadCautionDetail =
    'Week to date · compared with the same days of each of the previous four '
    'weeks.';

/// Imported label when some contributing sets are imported.
const String trainingLoadCautionImportedIncludes =
    'Includes imported workout history.';

/// Imported label when all contributing sets are imported.
const String trainingLoadCautionImportedBasedOn =
    'Based on imported workout history.';

/// Explicit insufficient-data body used when any of the five windows fails.
const String trainingLoadCautionInsufficientBody =
    'Not enough recorded strength volume across this week and the same days '
    'of the previous four weeks to compare yet. No comparison is shown.';

/// Dismiss control label (transient UI state for the current local week only).
const String trainingLoadCautionDismissLabel = 'Dismiss for this week';

/// Numeric detail line `{currentKg} kg vs {baselineAvgKg} kg average`.
String trainingLoadCautionValueLine({
  required int currentKg,
  required int baselineAverageKg,
}) => '$currentKg kg vs $baselineAverageKg kg average';

/// Small shared value types used across the repository contracts.
library;

/// Where a row or import came from.
///
/// Imported rows must be labelled and are excluded from rewards, streaks, and
/// milestones (D-09); analytics may include them only as a separately labelled
/// origin segment after import activation. Repositories never infer this value.
enum RecordOrigin { manual, imported }

/// Review state carried by wiki, localized-text, and citation tables.
///
/// Public repository read paths only serve [reviewed] or [approved] content.
/// Draft/deprecated content is not exposed to widgets or analytics.
enum ReviewState { draft, reviewed, approved, deprecated }

/// Whether a review state is displayable in the app.
extension ReviewStateDisplay on ReviewState {
  bool get isDisplayable =>
      this == ReviewState.reviewed || this == ReviewState.approved;
}

/// Weight and training-load unit tokens accepted by the accepted schema.
///
/// Training load may be displayed exactly with its unit; body weight remains a
/// trend/range-band concept and is never exposed as a decimal display value.
enum WeightUnit { kg, lb }

/// Raised when a repository request violates an invariant the contract
/// requires the data layer to enforce.
///
/// UI flows should use the typed operation results declared for expected
/// outcomes (for example ledger duplicates or usage-event consent) instead of
/// catching this exception for control flow.
final class RepositoryInvariantException implements Exception {
  /// Creates an invariant failure with a stable [code] and optional message.
  const RepositoryInvariantException(this.code, [this.message]);

  /// Stable machine-readable failure code.
  final String code;

  /// Optional human-readable detail; not for display as medical or causal copy.
  final String? message;

  @override
  String toString() =>
      'RepositoryInvariantException($code)${message == null ? '' : ': $message'}';
}

/// Narrow local reset capability used by P2.0 settings (F-012).
///
/// The accepted P1.5 [ProfileRepository] contract has no delete operation.
/// This production-only capability removes the single local profile row so
/// onboarding runs again; it never deletes health logs. Callers resetting a
/// profile must first call `UsageEventRepository.disableAndPurge` so consent
/// and stored usage events are cleared by their single writer.
library;

/// Clears the single local profile row.
abstract interface class LocalProfileReset {
  /// Removes the local profile and its settings/targets.
  Future<void> clearProfile();
}

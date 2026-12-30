/// Derived avatar/monkey-state read contract.
///
/// `monkey_state` stores domain outputs, never formulas. Stage 1–5,
/// Zen Stability, aura, muscle profile, and dimension state are computed by the
/// approved D-06/D-08 domain (P1.9); the repository persists and serves those
/// values, treats `null` as unknown (never zero), and never recomputes them in
/// widgets or the data layer.
library;

/// Cached derived avatar state.
final class AvatarState {
  /// Creates an avatar state snapshot.
  const AvatarState({
    required this.stage,
    required this.muscleProfile,
    required this.coatQuality,
    required this.postureScore,
    required this.auraLevel,
    required this.zenStability,
    required this.dimensionState,
    required this.lastComputedAtUtc,
  });

  /// Domain-defined stage 1–5, or `null` when not enough data is known.
  final int? stage;

  /// Domain-provided muscle profile keyed by canonical 24-group IDs.
  final Map<String, double> muscleProfile;

  /// Domain-provided coat-quality output, or `null` unknown.
  final double? coatQuality;

  /// Domain-provided posture output, or `null` unknown.
  final double? postureScore;

  /// Domain-provided aura output, or `null` unknown.
  final double? auraLevel;

  /// Domain-provided Zen Stability output, or `null` unknown.
  final double? zenStability;

  /// Domain-defined dimension-state JSON shape (P1.9/D-06); not interpreted here.
  final Map<String, Object?> dimensionState;

  /// UTC time the domain last computed this state.
  final DateTime? lastComputedAtUtc;
}

/// Avatar state repository (aggregate root: `monkey_state`).
///
/// Values are supplied only by the approved D-06/D-08 derivation service and
/// are consumed by the avatar UI and M-AV-01 analytics. The repository does not
/// define thresholds, score normalization, or fallback formulas; unknown
/// dimensions remain `null`/absent.
abstract interface class AvatarStateRepository {
  /// Watches the current derived avatar state, or `null` before first compute.
  Stream<AvatarState?> watchAvatarState();

  /// Reads the current derived avatar state.
  Future<AvatarState?> readAvatarState();

  /// Persists a domain-computed avatar state snapshot.
  ///
  /// The caller must supply values produced by the approved D-06/D-08 domain.
  /// Writes invalidate avatar/analytics caches.
  Future<void> saveAvatarState(AvatarState state);
}

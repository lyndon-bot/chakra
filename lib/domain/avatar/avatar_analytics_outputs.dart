/// Bridges the production D-06 avatar domain to the P2.10 analytics domain
/// output port.
///
/// `M-AV-01` consumes avatar state but must never recompute D-06 formulas.
/// This adapter reads the persisted domain output through
/// [AvatarStateRepository] and exposes the canonical taxonomy mapping through
/// [ExerciseTaxonomyRepository] for `M-WRK-03`. Both are read-only.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/avatar_state_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import 'avatar_types.dart';

/// Analytics domain-output adapter for P2.4 avatar and taxonomy mappings.
class AvatarAnalyticsDomainOutputs extends AnalyticsDomainOutputs {
  /// Creates the adapter.
  ///
  /// [exerciseTaxonomy] is optional; when absent `M-WRK-03` entries remain
  /// unresolved (`source_unreadable`/insufficient), matching P2.10's default
  /// adapter behavior rather than inventing mappings.
  const AvatarAnalyticsDomainOutputs({
    required this.avatarStateRepository,
    this.exerciseTaxonomy,
  });

  /// Persisted avatar domain state owner.
  final AvatarStateRepository avatarStateRepository;

  /// Approved canonical taxonomy read port.
  final ExerciseTaxonomyRepository? exerciseTaxonomy;

  @override
  Future<AnalyticsAvatarState?> readAvatarState({
    required LocalDate asOf,
  }) async {
    final stored = await avatarStateRepository.readAvatarState();
    if (stored == null) return null;
    final derived = AvatarDerivedState.fromRepositoryState(stored);
    if (derived == null) return null;
    return analyticsAvatarStateFromDomain(derived);
  }

  @override
  Future<AnalyticsExerciseMapping?> readExerciseMapping(
    String exerciseId,
  ) async {
    final taxonomy = exerciseTaxonomy;
    if (taxonomy == null) return null;
    final mapping = await taxonomy.readExerciseMapping(exerciseId);
    if (mapping == null) return null;
    return AnalyticsExerciseMapping(
      exerciseId: mapping.exerciseId,
      targetGroupIds: mapping.targetGroupIds,
      supportingGroupIds: mapping.supportingGroupIds,
    );
  }
}

/// Converts a derived D-06 read model into the P2.10 analytics output DTO.
AnalyticsAvatarState analyticsAvatarStateFromDomain(AvatarDerivedState state) {
  AnalyticsAvatarScore score(AvatarScore value) {
    if (value.isKnown) {
      return AnalyticsAvatarScore.known(value.score!);
    }
    return AnalyticsAvatarScore.unknown(reason: value.reason?.token);
  }

  return AnalyticsAvatarState(
    zenStability: score(state.zenStability),
    muscleDefinition: score(state.muscleDefinition),
    postureLightness: score(state.postureLightness),
    coatLuster: score(state.coatLuster),
    mentalVitality: score(state.mentalVitality),
    zenAura: score(state.zenAura),
    stage: state.stage.confirmed,
    fourDimensionBalance: score(state.zenAura),
    hydration: score(state.hydration),
    asOfLocalDate: state.asOfLocalDate,
  );
}

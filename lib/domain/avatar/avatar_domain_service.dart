/// Production D-06 avatar-domain orchestration service.
///
/// The service owns the D-06 derivation boundary:
///
/// 1. resolve the current local date from the shared D-07 local-day service
///    (or an injected [asOf] for tests);
/// 2. read the already-computed P2.10 rolling-7 metrics through
///    [AvatarMetricReader] (no metric/window formulas are duplicated here);
/// 3. resolve the current targets from the profile and active workout plan;
/// 4. run the pure [AvatarScoreCalculator];
/// 5. persist the derived cache through [AvatarStateRepository].
///
/// `AvatarStateRepository`/`monkey_state` store domain outputs; widgets and
/// analytics read the domain state instead of computing formulas.
library;

import '../../data/repositories/avatar_state_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/workout_plan_repository.dart';
import 'avatar_metrics.dart';
import 'avatar_score_calculator.dart';
import 'avatar_types.dart';

/// Coordinates D-06 inputs, targets, derivation, and persistence.
class AvatarDomainService {
  /// Creates the service with injected read ports and repositories.
  AvatarDomainService({
    required AvatarMetricReader metricReader,
    required ProfileRepository profileRepository,
    required WorkoutPlanRepository workoutPlanRepository,
    required AvatarStateRepository avatarStateRepository,
    required LocalDayService localDayService,
    AvatarScoreCalculator calculator = const AvatarScoreCalculator(),
  }) : _metricReader = metricReader,
       _profileRepository = profileRepository,
       _workoutPlanRepository = workoutPlanRepository,
       _avatarStateRepository = avatarStateRepository,
       _localDayService = localDayService,
       _calculator = calculator;

  final AvatarMetricReader _metricReader;
  final ProfileRepository _profileRepository;
  final WorkoutPlanRepository _workoutPlanRepository;
  final AvatarStateRepository _avatarStateRepository;
  final LocalDayService _localDayService;
  final AvatarScoreCalculator _calculator;

  /// Recomputes dimensions, Aura, Stability, and stage for the current local
  /// day and persists the derived state.
  ///
  /// [asOf] overrides today for tests. [evidenceRemoved] must be `true` when
  /// the recomputation follows an explicit source edit/delete, so a confirmed
  /// stage whose supporting evidence was removed is cleared as D-06 requires;
  /// ordinary missing-data gaps leave it false and retain the last confirmed
  /// stage/visual.
  Future<AvatarDerivedState> recompute({
    LocalDate? asOf,
    bool evidenceRemoved = false,
  }) async {
    final today =
        asOf ?? _localDayService.localDateAt(_localDayService.nowUtc());
    final previousState = await _avatarStateRepository.readAvatarState();
    final previousDerived = previousState == null
        ? null
        : AvatarDerivedState.fromRepositoryState(previousState);
    final previousStage = _previousStage(previousState, previousDerived);
    final previousVisual =
        previousDerived?.visualLevels ?? const AvatarVisualLevels();

    final inputs = await _metricReader.readRolling7Metrics(asOf: today);
    final profile = await _profileRepository.readProfile();
    final targets = await _resolveTargets(profile);

    final derived = _calculator.compute(
      asOfLocalDate: today,
      inputs: inputs,
      targets: targets,
      previousStage: previousStage,
      previousVisualLevels: previousVisual,
      evidenceRemoved: evidenceRemoved,
    );
    await _avatarStateRepository.saveAvatarState(
      derived.toRepositoryState(_localDayService.nowUtc()),
    );
    return derived;
  }

  /// Convenience wrapper for explicit source edit/delete invalidation.
  ///
  /// A deletion that still leaves enough valid evidence applies normal stage
  /// rules; a deletion that makes Stability unknown clears the confirmed
  /// stage and retained visual state.
  Future<AvatarDerivedState> recomputeAfterEvidenceRemoval({LocalDate? asOf}) =>
      recompute(asOf: asOf, evidenceRemoved: true);

  /// Watches the persisted derived avatar read model, or `null` before the
  /// first computation/conversion.
  Stream<AvatarDerivedState?> watchState() {
    return _avatarStateRepository.watchAvatarState().map(
      (state) =>
          state == null ? null : AvatarDerivedState.fromRepositoryState(state),
    );
  }

  /// Reads the persisted derived avatar read model, or `null` when absent.
  Future<AvatarDerivedState?> readState() async {
    final state = await _avatarStateRepository.readAvatarState();
    return state == null ? null : AvatarDerivedState.fromRepositoryState(state);
  }

  AvatarStageState _previousStage(
    AvatarState? repositoryState,
    AvatarDerivedState? derived,
  ) {
    final derivedStage = derived?.stage;
    if (derivedStage != null && derivedStage.isConfirmed) {
      return derivedStage;
    }
    final columnStage = repositoryState?.stage;
    if (columnStage != null && columnStage >= 1 && columnStage <= 5) {
      return AvatarStageState(confirmed: columnStage);
    }
    return derivedStage ?? const AvatarStageState();
  }

  Future<AvatarTargets> _resolveTargets(UserProfile? profile) async {
    final plans = await _workoutPlanRepository
        .watchPlans(activeOnly: true)
        .first;
    final active = plans.where((plan) => plan.active).toList()
      ..sort((a, b) {
        final byUpdated = b.updatedAtUtc.compareTo(a.updatedAtUtc);
        if (byUpdated != 0) return byUpdated;
        return a.id.compareTo(b.id);
      });
    var strengthTarget = 3;
    var strengthSource = 'default';
    if (active.isNotEmpty) {
      final plan = active.first;
      final target = plan.targetFrequencyPerWeek;
      if (target != null && target > 0) {
        strengthTarget = target;
        strengthSource = 'plan:${plan.id}';
      }
    }

    int? sleepMin;
    int? sleepMax;
    final profileMin = profile?.sleepTargetMin;
    final profileMax = profile?.sleepTargetMax;
    if (profileMin != null &&
        profileMax != null &&
        profileMin > 0 &&
        profileMax >= profileMin) {
      sleepMin = profileMin;
      sleepMax = profileMax;
    }
    final water = profile?.waterTargetCups;
    return AvatarTargets(
      strengthSessionsTarget: strengthTarget,
      strengthSessionsSource: strengthSource,
      sleepTargetMin: sleepMin,
      sleepTargetMax: sleepMax,
      waterTargetCups: water != null && water > 0 ? water : null,
    );
  }
}

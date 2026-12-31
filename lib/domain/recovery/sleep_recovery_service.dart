/// Production D-08 sleep recovery domain service.
///
/// The service owns the approved recovery formula and the persistence boundary
/// for its `sleep_logs.recovery_score` domain cache. Repositories only store
/// and return rows; widgets consume this service instead of calculating a
/// score.
///
/// Current profile sleep targets are applied at evaluation time (no target
/// history). [reconcileScores] re-evaluates the supplied local-night range
/// after a target or source-row change, updating only rows whose cached score
/// differs. Imported nights never receive a recovery score.
library;

import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import 'recovery_score.dart';

/// Coordinates D-08 recovery evaluation with the sleep repository.
class SleepRecoveryService {
  /// Creates the service with the injected repositories, shared local-day
  /// service, and pure calculator.
  SleepRecoveryService({
    required SleepRepository sleepRepository,
    required ProfileRepository profileRepository,
    required LocalDayService localDayService,
    RecoveryScoreCalculator calculator = const RecoveryScoreCalculator(),
  }) : _sleepRepository = sleepRepository,
       _profileRepository = profileRepository,
       _localDay = localDayService,
       _calculator = calculator;

  final SleepRepository _sleepRepository;
  final ProfileRepository _profileRepository;
  final LocalDayService _localDay;
  final RecoveryScoreCalculator _calculator;

  /// Current valid personal sleep target range, or `null` when absent/invalid.
  SleepTargetRange? targetFor(UserProfile? profile) {
    return SleepTargetRange.tryCreate(
      minMinutes: profile?.sleepTargetMin,
      maxMinutes: profile?.sleepTargetMax,
    );
  }

  /// Local wake date for [sleepEndUtc] from the shared D-07 local-day service.
  LocalDate wakeDateFor(DateTime sleepEndUtc) {
    return _localDay.localDateAt(sleepEndUtc.toUtc());
  }

  /// Evaluates a draft against the current profile's sleep target range.
  RecoveryEvaluation evaluateDraft(SleepLogDraft draft, UserProfile? profile) {
    return _evaluate(
      sleepStartUtc: draft.sleepStartUtc,
      sleepEndUtc: draft.sleepEndUtc,
      durationMin: draft.durationMin,
      qualityScore: draft.qualityScore,
      recoveryFeeling: draft.recoveryFeeling,
      origin: draft.origin,
      profile: profile,
    );
  }

  /// Evaluates a stored night against the current profile's target range.
  RecoveryEvaluation evaluateLog(SleepLog log, UserProfile? profile) {
    return _evaluate(
      sleepStartUtc: log.sleepStartUtc,
      sleepEndUtc: log.sleepEndUtc,
      durationMin: log.durationMin,
      qualityScore: log.qualityScore,
      recoveryFeeling: log.recoveryFeeling,
      origin: log.origin,
      profile: profile,
    );
  }

  /// Computes the recovery cache and inserts a new sleep night.
  ///
  /// Any caller-supplied [SleepLogDraft.recoveryScore] is ignored and replaced
  /// by the approved D-08 domain output (`null` when unknown).
  Future<int> logNight(
    SleepLogDraft draft, {
    required UserProfile? profile,
  }) async {
    _validateWakeDate(draft);
    final scored = _withScore(draft, evaluateDraft(draft, profile).score);
    return _sleepRepository.logSleep(scored);
  }

  /// Recomputes the recovery cache and replaces an existing sleep night.
  Future<void> updateNight(
    int sleepLogId,
    SleepLogDraft draft, {
    required UserProfile? profile,
  }) async {
    _validateWakeDate(draft);
    final scored = _withScore(draft, evaluateDraft(draft, profile).score);
    return _sleepRepository.updateSleep(sleepLogId, scored);
  }

  /// Deletes a sleep night; derived M-SLP-02 caches must be invalidated by
  /// their owner (P2.10) from the source invalidation stream.
  Future<void> deleteNight(int sleepLogId) {
    return _sleepRepository.deleteSleep(sleepLogId);
  }

  /// Re-evaluates cached recovery scores for nights whose wake date is inside
  /// [nightRange] using the current sleep target range.
  ///
  /// Returns the number of rows whose cache changed. Imported rows are never
  /// scored (an existing cache is cleared). Callers should invoke this after a
  /// target change or source edit; the module does so for its visible
  /// rolling-7 window. Full-history reconciliation can call this with the
  /// required range.
  Future<int> reconcileScores({
    required LocalDateRange nightRange,
    required UserProfile? profile,
  }) async {
    final logs = await _sleepRepository
        .watchSleepLogs(nightRange: nightRange)
        .first;
    var updated = 0;
    for (final log in logs) {
      final evaluation = evaluateLog(log, profile);
      final desiredScore = log.origin == RecordOrigin.imported
          ? null
          : evaluation.score;
      if (log.recoveryScore == desiredScore) continue;
      await _sleepRepository.updateSleep(
        log.id,
        SleepLogDraft(
          sleepStartUtc: log.sleepStartUtc,
          sleepEndUtc: log.sleepEndUtc,
          localNightDate: log.localNightDate,
          durationMin: log.durationMin,
          qualityScore: log.qualityScore,
          recoveryFeeling: log.recoveryFeeling,
          recoveryScore: desiredScore,
          notes: log.notes,
          occurredAtUtc: log.occurredAtUtc,
          origin: log.origin,
        ),
      );
      updated++;
    }
    return updated;
  }

  /// Reconciles a night range using the current profile read from
  /// [ProfileRepository]. Useful for integration hooks that are not already
  /// watching the profile.
  Future<int> reconcileScoresFromStoredProfile({
    required LocalDateRange nightRange,
  }) async {
    final profile = await _profileRepository.readProfile();
    return reconcileScores(nightRange: nightRange, profile: profile);
  }

  RecoveryEvaluation _evaluate({
    required DateTime sleepStartUtc,
    required DateTime sleepEndUtc,
    required int? durationMin,
    required int? qualityScore,
    required int? recoveryFeeling,
    required RecordOrigin origin,
    required UserProfile? profile,
  }) {
    return _calculator.evaluate(
      sleepStartUtc: sleepStartUtc,
      sleepEndUtc: sleepEndUtc,
      durationMin: durationMin,
      qualityScore: qualityScore,
      recoveryFeeling: recoveryFeeling,
      targetMinMinutes: profile?.sleepTargetMin,
      targetMaxMinutes: profile?.sleepTargetMax,
      origin: origin,
    );
  }

  void _validateWakeDate(SleepLogDraft draft) {
    if (draft.localNightDate != wakeDateFor(draft.sleepEndUtc)) {
      throw const RepositoryInvariantException(
        'local_night_date_mismatch',
        'The captured local night date must be the local wake date of sleep end.',
      );
    }
  }

  SleepLogDraft _withScore(SleepLogDraft draft, double? score) {
    return SleepLogDraft(
      sleepStartUtc: draft.sleepStartUtc,
      sleepEndUtc: draft.sleepEndUtc,
      localNightDate: draft.localNightDate,
      durationMin: draft.durationMin,
      qualityScore: draft.qualityScore,
      recoveryFeeling: draft.recoveryFeeling,
      recoveryScore: draft.origin == RecordOrigin.imported ? null : score,
      notes: draft.notes,
      occurredAtUtc: draft.occurredAtUtc,
      origin: draft.origin,
    );
  }
}

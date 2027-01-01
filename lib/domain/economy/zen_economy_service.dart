/// Production D-07 economy service: source-event rewards, spending, and
/// retroactive-log controls.
///
/// The service is the write-side orchestration boundary between the existing
/// P2.0–P2.3 source repositories and the append-only `zen_transactions`
/// ledger. It never edits source rows and never writes ledger rows directly:
/// every write goes through [EconomyRepository.appendEntry], which enforces
/// one-entry-per-source-event idempotency and the no-negative-balance guard.
///
/// Source events are consumed only from explicit in-app actions:
/// - manual workout sessions with at least one completed manual set and a
///   Light/Steady/Hard effort tag earn the workout reward;
/// - manual meals with at least three approved color tags earn +5;
/// - manual sleep nights inside the current profile target range earn +10;
/// - days whose manual cups meet the current profile water target earn +5;
/// - three distinct manual workout days in a Monday–Sunday local week earn
///   +50 once per week;
/// - all 24 canonical muscle groups covered by completed manual exercise
///   events in a Monday–Sunday local week earn +30 once per week.
///
/// Imported/starter rows are skipped and never create ledger entries. Missing
/// data (no effort tag, no target, unknown duration, missing color tags) is
/// not rewarded and never substituted with "today". Weekly bonuses and
/// retroactive spends use stable local-week keys; reward amounts and date
/// boundaries come from [zen_coin_rules.dart].
library;

import 'dart:async';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import 'zen_coin_rules.dart';

/// Why a source event did not produce or consume a reward.
enum ZenRewardSkipReason {
  /// The row is labelled imported/starter history and is excluded from D-07.
  importedOrigin,

  /// A workout session has no completed manual sets.
  notCompletedWorkout,

  /// The session has no Light/Steady/Hard effort tag; the amount is unknown.
  missingEffortTier,

  /// The meal has fewer than three distinct approved colors (or no colors).
  insufficientMealColors,

  /// The profile has no valid two-bound sleep target range.
  sleepTargetMissing,

  /// Sleep duration is missing/invalid and cannot be evaluated.
  sleepDurationUnknown,

  /// The sleep duration is outside the personal target range.
  sleepTargetNotMet,

  /// The profile has no positive daily water target.
  hydrationTargetMissing,

  /// Manual hydration cups are below the current daily target.
  hydrationTargetNotMet,

  /// Fewer than three distinct manual workout days exist in the week.
  insufficientAttendanceDays,

  /// Not all 24 canonical muscle groups are covered in the week.
  incompleteMuscleCoverage,

  /// The canonical exercise taxonomy could not be read, so coverage is unknown.
  taxonomyUnavailable,

  /// A positive reward was unexpectedly rejected by the ledger guard.
  appendRejected,
}

/// Result of processing one reward source event.
sealed class ZenRewardOutcome {
  const ZenRewardOutcome();

  /// New or existing ledger entry when the event was recorded/duplicated.
  ZenLedgerEntry? get entry;

  /// Whether the event was skipped without a ledger attempt.
  bool get skipped => this is ZenRewardSkipped;

  /// Whether a new ledger entry was appended.
  bool get awarded =>
      this is ZenRewardRecorded &&
      (this as ZenRewardRecorded).result is ZenLedgerAppended;

  /// Whether an existing entry already covered this source event.
  bool get alreadyRecorded =>
      this is ZenRewardRecorded &&
      (this as ZenRewardRecorded).result is ZenLedgerDuplicateSourceEvent;
}

/// A reward source event was appended or was already present.
final class ZenRewardRecorded extends ZenRewardOutcome {
  /// Creates a recorded outcome.
  const ZenRewardRecorded(this.result);

  /// Repository append result (appended or duplicate).
  final ZenLedgerAppendResult result;

  @override
  ZenLedgerEntry? get entry => switch (result) {
    ZenLedgerAppended(:final entry) => entry,
    ZenLedgerDuplicateSourceEvent(:final existingEntry) => existingEntry,
    ZenLedgerInsufficientBalance() => null,
  };
}

/// A source event was not eligible for a D-07 reward.
final class ZenRewardSkipped extends ZenRewardOutcome {
  /// Creates a skipped outcome with a stable [reason].
  const ZenRewardSkipped(this.reason);

  /// Stable reason code.
  final ZenRewardSkipReason reason;

  @override
  ZenLedgerEntry? get entry => null;
}

/// A newly appended, explicit-action reward read from the authoritative
/// ledger (F-021).
///
/// The event is emitted at most once per appended entry and only for
/// D-07 action rewards (workout/meal/sleep/hydration) whose source-event ID
/// uses the explicit-action prefix. Duplicates, owner-import entries,
/// weekly attendance/blind-spot bonuses, spends, and reconcile/startup
/// backfill entries never produce this event. Both balances come from the
/// append-only ledger append result, never from a UI calculation.
final class ZenRewardAppend {
  /// Creates a reward append event.
  const ZenRewardAppend({
    required this.entry,
    required this.balanceBefore,
    required this.balanceAfter,
  });

  /// Newly appended ledger entry.
  final ZenLedgerEntry entry;

  /// Authoritative balance immediately before this append.
  final int balanceBefore;

  /// Authoritative balance immediately after this append.
  final int balanceAfter;

  /// Signed reward amount recorded in the ledger.
  int get amount => entry.amount;
}

/// Why a spending command was refused before or by the ledger guard.
enum ZenSpendRejectionReason {
  /// The kind is not a spending kind.
  invalidKind,

  /// The cost is zero or negative.
  invalidAmount,

  /// The cost is outside the approved D-07 range for the kind.
  costOutOfRange,

  /// The source event ID is empty.
  invalidSourceEventId,

  /// The ledger would become negative.
  insufficientBalance,

  /// The local week already used both retroactive logs.
  retroactiveWeeklyLimit,
}

/// Result of a spending command.
sealed class ZenSpendOutcome {
  const ZenSpendOutcome();

  /// New or existing negative ledger entry when recorded/duplicated.
  ZenLedgerEntry? get entry;

  /// Whether a new negative entry was appended.
  bool get recorded =>
      this is ZenSpendRecorded &&
      (this as ZenSpendRecorded).result is ZenLedgerAppended;

  /// Whether an existing negative entry covered the same source event.
  bool get alreadyRecorded =>
      this is ZenSpendRecorded &&
      (this as ZenSpendRecorded).result is ZenLedgerDuplicateSourceEvent;

  /// Whether the command was rejected.
  bool get rejected => this is ZenSpendRejected;
}

/// A spend was appended or was already recorded.
final class ZenSpendRecorded extends ZenSpendOutcome {
  /// Creates a recorded spend outcome.
  const ZenSpendRecorded(this.result);

  /// Repository append result.
  final ZenLedgerAppendResult result;

  @override
  ZenLedgerEntry? get entry => switch (result) {
    ZenLedgerAppended(:final entry) => entry,
    ZenLedgerDuplicateSourceEvent(:final existingEntry) => existingEntry,
    ZenLedgerInsufficientBalance() => null,
  };
}

/// A spend was refused.
final class ZenSpendRejected extends ZenSpendOutcome {
  /// Creates a rejected spend outcome.
  const ZenSpendRejected({
    required this.reason,
    required this.balance,
    this.usedThisWeek,
  });

  /// Stable rejection reason.
  final ZenSpendRejectionReason reason;

  /// Authoritative balance at refusal time.
  final int balance;

  /// Retroactive-log count in the local week when applicable.
  final int? usedThisWeek;

  @override
  ZenLedgerEntry? get entry => null;
}

/// Retroactive-log allowance for one local week.
final class ZenRetroactiveAllowance {
  /// Creates a weekly allowance snapshot.
  const ZenRetroactiveAllowance({
    required this.weekStart,
    required this.weekEnd,
    required this.usedThisWeek,
    required this.maxPerWeek,
    required this.cost,
  });

  /// Monday that starts the local week.
  final LocalDate weekStart;

  /// Sunday that ends the local week.
  final LocalDate weekEnd;

  /// Purchased retroactive logs in the week.
  final int usedThisWeek;

  /// Maximum purchases per local week.
  final int maxPerWeek;

  /// Cost of one purchase in Zen Coins.
  final int cost;

  /// Remaining purchases this week, never negative.
  int get remainingThisWeek {
    final remaining = maxPerWeek - usedThisWeek;
    return remaining < 0 ? 0 : remaining;
  }

  /// Whether the weekly limit is exhausted.
  bool get limitReached => usedThisWeek >= maxPerWeek;
}

/// Coordinates D-07 reward sources, spending, and retroactive-log controls.
class ZenEconomyService {
  /// Creates the service.
  ///
  /// [economyRepository] and [localDayService] are required. Source
  /// repositories are optional so the scoreboard/spending tests and embeddable
  /// UI can run without all modules; when present, [reconcileWeek] observes
  /// them without changing their behavior.
  ZenEconomyService({
    required EconomyRepository economyRepository,
    required LocalDayService localDayService,
    ProfileRepository? profileRepository,
    WorkoutSessionRepository? workoutSessionRepository,
    MealRepository? mealRepository,
    SleepRepository? sleepRepository,
    HydrationRepository? hydrationRepository,
    ExerciseTaxonomyRepository? exerciseTaxonomyRepository,
  }) : _economyRepository = economyRepository,
       _localDay = localDayService,
       _profileRepository = profileRepository,
       _workoutSessionRepository = workoutSessionRepository,
       _mealRepository = mealRepository,
       _sleepRepository = sleepRepository,
       _hydrationRepository = hydrationRepository,
       _exerciseTaxonomyRepository = exerciseTaxonomyRepository;

  final EconomyRepository _economyRepository;
  final LocalDayService _localDay;
  final ProfileRepository? _profileRepository;
  final WorkoutSessionRepository? _workoutSessionRepository;
  final MealRepository? _mealRepository;
  final SleepRepository? _sleepRepository;
  final HydrationRepository? _hydrationRepository;
  final ExerciseTaxonomyRepository? _exerciseTaxonomyRepository;

  final _AsyncMutex _retroactiveMutex = _AsyncMutex();
  Future<TaxonomyCatalog>? _catalogFuture;
  final StreamController<ZenRewardAppend> _rewardAppendController =
      StreamController<ZenRewardAppend>.broadcast();
  final List<ZenTransactionKind> _explicitActivityKinds = [];
  final List<ZenRewardAppend> _pendingExplicitAppends = [];

  /// Underlying ledger repository (read-only use for streams/scoreboard).
  EconomyRepository get repository => _economyRepository;

  /// Shared D-07 local-day/time service.
  LocalDayService get localDayService => _localDay;

  /// Broadcast stream of newly appended explicit-action rewards (F-021).
  ///
  /// Emits only when the append-only ledger actually created a new entry for
  /// a D-07 action reward with an approved action source-event prefix.
  /// Duplicates, imported/owner-import rows, weekly attendance/blind-spot
  /// bonuses, spends, and background reconcile/startup backfill produce no
  /// event. Load balance values come from the ledger append result.
  Stream<ZenRewardAppend> get rewardAppends => _rewardAppendController.stream;

  /// Runs an explicit in-app save so the reward it just triggered is
  /// announced even if a concurrent background reconcile appended the entry
  /// first.
  ///
  /// All ledger appends of [kind] that happen while [action] is running are
  /// queued and emitted once the outermost explicit activity closes. [onSaved]
  /// runs after [action] succeeds and before the buffered rewards are emitted,
  /// so a save's logged confirmation is queued first and its points card can
  /// replace that confirmation. This keeps the authoritative ledger
  /// idempotency rules intact while removing the race between a save handler
  /// and the source-change reconciler.
  Future<T> withExplicitActivity<T>({
    required ZenTransactionKind kind,
    required Future<T> Function() action,
    void Function()? onSaved,
  }) async {
    _explicitActivityKinds.add(kind);
    try {
      final result = await action();
      // Give the caller's confirmation event a chance to be emitted before
      // the buffered ledger reward is flushed; the overlay can then replace
      // that save's plain check with its points card instead of showing two.
      onSaved?.call();
      return result;
    } finally {
      _explicitActivityKinds.remove(kind);
      if (_explicitActivityKinds.isEmpty) {
        _flushPendingExplicitAppends();
      }
    }
  }

  /// Releases the reward-append broadcast controller.
  ///
  /// Safe to call more than once and while no listener is attached.
  Future<void> dispose() async {
    if (_rewardAppendController.isClosed) return;
    _pendingExplicitAppends.clear();
    await _rewardAppendController.close();
  }

  /// Records one explicit in-app workout/exercise completion event.
  ///
  /// This is the D-07 "complete practice" equivalent for future UI entrypoints
  /// that record a completion directly instead of through a P2.1 session.
  Future<ZenRewardOutcome> recordWorkoutCompletion({
    required String sourceEventId,
    required EffortTier effort,
    required LocalDate localDate,
    required DateTime occurredAtUtc,
    String? exerciseId,
    String? exerciseName,
    String? note,
  }) {
    if (sourceEventId.trim().isEmpty) {
      throw ArgumentError.value(
        sourceEventId,
        'sourceEventId',
        'must not be empty',
      );
    }
    return _appendReward(
      kind: ZenTransactionKind.workout,
      amount: zenWorkoutReward(effort),
      sourceEventId: sourceEventId,
      localDate: localDate,
      occurredAtUtc: occurredAtUtc,
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      effort: effort,
      note: note,
    );
  }

  /// Processes one stored meal row.
  ///
  /// Manual meals with at least three distinct approved colors earn +5 once
  /// per meal row. Imported rows and unknown/insufficient colors are skipped.
  Future<ZenRewardOutcome> processMeal(MealLog meal) =>
      _processMeal(meal, announce: true);

  /// Processes one stored sleep night.
  ///
  /// Manual nights inside the current personal target range earn +10 once per
  /// local night, keyed by [SleepLog.localNightDate]. The target-hit rule is
  /// independent of the D-08 recovery score. Imported nights are skipped.
  Future<ZenRewardOutcome> processSleepNight(
    SleepLog log, {
    UserProfile? profile,
  }) async {
    final resolved = await _resolveProfile(profile);
    return _processSleep(log, resolved, announce: true);
  }

  /// Processes one local day's hydration rows.
  ///
  /// Manual cups meeting the current daily water target earn +5 once per local
  /// day. Imported cups never contribute. Missing/zero targets are unknown.
  Future<ZenRewardOutcome> processHydrationDay(
    HydrationDay day, {
    UserProfile? profile,
  }) async {
    final resolved = await _resolveProfile(profile);
    return _processHydration(day, resolved, announce: true);
  }

  /// Processes one stored workout session with its sets.
  ///
  /// A qualifying completion is a manual session with at least one completed
  /// manual set and a Light/Steady/Hard effort tag. It earns 10/20/30 once per
  /// session, keyed by the stable session ID. A session without an effort tag
  /// is not a D-07 practice event and earns neither the workout entry nor a
  /// scoreboard streak day.
  Future<ZenRewardOutcome> processWorkoutSession(WorkoutSessionDetail detail) =>
      _processWorkoutSession(detail, announce: true);

  /// Evaluates the weekly full-attendance bonus for the week containing
  /// [weekStart] from already-loaded sessions.
  ///
  /// Weekly bonuses are reconcile-derived and never announce a points reveal.
  Future<ZenRewardOutcome> processWeeklyAttendance({
    required LocalDate weekStart,
    required Iterable<WorkoutSessionDetail> sessions,
  }) => _processWeeklyAttendance(
    weekStart: weekStart,
    sessions: sessions,
    announce: false,
  );

  /// Evaluates the blind-spot-free weekly bonus for the week containing
  /// [weekStart] from already-loaded sessions.
  ///
  /// Weekly bonuses are reconcile-derived and never announce a points reveal.
  Future<ZenRewardOutcome> processBlindSpotWeek({
    required LocalDate weekStart,
    required Iterable<WorkoutSessionDetail> sessions,
  }) => _processBlindSpotWeek(
    weekStart: weekStart,
    sessions: sessions,
    announce: false,
  );

  /// Reconciles all implemented source repositories for the current
  /// Monday–Sunday local week.
  ///
  /// Call this from an app-open/resume hook, after a source write, or from the
  /// scoreboard. It is idempotent: already-recorded source events resolve as
  /// duplicates and never insert another row.
  Future<List<ZenRewardOutcome>> reconcileCurrentWeek({UserProfile? profile}) {
    final today = _localDay.localDateAt(_localDay.nowUtc());
    return reconcileWeek(weekStart: today, profile: profile);
  }

  /// Reconciles all implemented source repositories for the Monday–Sunday
  /// local week containing [weekStart].
  ///
  /// The profile is read once for sleep/hydration targets unless [profile] is
  /// supplied. Missing source repositories are skipped. Only explicit manual
  /// in-app rows can produce rewards; imported rows are rejected by the
  /// individual processors (and consume no ledger entry).
  Future<List<ZenRewardOutcome>> reconcileWeek({
    required LocalDate weekStart,
    UserProfile? profile,
  }) async {
    final normalizedWeekStart = zenStartOfWeek(weekStart);
    final range = zenWeekRange(normalizedWeekStart);
    final outcomes = <ZenRewardOutcome>[];
    final resolvedProfile = await _resolveProfile(profile);

    final mealRepository = _mealRepository;
    if (mealRepository != null) {
      final meals = await mealRepository.watchMeals(range: range).first;
      for (final meal in meals) {
        outcomes.add(await _processMeal(meal, announce: false));
      }
    }

    final sleepRepository = _sleepRepository;
    if (sleepRepository != null) {
      final nights = await sleepRepository
          .watchSleepLogs(nightRange: range)
          .first;
      for (final night in nights) {
        outcomes.add(
          await _processSleep(night, resolvedProfile, announce: false),
        );
      }
    }

    final hydrationRepository = _hydrationRepository;
    if (hydrationRepository != null) {
      final logs = await hydrationRepository.watchLogs(range: range).first;
      final logsByDate = <LocalDate, List<WaterLog>>{};
      for (final log in logs) {
        logsByDate.putIfAbsent(log.localDate, () => []).add(log);
      }
      final dates = logsByDate.keys.toList()..sort((a, b) => a.compareTo(b));
      for (final date in dates) {
        final dayLogs = logsByDate[date]!;
        var totalCups = 0;
        for (final log in dayLogs) {
          totalCups += log.cups;
        }
        final day = HydrationDay(
          localDate: date,
          totalCups: totalCups,
          logs: dayLogs,
        );
        outcomes.add(
          await _processHydration(day, resolvedProfile, announce: false),
        );
      }
    }

    final workoutRepository = _workoutSessionRepository;
    if (workoutRepository != null) {
      final sessions = await workoutRepository
          .watchSessions(dateRange: range)
          .first;
      final details = <WorkoutSessionDetail>[];
      for (final session in sessions) {
        final detail = await workoutRepository.readSession(session.id);
        if (detail == null) continue;
        details.add(detail);
        outcomes.add(await _processWorkoutSession(detail, announce: false));
      }
      outcomes.add(
        await _processWeeklyAttendance(
          weekStart: normalizedWeekStart,
          sessions: details,
          announce: false,
        ),
      );
      outcomes.add(
        await _processBlindSpotWeek(
          weekStart: normalizedWeekStart,
          sessions: details,
          announce: false,
        ),
      );
    }

    return outcomes;
  }

  /// Spends Zen Coins with the D-07 guards.
  ///
  /// Reward kinds are rejected. The cost must be positive; Philosophy Cards
  /// must be 20–50 coins and retroactive logs must use the dedicated 10-coin
  /// weekly-limited path. The append-only ledger rejects a spend that would
  /// make the balance negative.
  Future<ZenSpendOutcome> spend({
    required ZenTransactionKind kind,
    required int cost,
    required String sourceEventId,
    LocalDate? localDate,
    DateTime? occurredAtUtc,
    String? note,
  }) async {
    if (!zenIsSpendKind(kind)) {
      return ZenSpendRejected(
        reason: ZenSpendRejectionReason.invalidKind,
        balance: await _readBalanceValue(),
      );
    }
    if (sourceEventId.trim().isEmpty) {
      return ZenSpendRejected(
        reason: ZenSpendRejectionReason.invalidSourceEventId,
        balance: await _readBalanceValue(),
      );
    }
    if (cost <= 0) {
      return ZenSpendRejected(
        reason: ZenSpendRejectionReason.invalidAmount,
        balance: await _readBalanceValue(),
      );
    }
    if (kind == ZenTransactionKind.philosophyCard &&
        (cost < zenPhilosophyCardMinCost || cost > zenPhilosophyCardMaxCost)) {
      return ZenSpendRejected(
        reason: ZenSpendRejectionReason.costOutOfRange,
        balance: await _readBalanceValue(),
      );
    }
    if (kind == ZenTransactionKind.retroactiveLog) {
      if (cost != zenRetroactiveLogCost) {
        return ZenSpendRejected(
          reason: ZenSpendRejectionReason.costOutOfRange,
          balance: await _readBalanceValue(),
        );
      }
      return purchaseRetroactiveLog(
        sourceEventId: sourceEventId,
        localDate: localDate,
        occurredAtUtc: occurredAtUtc,
      );
    }

    final now = (occurredAtUtc ?? _localDay.nowUtc()).toUtc();
    final date = localDate ?? _localDay.localDateAt(now);
    final result = await _economyRepository.appendEntry(
      ZenLedgerEntryDraft(
        kind: kind,
        amount: -cost,
        sourceEventId: sourceEventId,
        exerciseId: null,
        exerciseName: null,
        effort: null,
        note: note,
        localDate: date,
        occurredAtUtc: now,
      ),
    );
    return _mapSpendAppendResult(result);
  }

  /// Purchases one retroactive-log fee (10 coins, max 2 per local week).
  ///
  /// The weekly limit and balance are checked through the append-only ledger;
  /// a duplicate [sourceEventId] returns the existing entry, while a third
  /// distinct purchase in the same Monday–Sunday local week is rejected. The
  /// spend's local date is the purchase day; logs for past days must still be
  /// entered in their source module (integration note in the P2.5 doc).
  Future<ZenSpendOutcome> purchaseRetroactiveLog({
    String? sourceEventId,
    LocalDate? localDate,
    DateTime? occurredAtUtc,
  }) {
    return _retroactiveMutex.run(() async {
      final now = (occurredAtUtc ?? _localDay.nowUtc()).toUtc();
      final today = localDate ?? _localDay.localDateAt(now);
      final weekStart = zenStartOfWeek(today);
      final weekRange = zenWeekRange(weekStart);
      final entries = await _economyRepository.readEntries(range: weekRange);
      final used = zenRetroactiveLogsInWeek(entries, weekStart);

      final suppliedId = sourceEventId?.trim();
      if (sourceEventId != null && (suppliedId == null || suppliedId.isEmpty)) {
        return ZenSpendRejected(
          reason: ZenSpendRejectionReason.invalidSourceEventId,
          balance: await _readBalanceValue(),
          usedThisWeek: used,
        );
      }
      if (suppliedId != null) {
        final existing = await _economyRepository.findEntryBySourceEventId(
          suppliedId,
        );
        if (existing != null) {
          return ZenSpendRecorded(
            ZenLedgerDuplicateSourceEvent(existingEntry: existing),
          );
        }
      }
      if (used >= zenMaxRetroactiveLogsPerWeek) {
        return ZenSpendRejected(
          reason: ZenSpendRejectionReason.retroactiveWeeklyLimit,
          balance: await _readBalanceValue(),
          usedThisWeek: used,
        );
      }

      final key =
          suppliedId ?? _nextRetroactiveSourceEventId(entries, weekStart);
      final result = await _economyRepository.appendEntry(
        ZenLedgerEntryDraft(
          kind: ZenTransactionKind.retroactiveLog,
          amount: -zenRetroactiveLogCost,
          sourceEventId: key,
          exerciseId: null,
          exerciseName: null,
          effort: null,
          note: 'Retroactive log',
          localDate: today,
          occurredAtUtc: now,
        ),
      );
      return _mapSpendAppendResult(result);
    });
  }

  /// Reads the current local week's retroactive-log allowance.
  Future<ZenRetroactiveAllowance> readRetroactiveAllowance({
    required LocalDate today,
  }) async {
    final weekStart = zenStartOfWeek(today);
    final range = zenWeekRange(weekStart);
    final entries = await _economyRepository.readEntries(range: range);
    return ZenRetroactiveAllowance(
      weekStart: weekStart,
      weekEnd: range.end,
      usedThisWeek: zenRetroactiveLogsInWeek(entries, weekStart),
      maxPerWeek: zenMaxRetroactiveLogsPerWeek,
      cost: zenRetroactiveLogCost,
    );
  }

  Future<ZenRewardOutcome> _processMeal(
    MealLog meal, {
    required bool announce,
  }) async {
    final key = 'meal_colors:${meal.id}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    if (meal.origin == RecordOrigin.imported) {
      return const ZenRewardSkipped(ZenRewardSkipReason.importedOrigin);
    }
    if (!zenMealEarnsReward(meal.colors)) {
      return const ZenRewardSkipped(ZenRewardSkipReason.insufficientMealColors);
    }
    return _appendReward(
      kind: ZenTransactionKind.mealColors,
      amount: zenMealReward,
      sourceEventId: key,
      localDate: meal.localDate,
      occurredAtUtc: meal.occurredAtUtc,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _processSleep(
    SleepLog log,
    UserProfile? profile, {
    required bool announce,
  }) async {
    final key = 'sleep_target:${log.localNightDate.iso8601}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    switch (evaluateZenSleepTarget(log, profile)) {
      case ZenSleepTargetResult.imported:
        return const ZenRewardSkipped(ZenRewardSkipReason.importedOrigin);
      case ZenSleepTargetResult.targetMissing:
        return const ZenRewardSkipped(ZenRewardSkipReason.sleepTargetMissing);
      case ZenSleepTargetResult.durationUnknown:
        return const ZenRewardSkipped(ZenRewardSkipReason.sleepDurationUnknown);
      case ZenSleepTargetResult.notMet:
        return const ZenRewardSkipped(ZenRewardSkipReason.sleepTargetNotMet);
      case ZenSleepTargetResult.met:
        break;
    }
    return _appendReward(
      kind: ZenTransactionKind.sleepTarget,
      amount: zenSleepTargetReward,
      sourceEventId: key,
      localDate: log.localNightDate,
      occurredAtUtc: log.occurredAtUtc,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _processHydration(
    HydrationDay day,
    UserProfile? profile, {
    required bool announce,
  }) async {
    final key = 'hydration_target:${day.localDate.iso8601}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    final logs = [
      for (final log in day.logs)
        if (log.localDate == day.localDate) log,
    ];
    if (logs.isNotEmpty &&
        logs.every((log) => log.origin == RecordOrigin.imported)) {
      return const ZenRewardSkipped(ZenRewardSkipReason.importedOrigin);
    }
    switch (evaluateZenHydrationTarget(logs, profile)) {
      case ZenHydrationTargetResult.targetMissing:
        return const ZenRewardSkipped(
          ZenRewardSkipReason.hydrationTargetMissing,
        );
      case ZenHydrationTargetResult.notMet:
        return const ZenRewardSkipped(
          ZenRewardSkipReason.hydrationTargetNotMet,
        );
      case ZenHydrationTargetResult.met:
        break;
    }

    final target = profile!.waterTargetCups!;
    final manualLogs =
        [
          for (final log in logs)
            if (log.origin == RecordOrigin.manual) log,
        ]..sort((a, b) {
          final byTime = a.occurredAtUtc.compareTo(b.occurredAtUtc);
          return byTime != 0 ? byTime : a.id.compareTo(b.id);
        });
    var cumulative = 0;
    var crossingAtUtc = manualLogs.last.occurredAtUtc.toUtc();
    for (final log in manualLogs) {
      cumulative += log.cups;
      if (cumulative >= target) {
        crossingAtUtc = log.occurredAtUtc.toUtc();
        break;
      }
    }

    return _appendReward(
      kind: ZenTransactionKind.hydrationTarget,
      amount: zenHydrationTargetReward,
      sourceEventId: key,
      localDate: day.localDate,
      occurredAtUtc: crossingAtUtc,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _processWorkoutSession(
    WorkoutSessionDetail detail, {
    required bool announce,
  }) async {
    final session = detail.session;
    final key = 'workout_session:${session.id}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    if (session.origin == RecordOrigin.imported) {
      return const ZenRewardSkipped(ZenRewardSkipReason.importedOrigin);
    }
    final completedSets = [
      for (final set in detail.sets)
        if (set.origin == RecordOrigin.manual && set.isCompleted) set,
    ];
    if (completedSets.isEmpty) {
      return const ZenRewardSkipped(ZenRewardSkipReason.notCompletedWorkout);
    }
    final effort = session.effortTier;
    if (effort == null) {
      return const ZenRewardSkipped(ZenRewardSkipReason.missingEffortTier);
    }

    var latestCompletedAt = completedSets.first.completedAtUtc!.toUtc();
    for (final set in completedSets.skip(1)) {
      final completedAt = set.completedAtUtc!.toUtc();
      if (completedAt.isAfter(latestCompletedAt)) {
        latestCompletedAt = completedAt;
      }
    }
    final exerciseIds = {for (final set in completedSets) set.exerciseId};

    return _appendReward(
      kind: ZenTransactionKind.workout,
      amount: zenWorkoutReward(effort),
      sourceEventId: key,
      localDate: session.localDate,
      occurredAtUtc: latestCompletedAt,
      exerciseId: exerciseIds.length == 1 ? exerciseIds.single : null,
      effort: effort,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _processWeeklyAttendance({
    required LocalDate weekStart,
    required Iterable<WorkoutSessionDetail> sessions,
    required bool announce,
  }) async {
    final normalizedWeekStart = zenStartOfWeek(weekStart);
    final key = 'weekly_attendance:${normalizedWeekStart.iso8601}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    final week = zenWeekRange(normalizedWeekStart);
    final latestCompletionByDate = <LocalDate, DateTime>{};
    for (final detail in sessions) {
      final session = detail.session;
      if (session.origin == RecordOrigin.imported) continue;
      if (!week.contains(session.localDate)) continue;
      for (final set in detail.sets) {
        if (set.origin != RecordOrigin.manual || !set.isCompleted) continue;
        final completedAt = set.completedAtUtc!.toUtc();
        final current = latestCompletionByDate[session.localDate];
        if (current == null || completedAt.isAfter(current)) {
          latestCompletionByDate[session.localDate] = completedAt;
        }
      }
    }
    final thresholdDate = zenWeeklyAttendanceThresholdDate(
      workoutDates: latestCompletionByDate.keys,
      weekStart: normalizedWeekStart,
    );
    if (thresholdDate == null) {
      return const ZenRewardSkipped(
        ZenRewardSkipReason.insufficientAttendanceDays,
      );
    }
    return _appendReward(
      kind: ZenTransactionKind.weeklyAttendance,
      amount: zenWeeklyAttendanceReward,
      sourceEventId: key,
      localDate: thresholdDate,
      occurredAtUtc: latestCompletionByDate[thresholdDate]!,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _processBlindSpotWeek({
    required LocalDate weekStart,
    required Iterable<WorkoutSessionDetail> sessions,
    required bool announce,
  }) async {
    final normalizedWeekStart = zenStartOfWeek(weekStart);
    final key = 'blind_spot_free_week:${normalizedWeekStart.iso8601}';
    final existing = await _economyRepository.findEntryBySourceEventId(key);
    if (existing != null) {
      return ZenRewardRecorded(
        ZenLedgerDuplicateSourceEvent(existingEntry: existing),
      );
    }
    final week = zenWeekRange(normalizedWeekStart);
    final events = <_ExerciseCompletionEvent>[];
    for (final detail in sessions) {
      final session = detail.session;
      if (session.origin == RecordOrigin.imported) continue;
      if (!week.contains(session.localDate)) continue;
      for (final set in detail.sets) {
        if (set.origin != RecordOrigin.manual || !set.isCompleted) continue;
        if (!week.contains(set.localDate)) continue;
        events.add(
          _ExerciseCompletionEvent(
            set: set,
            completedAtUtc: set.completedAtUtc!.toUtc(),
          ),
        );
      }
    }
    if (events.isEmpty) {
      return const ZenRewardSkipped(
        ZenRewardSkipReason.incompleteMuscleCoverage,
      );
    }
    events.sort((a, b) {
      final byDate = a.set.localDate.compareTo(b.set.localDate);
      if (byDate != 0) return byDate;
      final byTime = a.completedAtUtc.compareTo(b.completedAtUtc);
      if (byTime != 0) return byTime;
      return a.set.id.compareTo(b.set.id);
    });

    final taxonomyRepository = _exerciseTaxonomyRepository;
    if (taxonomyRepository == null) {
      return const ZenRewardSkipped(ZenRewardSkipReason.taxonomyUnavailable);
    }
    final TaxonomyCatalog catalog;
    try {
      catalog = await _loadCatalog();
    } catch (_) {
      _catalogFuture = null;
      return const ZenRewardSkipped(ZenRewardSkipReason.taxonomyUnavailable);
    }
    final requiredGroupIds = {
      for (final group in catalog.muscleGroups) group.id,
    };
    if (requiredGroupIds.length != zenCanonicalMuscleGroupCount) {
      return const ZenRewardSkipped(ZenRewardSkipReason.taxonomyUnavailable);
    }

    final coveredGroupIds = <String>{};
    final mappingCache = <String, ExerciseTaxonomyMapping?>{};
    LocalDate? thresholdDate;
    DateTime? thresholdTime;
    for (final event in events) {
      final exerciseId = event.set.exerciseId;
      if (!mappingCache.containsKey(exerciseId)) {
        try {
          mappingCache[exerciseId] = await taxonomyRepository
              .readExerciseMapping(exerciseId);
        } catch (_) {
          mappingCache[exerciseId] = null;
        }
      }
      final mapping = mappingCache[exerciseId];
      if (mapping == null) continue;
      coveredGroupIds.addAll(
        mapping.targetGroupIds.where(requiredGroupIds.contains),
      );
      coveredGroupIds.addAll(
        mapping.supportingGroupIds.where(requiredGroupIds.contains),
      );
      if (zenBlindSpotWeekMet(
        coveredGroupIds: coveredGroupIds,
        requiredGroupIds: requiredGroupIds,
      )) {
        thresholdDate = event.set.localDate;
        thresholdTime = event.completedAtUtc;
        break;
      }
    }
    if (thresholdDate == null || thresholdTime == null) {
      return const ZenRewardSkipped(
        ZenRewardSkipReason.incompleteMuscleCoverage,
      );
    }
    return _appendReward(
      kind: ZenTransactionKind.blindSpotFreeWeek,
      amount: zenBlindSpotWeekReward,
      sourceEventId: key,
      localDate: thresholdDate,
      occurredAtUtc: thresholdTime,
      announce: announce,
    );
  }

  Future<ZenRewardOutcome> _appendReward({
    required ZenTransactionKind kind,
    required int amount,
    required String sourceEventId,
    required LocalDate localDate,
    required DateTime occurredAtUtc,
    String? exerciseId,
    String? exerciseName,
    EffortTier? effort,
    String? note,
    bool announce = true,
  }) async {
    final result = await _economyRepository.appendEntry(
      ZenLedgerEntryDraft(
        kind: kind,
        amount: amount,
        sourceEventId: sourceEventId,
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        effort: effort,
        note: note,
        localDate: localDate,
        occurredAtUtc: occurredAtUtc.toUtc(),
      ),
    );
    if (result is ZenLedgerInsufficientBalance) {
      return const ZenRewardSkipped(ZenRewardSkipReason.appendRejected);
    }
    if (result is ZenLedgerAppended) {
      _recordRewardAppend(
        ZenRewardAppend(
          entry: result.entry,
          balanceBefore: result.balance - result.entry.amount,
          balanceAfter: result.balance,
        ),
        announce: announce,
      );
    }
    return ZenRewardRecorded(result);
  }

  void _recordRewardAppend(ZenRewardAppend append, {required bool announce}) {
    if (!_isRevealableReward(append.entry)) return;
    if (_explicitActivityKinds.contains(append.entry.kind)) {
      _pendingExplicitAppends.add(append);
      return;
    }
    if (announce && !_rewardAppendController.isClosed) {
      _rewardAppendController.add(append);
    }
  }

  void _flushPendingExplicitAppends() {
    if (_pendingExplicitAppends.isEmpty) return;
    final pending = List<ZenRewardAppend>.from(_pendingExplicitAppends);
    _pendingExplicitAppends.clear();
    if (_rewardAppendController.isClosed) return;
    final seenEntryIds = <int>{};
    for (final append in pending) {
      if (seenEntryIds.add(append.entry.id)) {
        _rewardAppendController.add(append);
      }
    }
  }

  bool _isRevealableReward(ZenLedgerEntry entry) {
    final sourceEventId = entry.sourceEventId;
    if (sourceEventId.startsWith('owner_import:')) return false;
    return switch (entry.kind) {
      ZenTransactionKind.mealColors => sourceEventId.startsWith('meal_colors:'),
      ZenTransactionKind.sleepTarget => sourceEventId.startsWith(
        'sleep_target:',
      ),
      ZenTransactionKind.hydrationTarget => sourceEventId.startsWith(
        'hydration_target:',
      ),
      ZenTransactionKind.workout => sourceEventId.startsWith(
        'workout_session:',
      ),
      ZenTransactionKind.weeklyAttendance ||
      ZenTransactionKind.blindSpotFreeWeek ||
      ZenTransactionKind.retroactiveLog ||
      ZenTransactionKind.philosophyCard ||
      ZenTransactionKind.decoration ||
      ZenTransactionKind.spend => false,
    };
  }

  Future<UserProfile?> _resolveProfile(UserProfile? supplied) async {
    if (supplied != null) return supplied;
    final repository = _profileRepository;
    if (repository == null) return null;
    return repository.readProfile();
  }

  Future<TaxonomyCatalog> _loadCatalog() {
    return _catalogFuture ??= _exerciseTaxonomyRepository!.readCatalog(
      locale: kDefaultLocale,
    );
  }

  Future<int> _readBalanceValue() async {
    final balance = await _economyRepository.readBalance();
    return balance.balance;
  }

  ZenSpendOutcome _mapSpendAppendResult(ZenLedgerAppendResult result) {
    if (result is ZenLedgerInsufficientBalance) {
      return ZenSpendRejected(
        reason: ZenSpendRejectionReason.insufficientBalance,
        balance: result.balance,
      );
    }
    return ZenSpendRecorded(result);
  }

  String _nextRetroactiveSourceEventId(
    Iterable<ZenLedgerEntry> entries,
    LocalDate weekStart,
  ) {
    final prefix = 'retroactive_log:${weekStart.iso8601}:';
    var maximum = 0;
    for (final entry in entries) {
      if (entry.kind != ZenTransactionKind.retroactiveLog) continue;
      if (!entry.sourceEventId.startsWith(prefix)) continue;
      final value = int.tryParse(entry.sourceEventId.substring(prefix.length));
      if (value != null && value > maximum) maximum = value;
    }
    return '$prefix${maximum + 1}';
  }
}

final class _ExerciseCompletionEvent {
  const _ExerciseCompletionEvent({
    required this.set,
    required this.completedAtUtc,
  });

  final WorkoutSet set;
  final DateTime completedAtUtc;
}

/// Serializes retroactive purchases so the weekly limit cannot be exceeded by
/// concurrent taps in the same process. The ledger itself remains the final
/// append-only/idempotency authority.
///
/// The lock is created lazily on first use (no future is captured at service
/// construction), so callers in a widget-test fake-async zone still run their
/// continuations in that zone.
final class _AsyncMutex {
  bool _locked = false;
  final List<Completer<void>> _waiters = [];

  Future<T> run<T>(Future<T> Function() action) async {
    if (_locked) {
      final waiter = Completer<void>();
      _waiters.add(waiter);
      await waiter.future;
    }
    _locked = true;
    try {
      return await action();
    } finally {
      if (_waiters.isNotEmpty) {
        _waiters.removeAt(0).complete();
      } else {
        _locked = false;
      }
    }
  }
}

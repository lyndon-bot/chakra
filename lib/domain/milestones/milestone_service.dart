/// Tiny local P2.6 milestone trigger orchestration.
///
/// The service reads manual facts, evaluates the deterministic domain rules,
/// and records at most one newly eligible milestone per explicit source event.
/// Milestone-row uniqueness is durable idempotency across restarts; the
/// source-event token guard is additionally held in memory for the current
/// service instance (the accepted schema has no source-event column on
/// `milestones`). Imported/starter history never reaches this service as
/// eligible facts. It never writes the Zen ledger or spending state.
library;

import 'dart:collection';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/milestone_repository.dart';
import 'milestone_definitions.dart';
import 'milestone_domain.dart';
import 'milestone_source.dart';

/// Outcome status of one source-event trigger pass.
enum MilestoneTriggerStatus {
  /// One new milestone row (and its linked quote) was recorded.
  unlocked,

  /// No new milestone became eligible; already-recorded keys were skipped.
  noNewMilestone,

  /// The same source-event token was already handled by this service.
  duplicateSourceEvent,
}

/// Outcome of one source-event trigger pass.
final class MilestoneTriggerOutcome {
  /// Creates a trigger outcome.
  const MilestoneTriggerOutcome({
    required this.status,
    this.milestone,
    this.definition,
  });

  /// Outcome status.
  final MilestoneTriggerStatus status;

  /// Newly recorded milestone, when [status] is
  /// [MilestoneTriggerStatus.unlocked].
  final Milestone? milestone;

  /// Definition for the newly recorded milestone, when unlocked.
  final MilestoneDefinition? definition;
}

/// Local trigger orchestration for F-006.
final class MilestoneTriggerService {
  /// Creates the service.
  ///
  /// [handledSourceEventLimit] bounds the in-memory source-event dedupe token
  /// cache; milestone keys remain durably unique regardless.
  MilestoneTriggerService({
    required MilestoneRepository milestoneRepository,
    required MilestoneSourceReader sourceReader,
    required LocalDayService localDayService,
    int handledSourceEventLimit = 128,
  }) : _milestoneRepository = milestoneRepository,
       _sourceReader = sourceReader,
       _localDayService = localDayService,
       _handledSourceEventLimit = handledSourceEventLimit {
    if (handledSourceEventLimit <= 0) {
      throw ArgumentError.value(
        handledSourceEventLimit,
        'handledSourceEventLimit',
        'must be positive',
      );
    }
  }

  final MilestoneRepository _milestoneRepository;
  final MilestoneSourceReader _sourceReader;
  final LocalDayService _localDayService;
  final int _handledSourceEventLimit;
  final LinkedHashSet<String> _handledSourceEvents = LinkedHashSet<String>();

  /// Evaluates manual facts for one explicit in-app source event.
  ///
  /// * [sourceEventId] identifies the explicit source event (for example
  ///   `workout_log:42`); empty IDs are rejected.
  /// * At most one new milestone is recorded per call. If several conditions
  ///   are eligible at once, the first in catalogue order is recorded; later
  ///   source events may record the remaining eligible milestones.
  /// * Reusing the same source-event ID while it is in the bounded cache
  ///   returns [MilestoneTriggerStatus.duplicateSourceEvent] without a write.
  /// * The linked quote is the definition's deterministic primary quote; the
  ///   milestone row references it while `quotes.unlocked` stays untouched.
  Future<MilestoneTriggerOutcome> handleSourceEvent({
    required String sourceEventId,
  }) async {
    final token = sourceEventId.trim();
    if (token.isEmpty) {
      throw ArgumentError.value(
        sourceEventId,
        'sourceEventId',
        'must not be empty',
      );
    }
    if (_handledSourceEvents.contains(token)) {
      return const MilestoneTriggerOutcome(
        status: MilestoneTriggerStatus.duplicateSourceEvent,
      );
    }

    final facts = await _sourceReader.readFacts();
    final evaluation = evaluateMilestoneTriggers(facts);
    for (final key in evaluation.eligibleKeys) {
      final definition = MilestoneDefinitions.byKey[key];
      if (definition == null) continue;
      final existing = await _milestoneRepository.findMilestone(key);
      if (existing != null) continue;
      final result = await _milestoneRepository.recordMilestone(
        MilestoneDraft(
          milestoneKey: key,
          triggeredAtUtc: _localDayService.nowUtc().toUtc(),
          quoteId: definition.primaryQuoteId,
        ),
      );
      if (result is MilestoneRecorded) {
        _rememberSourceEvent(token);
        return MilestoneTriggerOutcome(
          status: MilestoneTriggerStatus.unlocked,
          milestone: result.milestone,
          definition: definition,
        );
      }
      // Another writer won the unique-key race; continue looking for one
      // other eligible milestone in this pass, still at most one new row.
    }
    _rememberSourceEvent(token);
    return const MilestoneTriggerOutcome(
      status: MilestoneTriggerStatus.noNewMilestone,
    );
  }

  void _rememberSourceEvent(String token) {
    _handledSourceEvents.add(token);
    while (_handledSourceEvents.length > _handledSourceEventLimit) {
      _handledSourceEvents.remove(_handledSourceEvents.first);
    }
  }
}

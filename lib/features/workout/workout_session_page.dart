/// Workout session page: start/finish a session and log actual sets.
///
/// Starting a workout creates a local `workout_logs` row immediately; fields
/// and sets are saved as they are entered. “Save & finish” updates the session
/// fields. There is no rewards/economy calculation in this feature.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../domain/owner_import/owner_journal_mapper.dart';
import '../../domain/owner_import/owner_journal_stored_entry.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'exercise_library_page.dart';
import 'quick_workout.dart';
import 'quick_workout_list.dart';
import 'set_editor_page.dart';
import 'widgets/workout_block_widgets.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Creates or opens a workout session.
class WorkoutSessionPage extends StatefulWidget {
  /// Creates the session page.
  const WorkoutSessionPage({
    super.key,
    required this.sessionRepository,
    required this.planRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    this.sessionId,
    this.planId,
    this.ownerImporter,
    this.focusMode = false,
    this.quickPlan,
  });

  /// Session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Plan repository for plan-linked logging.
  final WorkoutPlanRepository planRepository;

  /// Exercise library repository for names and picker.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Existing session ID to open; null starts a new session.
  final int? sessionId;

  /// Optional source plan for a new session.
  final int? planId;

  /// Optional owner-import service for source muscle groups and remapping.
  final OwnerJournalImporter? ownerImporter;

  /// Whether this is the dedicated Start Workout focus mode.
  ///
  /// Focus mode is used for new in-progress sessions: it presents an immersive
  /// timer-first header, auto rest timer, and focused set logging, while still
  /// persisting every set immediately. Reviewing/editing history keeps the
  /// standard editor layout (`focusMode: false`).
  final bool focusMode;

  /// Optional in-memory quick-plan guidance (F-026).
  ///
  /// Targets are shown as a quick list and are fixed once the session starts.
  /// They are never written to plan tables or session rows and are lost when
  /// the session is finished or discarded. Only normal sessions/sets persist.
  final List<QuickExerciseTarget>? quickPlan;

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
  late final List<QuickExerciseTarget> _quickTargets;

  final _durationController = TextEditingController();
  final _rpeController = TextEditingController();
  final _notesController = TextEditingController();

  int? _sessionId;
  int? _planId;
  WorkoutPlan? _plan;
  LocalDate? _localDate;
  DateTime? _startedAtUtc;
  RecordOrigin _origin = RecordOrigin.manual;
  WorkoutKind _kind = WorkoutKind.strength;
  EffortTier? _effortTier;
  Stream<WorkoutSessionDetail?>? _sessionStream;
  Stream<List<OwnerJournalStoredEntry>>? _ownerEntriesStream;
  bool _loading = true;
  bool _saving = false;
  bool _remapping = false;
  bool _createdHere = false;
  String? _errorText;

  Timer? _ticker;
  bool _paused = false;
  DateTime? _pausedAt;
  Duration _pausedAccumulated = Duration.zero;
  Duration _elapsed = Duration.zero;
  int? _restTotalSeconds;
  int _restRemainingSeconds = 0;
  DateTime? _restEndsAt;
  bool _restComplete = false;
  bool _restPaused = false;

  @override
  void initState() {
    super.initState();
    _quickTargets = List<QuickExerciseTarget>.unmodifiable(
      widget.quickPlan ?? const <QuickExerciseTarget>[],
    );
    _createdHere = widget.sessionId == null;
    _ownerEntriesStream =
        widget.ownerImporter != null && widget.sessionId != null
        ? widget.ownerImporter!.watchSessionEntries(widget.sessionId!)
        : null;
    _initialize();
    if (widget.focusMode) {
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _syncTimers(),
      );
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _durationController.dispose();
    _rpeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      late WorkoutSessionDetail detail;
      if (widget.sessionId != null) {
        final existing = await widget.sessionRepository.readSession(
          widget.sessionId!,
        );
        if (existing == null) {
          throw const RepositoryInvariantException('session_not_found');
        }
        detail = existing;
      } else {
        final now = widget.localDayService.nowUtc().toUtc();
        final localDate = widget.localDayService.localDateAt(now);
        final id = await widget.sessionRepository.recordSession(
          WorkoutSessionDraft(
            planId: widget.planId,
            kind: WorkoutKind.strength,
            localDate: localDate,
            startedAtUtc: now,
            durationMin: null,
            effortTier: null,
            rpe: null,
            notes: null,
            origin: RecordOrigin.manual,
          ),
        );
        final created = await widget.sessionRepository.readSession(id);
        if (created == null) {
          throw const RepositoryInvariantException('session_not_found');
        }
        detail = created;
      }
      WorkoutPlan? plan;
      if (detail.session.planId != null) {
        plan = await widget.planRepository.readPlan(detail.session.planId!);
      }
      if (!mounted) return;
      setState(() {
        _sessionId = detail.session.id;
        _planId = detail.session.planId;
        _plan = plan;
        _localDate = detail.session.localDate;
        _startedAtUtc = detail.session.startedAtUtc;
        _origin = detail.session.origin;
        _kind = detail.session.kind;
        _effortTier = detail.session.effortTier;
        _durationController.text = detail.session.durationMin?.toString() ?? '';
        _rpeController.text = detail.session.rpe == null
            ? ''
            : formatWorkoutNumber(detail.session.rpe!);
        _notesController.text = detail.session.notes ?? '';
        _sessionStream = widget.sessionRepository.watchSession(
          detail.session.id,
        );
        _elapsed = _computeElapsed(_now());
        _loading = false;
      });
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = widget.vocabulary.text(
          'workout.error.generic',
          widget.locale,
        );
      });
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final activity = ZenActivityScope.maybeRead(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      int? duration;
      if (widget.focusMode) {
        final elapsedNow = _computeElapsed(_now());
        _elapsed = elapsedNow;
        duration = math.max(
          1,
          math.min(24 * 60, (elapsedNow.inSeconds / 60).round()),
        );
      } else {
        final durationText = _durationController.text.trim();
        duration = durationText.isEmpty ? null : int.tryParse(durationText);
        if (durationText.isNotEmpty && duration == null) {
          throw const _SessionFormException('number');
        }
      }
      final rpeText = _rpeController.text.trim();
      final rpe = rpeText.isEmpty ? null : double.tryParse(rpeText);
      if (rpeText.isNotEmpty && rpe == null) {
        throw const _SessionFormException('number');
      }
      final draft = WorkoutSessionDraft(
        planId: _planId,
        kind: _kind,
        localDate: _localDate!,
        startedAtUtc: _startedAtUtc,
        durationMin: duration,
        effortTier: _effortTier,
        rpe: rpe,
        notes: _notesController.text,
        origin: _origin,
      );
      Future<void> persist() =>
          widget.sessionRepository.updateSession(sessionId, draft);
      final economy = activity?.economy;
      if (economy == null) {
        await persist();
        activity?.feedback.confirmLogged();
      } else {
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.workout,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            await persist();
            try {
              final detail = await widget.sessionRepository.readSession(
                sessionId,
              );
              if (detail != null) await economy.processWorkoutSession(detail);
            } catch (_) {
              // The session was saved; reward processing is best-effort.
            }
          },
        );
      }
      if (!mounted) return;
      _ticker?.cancel();
      Navigator.of(context).pop(true);
    } on _SessionFormException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.text(
          'workout.error.form_number',
          widget.locale,
        );
      });
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.text(
          'workout.error.generic',
          widget.locale,
        );
      });
    }
  }

  ({WorkoutBlock block, WorkoutBlockItem item})? _locateBlockItem(
    int blockItemId,
  ) {
    final plan = _plan;
    if (plan == null) return null;
    for (final block in plan.blocks) {
      for (final item in block.items) {
        if (item.id == blockItemId) return (block: block, item: item);
      }
    }
    return null;
  }

  bool get _hasQuickPlan => _quickTargets.isNotEmpty;

  Future<bool> _openSetEditor({
    WorkoutSet? existingSet,
    WorkoutBlockItem? plannedItem,
    String? fixedExerciseId,
    int? roundIndex,
    required int suggestedSetIndex,
  }) async {
    final sessionId = _sessionId;
    if (sessionId == null) return false;
    final now = widget.localDayService.nowUtc().toUtc();
    final capturedDate = widget.localDayService.localDateAt(now);
    final placed = plannedItem != null
        ? _locateBlockItem(plannedItem.id)
        : existingSet?.blockItemId != null
        ? _locateBlockItem(existingSet!.blockItemId!)
        : null;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SetEditorPage(
          sessionRepository: widget.sessionRepository,
          library: widget.library,
          catalog: widget.catalog,
          localDayService: widget.localDayService,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          sessionId: sessionId,
          localDate: capturedDate,
          existingSet: existingSet,
          fixedExerciseId: plannedItem?.exerciseId ?? fixedExerciseId,
          blockItemId: plannedItem?.id,
          roundIndex: roundIndex ?? existingSet?.roundIndex,
          blockType: placed?.block.type,
          blockRounds: placed?.block.rounds,
          suggestedSetIndex: suggestedSetIndex,
        ),
      ),
    );
    if (saved == true && widget.focusMode && mounted && !_paused) {
      final restSeconds = _restSecondsFor(
        plannedItem: plannedItem,
        existingSet: existingSet,
      );
      if (restSeconds > 0) _startRestTimer(restSeconds);
    }
    return saved == true;
  }

  Future<void> _restoreSet(WorkoutSetDraft draft) async {
    try {
      await widget.sessionRepository.logSet(draft);
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorText = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = widget.vocabulary.text(
          'workout.error.generic',
          widget.locale,
        );
      });
    }
  }

  Future<void> _deleteSet(WorkoutSet set) async {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final confirmed = await showWorkoutConfirmDialog(
      context,
      title: vocab.text('workout.session.delete_set_title', locale),
      body: vocab.text('workout.session.delete_set_body', locale),
      cancelLabel: vocab.text('workout.cancel', locale),
      confirmLabel: vocab.text('workout.delete', locale),
    );
    if (!confirmed) return;
    final draft = WorkoutSetDraft(
      workoutLogId: set.workoutLogId,
      blockItemId: set.blockItemId,
      roundIndex: set.roundIndex,
      exerciseId: set.exerciseId,
      setIndex: set.setIndex,
      localDate: set.localDate,
      reps: set.reps,
      durationSeconds: set.durationSeconds,
      load: set.load,
      rpe: set.rpe,
      completedAtUtc: set.completedAtUtc,
      origin: set.origin,
      timingActiveMs: set.timingActiveMs,
      repTimings: [
        for (final rep in set.repTimings)
          WorkoutRepTimingDraft(repIndex: rep.repIndex, activeMs: rep.activeMs),
      ],
    );
    try {
      await widget.sessionRepository.deleteSet(set.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vocab.text('workout.set.deleted', locale)),
          action: SnackBarAction(
            label: vocab.text('workout.undo', locale),
            onPressed: () => _restoreSet(draft),
          ),
        ),
      );
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorText = vocab.errorFor(error.code, locale);
      });
    }
  }

  Future<void> _discardSession() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final confirmed = await showWorkoutConfirmDialog(
      context,
      title: vocab.text('workout.session.discard_title', locale),
      body: vocab.text('workout.session.discard_body', locale),
      cancelLabel: vocab.text('workout.plan.keep_editing', locale),
      confirmLabel: vocab.text('workout.session.discard', locale),
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.sessionRepository.deleteSession(sessionId);
      if (!mounted) return;
      Navigator.of(context).pop(false);
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorText = vocab.errorFor(error.code, locale);
      });
    }
  }

  int _nextSetIndex(
    Iterable<WorkoutSet> sets, {
    int? blockItemId,
    bool adHocOnly = false,
  }) {
    var maximum = -1;
    for (final set in sets) {
      if (adHocOnly) {
        if (set.blockItemId != null) continue;
      } else if (blockItemId != null && set.blockItemId != blockItemId) {
        continue;
      }
      if (set.setIndex > maximum) maximum = set.setIndex;
    }
    return maximum + 1;
  }

  Widget _buildPlannedBlock(
    BuildContext context,
    WorkoutBlock block,
    List<WorkoutSet> sets,
  ) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final structured = block.type != WorkoutBlockType.straight;
    final rounds = block.rounds ?? 0;
    return WorkoutCard(
      key: ValueKey('workout.planned.block.${block.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              WorkoutChip(
                label: vocab.blockTypeLabel(block.type, locale),
                icon: _sessionBlockIcon(block.type),
              ),
              if (block.rounds != null)
                WorkoutChip(
                  label: '×${block.rounds} ${vocab.text('term.round', locale)}',
                  icon: Icons.repeat,
                ),
            ],
          ),
          if (block.notes != null && block.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              block.notes!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
          const SizedBox(height: 10),
          WorkoutBlockFrame(
            blockType: block.type,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < block.items.length; index++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WorkoutExerciseMeta(
                          library: widget.library,
                          exerciseId: block.items[index].exerciseId,
                          catalog: widget.catalog,
                          vocabulary: vocab,
                          locale: locale,
                          nameStyle: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${vocab.text('workout.session.target', locale)}: '
                          '${formatWorkoutTarget(block.items[index], vocab, locale)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: ZenColors.muted),
                        ),
                        if (!structured) ...[
                          const SizedBox(height: 6),
                          ZenOutlinedButton.icon(
                            key: ValueKey(
                              'workout.session.log_planned.${block.items[index].id}',
                            ),
                            onPressed: () => _openSetEditor(
                              plannedItem: block.items[index],
                              suggestedSetIndex: _nextSetIndex(
                                sets,
                                blockItemId: block.items[index].id,
                              ),
                            ),
                            icon: const Icon(Icons.add_task_outlined),
                            label: Text(
                              vocab.text(
                                'workout.session.add_planned_set',
                                locale,
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (var round = 0; round < rounds; round++)
                                _buildRoundButton(
                                  block: block,
                                  item: block.items[index],
                                  round: round,
                                  sets: sets,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (index != block.items.length - 1)
                    const Divider(height: 16, color: ZenColors.line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton({
    required WorkoutBlock block,
    required WorkoutBlockItem item,
    required int round,
    required List<WorkoutSet> sets,
  }) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final roundSets = sets
        .where((s) => s.blockItemId == item.id && s.roundIndex == round)
        .toList(growable: false);
    final existing = roundSets.isEmpty ? null : roundSets.first;
    final completed = existing?.isCompleted ?? false;
    return ZenOutlinedButton.icon(
      key: ValueKey('workout.session.log_planned.${item.id}.round.$round'),
      onPressed: () => _openSetEditor(
        existingSet: existing,
        plannedItem: existing == null ? item : null,
        roundIndex: round,
        suggestedSetIndex: round,
      ),
      icon: Icon(
        completed ? Icons.check_circle_outline : Icons.circle_outlined,
      ),
      label: Text('${vocab.text('term.round', locale)} ${round + 1}'),
    );
  }

  Future<void> _remapOwnerEntry(OwnerJournalStoredEntry entry) async {
    final importer = widget.ownerImporter;
    if (importer == null || _remapping) return;
    final summary = await Navigator.of(context).push<ExerciseSummary>(
      MaterialPageRoute<ExerciseSummary>(
        builder: (_) => ExercisePickerPage(
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
    if (summary == null || !mounted) return;
    setState(() => _remapping = true);
    try {
      await importer.remapSourceName(
        nameKey: entry.nameKey,
        canonicalExerciseId: summary.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.vocabulary.text(
              'workout.session.remap_saved',
              widget.locale,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.vocabulary.text(
              'workout.session.remap_failed',
              widget.locale,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _remapping = false);
    }
  }

  DateTime _now() => widget.localDayService.nowUtc().toUtc();

  Duration _computeElapsed(DateTime now) {
    final start = _startedAtUtc;
    if (start == null) return Duration.zero;
    var value = now.difference(start) - _pausedAccumulated;
    final pausedAt = _pausedAt;
    if (_paused && pausedAt != null) {
      value -= now.difference(pausedAt);
    }
    return value.isNegative ? Duration.zero : value;
  }

  /// Updates the timer display once per second. It never calls `setState`
  /// when the visible second and rest second are unchanged, which keeps
  /// static/frozen clocks (tests, waiting screens) from scheduling frames.
  void _syncTimers() {
    if (!mounted || !widget.focusMode) return;
    final now = _now();
    var changed = false;
    final elapsedNow = _computeElapsed(now);
    if (elapsedNow.inSeconds != _elapsed.inSeconds) {
      _elapsed = elapsedNow;
      changed = true;
    }
    final restEndsAt = _restEndsAt;
    if (restEndsAt != null) {
      final remaining = restEndsAt.difference(now);
      if (remaining <= Duration.zero) {
        _restEndsAt = null;
        _restRemainingSeconds = 0;
        _restComplete = true;
        changed = true;
        _playRestCompleteCue();
      } else {
        final next = remaining.inMilliseconds == 0
            ? 0
            : (remaining.inMilliseconds / 1000).ceil();
        if (next != _restRemainingSeconds) {
          _restRemainingSeconds = next;
          changed = true;
        }
      }
    }
    if (changed) setState(() {});
  }

  void _playRestCompleteCue() {
    if (!mounted) return;
    ZenActivityScope.maybeRead(context)?.feedback.restComplete();
  }

  void _startRestTimer(int seconds) {
    final total = seconds.clamp(1, 3600);
    final now = _now();
    setState(() {
      _restTotalSeconds = total;
      _restRemainingSeconds = total;
      _restEndsAt = _paused ? null : now.add(Duration(seconds: total));
      _restComplete = false;
      _restPaused = false;
    });
  }

  void _adjustRestTimer(int deltaSeconds) {
    final total = _restTotalSeconds;
    if (total == null) return;
    final now = _now();
    final restEndsAt = _restEndsAt;
    final current = restEndsAt == null
        ? _restRemainingSeconds
        : math.max(
            0,
            (restEndsAt.difference(now).inMilliseconds / 1000).ceil(),
          );
    final next = math.max(0, math.min(3600, current + deltaSeconds));
    setState(() {
      _restRemainingSeconds = next;
      _restTotalSeconds = math.max(total, next);
      if (next > 0) _restComplete = false;
      if (next == 0) {
        _restEndsAt = null;
        _restComplete = true;
      } else if (!_paused && !_restPaused) {
        _restEndsAt = now.add(Duration(seconds: next));
      } else {
        _restEndsAt = null;
      }
    });
  }

  void _toggleRestPause() {
    if (_restTotalSeconds == null || _restComplete || _paused) return;
    final now = _now();
    setState(() {
      if (_restPaused) {
        _restPaused = false;
        _restEndsAt = now.add(Duration(seconds: _restRemainingSeconds));
      } else {
        final restEndsAt = _restEndsAt;
        if (restEndsAt != null) {
          _restRemainingSeconds = math.max(
            0,
            (restEndsAt.difference(now).inMilliseconds / 1000).ceil(),
          );
        }
        _restEndsAt = null;
        _restPaused = true;
      }
    });
  }

  void _stopRestTimer() {
    if (_restTotalSeconds == null) return;
    setState(() {
      _restTotalSeconds = null;
      _restRemainingSeconds = 0;
      _restEndsAt = null;
      _restComplete = false;
      _restPaused = false;
    });
  }

  void _togglePause() {
    final now = _now();
    setState(() {
      if (_paused) {
        final pausedAt = _pausedAt;
        if (pausedAt != null) {
          _pausedAccumulated += now.difference(pausedAt);
        }
        _pausedAt = null;
        _paused = false;
        _elapsed = _computeElapsed(now);
        if (_restTotalSeconds != null &&
            _restRemainingSeconds > 0 &&
            !_restComplete &&
            !_restPaused) {
          _restEndsAt = now.add(Duration(seconds: _restRemainingSeconds));
        }
      } else {
        _elapsed = _computeElapsed(now);
        _pausedAt = now;
        _paused = true;
        final restEndsAt = _restEndsAt;
        if (restEndsAt != null) {
          _restRemainingSeconds = math.max(
            0,
            (restEndsAt.difference(now).inMilliseconds / 1000).ceil(),
          );
          _restEndsAt = null;
        }
      }
    });
  }

  int _restSecondsFor({
    WorkoutBlockItem? plannedItem,
    WorkoutSet? existingSet,
  }) {
    final blockItemId = existingSet?.blockItemId;
    final item =
        plannedItem ??
        (blockItemId == null ? null : _locateBlockItem(blockItemId)?.item);
    return item?.restSeconds ?? 90;
  }

  Widget _buildPlanAndSetsContent(BuildContext context, List<WorkoutSet> sets) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final plan = _plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_hasQuickPlan) ...[
          QuickWorkoutListCard(
            key: const ValueKey('workout.session.quick_list'),
            targets: _quickTargets,
            sets: sets,
            library: widget.library,
            vocabulary: vocab,
            locale: locale,
            onAddSet: (target) => _openSetEditor(
              fixedExerciseId: target.exerciseId,
              suggestedSetIndex: quickNextSetIndex(sets, target.exerciseId),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (plan != null && plan.blocks.isNotEmpty) ...[
          WorkoutSectionTitle(vocab.text('workout.session.planned', locale)),
          const SizedBox(height: 8),
          for (final block in plan.blocks) ...[
            _buildPlannedBlock(context, block, sets),
            const SizedBox(height: 10),
          ],
        ],
        WorkoutSectionTitle(vocab.text('workout.session.sets', locale)),
        const SizedBox(height: 8),
        if (sets.isEmpty)
          Text(
            vocab.text('workout.session.no_sets', locale),
            style: const TextStyle(color: ZenColors.muted),
          )
        else
          for (final set in sets) ...[
            _SetCard(
              key: ValueKey('workout.set.${set.id}'),
              set: set,
              library: widget.library,
              vocabulary: vocab,
              locale: locale,
              onEdit: () => _openSetEditor(
                existingSet: set,
                suggestedSetIndex: set.setIndex,
              ),
              onDelete: () => _deleteSet(set),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        ZenOutlinedButton.icon(
          key: const ValueKey('workout.session.add_set'),
          onPressed: () => _openSetEditor(
            suggestedSetIndex: _nextSetIndex(sets, adHocOnly: true),
          ),
          icon: const Icon(Icons.add),
          label: Text(vocab.text('workout.session.add_set', locale)),
        ),
      ],
    );
  }

  Widget _buildPlanAndSetsStream(BuildContext context) {
    return StreamBuilder<WorkoutSessionDetail?>(
      stream: _sessionStream,
      builder: (context, snapshot) {
        final sets = snapshot.data?.sets ?? const <WorkoutSet>[];
        return _buildPlanAndSetsContent(context, sets);
      },
    );
  }

  Widget _buildFocusScaffold(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    if (_loading) {
      return const Scaffold(
        backgroundColor: ZenColors.focusCanvas,
        body: Center(
          child: CircularProgressIndicator(color: ZenColors.focusAccent),
        ),
      );
    }
    if (_sessionId == null) {
      return Scaffold(
        backgroundColor: ZenColors.focusCanvas,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _errorText ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(color: ZenColors.focusInk),
              ),
            ),
          ),
        ),
      );
    }
    return StreamBuilder<WorkoutSessionDetail?>(
      stream: _sessionStream,
      builder: (context, snapshot) {
        final sets = snapshot.data?.sets ?? const <WorkoutSet>[];
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_discardSession());
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
              systemNavigationBarColor: ZenColors.paper,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: Scaffold(
              key: const ValueKey('workout.mode.page'),
              backgroundColor: ZenColors.focusCanvas,
              body: Column(
                children: [
                  _buildFocusHeader(context, sets, vocab, locale),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: ZenColors.paper,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Expanded(
                            child: _buildFocusContent(
                              context,
                              sets,
                              vocab,
                              locale,
                            ),
                          ),
                          _buildFocusFooter(context, vocab, locale),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFocusHeader(
    BuildContext context,
    List<WorkoutSet> sets,
    WorkoutVocabulary vocab,
    String locale,
  ) {
    final completed = sets.where((set) => set.isCompleted).toList();
    final exerciseCount = completed.map((set) => set.exerciseId).toSet().length;
    final title =
        _plan?.summary.name ?? vocab.text('workout.mode.quick', locale);
    final hasRest = _restTotalSeconds != null;
    return Container(
      key: const ValueKey('workout.mode.header'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ZenColors.focusSurface, ZenColors.focusCanvas],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    key: const ValueKey('workout.session.discard'),
                    tooltip: vocab.text('workout.mode.close', locale),
                    onPressed: _discardSession,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: ZenColors.focusMuted,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vocab
                              .text('workout.mode.eyebrow', locale)
                              .toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ZenColors.focusAccent,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: ZenColors.focusInk,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('workout.session.pause'),
                    tooltip: vocab.text(
                      _paused ? 'workout.mode.resume' : 'workout.mode.pause',
                      locale,
                    ),
                    onPressed: _togglePause,
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      color: ZenColors.focusInk,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Semantics(
                        label:
                            '${vocab.text(_paused ? 'workout.mode.paused' : 'workout.mode.elapsed', locale)} ${_formatClock(_elapsed)}',
                        child: ExcludeSemantics(
                          child: Text(
                            _formatClock(_elapsed),
                            key: const ValueKey('workout.mode.elapsed'),
                            style: TextStyle(
                              fontSize: 46,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: _paused
                                  ? ZenColors.focusMuted
                                  : ZenColors.focusInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration:
                          (MediaQuery.maybeOf(context)?.disableAnimations ??
                              false)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: Text(
                        vocab
                            .text(
                              _paused
                                  ? 'workout.mode.paused'
                                  : 'workout.mode.elapsed',
                              locale,
                            )
                            .toUpperCase(),
                        key: ValueKey(_paused),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _paused
                              ? ZenColors.focusAccent
                              : ZenColors.focusMuted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _FocusHeaderStat(
                        icon: Icons.check_circle_outline_rounded,
                        label: vocab.text('workout.mode.sets', locale),
                        value: '${completed.length}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FocusHeaderStat(
                        icon: Icons.fitness_center_rounded,
                        label: vocab.text('workout.mode.exercises', locale),
                        value: '$exerciseCount',
                      ),
                    ),
                  ],
                ),
              ),
              if (hasRest) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _FocusRestPill(
                    totalSeconds: _restTotalSeconds!,
                    remainingSeconds: _restRemainingSeconds,
                    paused: _paused || _restPaused,
                    complete: _restComplete,
                    label: vocab.text(
                      _restComplete
                          ? 'workout.mode.rest_complete'
                          : (_paused || _restPaused)
                          ? 'workout.mode.rest_paused'
                          : 'workout.mode.rest',
                      locale,
                    ),
                    pauseLabel: vocab.text(
                      _restPaused
                          ? 'workout.mode.rest_resume'
                          : 'workout.mode.rest_pause',
                      locale,
                    ),
                    stopLabel: vocab.text(
                      _restComplete
                          ? 'workout.mode.rest_dismiss'
                          : 'workout.mode.rest_stop',
                      locale,
                    ),
                    canPause: !_paused && !_restComplete,
                    onMinus: () => _adjustRestTimer(-15),
                    onPlus: () => _adjustRestTimer(15),
                    onPause: _toggleRestPause,
                    onStop: _stopRestTimer,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFocusContent(
    BuildContext context,
    List<WorkoutSet> sets,
    WorkoutVocabulary vocab,
    String locale,
  ) {
    return ListView(
      key: const ValueKey('workout.mode.content'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      children: [
        if (_errorText != null) ...[
          Container(
            key: const ValueKey('workout.session.error'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ZenColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ZenColors.error),
            ),
            child: Text(
              _errorText!,
              style: const TextStyle(color: ZenColors.error),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_paused) ...[
          WorkoutCard(
            key: const ValueKey('workout.mode.paused_banner'),
            padding: const EdgeInsets.all(14),
            color: ZenColors.surfaceSoft,
            child: Row(
              children: [
                const Icon(
                  Icons.pause_circle_outline_rounded,
                  color: ZenColors.brandDeep,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    vocab.text('workout.mode.paused_banner', locale),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: ZenColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if ((_plan == null || _plan!.blocks.isEmpty) && !_hasQuickPlan) ...[
          WorkoutCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.touch_app_outlined,
                  color: ZenColors.brand,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    vocab.text('workout.mode.no_plan', locale),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: ZenColors.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        _buildPlanAndSetsContent(context, sets),
        const SizedBox(height: 12),
        Text(
          vocab.text('workout.mode.details_hint', locale),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: ZenColors.muted, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildFocusFooter(
    BuildContext context,
    WorkoutVocabulary vocab,
    String locale,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: ZenColors.surface,
        border: Border(top: BorderSide(color: ZenColors.line, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: ZenFilledButton.icon(
            key: const ValueKey('workout.session.finish'),
            onPressed: _saving ? null : _finish,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: ZenColors.brandDeep,
            ),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(vocab.text('workout.session.finish', locale)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.focusMode) {
      return _buildFocusScaffold(context);
    }
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          vocab.text(
            widget.sessionId == null
                ? 'workout.session.new_title'
                : 'workout.session.edit_title',
            locale,
          ),
        ),
        actions: [
          if (_createdHere && !_loading && _sessionId != null)
            ZenTextButton(
              key: const ValueKey('workout.session.discard'),
              onPressed: _discardSession,
              child: Text(vocab.text('workout.session.discard', locale)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _sessionId == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_errorText ?? '', textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (_errorText != null) ...[
                  Container(
                    key: const ValueKey('workout.session.error'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ZenColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ZenColors.error),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(color: ZenColors.error),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                WorkoutCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<WorkoutKind>(
                        key: const ValueKey('workout.session.kind'),
                        initialValue: _kind,
                        decoration: InputDecoration(
                          labelText: vocab.text('workout.session.kind', locale),
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          for (final kind in WorkoutKind.values)
                            DropdownMenuItem(
                              value: kind,
                              child: Text(vocab.sessionKindLabel(kind, locale)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _kind = value);
                        },
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 150,
                            child: TextField(
                              key: const ValueKey('workout.session.duration'),
                              controller: _durationController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: vocab.text(
                                  'workout.session.duration',
                                  locale,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            child: TextField(
                              key: const ValueKey('workout.session.rpe'),
                              controller: _rpeController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: vocab.text(
                                  'workout.session.rpe',
                                  locale,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<EffortTier?>(
                        key: const ValueKey('workout.session.effort'),
                        initialValue: _effortTier,
                        decoration: InputDecoration(
                          labelText: vocab.text(
                            'workout.session.effort',
                            locale,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem<EffortTier?>(
                            value: null,
                            child: Text(
                              vocab.text(
                                'workout.session.effort_unset',
                                locale,
                              ),
                            ),
                          ),
                          for (final tier in EffortTier.values)
                            DropdownMenuItem<EffortTier?>(
                              value: tier,
                              child: Text(vocab.effortLabel(tier, locale)),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() => _effortTier = value);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const ValueKey('workout.session.notes'),
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: vocab.text(
                            'workout.session.notes',
                            locale,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vocab.text('workout.session.saved_note', locale),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_origin == RecordOrigin.imported &&
                    widget.ownerImporter != null) ...[
                  const SizedBox(height: 12),
                  _OwnerImportEntriesSection(
                    entriesStream: _ownerEntriesStream,
                    library: widget.library,
                    catalog: widget.catalog,
                    vocabulary: vocab,
                    locale: locale,
                    remapping: _remapping,
                    onRemap: _remapOwnerEntry,
                  ),
                ],
                const SizedBox(height: 12),
                _buildPlanAndSetsStream(context),
                const SizedBox(height: 16),
                ZenFilledButton(
                  key: const ValueKey('workout.session.finish'),
                  onPressed: _saving ? null : _finish,
                  child: Text(vocab.text('workout.session.finish', locale)),
                ),
              ],
            ),
    );
  }
}

String _formatClock(Duration duration) {
  final totalSeconds = math.max(0, duration.inSeconds);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${two(minutes)}:${two(seconds)}';
  }
  return '${two(minutes)}:${two(seconds)}';
}

class _FocusHeaderStat extends StatelessWidget {
  const _FocusHeaderStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 17, color: ZenColors.focusAccent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.focusMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: textTheme.titleMedium?.copyWith(
                    color: ZenColors.focusInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusRestPill extends StatelessWidget {
  const _FocusRestPill({
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.paused,
    required this.complete,
    required this.label,
    required this.pauseLabel,
    required this.stopLabel,
    required this.canPause,
    required this.onMinus,
    required this.onPlus,
    required this.onPause,
    required this.onStop,
  });

  final int totalSeconds;
  final int remainingSeconds;
  final bool paused;
  final bool complete;
  final String label;
  final String pauseLabel;
  final String stopLabel;
  final bool canPause;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final fraction = totalSeconds <= 0
        ? 0.0
        : (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
    return Container(
      key: const ValueKey('workout.rest.pill'),
      padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: Semantics(
              label: 'Rest timer',
              child: ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: complete ? 1 : fraction),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return CustomPaint(
                      painter: _RestRingPainter(
                        progress: value,
                        complete: complete,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.focusMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  _formatClock(Duration(seconds: remainingSeconds)),
                  key: const ValueKey('workout.rest.remaining'),
                  style: TextStyle(
                    fontSize: 19,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: complete
                        ? ZenColors.focusAccent
                        : ZenColors.focusInk,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('workout.rest.minus'),
            tooltip: label,
            onPressed: paused || complete ? null : onMinus,
            color: ZenColors.focusInk,
            disabledColor: ZenColors.focusMuted.withValues(alpha: 0.4),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          IconButton(
            key: const ValueKey('workout.rest.plus'),
            tooltip: label,
            onPressed: onPlus,
            color: ZenColors.focusInk,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
          IconButton(
            key: const ValueKey('workout.rest.pause'),
            tooltip: pauseLabel,
            onPressed: canPause ? onPause : null,
            color: ZenColors.focusInk,
            disabledColor: ZenColors.focusMuted.withValues(alpha: 0.4),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
            icon: Icon(
              paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 18,
            ),
          ),
          ZenTextButton(
            key: const ValueKey('workout.rest.stop'),
            onPressed: onStop,
            style: TextButton.styleFrom(
              foregroundColor: ZenColors.focusInk,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(stopLabel),
          ),
        ],
      ),
    );
  }
}

class _RestRingPainter extends CustomPainter {
  const _RestRingPainter({required this.progress, required this.complete});

  final double progress;
  final bool complete;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = complete ? ZenColors.focusAccent : ZenColors.focusAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    if (complete) {
      canvas.drawCircle(center, radius, arc);
      return;
    }
    final sweep = (progress.clamp(0.0, 1.0)) * math.pi * 2;
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RestRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.complete != complete;
}

IconData _sessionBlockIcon(WorkoutBlockType type) {
  return switch (type) {
    WorkoutBlockType.straight => Icons.format_list_numbered,
    WorkoutBlockType.superset => Icons.link,
    WorkoutBlockType.circuit => Icons.all_inclusive,
  };
}

class _SessionFormException implements Exception {
  const _SessionFormException(this.code);

  final String code;
}

class _SetCard extends StatelessWidget {
  const _SetCard({
    super.key,
    required this.set,
    required this.library,
    required this.vocabulary,
    required this.locale,
    required this.onEdit,
    required this.onDelete,
  });

  final WorkoutSet set;
  final ExerciseLibraryRepository library;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return WorkoutCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: WorkoutExerciseName(
                  library: library,
                  exerciseId: set.exerciseId,
                  locale: locale,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '#${set.setIndex}',
                style: textTheme.labelMedium?.copyWith(color: ZenColors.muted),
              ),
              IconButton(
                key: ValueKey('workout.set.edit.${set.id}'),
                tooltip: vocabulary.text('workout.session.edit_set', locale),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: ValueKey('workout.set.delete.${set.id}'),
                tooltip: vocabulary.text('workout.session.delete_set', locale),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatWorkoutSet(set, vocabulary, locale),
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              WorkoutChip(
                label: vocabulary.text(
                  set.isCompleted
                      ? 'workout.session.completed'
                      : 'workout.session.not_completed',
                  locale,
                ),
                icon: set.isCompleted
                    ? Icons.check_circle_outline
                    : Icons.circle_outlined,
              ),
              WorkoutChip(
                label: set.localDate.iso8601,
                icon: Icons.event_outlined,
              ),
              if (set.roundIndex != null)
                WorkoutChip(
                  label:
                      '${vocabulary.text('term.round', locale)} ${set.roundIndex! + 1}',
                  icon: Icons.repeat,
                ),
              if (set.origin == RecordOrigin.imported)
                WorkoutChip(
                  label: vocabulary.originLabel(set.origin, locale),
                  icon: Icons.input_rounded,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerImportEntriesSection extends StatelessWidget {
  const _OwnerImportEntriesSection({
    required this.entriesStream,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.remapping,
    required this.onRemap,
  });

  final Stream<List<OwnerJournalStoredEntry>>? entriesStream;
  final ExerciseLibraryRepository library;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final bool remapping;
  final ValueChanged<OwnerJournalStoredEntry> onRemap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StreamBuilder<List<OwnerJournalStoredEntry>>(
      stream: entriesStream,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        if (entries == null) {
          return const SizedBox.shrink();
        }
        if (entries.isEmpty) {
          return WorkoutCard(
            key: const ValueKey('workout.owner.entries.empty'),
            padding: const EdgeInsets.all(12),
            child: Text(
              vocabulary.text(
                'workout.session.imported_entries_need_reimport',
                locale,
              ),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WorkoutSectionTitle(
              vocabulary.text('workout.session.imported_exercises', locale),
            ),
            const SizedBox(height: 4),
            Text(
              vocabulary.text('workout.session.remap_hint', locale),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in entries) ...[
              _OwnerImportEntryCard(
                entry: entry,
                library: library,
                catalog: catalog,
                vocabulary: vocabulary,
                locale: locale,
                remapping: remapping,
                onRemap: onRemap,
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}

class _OwnerImportEntryCard extends StatelessWidget {
  const _OwnerImportEntryCard({
    required this.entry,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.remapping,
    required this.onRemap,
  });

  final OwnerJournalStoredEntry entry;
  final ExerciseLibraryRepository library;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final bool remapping;
  final ValueChanged<OwnerJournalStoredEntry> onRemap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labels = <String>[];
    for (final groupId in entry.sourceGroups) {
      final group = catalog.muscleGroups.where((item) => item.id == groupId);
      if (group.isNotEmpty) {
        labels.add(group.first.displayName.text);
      } else {
        labels.add(groupId);
      }
    }
    final exerciseId = entry.canonicalExerciseId;
    return WorkoutCard(
      key: ValueKey('workout.owner.entry.${entry.id}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.sourceName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entry.isApproximate) ...[
                      const SizedBox(height: 2),
                      Text(
                        vocabulary.text('workout.session.auto_matched', locale),
                        style: textTheme.labelSmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                    ],
                    if (entry.mappingMethod ==
                        OwnerJournalMappingMethod.manual) ...[
                      const SizedBox(height: 2),
                      Text(
                        vocabulary.text('workout.session.remapped', locale),
                        style: textTheme.labelSmall?.copyWith(
                          color: ZenColors.brandDeep,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ZenTextButton.icon(
                key: ValueKey('workout.owner.remap.${entry.id}'),
                onPressed: remapping ? null : () => onRemap(entry),
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: Text(vocabulary.text('workout.session.remap', locale)),
              ),
            ],
          ),
          if (labels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              vocabulary.text('workout.session.source_muscle_groups', locale),
              style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in labels)
                  WorkoutChip(
                    label: label,
                    icon: Icons.fiber_manual_record_outlined,
                  ),
              ],
            ),
          ],
          if (exerciseId != null) ...[
            const SizedBox(height: 8),
            FutureBuilder<ExerciseDetail?>(
              future: library.readExercise(exerciseId, locale: locale),
              builder: (context, snapshot) {
                final detail = snapshot.data;
                if (detail == null) {
                  return Text(
                    exerciseId,
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  );
                }
                final summary = detail.summary;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vocabulary.text('workout.session.mapped_to', locale)} ${summary.name.text}',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    WorkoutMuscleGroupChips(
                      summary: summary,
                      catalog: catalog,
                      vocabulary: vocabulary,
                      locale: locale,
                    ),
                    const SizedBox(height: 4),
                    ZenOutlinedButton.icon(
                      key: ValueKey('workout.owner.body.${entry.id}'),
                      onPressed: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => ExerciseDetailPage.load(
                              library: library,
                              catalog: catalog,
                              vocabulary: vocabulary,
                              locale: locale,
                              exerciseId: summary.id,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.accessibility_new),
                      label: Text(
                        vocabulary.text(
                          'workout.session.view_body_map',
                          locale,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              vocabulary.text('workout.session.unmapped_exercise', locale),
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

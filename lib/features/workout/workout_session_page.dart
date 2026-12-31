/// Workout session page: start/finish a session and log actual sets.
///
/// Starting a workout creates a local `workout_logs` row immediately; fields
/// and sets are saved as they are entered. “Save & finish” updates the session
/// fields. There is no rewards/economy calculation in this feature.
library;

import 'package:flutter/material.dart';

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
import 'exercise_library_page.dart';
import 'set_editor_page.dart';
import 'widgets/workout_block_widgets.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';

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

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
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

  @override
  void initState() {
    super.initState();
    _createdHere = widget.sessionId == null;
    _ownerEntriesStream =
        widget.ownerImporter != null && widget.sessionId != null
        ? widget.ownerImporter!.watchSessionEntries(widget.sessionId!)
        : null;
    _initialize();
  }

  @override
  void dispose() {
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
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final durationText = _durationController.text.trim();
      final duration = durationText.isEmpty ? null : int.tryParse(durationText);
      if (durationText.isNotEmpty && duration == null) {
        throw const _SessionFormException('number');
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
      await widget.sessionRepository.updateSession(sessionId, draft);
      if (!mounted) return;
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

  Future<void> _openSetEditor({
    WorkoutSet? existingSet,
    WorkoutBlockItem? plannedItem,
    int? roundIndex,
    required int suggestedSetIndex,
  }) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final now = widget.localDayService.nowUtc().toUtc();
    final capturedDate = widget.localDayService.localDateAt(now);
    final placed = plannedItem != null
        ? _locateBlockItem(plannedItem.id)
        : existingSet?.blockItemId != null
        ? _locateBlockItem(existingSet!.blockItemId!)
        : null;
    await Navigator.of(context).push<bool>(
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
          fixedExerciseId: plannedItem?.exerciseId,
          blockItemId: plannedItem?.id,
          roundIndex: roundIndex ?? existingSet?.roundIndex,
          blockType: placed?.block.type,
          blockRounds: placed?.block.rounds,
          suggestedSetIndex: suggestedSetIndex,
        ),
      ),
    );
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
                          OutlinedButton.icon(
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
    return OutlinedButton.icon(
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

  @override
  Widget build(BuildContext context) {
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
            TextButton(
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
                StreamBuilder<WorkoutSessionDetail?>(
                  stream: _sessionStream,
                  builder: (context, snapshot) {
                    final sets = snapshot.data?.sets ?? const <WorkoutSet>[];
                    final plan = _plan;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (plan != null && plan.blocks.isNotEmpty) ...[
                          WorkoutSectionTitle(
                            vocab.text('workout.session.planned', locale),
                          ),
                          const SizedBox(height: 8),
                          for (final block in plan.blocks) ...[
                            _buildPlannedBlock(context, block, sets),
                            const SizedBox(height: 10),
                          ],
                        ],
                        WorkoutSectionTitle(
                          vocab.text('workout.session.sets', locale),
                        ),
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
                        OutlinedButton.icon(
                          key: const ValueKey('workout.session.add_set'),
                          onPressed: () => _openSetEditor(
                            suggestedSetIndex: _nextSetIndex(
                              sets,
                              adHocOnly: true,
                            ),
                          ),
                          icon: const Icon(Icons.add),
                          label: Text(
                            vocab.text('workout.session.add_set', locale),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('workout.session.finish'),
                  onPressed: _saving ? null : _finish,
                  child: Text(vocab.text('workout.session.finish', locale)),
                ),
              ],
            ),
    );
  }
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
              TextButton.icon(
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
                    OutlinedButton.icon(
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

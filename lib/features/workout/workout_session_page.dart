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
import '../../theme/zen_tokens.dart';
import 'set_editor_page.dart';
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
  bool _loading = true;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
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

  Future<void> _openSetEditor({
    WorkoutSet? existingSet,
    WorkoutBlockItem? plannedItem,
    required int suggestedSetIndex,
  }) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final now = widget.localDayService.nowUtc().toUtc();
    final capturedDate = widget.localDayService.localDateAt(now);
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
          suggestedSetIndex: suggestedSetIndex,
        ),
      ),
    );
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
    try {
      await widget.sessionRepository.deleteSet(set.id);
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
                            WorkoutCard(
                              key: ValueKey(
                                'workout.planned.block.${block.id}',
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      WorkoutChip(
                                        label: vocab.blockTypeLabel(
                                          block.type,
                                          locale,
                                        ),
                                      ),
                                      if (block.rounds != null)
                                        WorkoutChip(
                                          label:
                                              '×${block.rounds} ${vocab.text('term.round', locale)}',
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  for (final item in block.items)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          WorkoutExerciseName(
                                            library: widget.library,
                                            exerciseId: item.exerciseId,
                                            locale: locale,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${vocab.text('workout.session.target', locale)}: '
                                            '${formatWorkoutTarget(item, vocab, locale)}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: ZenColors.muted,
                                                ),
                                          ),
                                          if (block.type ==
                                              WorkoutBlockType.straight) ...[
                                            const SizedBox(height: 4),
                                            OutlinedButton.icon(
                                              key: ValueKey(
                                                'workout.session.log_planned.${item.id}',
                                              ),
                                              onPressed: () => _openSetEditor(
                                                plannedItem: item,
                                                suggestedSetIndex:
                                                    _nextSetIndex(
                                                      sets,
                                                      blockItemId: item.id,
                                                    ),
                                              ),
                                              icon: const Icon(
                                                Icons.add_task_outlined,
                                              ),
                                              label: Text(
                                                vocab.text(
                                                  'workout.session.add_planned_set',
                                                  locale,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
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

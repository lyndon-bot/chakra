/// Form for logging or editing one actual/planned workout set.
///
/// Actual values are entered by the user; targets are never copied into the
/// draft automatically. Incomplete sets are allowed (`completedAtUtc` null).
library;

import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'exercise_library_page.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';

/// Logs a new set or edits an existing one.
class SetEditorPage extends StatefulWidget {
  /// Creates the set editor.
  const SetEditorPage({
    super.key,
    required this.sessionRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    required this.sessionId,
    required this.localDate,
    this.existingSet,
    this.fixedExerciseId,
    this.blockItemId,
    this.roundIndex,
    this.blockType,
    this.blockRounds,
    this.suggestedSetIndex = 0,
  });

  /// Session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Exercise library repository for ad-hoc selection.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared D-07 local-day service for completion timestamps.
  final LocalDayService localDayService;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Owning session ID.
  final int sessionId;

  /// Captured local date for a new set.
  final LocalDate localDate;

  /// Existing set when editing.
  final WorkoutSet? existingSet;

  /// Fixed exercise for a planned block position.
  final String? fixedExerciseId;

  /// Planned block item ID for a plan-linked set.
  final int? blockItemId;

  /// Round index for a superset/circuit position.
  final int? roundIndex;

  /// Block structure when logging a planned position; null for ad-hoc sets.
  final WorkoutBlockType? blockType;

  /// Positive round count for a structured block; null for straight/ad-hoc.
  final int? blockRounds;

  /// Suggested zero-based set index for a new set.
  final int suggestedSetIndex;

  @override
  State<SetEditorPage> createState() => _SetEditorPageState();
}

class _SetEditorPageState extends State<SetEditorPage> {
  late final TextEditingController _setIndexController;
  late final TextEditingController _repsController;
  late final TextEditingController _durationController;
  late final TextEditingController _loadValueController;
  late final TextEditingController _rpeController;

  String? _exerciseId;
  ExerciseSummary? _selectedExercise;
  int? _blockItemId;
  int? _roundIndex;
  LoadMode _loadMode = LoadMode.none;
  WeightUnit _unit = WeightUnit.kg;
  late bool _completed;
  DateTime? _existingCompletedAt;
  RecordOrigin _origin = RecordOrigin.manual;
  bool _saving = false;
  String? _errorText;

  bool get _canChooseExercise =>
      widget.existingSet?.blockItemId == null &&
      widget.fixedExerciseId == null &&
      widget.blockItemId == null;

  bool get _structuredPosition {
    final rounds = widget.blockRounds;
    return widget.blockType != null &&
        widget.blockType != WorkoutBlockType.straight &&
        rounds != null &&
        rounds > 0;
  }

  int? _initialRound() {
    if (!_structuredPosition) {
      return widget.existingSet?.roundIndex ?? widget.roundIndex;
    }
    final rounds = widget.blockRounds!;
    final candidate = widget.existingSet?.roundIndex ?? widget.roundIndex ?? 0;
    if (candidate >= 0 && candidate < rounds) return candidate;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSet;
    _setIndexController = TextEditingController(
      text: '${existing?.setIndex ?? widget.suggestedSetIndex}',
    );
    _repsController = TextEditingController(
      text: existing?.reps?.toString() ?? '',
    );
    _durationController = TextEditingController(
      text: existing?.durationSeconds?.toString() ?? '',
    );
    _loadMode = existing?.load.mode ?? LoadMode.none;
    _unit = existing?.load.unit ?? WeightUnit.kg;
    _loadValueController = TextEditingController(
      text: existing?.load.value == null
          ? ''
          : formatWorkoutNumber(existing!.load.value!),
    );
    _rpeController = TextEditingController(
      text: existing?.rpe == null ? '' : formatWorkoutNumber(existing!.rpe!),
    );
    _completed = existing?.isCompleted ?? true;
    _existingCompletedAt = existing?.completedAtUtc;
    _origin = existing?.origin ?? RecordOrigin.manual;
    _exerciseId = existing?.exerciseId ?? widget.fixedExerciseId;
    _blockItemId = existing?.blockItemId ?? widget.blockItemId;
    _roundIndex = _initialRound();
  }

  @override
  void dispose() {
    _setIndexController.dispose();
    _repsController.dispose();
    _durationController.dispose();
    _loadValueController.dispose();
    _rpeController.dispose();
    super.dispose();
  }

  Future<void> _chooseExercise() async {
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
    setState(() {
      _selectedExercise = summary;
      _exerciseId = summary.id;
      _errorText = null;
    });
  }

  WorkoutLoad _buildLoad() {
    final mode = _loadMode;
    switch (mode) {
      case LoadMode.external:
        return WorkoutLoad.external(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.addedBodyweight:
        return WorkoutLoad.addedBodyweight(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.assisted:
        return WorkoutLoad.assisted(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.bodyweight:
        return const WorkoutLoad.bodyweight();
      case LoadMode.band:
        return const WorkoutLoad.band();
      case LoadMode.none:
        return const WorkoutLoad.none();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final activity = ZenActivityScope.maybeRead(context);
    final exerciseId = _exerciseId;
    if (exerciseId == null) {
      setState(() {
        _errorText = widget.vocabulary.text(
          'workout.session.no_exercise',
          widget.locale,
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final index = int.tryParse(_setIndexController.text.trim());
      if (index == null) throw const _SetFormException('number');
      final reps = _optionalInt(_repsController);
      final duration = _optionalInt(_durationController);
      final rpe = _optionalDouble(_rpeController);
      final load = _buildLoad();
      final existing = widget.existingSet;
      final completedAtUtc = _completed
          ? (_existingCompletedAt ?? widget.localDayService.nowUtc().toUtc())
          : null;
      final draft = WorkoutSetDraft(
        workoutLogId: widget.sessionId,
        blockItemId: _blockItemId,
        roundIndex: _roundIndex,
        exerciseId: exerciseId,
        setIndex: index,
        localDate: existing?.localDate ?? widget.localDate,
        reps: reps,
        durationSeconds: duration,
        load: load,
        rpe: rpe,
        completedAtUtc: completedAtUtc,
        origin: _origin,
      );
      Future<void> persist() async {
        if (existing == null) {
          await widget.sessionRepository.logSet(draft);
        } else {
          await widget.sessionRepository.updateSet(existing.id, draft);
        }
      }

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
                widget.sessionId,
              );
              if (detail != null) await economy.processWorkoutSession(detail);
            } catch (_) {
              // The set was saved; reward processing is best-effort.
            }
          },
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on _SetFormException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.text(
          error.code == 'required'
              ? 'workout.error.form_required'
              : 'workout.error.form_number',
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

  @override
  Widget build(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final numericLoad =
        _loadMode == LoadMode.external ||
        _loadMode == LoadMode.addedBodyweight ||
        _loadMode == LoadMode.assisted;
    final selectedName = _selectedExercise?.name.text;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          vocab.text(
            widget.existingSet == null
                ? 'workout.set.new_title'
                : 'workout.set.edit_title',
            locale,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorText != null) ...[
              Container(
                key: const ValueKey('workout.set.error'),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocab.text('workout.session.exercise', locale),
                  ),
                  const SizedBox(height: 8),
                  if (selectedName != null)
                    Text(
                      selectedName,
                      style: Theme.of(context).textTheme.titleMedium,
                    )
                  else if (_exerciseId != null)
                    WorkoutExerciseName(
                      library: widget.library,
                      exerciseId: _exerciseId!,
                      locale: locale,
                      style: Theme.of(context).textTheme.titleMedium,
                    )
                  else
                    Text(
                      vocab.text('workout.session.no_exercise', locale),
                      style: const TextStyle(color: ZenColors.muted),
                    ),
                  if (_canChooseExercise) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const ValueKey('workout.set.choose_exercise'),
                      onPressed: _chooseExercise,
                      icon: const Icon(Icons.search),
                      label: Text(
                        vocab.text('workout.session.choose_exercise', locale),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(
                    key: const ValueKey('workout.set.index'),
                    controller: _setIndexController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text(
                        'workout.session.set_index',
                        locale,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (_structuredPosition)
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<int>(
                      key: const ValueKey('workout.set.round'),
                      initialValue: _roundIndex ?? 0,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.set.round', locale),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (
                          var round = 0;
                          round < widget.blockRounds!;
                          round++
                        )
                          DropdownMenuItem(
                            value: round,
                            child: Text(
                              '${vocab.text('term.round', locale)} ${round + 1}',
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _roundIndex = value);
                      },
                    ),
                  ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    key: const ValueKey('workout.set.reps'),
                    controller: _repsController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text('workout.session.reps', locale),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: TextField(
                    key: const ValueKey('workout.set.duration'),
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text(
                        'workout.session.duration_seconds',
                        locale,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    key: const ValueKey('workout.set.rpe'),
                    controller: _rpeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: vocab.text('workout.session.set_rpe', locale),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_structuredPosition) ...[
              const SizedBox(height: 8),
              Text(
                vocab.text('workout.set.round_hint', locale),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<LoadMode>(
              key: const ValueKey('workout.set.load_mode'),
              initialValue: _loadMode,
              decoration: InputDecoration(
                labelText: vocab.text('workout.session.load_mode', locale),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final mode in LoadMode.values)
                  DropdownMenuItem(
                    value: mode,
                    child: Text(vocab.loadModeLabel(mode, locale)),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _loadMode = value);
              },
            ),
            if (numericLoad) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 140,
                    child: TextField(
                      key: const ValueKey('workout.set.load_value'),
                      controller: _loadValueController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: vocab.text(
                          'workout.session.load_value',
                          locale,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: DropdownButtonFormField<WeightUnit>(
                      key: const ValueKey('workout.set.load_unit'),
                      initialValue: _unit,
                      decoration: InputDecoration(
                        labelText: vocab.text(
                          'workout.session.load_unit',
                          locale,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: WeightUnit.kg,
                          child: Text('kg'),
                        ),
                        DropdownMenuItem(
                          value: WeightUnit.lb,
                          child: Text('lb'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _unit = value);
                      },
                    ),
                  ),
                ],
              ),
            ],
            SwitchListTile(
              key: const ValueKey('workout.set.completed'),
              contentPadding: EdgeInsets.zero,
              title: Text(vocab.text('workout.session.mark_completed', locale)),
              value: _completed,
              onChanged: (value) => setState(() => _completed = value),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('workout.set.save'),
              onPressed: _saving ? null : _save,
              child: Text(vocab.text('workout.session.save_set', locale)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetFormException implements Exception {
  const _SetFormException(this.code);

  final String code;
}

int? _optionalInt(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = int.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

double? _optionalDouble(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

double _requiredDouble(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) throw const _SetFormException('required');
  final value = double.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

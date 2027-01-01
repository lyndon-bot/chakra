/// Plan editor for straight-set, superset, and circuit workout blocks.
///
/// Exercise class badges are shown separately from the block format label.
/// Block validation remains in the shared P1.5/P2.1 domain repository; this
/// editor builds normalized blocks/items and surfaces localized invariant
/// errors instead of silently rewriting invalid structures.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../theme/zen_tokens.dart';
import 'exercise_library_page.dart';
import 'widgets/workout_block_widgets.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Creates or edits a custom workout plan with structured blocks.
class PlanEditorPage extends StatefulWidget {
  /// Creates the editor.
  const PlanEditorPage({
    super.key,
    required this.planRepository,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    this.planId,
  });

  /// Plan repository.
  final WorkoutPlanRepository planRepository;

  /// Exercise library repository for picker/detail reads.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Existing plan ID for edits; null creates a plan.
  final int? planId;

  @override
  State<PlanEditorPage> createState() => _PlanEditorPageState();
}

class _PlanEditorPageState extends State<PlanEditorPage> {
  final _nameController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _notesController = TextEditingController();
  final List<_PlanBlockEditor> _blocks = [];
  final Set<String> _targetGroups = {};

  int? _dayOfWeek;
  bool _active = true;
  bool _loading = true;
  bool _saving = false;
  String? _errorText;
  String? _blockedMessage;
  String? _initialSnapshot;

  @override
  void initState() {
    super.initState();
    if (widget.planId == null) {
      _loading = false;
      _initialSnapshot = _snapshot();
    } else {
      _loadPlan();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _frequencyController.dispose();
    _notesController.dispose();
    for (final block in _blocks) {
      block.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPlan() async {
    final editors = <_PlanBlockEditor>[];
    try {
      final plan = await widget.planRepository.readPlan(widget.planId!);
      if (!mounted) return;
      if (plan == null) {
        setState(() {
          _loading = false;
          _blockedMessage = widget.vocabulary.errorFor(
            'plan_not_found',
            widget.locale,
          );
        });
        return;
      }
      for (final block in plan.blocks) {
        final items = <_PlanBlockItemEditor>[];
        try {
          for (final item in block.items) {
            final detail = await widget.library.readExercise(
              item.exerciseId,
              locale: widget.locale,
            );
            if (detail == null) {
              throw const _MissingExercise();
            }
            items.add(
              _PlanBlockItemEditor.fromItem(
                exercise: detail.summary,
                item: item,
              ),
            );
          }
        } on _MissingExercise {
          for (final item in items) {
            item.dispose();
          }
          rethrow;
        }
        editors.add(_PlanBlockEditor.fromBlock(block: block, items: items));
      }
      if (!mounted) {
        for (final editor in editors) {
          editor.dispose();
        }
        return;
      }
      _nameController.text = plan.summary.name;
      _frequencyController.text = plan.summary.targetFrequencyPerWeek == null
          ? ''
          : '${plan.summary.targetFrequencyPerWeek}';
      _notesController.text = plan.summary.notes ?? '';
      setState(() {
        _dayOfWeek = plan.summary.dayOfWeek;
        _active = plan.summary.active;
        _targetGroups
          ..clear()
          ..addAll(plan.summary.targetMuscleGroupIds);
        _blocks
          ..clear()
          ..addAll(editors);
        _loading = false;
        _blockedMessage = null;
      });
      _initialSnapshot = _snapshot();
    } on _MissingExercise {
      for (final editor in editors) {
        editor.dispose();
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _blockedMessage = widget.vocabulary.text(
          'workout.content_unavailable',
          widget.locale,
        );
      });
    } on RepositoryInvariantException catch (error) {
      for (final editor in editors) {
        editor.dispose();
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _blockedMessage = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
      for (final editor in editors) {
        editor.dispose();
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _blockedMessage = widget.vocabulary.text(
          'workout.content_unavailable',
          widget.locale,
        );
      });
    }
  }

  Future<ExerciseSummary?> _pickExercise() {
    return Navigator.of(context).push<ExerciseSummary>(
      MaterialPageRoute<ExerciseSummary>(
        builder: (_) => ExercisePickerPage(
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
  }

  Future<void> _addBlock(WorkoutBlockType type) async {
    final summary = await _pickExercise();
    if (summary == null || !mounted) return;
    setState(() {
      _blocks.add(_PlanBlockEditor.create(type: type, exercise: summary));
      _errorText = null;
    });
  }

  Future<void> _addExercise() => _addBlock(WorkoutBlockType.straight);

  Future<void> _addPosition(int blockIndex) async {
    final block = _blocks[blockIndex];
    final summary = await _pickExercise();
    if (summary == null || !mounted) return;
    if (block.items.any((item) => item.exercise.id == summary.id)) {
      setState(() {
        _errorText = widget.vocabulary.errorFor(
          'block_duplicate_exercise',
          widget.locale,
        );
      });
      return;
    }
    final rounds = int.tryParse(block.roundsController.text.trim());
    final sets = rounds != null && rounds > 0 ? rounds : 1;
    setState(() {
      block.items.add(
        _PlanBlockItemEditor.create(exercise: summary, targetSets: sets),
      );
      _errorText = null;
    });
  }

  void _removeBlock(int index) {
    setState(() {
      _blocks.removeAt(index).dispose();
    });
  }

  void _removePosition(int blockIndex, int itemIndex) {
    final block = _blocks[blockIndex];
    if (block.type == WorkoutBlockType.straight && block.items.length <= 1) {
      return;
    }
    setState(() {
      block.items.removeAt(itemIndex).dispose();
    });
  }

  void _moveBlock(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= _blocks.length) return;
    setState(() {
      final block = _blocks.removeAt(index);
      _blocks.insert(next, block);
    });
  }

  void _movePosition(int blockIndex, int itemIndex, int delta) {
    final block = _blocks[blockIndex];
    final next = itemIndex + delta;
    if (next < 0 || next >= block.items.length) return;
    setState(() {
      final item = block.items.removeAt(itemIndex);
      block.items.insert(next, item);
    });
  }

  void _changeBlockType(int index, WorkoutBlockType type) {
    final block = _blocks[index];
    if (block.type == type) return;
    setState(() {
      block.type = type;
      if (type == WorkoutBlockType.straight) {
        block.roundsController.clear();
      } else {
        var rounds = int.tryParse(block.roundsController.text.trim());
        if (rounds == null || rounds < 1) {
          rounds =
              int.tryParse(
                block.items.isEmpty
                    ? ''
                    : block.items.first.setsController.text.trim(),
              ) ??
              3;
          if (rounds < 1) rounds = 3;
          block.roundsController.text = '$rounds';
        }
        block.syncTargetSetsFromRounds();
      }
    });
  }

  void _onRoundsChanged(int index) {
    final block = _blocks[index];
    if (block.type == WorkoutBlockType.straight) return;
    block.syncTargetSetsFromRounds();
    setState(() {});
  }

  String _snapshot() {
    final buffer = StringBuffer()
      ..writeln(_nameController.text)
      ..writeln(_frequencyController.text)
      ..writeln(_notesController.text)
      ..writeln(_dayOfWeek)
      ..writeln(_active)
      ..writeln((_targetGroups.toList()..sort()).join(','));
    for (final block in _blocks) {
      buffer
        ..writeln(block.type.name)
        ..writeln(block.roundsController.text)
        ..writeln(block.notesController.text);
      for (final item in block.items) {
        buffer
          ..writeln(item.exercise.id)
          ..writeln(item.equipmentSubtypeId)
          ..writeln(item.loadMode.name)
          ..writeln(item.unit.name)
          ..writeln(item.setsController.text)
          ..writeln(item.repsMinController.text)
          ..writeln(item.repsMaxController.text)
          ..writeln(item.durationController.text)
          ..writeln(item.loadValueController.text)
          ..writeln(item.rpeController.text)
          ..writeln(item.restController.text);
      }
    }
    return buffer.toString();
  }

  Future<void> _handleBack() async {
    if (_loading || _blockedMessage != null || _initialSnapshot == null) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (_snapshot() == _initialSnapshot) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final discard = await showWorkoutConfirmDialog(
      context,
      title: widget.vocabulary.text(
        'workout.plan.discard_title',
        widget.locale,
      ),
      body: widget.vocabulary.text('workout.plan.discard_body', widget.locale),
      cancelLabel: widget.vocabulary.text(
        'workout.plan.keep_editing',
        widget.locale,
      ),
      confirmLabel: widget.vocabulary.text(
        'workout.plan.discard',
        widget.locale,
      ),
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final frequencyText = _frequencyController.text.trim();
      final int? frequency = frequencyText.isEmpty
          ? null
          : int.tryParse(frequencyText);
      if (frequencyText.isNotEmpty && frequency == null) {
        throw const _FormInputException('number');
      }
      final draft = WorkoutPlanDraft(
        name: _nameController.text,
        dayOfWeek: _dayOfWeek,
        targetFrequencyPerWeek: frequency,
        targetMuscleGroupIds: {..._targetGroups},
        notes: _notesController.text,
        active: _active,
        blocks: [
          for (final block in _blocks)
            WorkoutBlockDraft(
              type: block.type,
              rounds: block.type == WorkoutBlockType.straight
                  ? null
                  : _requiredInt(block.roundsController, 'rounds'),
              notes: block.notesController.text,
              items: [for (final item in block.items) item.toDraft()],
            ),
        ],
      );
      final savedId = await widget.planRepository.savePlan(
        draft,
        planId: widget.planId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(savedId);
    } on _FormInputException catch (error) {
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            vocab.text(
              widget.planId == null
                  ? 'workout.plan.new_title'
                  : 'workout.plan.edit_title',
              locale,
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _blockedMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_blockedMessage!, textAlign: TextAlign.center),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorText != null) ...[
                      Container(
                        key: const ValueKey('workout.plan.error'),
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
                    TextField(
                      key: const ValueKey('workout.plan.name'),
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.plan.name', locale),
                        border: const OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: const ValueKey('workout.plan.day'),
                      initialValue: _dayOfWeek,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.plan.day', locale),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            vocab.text('workout.plan.no_day', locale),
                          ),
                        ),
                        for (var day = 1; day <= 7; day++)
                          DropdownMenuItem<int?>(
                            value: day,
                            child: Text(vocab.dayOfWeekLabel(day, locale)),
                          ),
                      ],
                      onChanged: (value) => setState(() => _dayOfWeek = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('workout.plan.frequency'),
                      controller: _frequencyController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.plan.frequency', locale),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    SwitchListTile(
                      key: const ValueKey('workout.plan.active'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(vocab.text('workout.plan.active', locale)),
                      value: _active,
                      onChanged: (value) => setState(() => _active = value),
                    ),
                    TextField(
                      key: const ValueKey('workout.plan.notes'),
                      controller: _notesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.plan.notes', locale),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    WorkoutSectionTitle(
                      vocab.text('workout.plan.target_groups', locale),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final group in widget.catalog.muscleGroups)
                          FilterChip(
                            key: ValueKey('workout.plan.group.${group.id}'),
                            label: Text(group.displayName.text),
                            selected: _targetGroups.contains(group.id),
                            selectedColor: ZenColors.surfaceWarm,
                            onSelected: (selected) {
                              setState(() {
                                selected
                                    ? _targetGroups.add(group.id)
                                    : _targetGroups.remove(group.id);
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    WorkoutSectionTitle(
                      vocab.text('workout.plan.blocks', locale),
                    ),
                    const SizedBox(height: 8),
                    if (_blocks.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          vocab.text('workout.plan.no_blocks', locale),
                          style: const TextStyle(color: ZenColors.muted),
                        ),
                      )
                    else
                      for (var index = 0; index < _blocks.length; index++) ...[
                        _PlanBlockCard(
                          key: ObjectKey(_blocks[index]),
                          block: _blocks[index],
                          blockIndex: index,
                          blockCount: _blocks.length,
                          catalog: widget.catalog,
                          vocabulary: vocab,
                          locale: locale,
                          onChanged: () => setState(() {}),
                          onTypeChanged: (type) =>
                              _changeBlockType(index, type),
                          onRoundsChanged: () => _onRoundsChanged(index),
                          onRemoveBlock: () => _removeBlock(index),
                          onMoveBlockUp: () => _moveBlock(index, -1),
                          onMoveBlockDown: () => _moveBlock(index, 1),
                          onAddPosition: () => _addPosition(index),
                          onRemovePosition: (itemIndex) =>
                              _removePosition(index, itemIndex),
                          onMovePosition: (itemIndex, delta) =>
                              _movePosition(index, itemIndex, delta),
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ZenOutlinedButton.icon(
                          key: const ValueKey('workout.plan.add_exercise'),
                          onPressed: _addExercise,
                          icon: const Icon(Icons.format_list_numbered),
                          label: Text(
                            vocab.text('workout.plan.add_exercise', locale),
                          ),
                        ),
                        ZenOutlinedButton.icon(
                          key: const ValueKey('workout.plan.add_superset'),
                          onPressed: () => _addBlock(WorkoutBlockType.superset),
                          icon: const Icon(Icons.link),
                          label: Text(
                            vocab.text('workout.plan.add_superset', locale),
                          ),
                        ),
                        ZenOutlinedButton.icon(
                          key: const ValueKey('workout.plan.add_circuit'),
                          onPressed: () => _addBlock(WorkoutBlockType.circuit),
                          icon: const Icon(Icons.all_inclusive),
                          label: Text(
                            vocab.text('workout.plan.add_circuit', locale),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ZenFilledButton(
                      key: const ValueKey('workout.plan.save'),
                      onPressed: _saving ? null : _save,
                      child: Text(vocab.text('workout.plan.save', locale)),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _MissingExercise implements Exception {
  const _MissingExercise();
}

class _FormInputException implements Exception {
  const _FormInputException(this.code);

  final String code;
}

class _PlanBlockEditor {
  _PlanBlockEditor({
    required this.type,
    required this.roundsController,
    required this.notesController,
    required this.items,
  });

  factory _PlanBlockEditor.create({
    required WorkoutBlockType type,
    required ExerciseSummary exercise,
  }) {
    final rounds = type == WorkoutBlockType.straight ? null : 3;
    final sets = rounds ?? 3;
    return _PlanBlockEditor(
      type: type,
      roundsController: TextEditingController(
        text: rounds == null ? '' : '$rounds',
      ),
      notesController: TextEditingController(),
      items: [
        _PlanBlockItemEditor.create(exercise: exercise, targetSets: sets),
      ],
    );
  }

  factory _PlanBlockEditor.fromBlock({
    required WorkoutBlock block,
    required List<_PlanBlockItemEditor> items,
  }) {
    return _PlanBlockEditor(
      type: block.type,
      roundsController: TextEditingController(
        text: block.rounds == null ? '' : '${block.rounds}',
      ),
      notesController: TextEditingController(text: block.notes ?? ''),
      items: items,
    );
  }

  WorkoutBlockType type;
  final TextEditingController roundsController;
  final TextEditingController notesController;
  final List<_PlanBlockItemEditor> items;

  void syncTargetSetsFromRounds() {
    if (type == WorkoutBlockType.straight) return;
    final rounds = int.tryParse(roundsController.text.trim());
    if (rounds == null || rounds < 1) return;
    for (final item in items) {
      item.setsController.text = '$rounds';
    }
  }

  void dispose() {
    roundsController.dispose();
    notesController.dispose();
    for (final item in items) {
      item.dispose();
    }
  }
}

class _PlanBlockItemEditor {
  _PlanBlockItemEditor({
    required this.exercise,
    this.equipmentSubtypeId,
    this.loadMode = LoadMode.none,
  }) : setsController = TextEditingController(text: '3'),
       repsMinController = TextEditingController(text: '8'),
       repsMaxController = TextEditingController(text: '12'),
       durationController = TextEditingController(),
       loadValueController = TextEditingController(),
       rpeController = TextEditingController(),
       restController = TextEditingController(text: '60'),
       unit = WeightUnit.kg;

  factory _PlanBlockItemEditor.create({
    required ExerciseSummary exercise,
    required int targetSets,
  }) {
    final editor = _PlanBlockItemEditor(
      exercise: exercise,
      equipmentSubtypeId: exercise.primaryEquipmentSubtypeId,
    );
    editor.setsController.text = '$targetSets';
    return editor;
  }

  factory _PlanBlockItemEditor.fromItem({
    required ExerciseSummary exercise,
    required WorkoutBlockItem item,
  }) {
    final editor = _PlanBlockItemEditor(
      exercise: exercise,
      equipmentSubtypeId:
          item.equipmentSubtypeId ?? exercise.primaryEquipmentSubtypeId,
      loadMode: item.targetLoad.mode,
    );
    editor.setsController.text = '${item.targetSets}';
    editor.repsMinController.text = item.targetRepsMin?.toString() ?? '';
    editor.repsMaxController.text = item.targetRepsMax?.toString() ?? '';
    editor.durationController.text =
        item.targetDurationSeconds?.toString() ?? '';
    editor.loadValueController.text = item.targetLoad.value == null
        ? ''
        : formatWorkoutNumber(item.targetLoad.value!);
    editor.unit = item.targetLoad.unit ?? WeightUnit.kg;
    editor.rpeController.text = item.targetRpe == null
        ? ''
        : formatWorkoutNumber(item.targetRpe!);
    editor.restController.text = item.restSeconds?.toString() ?? '';
    return editor;
  }

  final ExerciseSummary exercise;
  String? equipmentSubtypeId;
  LoadMode loadMode;
  WeightUnit unit;
  final TextEditingController setsController;
  final TextEditingController repsMinController;
  final TextEditingController repsMaxController;
  final TextEditingController durationController;
  final TextEditingController loadValueController;
  final TextEditingController rpeController;
  final TextEditingController restController;

  WorkoutBlockItemDraft toDraft() {
    final sets = _requiredInt(setsController, 'sets');
    final repsMin = _optionalInt(repsMinController);
    final repsMax = _optionalInt(repsMaxController);
    final duration = _optionalInt(durationController);
    final rpe = _optionalDouble(rpeController);
    final rest = _optionalInt(restController);
    final load = _buildLoad();
    return WorkoutBlockItemDraft(
      exerciseId: exercise.id,
      equipmentSubtypeId: equipmentSubtypeId,
      targetSets: sets,
      targetRepsMin: repsMin,
      targetRepsMax: repsMax,
      targetDurationSeconds: duration,
      targetLoad: load,
      targetRpe: rpe,
      restSeconds: rest,
    );
  }

  WorkoutLoad _buildLoad() {
    switch (loadMode) {
      case LoadMode.external:
        return WorkoutLoad.external(
          value: _requiredDouble(loadValueController, 'load'),
          unit: unit,
        );
      case LoadMode.addedBodyweight:
        return WorkoutLoad.addedBodyweight(
          value: _requiredDouble(loadValueController, 'load'),
          unit: unit,
        );
      case LoadMode.assisted:
        return WorkoutLoad.assisted(
          value: _requiredDouble(loadValueController, 'load'),
          unit: unit,
        );
      case LoadMode.bodyweight:
        return const WorkoutLoad.bodyweight();
      case LoadMode.band:
        return const WorkoutLoad.band();
      case LoadMode.none:
        return const WorkoutLoad.none();
    }
  }

  void dispose() {
    setsController.dispose();
    repsMinController.dispose();
    repsMaxController.dispose();
    durationController.dispose();
    loadValueController.dispose();
    rpeController.dispose();
    restController.dispose();
  }
}

int _requiredInt(TextEditingController controller, String field) {
  final text = controller.text.trim();
  if (text.isEmpty) throw const _FormInputException('required');
  final value = int.tryParse(text);
  if (value == null) throw const _FormInputException('number');
  return value;
}

int? _optionalInt(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = int.tryParse(text);
  if (value == null) throw const _FormInputException('number');
  return value;
}

double? _optionalDouble(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  if (value == null) throw const _FormInputException('number');
  return value;
}

double _requiredDouble(TextEditingController controller, String field) {
  final text = controller.text.trim();
  if (text.isEmpty) throw const _FormInputException('required');
  final value = double.tryParse(text);
  if (value == null) throw const _FormInputException('number');
  return value;
}

class _PlanBlockCard extends StatelessWidget {
  const _PlanBlockCard({
    super.key,
    required this.block,
    required this.blockIndex,
    required this.blockCount,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.onChanged,
    required this.onTypeChanged,
    required this.onRoundsChanged,
    required this.onRemoveBlock,
    required this.onMoveBlockUp,
    required this.onMoveBlockDown,
    required this.onAddPosition,
    required this.onRemovePosition,
    required this.onMovePosition,
  });

  final _PlanBlockEditor block;
  final int blockIndex;
  final int blockCount;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onChanged;
  final ValueChanged<WorkoutBlockType> onTypeChanged;
  final VoidCallback onRoundsChanged;
  final VoidCallback onRemoveBlock;
  final VoidCallback onMoveBlockUp;
  final VoidCallback onMoveBlockDown;
  final VoidCallback onAddPosition;
  final ValueChanged<int> onRemovePosition;
  final void Function(int itemIndex, int delta) onMovePosition;

  @override
  Widget build(BuildContext context) {
    final vocab = vocabulary;
    final structured = block.type != WorkoutBlockType.straight;
    final roundsText = block.roundsController.text.trim();
    final rounds = int.tryParse(roundsText);
    return WorkoutCard(
      key: ValueKey('workout.plan.block.$blockIndex'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    WorkoutChip(
                      label: vocab.blockTypeLabel(block.type, locale),
                      icon: _blockIcon(block.type),
                    ),
                    if (structured)
                      WorkoutChip(
                        label: rounds == null
                            ? vocab.text('workout.plan.rounds', locale)
                            : '×$rounds ${vocab.text('term.round', locale)}',
                        icon: Icons.repeat,
                      ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('workout.plan.move_block_up.$blockIndex'),
                tooltip: vocab.text('workout.plan.move_block_up', locale),
                onPressed: blockIndex == 0 ? null : onMoveBlockUp,
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                key: ValueKey('workout.plan.move_block_down.$blockIndex'),
                tooltip: vocab.text('workout.plan.move_block_down', locale),
                onPressed: blockIndex == blockCount - 1
                    ? null
                    : onMoveBlockDown,
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                key: ValueKey('workout.plan.remove.$blockIndex'),
                tooltip: vocab.text('workout.plan.remove_block', locale),
                onPressed: onRemoveBlock,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<WorkoutBlockType>(
            key: ValueKey('workout.plan.block_type.$blockIndex'),
            initialValue: block.type,
            decoration: InputDecoration(
              labelText: vocab.text('workout.plan.block_type', locale),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final type in WorkoutBlockType.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(vocab.blockTypeLabel(type, locale)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              onTypeChanged(value);
            },
          ),
          if (structured) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: 140,
              child: TextField(
                key: ValueKey('workout.plan.rounds.$blockIndex'),
                controller: block.roundsController,
                keyboardType: TextInputType.number,
                onChanged: (_) => onRoundsChanged(),
                decoration: InputDecoration(
                  labelText: vocab.text('workout.plan.rounds', locale),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            key: ValueKey('workout.plan.block_notes.$blockIndex'),
            controller: block.notesController,
            maxLines: 1,
            decoration: InputDecoration(
              labelText: vocab.text('workout.plan.block_notes', locale),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          if (block.items.isNotEmpty)
            WorkoutBlockFrame(
              blockType: block.type,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (
                    var itemIndex = 0;
                    itemIndex < block.items.length;
                    itemIndex++
                  ) ...[
                    _PlanPositionCard(
                      key: ValueKey(
                        'workout.plan.position.$blockIndex.$itemIndex',
                      ),
                      item: block.items[itemIndex],
                      blockType: block.type,
                      blockIndex: blockIndex,
                      itemIndex: itemIndex,
                      itemCount: block.items.length,
                      catalog: catalog,
                      vocabulary: vocab,
                      locale: locale,
                      onChanged: onChanged,
                      onRemove: () => onRemovePosition(itemIndex),
                      onMoveUp: itemIndex == 0
                          ? null
                          : () => onMovePosition(itemIndex, -1),
                      onMoveDown: itemIndex == block.items.length - 1
                          ? null
                          : () => onMovePosition(itemIndex, 1),
                    ),
                    if (itemIndex != block.items.length - 1)
                      const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          if (structured && block.items.length < 2) ...[
            const SizedBox(height: 8),
            Text(
              vocab.text('workout.plan.structured_min_positions', locale),
              style: const TextStyle(color: ZenColors.muted),
            ),
          ],
          if (!structured && block.items.length != 1) ...[
            const SizedBox(height: 8),
            Text(
              vocab.text('workout.plan.straight_single_position', locale),
              style: const TextStyle(color: ZenColors.muted),
            ),
          ],
          if (structured) ...[
            const SizedBox(height: 8),
            ZenOutlinedButton.icon(
              key: ValueKey('workout.plan.add_position.$blockIndex'),
              onPressed: onAddPosition,
              icon: const Icon(Icons.add),
              label: Text(vocab.text('workout.plan.add_position', locale)),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanPositionCard extends StatelessWidget {
  const _PlanPositionCard({
    super.key,
    required this.item,
    required this.blockType,
    required this.blockIndex,
    required this.itemIndex,
    required this.itemCount,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.onChanged,
    required this.onRemove,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final _PlanBlockItemEditor item;
  final WorkoutBlockType blockType;
  final int blockIndex;
  final int itemIndex;
  final int itemCount;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final vocab = vocabulary;
    final exercise = item.exercise;
    final structured = blockType != WorkoutBlockType.straight;
    final subtypeLabels = {
      for (final subtype in catalog.equipmentSubtypes)
        subtype.id: subtype.displayName.text,
    };
    final variants = exercise.equipmentSubtypeIds;
    final selectedVariant = variants.contains(item.equipmentSubtypeId)
        ? item.equipmentSubtypeId
        : (variants.isEmpty ? null : variants.first);
    final numericLoad =
        item.loadMode == LoadMode.external ||
        item.loadMode == LoadMode.addedBodyweight ||
        item.loadMode == LoadMode.assisted;
    final fieldPrefix = '$blockIndex.$itemIndex';
    return WorkoutCard(
      color: ZenColors.paper,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${vocab.text('workout.plan.position', locale)} ${itemIndex + 1}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: ZenColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (structured && itemCount > 1)
                IconButton(
                  key: ValueKey(
                    'workout.plan.move_position_up.$blockIndex.$itemIndex',
                  ),
                  tooltip: vocab.text('workout.plan.move_position_up', locale),
                  onPressed: onMoveUp,
                  icon: const Icon(Icons.arrow_upward),
                ),
              if (structured && itemCount > 1)
                IconButton(
                  key: ValueKey(
                    'workout.plan.move_position_down.$blockIndex.$itemIndex',
                  ),
                  tooltip: vocab.text(
                    'workout.plan.move_position_down',
                    locale,
                  ),
                  onPressed: onMoveDown,
                  icon: const Icon(Icons.arrow_downward),
                ),
              if (structured || itemCount > 1)
                IconButton(
                  key: ValueKey(
                    'workout.plan.remove_position.$blockIndex.$itemIndex',
                  ),
                  tooltip: vocab.text('workout.plan.remove_position', locale),
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          Text(
            exercise.name.text,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ExerciseClassBadge(
                exerciseClass: exercise.exerciseClass,
                vocabulary: vocab,
                locale: locale,
              ),
            ],
          ),
          const SizedBox(height: 8),
          WorkoutMuscleGroupChips(
            summary: exercise,
            catalog: catalog,
            vocabulary: vocab,
            locale: locale,
          ),
          const SizedBox(height: 10),
          if (variants.isNotEmpty)
            DropdownButtonFormField<String>(
              key: ValueKey('workout.plan.variant.$fieldPrefix'),
              initialValue: selectedVariant,
              decoration: InputDecoration(
                labelText: vocab.text('workout.plan.equipment_variant', locale),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final subtypeId in variants)
                  DropdownMenuItem(
                    value: subtypeId,
                    child: Text(subtypeLabels[subtypeId] ?? subtypeId),
                  ),
              ],
              onChanged: (value) {
                item.equipmentSubtypeId = value;
                onChanged();
              },
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _NumberField(
                fieldKey: ValueKey('workout.plan.sets.$fieldPrefix'),
                controller: item.setsController,
                label: vocab.text(
                  structured
                      ? 'workout.plan.target_sets_rounds'
                      : 'workout.plan.sets',
                  locale,
                ),
                enabled: !structured,
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.reps_min.$fieldPrefix'),
                controller: item.repsMinController,
                label: vocab.text('workout.plan.reps_min', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.reps_max.$fieldPrefix'),
                controller: item.repsMaxController,
                label: vocab.text('workout.plan.reps_max', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.duration.$fieldPrefix'),
                controller: item.durationController,
                label: vocab.text('workout.plan.duration_seconds', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.rpe.$fieldPrefix'),
                controller: item.rpeController,
                label: vocab.text('workout.plan.rpe', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.rest.$fieldPrefix'),
                controller: item.restController,
                label: vocab.text('workout.plan.rest_seconds', locale),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<LoadMode>(
            key: ValueKey('workout.plan.load_mode.$fieldPrefix'),
            initialValue: item.loadMode,
            decoration: InputDecoration(
              labelText: vocab.text('workout.plan.load_mode', locale),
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
              item.loadMode = value;
              onChanged();
            },
          ),
          if (numericLoad) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _NumberField(
                  fieldKey: ValueKey('workout.plan.load_value.$fieldPrefix'),
                  controller: item.loadValueController,
                  label: vocab.text('workout.plan.load_value', locale),
                ),
                SizedBox(
                  width: 120,
                  child: DropdownButtonFormField<WeightUnit>(
                    key: ValueKey('workout.plan.load_unit.$fieldPrefix'),
                    initialValue: item.unit,
                    decoration: InputDecoration(
                      labelText: vocab.text('workout.plan.load_unit', locale),
                      border: const OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: WeightUnit.kg, child: Text('kg')),
                      DropdownMenuItem(value: WeightUnit.lb, child: Text('lb')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      item.unit = value;
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

IconData _blockIcon(WorkoutBlockType type) {
  return switch (type) {
    WorkoutBlockType.straight => Icons.format_list_numbered,
    WorkoutBlockType.superset => Icons.link,
    WorkoutBlockType.circuit => Icons.all_inclusive,
  };
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    this.enabled = true,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: TextField(
        key: fieldKey,
        controller: controller,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

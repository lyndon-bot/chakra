/// Straight-set plan editor for the P2.1 workout module.
///
/// Exercise class badges are shown separately from the block format label
/// (“Straight sets”). Superset/circuit editing remains P2.13 work; plans that
/// already contain those blocks are refused rather than silently rewritten.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../theme/zen_tokens.dart';
import 'exercise_library_page.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';

/// Creates or edits a custom straight-set workout plan.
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

  @override
  void initState() {
    super.initState();
    if (widget.planId == null) {
      _loading = false;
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
      final unsupported = plan.blocks.any(
        (block) =>
            block.type != WorkoutBlockType.straight || block.items.length != 1,
      );
      if (unsupported) {
        setState(() {
          _loading = false;
          _blockedMessage = widget.vocabulary.text(
            'workout.plan.unsupported_blocks',
            widget.locale,
          );
        });
        return;
      }
      final editors = <_PlanBlockEditor>[];
      for (final block in plan.blocks) {
        final item = block.items.single;
        final detail = await widget.library.readExercise(
          item.exerciseId,
          locale: widget.locale,
        );
        if (detail == null) {
          setState(() {
            _loading = false;
            _blockedMessage = widget.vocabulary.text(
              'workout.content_unavailable',
              widget.locale,
            );
          });
          for (final editor in editors) {
            editor.dispose();
          }
          return;
        }
        editors.add(
          _PlanBlockEditor.fromItem(exercise: detail.summary, item: item),
        );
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
      });
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _blockedMessage = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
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

  Future<void> _addExercise() async {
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
      _blocks.add(
        _PlanBlockEditor(
          exercise: summary,
          equipmentSubtypeId: summary.primaryEquipmentSubtypeId,
        ),
      );
      _errorText = null;
    });
  }

  void _removeBlock(int index) {
    setState(() {
      _blocks.removeAt(index).dispose();
    });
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
              type: WorkoutBlockType.straight,
              rounds: null,
              notes: null,
              items: [block.toDraft()],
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
    return Scaffold(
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
                        child: Text(vocab.text('workout.plan.no_day', locale)),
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
                        editor: _blocks[index],
                        index: index,
                        catalog: widget.catalog,
                        vocabulary: vocab,
                        locale: locale,
                        onRemove: () => _removeBlock(index),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const ValueKey('workout.plan.add_exercise'),
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add),
                    label: Text(
                      vocab.text('workout.plan.add_exercise', locale),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const ValueKey('workout.plan.save'),
                    onPressed: _saving ? null : _save,
                    child: Text(vocab.text('workout.plan.save', locale)),
                  ),
                ],
              ),
            ),
    );
  }
}

class _FormInputException implements Exception {
  const _FormInputException(this.code);

  final String code;
}

class _PlanBlockEditor {
  _PlanBlockEditor({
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

  factory _PlanBlockEditor.fromItem({
    required ExerciseSummary exercise,
    required WorkoutBlockItem item,
  }) {
    final editor = _PlanBlockEditor(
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
  final value = int.tryParse(controller.text.trim());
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

class _PlanBlockCard extends StatefulWidget {
  const _PlanBlockCard({
    super.key,
    required this.editor,
    required this.index,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.onRemove,
  });

  final _PlanBlockEditor editor;
  final int index;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onRemove;

  @override
  State<_PlanBlockCard> createState() => _PlanBlockCardState();
}

class _PlanBlockCardState extends State<_PlanBlockCard> {
  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final exercise = editor.exercise;
    final subtypeLabels = {
      for (final subtype in widget.catalog.equipmentSubtypes)
        subtype.id: subtype.displayName.text,
    };
    final variants = exercise.equipmentSubtypeIds;
    final selectedVariant = variants.contains(editor.equipmentSubtypeId)
        ? editor.equipmentSubtypeId
        : (variants.isEmpty ? null : variants.first);
    final numericLoad =
        editor.loadMode == LoadMode.external ||
        editor.loadMode == LoadMode.addedBodyweight ||
        editor.loadMode == LoadMode.assisted;
    return WorkoutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.name.text,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: ValueKey('workout.plan.remove.${widget.index}'),
                tooltip: vocab.text('workout.plan.remove_exercise', locale),
                onPressed: widget.onRemove,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ExerciseClassBadge(
                exerciseClass: exercise.exerciseClass,
                vocabulary: vocab,
                locale: locale,
              ),
              WorkoutChip(
                label: vocab.blockTypeLabel(WorkoutBlockType.straight, locale),
                icon: Icons.format_list_numbered,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (variants.isNotEmpty)
            DropdownButtonFormField<String>(
              key: ValueKey('workout.plan.variant.${widget.index}'),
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
                setState(() => editor.equipmentSubtypeId = value);
              },
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _NumberField(
                fieldKey: ValueKey('workout.plan.sets.${widget.index}'),
                controller: editor.setsController,
                label: vocab.text('workout.plan.sets', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.reps_min.${widget.index}'),
                controller: editor.repsMinController,
                label: vocab.text('workout.plan.reps_min', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.reps_max.${widget.index}'),
                controller: editor.repsMaxController,
                label: vocab.text('workout.plan.reps_max', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.duration.${widget.index}'),
                controller: editor.durationController,
                label: vocab.text('workout.plan.duration_seconds', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.rpe.${widget.index}'),
                controller: editor.rpeController,
                label: vocab.text('workout.plan.rpe', locale),
              ),
              _NumberField(
                fieldKey: ValueKey('workout.plan.rest.${widget.index}'),
                controller: editor.restController,
                label: vocab.text('workout.plan.rest_seconds', locale),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<LoadMode>(
            key: ValueKey('workout.plan.load_mode.${widget.index}'),
            initialValue: editor.loadMode,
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
              setState(() => editor.loadMode = value);
            },
          ),
          if (numericLoad) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _NumberField(
                  fieldKey: ValueKey('workout.plan.load_value.${widget.index}'),
                  controller: editor.loadValueController,
                  label: vocab.text('workout.plan.load_value', locale),
                ),
                SizedBox(
                  width: 120,
                  child: DropdownButtonFormField<WeightUnit>(
                    key: ValueKey('workout.plan.load_unit.${widget.index}'),
                    initialValue: editor.unit,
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
                      setState(() => editor.unit = value);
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

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.fieldKey,
    required this.controller,
    required this.label,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: TextField(
        key: fieldKey,
        controller: controller,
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

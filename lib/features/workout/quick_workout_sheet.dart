/// Quick Workout planner sheet (F-026).
///
/// A searchable/filterable multi-select built on the existing exercise library
/// picker (`ExerciseBrowser`), so search/filter queries and the single data
/// source stay shared. The selection is in-memory only: starting returns a
/// list of [QuickExerciseTarget] values; starting empty returns an empty list;
/// dismissing returns null. No plan rows are written for either action.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_sound_scope.dart';
import 'exercise_library_page.dart';
import 'quick_workout.dart';
import 'quick_workout_copy.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Returns the bottom-sheet animation style for the quick planner.
///
/// Reduced-motion users get an instant sheet transition; everyone else keeps
/// the platform default transition.
AnimationStyle? quickWorkoutSheetAnimationStyle({
  required bool disableAnimations,
}) {
  return disableAnimations ? AnimationStyle.noAnimation : null;
}

/// Opens the Quick Workout planner and returns the chosen targets.
///
/// Returns an empty list when the user chooses "Start empty workout", or null
/// when the sheet is dismissed without starting.
Future<List<QuickExerciseTarget>?> showQuickWorkoutSheet(
  BuildContext context, {
  required ExerciseLibraryRepository library,
  required TaxonomyCatalog catalog,
  required WorkoutVocabulary vocabulary,
  required String locale,
}) {
  ZenSoundScope.play(context, ZenSoundEvent.cardExpand);
  final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showModalBottomSheet<List<QuickExerciseTarget>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: quickWorkoutSheetAnimationStyle(
      disableAnimations: reduceMotion,
    ),
    builder: (sheetContext) {
      return FractionallySizedBox(
        heightFactor: 0.92,
        child: QuickWorkoutSheet(
          key: const ValueKey('workout.quick.sheet'),
          library: library,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: locale,
          onStartEmpty: () =>
              Navigator.of(sheetContext).pop(const <QuickExerciseTarget>[]),
          onStart: (targets) => Navigator.of(sheetContext).pop(targets),
        ),
      );
    },
  );
}

/// Planner sheet body. Public so tests and future embeds can drive it
/// directly through [onStart] / [onStartEmpty] without opening a modal route.
class QuickWorkoutSheet extends StatefulWidget {
  /// Creates the planner sheet body.
  const QuickWorkoutSheet({
    super.key,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.onStart,
    required this.onStartEmpty,
  });

  /// Exercise library repository (the picker's single data source).
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog for the embedded picker filters.
  final TaxonomyCatalog catalog;

  /// Shared workout labels.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Called with at least one target when the user starts the quick workout.
  final ValueChanged<List<QuickExerciseTarget>> onStart;

  /// Called when the user chooses the secondary empty-session action.
  final VoidCallback onStartEmpty;

  @override
  State<QuickWorkoutSheet> createState() => _QuickWorkoutSheetState();
}

class _QuickWorkoutSheetState extends State<QuickWorkoutSheet> {
  final Map<String, _SelectedQuickExercise> _selected = {};
  final List<_SelectedQuickExercise> _retired = [];

  @override
  void dispose() {
    for (final selected in _selected.values) {
      selected.dispose();
    }
    for (final selected in _retired) {
      selected.dispose();
    }
    super.dispose();
  }

  void _toggle(ExerciseSummary exercise) {
    final existing = _selected[exercise.id];
    setState(() {
      if (existing != null) {
        _selected.remove(exercise.id);
        _retired.add(existing);
      } else {
        _selected[exercise.id] = _SelectedQuickExercise(summary: exercise);
      }
    });
  }

  void _remove(_SelectedQuickExercise selected) {
    if (!_selected.containsKey(selected.summary.id)) return;
    setState(() {
      _selected.remove(selected.summary.id);
      _retired.add(selected);
    });
  }

  void _adjustTargetSets(_SelectedQuickExercise selected, int delta) {
    final next = (selected.targetSets + delta).clamp(
      QuickExerciseTarget.minTargetSets,
      QuickExerciseTarget.maxTargetSets,
    );
    if (next == selected.targetSets) return;
    setState(() => selected.targetSets = next);
  }

  List<QuickExerciseTarget> _buildTargets() => [
    for (final selected in _selected.values) selected.toTarget(),
  ];

  void _start() {
    final targets = _buildTargets();
    if (targets.isEmpty) return;
    widget.onStart(List<QuickExerciseTarget>.unmodifiable(targets));
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    final targetSetCount = _selected.values.fold<int>(
      0,
      (sum, selected) => sum + selected.targetSets,
    );
    final summaryText = quickWorkoutSummaryText(
      exerciseCount: _selected.length,
      targetSetCount: targetSetCount,
      locale: locale,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final headerMaxHeight = constraints.maxHeight * 0.34;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: headerMaxHeight),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context, summaryText),
                        const SizedBox(height: 8),
                        if (_selected.isEmpty)
                          _buildEmptySelection(context)
                        else
                          _buildSelectedList(context),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: ZenColors.line),
                Expanded(
                  child: ExerciseBrowser(
                    key: const ValueKey('workout.quick.browser'),
                    library: widget.library,
                    catalog: widget.catalog,
                    vocabulary: widget.vocabulary,
                    locale: locale,
                    onSelect: _toggle,
                  ),
                ),
                _buildFooter(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String summaryText) {
    final locale = widget.locale;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  quickWorkoutText('quick.sheet.title', locale),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ZenColors.brandDeep,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                quickWorkoutText('quick.sheet.subtitle', locale),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                liveRegion: true,
                child: Text(
                  summaryText,
                  key: const ValueKey('workout.quick.summary'),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: ZenColors.brand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('workout.quick.close'),
          tooltip: quickWorkoutText('quick.sheet.close', locale),
          onPressed: () => Navigator.of(context).maybePop(),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }

  Widget _buildEmptySelection(BuildContext context) {
    return Container(
      key: const ValueKey('workout.quick.empty_selection'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ZenColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line.withValues(alpha: 0.8)),
      ),
      child: Text(
        quickWorkoutText('quick.sheet.no_selection', widget.locale),
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: ZenColors.muted, height: 1.35),
      ),
    );
  }

  Widget _buildSelectedList(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          quickWorkoutText('quick.sheet.selected_title', widget.locale),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: ZenColors.brandDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (final selected in _selected.values)
          _buildSelectedRow(context, selected),
      ],
    );
  }

  Widget _buildSelectedRow(
    BuildContext context,
    _SelectedQuickExercise selected,
  ) {
    final locale = widget.locale;
    final id = selected.summary.id;
    final name = selected.summary.name.text;
    final checkboxLabel = quickWorkoutText(
      'quick.sheet.selected_exercise',
      locale,
    ).replaceAll('{name}', name);
    return Container(
      key: ValueKey('workout.quick.selected.$id'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(4, 4, 10, 10),
      decoration: BoxDecoration(
        color: ZenColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                container: true,
                label: checkboxLabel,
                checked: true,
                onTap: () => _remove(selected),
                child: ExcludeSemantics(
                  child: Checkbox(
                    key: ValueKey('workout.quick.selected_checkbox.$id'),
                    value: true,
                    onChanged: (_) => _remove(selected),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                quickWorkoutText('quick.sheet.target_sets', locale),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: ZenColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _TargetSetsStepper(
                exerciseId: id,
                value: selected.targetSets,
                decreaseTooltip: quickWorkoutText(
                  'quick.sheet.decrease_sets',
                  locale,
                ),
                increaseTooltip: quickWorkoutText(
                  'quick.sheet.increase_sets',
                  locale,
                ),
                valueSemanticsLabel: quickWorkoutText(
                  'quick.sheet.target_sets',
                  locale,
                ),
                onDecrease: () => _adjustTargetSets(selected, -1),
                onIncrease: () => _adjustTargetSets(selected, 1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey('workout.quick.reps.$id'),
            controller: selected.repsController,
            keyboardType: TextInputType.number,
            inputFormatters: const [
              _RangeIntInputFormatter(
                min: QuickExerciseTarget.minTargetReps,
                max: QuickExerciseTarget.maxTargetReps,
              ),
            ],
            decoration: InputDecoration(
              labelText: quickWorkoutText('quick.sheet.target_reps', locale),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final locale = widget.locale;
    final hasSelection = _selected.isNotEmpty;
    return Container(
      decoration: const BoxDecoration(
        color: ZenColors.surface,
        border: Border(top: BorderSide(color: ZenColors.line, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ZenFilledButton(
                key: const ValueKey('workout.quick.start'),
                onPressed: hasSelection ? _start : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(quickWorkoutText('quick.sheet.start', locale)),
              ),
              if (!hasSelection) ...[
                const SizedBox(height: 4),
                Text(
                  quickWorkoutText('quick.sheet.start_hint', locale),
                  key: const ValueKey('workout.quick.start_hint'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
              const SizedBox(height: 2),
              ZenTextButton.icon(
                key: const ValueKey('workout.quick.start_empty'),
                onPressed: widget.onStartEmpty,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.bolt_outlined),
                label: Text(
                  widget.vocabulary.text('workout.mode.quick_start', locale),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedQuickExercise {
  _SelectedQuickExercise({required this.summary});

  final ExerciseSummary summary;
  int targetSets = QuickExerciseTarget.defaultTargetSets;
  final TextEditingController repsController = TextEditingController();

  int? get targetReps {
    final text = repsController.text.trim();
    if (text.isEmpty) return null;
    final value = int.tryParse(text);
    if (value == null ||
        value < QuickExerciseTarget.minTargetReps ||
        value > QuickExerciseTarget.maxTargetReps) {
      return null;
    }
    return value;
  }

  QuickExerciseTarget toTarget() {
    return QuickExerciseTarget(
      exerciseId: summary.id,
      targetSets: targetSets,
      targetReps: targetReps,
    );
  }

  void dispose() {
    repsController.dispose();
  }
}

class _TargetSetsStepper extends StatelessWidget {
  const _TargetSetsStepper({
    required this.exerciseId,
    required this.value,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.valueSemanticsLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String exerciseId;
  final int value;
  final String decreaseTooltip;
  final String increaseTooltip;
  final String valueSemanticsLabel;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: ValueKey('workout.quick.sets_minus.$exerciseId'),
          tooltip: decreaseTooltip,
          onPressed: value > QuickExerciseTarget.minTargetSets
              ? onDecrease
              : null,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.remove_rounded),
        ),
        Semantics(
          liveRegion: true,
          label: valueSemanticsLabel,
          value: '$value',
          child: ExcludeSemantics(
            child: SizedBox(
              width: 28,
              child: Text(
                '$value',
                key: ValueKey('workout.quick.sets_value.$exerciseId'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
        IconButton(
          key: ValueKey('workout.quick.sets_plus.$exerciseId'),
          tooltip: increaseTooltip,
          onPressed: value < QuickExerciseTarget.maxTargetSets
              ? onIncrease
              : null,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

/// Accepts an empty field or an integer within [min]..[max]; other edits keep
/// the previous text so an out-of-range target can never be submitted.
class _RangeIntInputFormatter extends TextInputFormatter {
  const _RangeIntInputFormatter({required this.min, required this.max});

  final int min;
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.trim();
    if (text.isEmpty) return newValue;
    final value = int.tryParse(text);
    if (value == null || value < min || value > max) return oldValue;
    return newValue;
  }
}

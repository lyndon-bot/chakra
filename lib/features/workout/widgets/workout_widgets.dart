/// Shared Zen-token widgets for the workout feature module.
///
/// All colors and icons come from the approved P1.13 tokens/labels (DESIGN.md
/// §5). Every badge pairs an icon/shape with visible text; color is never the
/// only signal.
library;

import 'package:flutter/material.dart';

import '../../../data/repositories/exercise_library_repository.dart';
import '../../../data/repositories/exercise_types.dart';
import '../../../theme/zen_tokens.dart';
import '../workout_vocabulary.dart';
import '../../../theme/zen_buttons.dart';

/// Flat paper card matching the Zen visual system.
class WorkoutCard extends StatelessWidget {
  /// Creates a card with optional padding and color.
  const WorkoutCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = ZenColors.surface,
  });

  /// Card content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Card fill.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line.withValues(alpha: 0.8)),
        boxShadow: const [
          BoxShadow(
            color: ZenColors.shadow,
            blurRadius: 20,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Page heading with optional supporting line.
class WorkoutPageHeading extends StatelessWidget {
  /// Creates a heading.
  const WorkoutPageHeading({super.key, required this.title, this.subtitle});

  /// Visible heading.
  final String title;

  /// Optional supporting copy.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Section label inside cards and forms.
class WorkoutSectionTitle extends StatelessWidget {
  /// Creates a section title.
  const WorkoutSectionTitle(this.title, {super.key});

  /// Visible title.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: ZenColors.brandDeep,
        ),
      ),
    );
  }
}

/// Text + icon chip used for labels and filters.
class WorkoutChip extends StatelessWidget {
  /// Creates a chip.
  const WorkoutChip({
    super.key,
    required this.label,
    this.icon,
    this.background = ZenColors.surfaceWarm,
    this.foreground = ZenColors.ink,
  });

  /// Visible label.
  final String label;

  /// Decorative icon (text still names the category).
  final IconData? icon;

  /// Chip fill.
  final Color background;

  /// Text/icon color.
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(child: Icon(icon, size: 14, color: foreground)),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shape/icon + word badge for exercise class. Class is never a block format.
class ExerciseClassBadge extends StatelessWidget {
  /// Creates a class badge.
  const ExerciseClassBadge({
    super.key,
    required this.exerciseClass,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical exercise class.
  final ExerciseClass exerciseClass;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(
      label: vocabulary.exerciseClassLabel(exerciseClass, locale),
      icon: exerciseClassIcon(exerciseClass),
    );
  }
}

/// Fixed P1.13 shape/glyph icon for an exercise class.
IconData exerciseClassIcon(ExerciseClass exerciseClass) {
  return switch (exerciseClass) {
    ExerciseClass.compound => Icons.hexagon_outlined,
    ExerciseClass.isolation => Icons.circle_outlined,
    ExerciseClass.cardio => Icons.diamond_outlined,
    ExerciseClass.mobility => Icons.square_outlined,
    ExerciseClass.balance => Icons.change_history_rounded,
  };
}

/// Equipment family chip with the P1.13 family color, icon, and label.
class EquipmentFamilyChip extends StatelessWidget {
  /// Creates an equipment-family chip.
  const EquipmentFamilyChip({
    super.key,
    required this.familyId,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical equipment family ID.
  final String familyId;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final visual = equipmentFamilyVisual(familyId);
    return WorkoutChip(
      label: vocabulary.equipmentFamilyLabel(familyId, locale),
      icon: visual.icon,
      background: visual.soft,
      foreground: ZenColors.ink,
    );
  }
}

/// Body-area chip with a directional/focus icon and word.
class BodyAreaChip extends StatelessWidget {
  /// Creates a body-area chip.
  const BodyAreaChip({
    super.key,
    required this.bodyAreaId,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical body-area ID.
  final String bodyAreaId;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(
      label: vocabulary.bodyAreaLabel(bodyAreaId, locale),
      icon: bodyAreaIcon(bodyAreaId),
    );
  }
}

/// Fixed P1.13 body-area icon; text still names the category.
IconData bodyAreaIcon(String bodyAreaId) {
  return switch (bodyAreaId) {
    'upper_body' => Icons.north_rounded,
    'lower_body' => Icons.south_rounded,
    'core' => Icons.center_focus_strong_outlined,
    'full_body' => Icons.all_inclusive_rounded,
    _ => Icons.circle_outlined,
  };
}

/// Marks text/content shown in the English fallback language.
class WorkoutFallbackChip extends StatelessWidget {
  /// Creates a fallback marker.
  const WorkoutFallbackChip({
    super.key,
    required this.vocabulary,
    required this.locale,
  });

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final text = vocabulary.text('workout.fallback_english', locale);
    return WorkoutChip(
      label: text,
      icon: Icons.translate_rounded,
      background: ZenColors.paper,
    );
  }
}

/// Resolves and displays an exercise name from the library repository.
class WorkoutExerciseName extends StatefulWidget {
  /// Creates an exercise-name label.
  const WorkoutExerciseName({
    super.key,
    required this.library,
    required this.exerciseId,
    required this.locale,
    this.style,
  });

  /// Exercise library read repository.
  final ExerciseLibraryRepository library;

  /// Canonical exercise ID.
  final String exerciseId;

  /// Requested locale.
  final String locale;

  /// Optional text style.
  final TextStyle? style;

  @override
  State<WorkoutExerciseName> createState() => _WorkoutExerciseNameState();
}

class _WorkoutExerciseNameState extends State<WorkoutExerciseName> {
  late Future<ExerciseSummary?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant WorkoutExerciseName oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId ||
        oldWidget.locale != widget.locale ||
        oldWidget.library != widget.library) {
      _future = _load();
    }
  }

  Future<ExerciseSummary?> _load() async {
    final detail = await widget.library.readExercise(
      widget.exerciseId,
      locale: widget.locale,
    );
    return detail?.summary;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExerciseSummary?>(
      future: _future,
      builder: (context, snapshot) {
        final text = snapshot.data?.name.text ?? widget.exerciseId;
        return Text(text, style: widget.style, overflow: TextOverflow.ellipsis);
      },
    );
  }
}

/// Confirmation dialog used for destructive workout actions.
Future<bool> showWorkoutConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String cancelLabel,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          ZenTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          ZenFilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// P1.13 equipment-family color/icon tokens.
({IconData icon, Color base, Color soft}) equipmentFamilyVisual(
  String familyId,
) {
  return switch (familyId) {
    'machine' => (
      icon: Icons.precision_manufacturing_outlined,
      base: ZenColors.equipmentMachine,
      soft: ZenColors.equipmentMachineSoft,
    ),
    'free_weights' => (
      icon: Icons.fitness_center,
      base: ZenColors.equipmentFreeWeights,
      soft: ZenColors.equipmentFreeWeightsSoft,
    ),
    'weighted_calisthenics' => (
      icon: Icons.sports_gymnastics_outlined,
      base: ZenColors.equipmentWeightedCalisthenics,
      soft: ZenColors.equipmentWeightedCalisthenicsSoft,
    ),
    'bodyweight_calisthenics' => (
      icon: Icons.accessibility_new_rounded,
      base: ZenColors.equipmentBodyweightCalisthenics,
      soft: ZenColors.equipmentBodyweightCalisthenicsSoft,
    ),
    'bands_suspension' => (
      icon: Icons.waves,
      base: ZenColors.equipmentBandsSuspension,
      soft: ZenColors.equipmentBandsSuspensionSoft,
    ),
    'cardio_equipment' => (
      icon: Icons.directions_run,
      base: ZenColors.equipmentCardioEquipment,
      soft: ZenColors.equipmentCardioEquipmentSoft,
    ),
    'conditioning_functional' => (
      icon: Icons.flash_on,
      base: ZenColors.equipmentConditioningFunctional,
      soft: ZenColors.equipmentConditioningFunctionalSoft,
    ),
    _ => (
      icon: Icons.help_outline_rounded,
      base: ZenColors.muted,
      soft: ZenColors.surfaceWarm,
    ),
  };
}

/// Accessible P1.13 badges/chips used by the exercise wiki surfaces.
///
/// Color is never the only signal: every badge includes visible text and an
/// icon/shape, uses approved DESIGN.md §5 tokens, and exposes a single clear
/// semantic label where the visual is decorative.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_types.dart';
import '../../data/repositories/exercise_wiki_repository.dart';
import '../../theme/zen_tokens.dart';
import '../workout/widgets/workout_widgets.dart';
import 'wiki_copy.dart';

/// Marks content shown in the English fallback language.
class WikiFallbackChip extends StatelessWidget {
  /// Creates a fallback chip.
  const WikiFallbackChip({super.key, required this.copy});

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(
      label: copy.text('wiki.fallback_english'),
      icon: Icons.translate_rounded,
      background: ZenColors.paper,
    );
  }
}

/// Claim-level evidence-grade badge: grade code + localized label + glyph.
class WikiEvidenceBadge extends StatelessWidget {
  /// Creates an evidence badge.
  const WikiEvidenceBadge({super.key, required this.grade, required this.copy});

  /// Claim evidence grade.
  final EvidenceGrade grade;

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    final visual = _EvidenceVisual.forGrade(grade);
    final label = copy.evidenceLabel(grade);
    return Semantics(
      container: true,
      label: '${copy.text('wiki.label.evidence_grade')}: $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: visual.soft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: visual.base.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(visual.icon, size: 15, color: visual.base),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  softWrap: true,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Body-area chip using the approved warm chip and directional/focus icon.
class WikiBodyAreaChip extends StatelessWidget {
  /// Creates a body-area chip.
  const WikiBodyAreaChip({
    super.key,
    required this.bodyAreaId,
    required this.copy,
  });

  /// Canonical body-area ID.
  final String bodyAreaId;

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(
      label: copy.bodyAreaLabel(bodyAreaId),
      icon: bodyAreaIcon(bodyAreaId),
      background: ZenColors.surfaceWarm,
    );
  }
}

/// Exercise-class shape + word badge.
class WikiClassBadge extends StatelessWidget {
  /// Creates a class badge.
  const WikiClassBadge({
    super.key,
    required this.exerciseClass,
    required this.label,
  });

  /// Canonical class.
  final ExerciseClass exerciseClass;

  /// Localized class label.
  final String label;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(label: label, icon: exerciseClassIcon(exerciseClass));
  }
}

/// Equipment-family color + icon + word badge.
class WikiEquipmentFamilyBadge extends StatelessWidget {
  /// Creates an equipment-family badge.
  const WikiEquipmentFamilyBadge({
    super.key,
    required this.familyId,
    required this.label,
  });

  /// Canonical family ID.
  final String familyId;

  /// Localized family label.
  final String label;

  @override
  Widget build(BuildContext context) {
    final visual = equipmentFamilyVisual(familyId);
    return WorkoutChip(
      label: label,
      icon: visual.icon,
      background: visual.soft,
      foreground: ZenColors.ink,
    );
  }
}

/// Equipment variant chip: subtype label, family icon/soft color, primary cue.
class WikiEquipmentVariantChip extends StatelessWidget {
  /// Creates an equipment-variant chip.
  const WikiEquipmentVariantChip({
    super.key,
    required this.familyId,
    required this.label,
    required this.isPrimary,
    required this.copy,
  });

  /// Canonical family ID for the color/icon channel.
  final String familyId;

  /// Localized subtype label (optionally including primary copy).
  final String label;

  /// Whether this is the single primary variant.
  final bool isPrimary;

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    final visual = equipmentFamilyVisual(familyId);
    final text = isPrimary
        ? '$label · ${copy.text('wiki.label.equipment_primary')}'
        : label;
    return WorkoutChip(
      label: text,
      icon: isPrimary ? Icons.check_circle_outline : visual.icon,
      background: visual.soft,
      foreground: ZenColors.ink,
    );
  }
}

/// Muscle/tendon tissue chip; tendon is never displayed as a muscle.
class WikiTissueChip extends StatelessWidget {
  /// Creates a tissue chip.
  const WikiTissueChip({
    super.key,
    required this.tissueType,
    required this.copy,
  });

  /// Muscle or tendon.
  final MuscleTissueType tissueType;

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    final tendon = tissueType == MuscleTissueType.tendon;
    return WorkoutChip(
      label: copy.text(
        tendon ? 'wiki.label.tissue_tendon' : 'wiki.label.tissue_muscle',
      ),
      icon: tendon ? Icons.linear_scale : Icons.fitness_center,
      background: ZenColors.paper,
    );
  }
}

/// Neutral label chip for term types, review state, and other metadata.
class WikiMetaChip extends StatelessWidget {
  /// Creates a metadata chip.
  const WikiMetaChip({super.key, required this.label, this.icon});

  /// Visible label.
  final String label;

  /// Optional decorative icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return WorkoutChip(label: label, icon: icon, background: ZenColors.paper);
  }
}

final class _EvidenceVisual {
  const _EvidenceVisual(this.base, this.soft, this.icon);

  final Color base;
  final Color soft;
  final IconData icon;

  static _EvidenceVisual forGrade(EvidenceGrade grade) {
    return switch (grade) {
      EvidenceGrade.e1 => const _EvidenceVisual(
        ZenColors.evidenceE1,
        ZenColors.evidenceE1Soft,
        Icons.verified_rounded,
      ),
      EvidenceGrade.e2 => const _EvidenceVisual(
        ZenColors.evidenceE2,
        ZenColors.evidenceE2Soft,
        Icons.check_circle_outline_rounded,
      ),
      EvidenceGrade.e3 => const _EvidenceVisual(
        ZenColors.evidenceE3,
        ZenColors.evidenceE3Soft,
        Icons.help_outline_rounded,
      ),
      EvidenceGrade.e4 => const _EvidenceVisual(
        ZenColors.evidenceE4,
        ZenColors.evidenceE4Soft,
        Icons.radio_button_unchecked_rounded,
      ),
    };
  }
}

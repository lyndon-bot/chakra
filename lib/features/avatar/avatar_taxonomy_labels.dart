/// Display labels for the canonical 24-group / body-area taxonomy used by the
/// avatar module.
///
/// IDs and labels mirror `docs/MUSCLE_TAXONOMY.md`; the list is asserted
/// against `AvatarMuscleGroups.canonicalIds` in tests so canonical IDs stay
/// stable. Labels only — no anatomy/medical claims or invented classifications.
library;

/// A canonical body-area roll-up label.
final class AvatarBodyAreaInfo {
  /// Creates body-area display metadata.
  const AvatarBodyAreaInfo({required this.id, required this.label});

  /// Canonical body-area ID from the taxonomy (`upper_body`, `lower_body`,
  /// `core`; `full_body` is derived per exercise and never a group).
  final String id;

  /// Human-readable label paired with the ID.
  final String label;
}

/// A canonical muscle-group display entry.
final class AvatarMuscleGroupInfo {
  /// Creates muscle-group display metadata.
  const AvatarMuscleGroupInfo({
    required this.id,
    required this.label,
    required this.bodyAreaId,
    required this.bodyAreaLabel,
  });

  /// Canonical 24-group ID.
  final String id;

  /// English display label.
  final String label;

  /// Canonical body-area roll-up ID.
  final String bodyAreaId;

  /// Human-readable body-area label.
  final String bodyAreaLabel;
}

/// Canonical body-area display order.
const List<AvatarBodyAreaInfo> avatarBodyAreaInfos = [
  AvatarBodyAreaInfo(id: 'upper_body', label: 'Upper body'),
  AvatarBodyAreaInfo(id: 'lower_body', label: 'Lower body'),
  AvatarBodyAreaInfo(id: 'core', label: 'Core'),
];

/// Canonical 24-group labels and body-area roll-ups (see MUSCLE_TAXONOMY §3).
const List<AvatarMuscleGroupInfo> avatarMuscleGroupInfos = [
  AvatarMuscleGroupInfo(
    id: 'abductors',
    label: 'Hip abductors',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'abs',
    label: 'Abdominals',
    bodyAreaId: 'core',
    bodyAreaLabel: 'Core',
  ),
  AvatarMuscleGroupInfo(
    id: 'adductors',
    label: 'Adductors',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'biceps',
    label: 'Biceps',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'calves',
    label: 'Calves',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'chest',
    label: 'Chest',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'core',
    label: 'Core',
    bodyAreaId: 'core',
    bodyAreaLabel: 'Core',
  ),
  AvatarMuscleGroupInfo(
    id: 'deltoids',
    label: 'Shoulders (deltoids)',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'forearms',
    label: 'Forearms',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'glutes',
    label: 'Glutes',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'hamstrings',
    label: 'Hamstrings',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'hip-flexors',
    label: 'Hip flexors',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'lower-back',
    label: 'Lower back',
    bodyAreaId: 'core',
    bodyAreaLabel: 'Core',
  ),
  AvatarMuscleGroupInfo(
    id: 'neck',
    label: 'Neck',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'obliques',
    label: 'Obliques',
    bodyAreaId: 'core',
    bodyAreaLabel: 'Core',
  ),
  AvatarMuscleGroupInfo(
    id: 'quadriceps',
    label: 'Quadriceps',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'ribs',
    label: 'Ribs',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'rotator-cuff',
    label: 'Rotator cuff',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'serratus',
    label: 'Serratus',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'shins',
    label: 'Shins',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'tendons',
    label: 'Tendons',
    bodyAreaId: 'lower_body',
    bodyAreaLabel: 'Lower body',
  ),
  AvatarMuscleGroupInfo(
    id: 'trapezius',
    label: 'Trapezius',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'triceps',
    label: 'Triceps',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
  AvatarMuscleGroupInfo(
    id: 'upper-back',
    label: 'Upper back',
    bodyAreaId: 'upper_body',
    bodyAreaLabel: 'Upper body',
  ),
];

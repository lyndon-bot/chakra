/// Production stage metadata for the approved Fivefold Garden assets.
///
/// Names and asset mapping follow `docs/DESIGN.md` §2.1 and use the approved
/// local SVGs `assets/avatars/stage_1.svg` through `stage_5.svg`. The stage
/// number is used only to select the asset; UI text shows the stage name and
/// data status outside the avatar art (never a numeric stage/score on the art).
library;

/// Display metadata for one approved avatar stage.
final class AvatarStageInfo {
  /// Creates stage metadata.
  const AvatarStageInfo({
    required this.number,
    required this.name,
    required this.tagline,
  });

  /// Stage number 1–5 (asset selection only).
  final int number;

  /// Approved working name from DESIGN §2.1.
  final String name;

  /// Short non-medical status line.
  final String tagline;

  /// Approved local asset path.
  String get asset => 'assets/avatars/stage_$number.svg';
}

/// Approved five stages in order.
const List<AvatarStageInfo> avatarStageInfos = [
  AvatarStageInfo(number: 1, name: 'Still Seed', tagline: 'A quiet beginning'),
  AvatarStageInfo(
    number: 2,
    name: 'First Breath',
    tagline: 'Something answers',
  ),
  AvatarStageInfo(
    number: 3,
    name: 'Rooted Balance',
    tagline: 'Rooted and open-eyed',
  ),
  AvatarStageInfo(
    number: 4,
    name: 'Clear Radiance',
    tagline: 'Care becomes visible',
  ),
  AvatarStageInfo(
    number: 5,
    name: 'Zen Bloom',
    tagline: 'Balance becomes atmosphere',
  ),
];

/// Returns stage metadata for [stage], falling back to the neutral Stage 1
/// base when no stage is confirmed/in range.
AvatarStageInfo avatarStageInfoFor(int? stage) {
  final number = stage != null && stage >= 1 && stage <= 5 ? stage : 1;
  return avatarStageInfos[number - 1];
}

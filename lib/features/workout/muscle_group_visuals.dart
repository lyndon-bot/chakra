/// Approved group-level body-map asset metadata for the workout module.
///
/// The visual IDs used here are the canonical 24 muscle-group IDs from
/// [MUSCLE_TAXONOMY.md]; no new taxonomy IDs or region mappings are invented.
/// Front/back views and layer availability mirror the accepted
/// `assets/taxonomy` group artwork (DESIGN.md §3/§5.8/§6):
///
/// * `body_front.svg` / `body_back.svg` are the warm body bases.
/// * `layer_<group>.svg` is the per-group highlight layer for that view.
/// * `group_<group>.svg` is the group illustration used by visual search.
/// * `lower-back`, `ribs`, and `serratus` have no direct body layer yet
///   (`Atlas pending`); their figures are still valid filter targets by name.
///
/// The 63-region visual-ID mapping is now proposed in
/// `assets/data/body_region_visual_map.json` (28 mapped, 35 explicitly
/// unresolved pending Design review). This file deliberately still maps groups
/// only, at the level the approved runtime highlight artwork exposes.
library;

/// Front or back body-map canvas.
enum MuscleBodyView { front, back }

/// One canonical group's approved visual availability.
final class MuscleGroupVisual {
  /// Creates group visual metadata.
  const MuscleGroupVisual({
    required this.id,
    required this.view,
    required this.hasBodyLayer,
  });

  /// Canonical muscle-group ID (never a region or invented slug).
  final String id;

  /// Body view whose canvas matches the approved group/layer artwork.
  final MuscleBodyView view;

  /// Whether a non-empty `layer_<id>.svg` highlight layer exists.
  final bool hasBodyLayer;

  /// Group illustration used as a tappable visual target.
  String get illustrationAsset => 'assets/taxonomy/group_$id.svg';

  /// Per-group highlight layer (empty when [hasBodyLayer] is false).
  String get layerAsset => 'assets/taxonomy/layer_$id.svg';
}

/// Approved warm body base for [view].
String muscleBodyBaseAsset(MuscleBodyView view) => switch (view) {
  MuscleBodyView.front => 'assets/taxonomy/body_front.svg',
  MuscleBodyView.back => 'assets/taxonomy/body_back.svg',
};

/// Canvas aspect ratios of the approved body bases.
double muscleBodyAspectRatio(MuscleBodyView view) => switch (view) {
  MuscleBodyView.front => 587 / 1137,
  MuscleBodyView.back => 596 / 1133,
};

/// Group-level visual metadata for all 24 canonical groups.
///
/// Sorted to follow the canonical taxonomy order (see the catalog); the
/// widget layer always reads labels/order from the taxonomy catalog itself.
const muscleGroupVisuals = <String, MuscleGroupVisual>{
  'abductors': MuscleGroupVisual(
    id: 'abductors',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'abs': MuscleGroupVisual(
    id: 'abs',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'adductors': MuscleGroupVisual(
    id: 'adductors',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'biceps': MuscleGroupVisual(
    id: 'biceps',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'calves': MuscleGroupVisual(
    id: 'calves',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'chest': MuscleGroupVisual(
    id: 'chest',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'core': MuscleGroupVisual(
    id: 'core',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'deltoids': MuscleGroupVisual(
    id: 'deltoids',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'forearms': MuscleGroupVisual(
    id: 'forearms',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'glutes': MuscleGroupVisual(
    id: 'glutes',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'hamstrings': MuscleGroupVisual(
    id: 'hamstrings',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'hip-flexors': MuscleGroupVisual(
    id: 'hip-flexors',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'lower-back': MuscleGroupVisual(
    id: 'lower-back',
    view: MuscleBodyView.back,
    hasBodyLayer: false,
  ),
  'neck': MuscleGroupVisual(
    id: 'neck',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'obliques': MuscleGroupVisual(
    id: 'obliques',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'quadriceps': MuscleGroupVisual(
    id: 'quadriceps',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'ribs': MuscleGroupVisual(
    id: 'ribs',
    view: MuscleBodyView.front,
    hasBodyLayer: false,
  ),
  'rotator-cuff': MuscleGroupVisual(
    id: 'rotator-cuff',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'serratus': MuscleGroupVisual(
    id: 'serratus',
    view: MuscleBodyView.front,
    hasBodyLayer: false,
  ),
  'shins': MuscleGroupVisual(
    id: 'shins',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'tendons': MuscleGroupVisual(
    id: 'tendons',
    view: MuscleBodyView.front,
    hasBodyLayer: true,
  ),
  'trapezius': MuscleGroupVisual(
    id: 'trapezius',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'triceps': MuscleGroupVisual(
    id: 'triceps',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
  'upper-back': MuscleGroupVisual(
    id: 'upper-back',
    view: MuscleBodyView.back,
    hasBodyLayer: true,
  ),
};

/// Visual metadata for [groupId], or null for an unknown ID.
MuscleGroupVisual? muscleGroupVisual(String groupId) =>
    muscleGroupVisuals[groupId];

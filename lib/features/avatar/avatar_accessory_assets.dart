import '../../domain/avatar/monkey_appearance.dart';

/// Asset file stem for [kind] (matches the 3D render layer names).
String avatarAccessoryFileStem(MonkeyClothingKind kind) => switch (kind) {
  MonkeyClothingKind.headband => 'headband',
  MonkeyClothingKind.glasses => 'glasses',
  MonkeyClothingKind.blossomCrown => 'blossom-crown',
  MonkeyClothingKind.scarf => 'scarf',
  MonkeyClothingKind.beads => 'beads',
  MonkeyClothingKind.sash => 'sash',
  MonkeyClothingKind.wristbands => 'wristbands',
};

/// Neutral shaded 3D base layer for [kind].
String avatarAccessoryBaseAsset(MonkeyClothingKind kind) =>
    'assets/avatars/3d/accessories/${avatarAccessoryFileStem(kind)}.webp';

/// Optional neutral shaded 3D accent layer for [kind].
String? avatarAccessoryAccentAsset(MonkeyClothingKind kind) => switch (kind) {
  MonkeyClothingKind.blossomCrown =>
    'assets/avatars/3d/accessories/blossom-crown_accent.webp',
  MonkeyClothingKind.beads => 'assets/avatars/3d/accessories/beads_accent.webp',
  _ => null,
};

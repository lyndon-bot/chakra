/// Deterministic, data-driven appearance traits for the Zen Monkey avatar.
///
/// The visual traits are presentation only: they never change D-06 scores,
/// stages, streaks, or rewards. A stable per-profile seed starts each monkey
/// with its own hue, form, proportions, and base clothing; practice totals,
/// recent activity mix, workout streak, and the existing stage/visual levels
/// then evolve those traits along the approved Fivefold Garden progression.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../data/repositories/profile_repository.dart';
import 'avatar_types.dart';

/// Recent local activity counts used only for visual appearance.
final class MonkeyActivitySnapshot {
  /// Creates an activity snapshot for the seeded appearance rules.
  const MonkeyActivitySnapshot({
    this.workoutStreak = 0,
    this.completedPracticeCount = 0,
    this.strengthSessions = 0,
    this.cardioSessions = 0,
    this.mobilitySessions = 0,
    this.otherSessions = 0,
  });

  /// No local activity data yet.
  static const empty = MonkeyActivitySnapshot();

  /// Current workout streak from the local scoreboard.
  final int workoutStreak;

  /// Lifetime completed practice count from the local scoreboard.
  final int completedPracticeCount;

  /// Strength sessions in the recent activity window.
  final int strengthSessions;

  /// Cardio sessions in the recent activity window.
  final int cardioSessions;

  /// Mobility sessions in the recent activity window.
  final int mobilitySessions;

  /// Other sessions in the recent activity window.
  final int otherSessions;

  /// Total recent sessions across all kinds.
  int get recentSessions =>
      strengthSessions + cardioSessions + mobilitySessions + otherSessions;
}

/// Broad visual body form, seeded at the start and nudged by activity mix.
enum MonkeyBodyForm {
  /// Softer, broader proportions.
  round,

  /// Tall, slender proportions.
  tall,

  /// Wider, grounded proportions.
  sturdy,

  /// Lighter, more open proportions.
  willow,
}

/// Original clothing items that can be layered over the approved monkey art.
enum MonkeyClothingKind {
  /// A band across the forehead.
  headband,

  /// Round focus glasses.
  glasses,

  /// A small blossom crown.
  blossomCrown,

  /// A wrapped scarf around the neck.
  scarf,

  /// A loop of meditation beads.
  beads,

  /// A diagonal practice sash across the robe.
  sash,

  /// Bands at the wrists.
  wristbands,
}

/// One selected clothing item with its seeded colours.
final class MonkeyClothingItem {
  /// Creates a clothing item.
  const MonkeyClothingItem({
    required this.kind,
    required this.hue,
    required this.saturation,
    required this.lightness,
    required this.accentHue,
  });

  /// Canonical clothing kind.
  final MonkeyClothingKind kind;

  /// Primary colour hue in degrees (0–360).
  final double hue;

  /// Primary colour saturation (0–1).
  final double saturation;

  /// Primary colour lightness (0–1).
  final double lightness;

  /// Accent hue in degrees (0–360).
  final double accentHue;

  /// Stable id for keys and tests.
  String get id => switch (kind) {
    MonkeyClothingKind.headband => 'headband',
    MonkeyClothingKind.glasses => 'glasses',
    MonkeyClothingKind.blossomCrown => 'blossom-crown',
    MonkeyClothingKind.scarf => 'scarf',
    MonkeyClothingKind.beads => 'beads',
    MonkeyClothingKind.sash => 'sash',
    MonkeyClothingKind.wristbands => 'wristbands',
  };

  /// User-facing item label.
  String get label => switch (kind) {
    MonkeyClothingKind.headband => 'Seed headband',
    MonkeyClothingKind.glasses => 'Focus glasses',
    MonkeyClothingKind.blossomCrown => 'Bloom crown',
    MonkeyClothingKind.scarf => 'Leaf scarf',
    MonkeyClothingKind.beads => 'Sun beads',
    MonkeyClothingKind.sash => 'Root sash',
    MonkeyClothingKind.wristbands => 'Strength bands',
  };

  /// Compact label for the avatar summary chip.
  String get shortLabel => switch (kind) {
    MonkeyClothingKind.headband => 'Headband',
    MonkeyClothingKind.glasses => 'Glasses',
    MonkeyClothingKind.blossomCrown => 'Bloom crown',
    MonkeyClothingKind.scarf => 'Scarf',
    MonkeyClothingKind.beads => 'Beads',
    MonkeyClothingKind.sash => 'Sash',
    MonkeyClothingKind.wristbands => 'Bands',
  };
}

/// Complete visual appearance derived from seed + local practice data.
final class MonkeyAppearance {
  const MonkeyAppearance._({
    required this.seed,
    required this.stageNumber,
    required this.form,
    required this.hueRotationDegrees,
    required this.paletteHue,
    required this.paletteName,
    required this.heightScale,
    required this.widthScale,
    required this.clothing,
    required this.unlockedClothing,
    required this.streak,
    required this.progressLevel,
  });

  /// Stable per-profile seed.
  final int seed;

  /// Current approved Fivefold Garden stage (1–5).
  final int stageNumber;

  /// Current seeded body form after activity/progression nudges.
  final MonkeyBodyForm form;

  /// Hue rotation applied to the monkey figure (degrees, negative allowed).
  final double hueRotationDegrees;

  /// Base palette hue used for clothing and summary labels.
  final double paletteHue;

  /// Human-readable palette family for the appearance summary.
  final String paletteName;

  /// Vertical scale of the monkey figure (bottom anchored).
  final double heightScale;

  /// Horizontal scale of the monkey figure.
  final double widthScale;

  /// Selected clothing items, at most one per slot.
  final List<MonkeyClothingItem> clothing;

  /// All clothing kinds unlocked by current practice, streak, and stage.
  final Set<MonkeyClothingKind> unlockedClothing;

  /// Current workout streak used for the visual rules.
  final int streak;

  /// Effective progression level 1–5 used for summary copy.
  final int progressLevel;

  /// Derives the appearance from local data. Pure and deterministic.
  static MonkeyAppearance derive({
    required int seed,
    required AvatarVisualLevels levels,
    required int stageNumber,
    MonkeyActivitySnapshot activity = MonkeyActivitySnapshot.empty,
  }) {
    final stage = stageNumber.clamp(1, 5);
    final muscle = (levels.muscleDefinition ?? 1).clamp(1, 5);
    final posture = (levels.postureLightness ?? 1).clamp(1, 5);
    final coat = (levels.coatLuster ?? 1).clamp(1, 5);
    final mental = (levels.mentalVitality ?? 1).clamp(1, 5);
    final aura = (levels.zenAura ?? 1).clamp(1, 5);
    final progress = max(
      stage,
      max(max(muscle, posture), max(max(coat, mental), aura)),
    );

    // Independent seeded streams keep each trait stable when unrelated data
    // changes, and let each feature actually vary across profiles.
    final hueRng = Random(seed ^ 0x5F3759DF);
    final sizeRng = Random(seed ^ 0x85EBCA6B);
    final formRng = Random(seed ^ 0x9E3779B9);
    final outfitRng = Random(seed ^ 0xC2B2AE35);

    final baseHue = hueRng.nextDouble() * 360;
    final seedHueShift = (hueRng.nextDouble() * 2 - 1) * 34;
    final practiceTimes = min(activity.completedPracticeCount, 60);
    final hueRotation =
        (seedHueShift +
                (coat - 1) * 7 +
                (progress - 1) * 4 +
                min(activity.workoutStreak, 14) * 1.2 +
                practiceTimes * 0.35)
            .clamp(-125.0, 125.0)
            .toDouble();
    final paletteHue = (baseHue + hueRotation) % 360;

    final initialForm =
        MonkeyBodyForm.values[formRng.nextInt(MonkeyBodyForm.values.length)];
    final forms = <MonkeyBodyForm, double>{
      MonkeyBodyForm.round:
          0.9 +
          formRng.nextDouble() * 0.35 +
          (activity.workoutStreak >= 3 ? 0.25 : 0) +
          (activity.workoutStreak >= 7 ? 0.25 : 0),
      MonkeyBodyForm.tall:
          0.9 +
          formRng.nextDouble() * 0.35 +
          activity.cardioSessions * 0.14 +
          posture * 0.03,
      MonkeyBodyForm.sturdy:
          0.9 +
          formRng.nextDouble() * 0.35 +
          activity.strengthSessions * 0.15 +
          muscle * 0.035,
      MonkeyBodyForm.willow:
          0.9 +
          formRng.nextDouble() * 0.35 +
          activity.mobilitySessions * 0.15 +
          mental * 0.03,
    };
    forms[initialForm] = forms[initialForm]! + 0.28;
    var form = MonkeyBodyForm.round;
    var best = -1.0;
    for (final entry in forms.entries) {
      if (entry.value > best) {
        best = entry.value;
        form = entry.key;
      }
    }

    final baseHeight = 0.89 + sizeRng.nextDouble() * 0.07;
    final baseWidth = 0.93 + sizeRng.nextDouble() * 0.07;
    final formHeight = switch (form) {
      MonkeyBodyForm.round => -0.012,
      MonkeyBodyForm.tall => 0.012,
      MonkeyBodyForm.sturdy => -0.004,
      MonkeyBodyForm.willow => 0.004,
    };
    final formWidth = switch (form) {
      MonkeyBodyForm.round => 0.035,
      MonkeyBodyForm.tall => -0.015,
      MonkeyBodyForm.sturdy => 0.025,
      MonkeyBodyForm.willow => -0.012,
    };
    final heightScale =
        (baseHeight +
                (stage - 1) * 0.012 +
                (posture - 1) * 0.005 +
                (activity.workoutStreak >= 7 ? 0.008 : 0) +
                practiceTimes * 0.0005 +
                formHeight)
            .clamp(0.86, 1.04)
            .toDouble();
    final widthScale =
        (baseWidth +
                (muscle - 1) * 0.006 +
                min(activity.strengthSessions, 6) * 0.003 +
                practiceTimes * 0.00025 +
                formWidth)
            .clamp(0.9, 1.08)
            .toDouble();

    final unlocked = _unlockedClothing(stage: stage, activity: activity);
    final clothing = _clothingFor(
      rng: outfitRng,
      stage: stage,
      activity: activity,
      progress: progress,
      baseHue: paletteHue,
      unlocked: unlocked,
    );

    return MonkeyAppearance._(
      seed: seed,
      stageNumber: stage,
      form: form,
      hueRotationDegrees: hueRotation,
      paletteHue: paletteHue,
      paletteName: _paletteName(paletteHue),
      heightScale: heightScale,
      widthScale: widthScale,
      clothing: List.unmodifiable(clothing),
      unlockedClothing: Set.unmodifiable(unlocked),
      streak: activity.workoutStreak,
      progressLevel: progress,
    );
  }

  static Set<MonkeyClothingKind> _unlockedClothing({
    required int stage,
    required MonkeyActivitySnapshot activity,
  }) {
    return {
      MonkeyClothingKind.scarf,
      MonkeyClothingKind.beads,
      if (stage >= 2 ||
          activity.cardioSessions >= 1 ||
          activity.completedPracticeCount >= 5)
        MonkeyClothingKind.headband,
      if (activity.mobilitySessions >= 2 ||
          stage >= 3 ||
          activity.completedPracticeCount >= 15)
        MonkeyClothingKind.glasses,
      if (activity.workoutStreak >= 7 ||
          stage >= 5 ||
          activity.completedPracticeCount >= 40)
        MonkeyClothingKind.blossomCrown,
      if (activity.strengthSessions >= 1 ||
          stage >= 2 ||
          activity.completedPracticeCount >= 10)
        MonkeyClothingKind.sash,
      if (activity.strengthSessions >= 2 ||
          stage >= 3 ||
          activity.completedPracticeCount >= 20)
        MonkeyClothingKind.wristbands,
    };
  }

  static List<MonkeyClothingItem> _clothingFor({
    required Random rng,
    required int stage,
    required MonkeyActivitySnapshot activity,
    required int progress,
    required double baseHue,
    required Set<MonkeyClothingKind> unlocked,
  }) {
    MonkeyClothingKind? pick(List<MonkeyClothingKind> candidates) {
      final available = candidates.where(unlocked.contains).toList();
      if (available.isEmpty) return null;
      return available[rng.nextInt(available.length)];
    }

    final picked = <MonkeyClothingKind?>[
      pick([
        MonkeyClothingKind.headband,
        MonkeyClothingKind.glasses,
        MonkeyClothingKind.blossomCrown,
      ]),
      pick([MonkeyClothingKind.scarf, MonkeyClothingKind.beads]),
      if (activity.strengthSessions >= 1 || stage >= 2 || progress >= 3)
        pick([MonkeyClothingKind.sash]),
      if (activity.strengthSessions >= 2 || stage >= 3 || progress >= 4)
        pick([MonkeyClothingKind.wristbands]),
    ].whereType<MonkeyClothingKind>().toList();

    var index = 0;
    final result = <MonkeyClothingItem>[];
    for (final kind in picked) {
      final hue = (baseHue + 35 + index * 58) % 360;
      result.add(
        MonkeyClothingItem(
          kind: kind,
          hue: hue,
          saturation: 0.35 + (index.isEven ? 0.05 : 0.0),
          lightness: 0.40 + (index.isEven ? 0.04 : 0.0),
          accentHue: (hue + 160) % 360,
        ),
      );
      index++;
    }
    return result;
  }

  static String _paletteName(double hue) {
    final normalized = hue % 360;
    if (normalized < 35 || normalized >= 320) return 'Rose';
    if (normalized < 85) return 'Amber';
    if (normalized < 155) return 'Jade';
    if (normalized < 220) return 'Sky';
    if (normalized < 275) return 'Violet';
    return 'Earth';
  }

  /// User-facing form label.
  String get formLabel => switch (form) {
    MonkeyBodyForm.round => 'Round',
    MonkeyBodyForm.tall => 'Tall',
    MonkeyBodyForm.sturdy => 'Sturdy',
    MonkeyBodyForm.willow => 'Willow',
  };

  /// Compact outfit summary.
  String get outfitLabel => clothing.isEmpty
      ? 'Plain practice robe'
      : clothing.map((item) => item.shortLabel).join(' · ');

  /// A stable seed formatted for a compact visual summary.
  String get seedLabel => 'Seed ${seed.toRadixString(36).toUpperCase()}';
}

/// Stable per-profile seed derived from immutable local profile identity/time.
///
/// The profile creation timestamp provides the random start; the id prevents
/// collisions when two profiles are created in the same instant. The seed is
/// never sent or stored outside the local profile record.
int monkeyAppearanceSeedForProfile(UserProfile profile) {
  final digest = sha256.convert(
    utf8.encode(
      'zen-monkey-appearance-v1|${profile.id}|'
      '${profile.createdAtUtc.toUtc().microsecondsSinceEpoch}',
    ),
  );
  final bytes = digest.bytes;
  return ((bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]) &
      0x7fffffff;
}

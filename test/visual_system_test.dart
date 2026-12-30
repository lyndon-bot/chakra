import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

void main() {
  final equipment = <(String, Color, Color)>[
    ('machine', ZenColors.equipmentMachine, ZenColors.equipmentMachineSoft),
    (
      'free_weights',
      ZenColors.equipmentFreeWeights,
      ZenColors.equipmentFreeWeightsSoft,
    ),
    (
      'weighted_calisthenics',
      ZenColors.equipmentWeightedCalisthenics,
      ZenColors.equipmentWeightedCalisthenicsSoft,
    ),
    (
      'bodyweight_calisthenics',
      ZenColors.equipmentBodyweightCalisthenics,
      ZenColors.equipmentBodyweightCalisthenicsSoft,
    ),
    (
      'bands_suspension',
      ZenColors.equipmentBandsSuspension,
      ZenColors.equipmentBandsSuspensionSoft,
    ),
    (
      'cardio_equipment',
      ZenColors.equipmentCardioEquipment,
      ZenColors.equipmentCardioEquipmentSoft,
    ),
    (
      'conditioning_functional',
      ZenColors.equipmentConditioningFunctional,
      ZenColors.equipmentConditioningFunctionalSoft,
    ),
  ];
  final evidence = <(String, Color, Color)>[
    ('E1', ZenColors.evidenceE1, ZenColors.evidenceE1Soft),
    ('E2', ZenColors.evidenceE2, ZenColors.evidenceE2Soft),
    ('E3', ZenColors.evidenceE3, ZenColors.evidenceE3Soft),
    ('E4', ZenColors.evidenceE4, ZenColors.evidenceE4Soft),
  ];
  final reserved = <Color>[
    ZenColors.paper,
    ZenColors.surface,
    ZenColors.surfaceWarm,
    ZenColors.ink,
    ZenColors.muted,
    ZenColors.line,
    ZenColors.brand,
    ZenColors.brandDeep,
    ZenColors.gold,
    ZenColors.clay,
    ZenColors.success,
    ZenColors.warning,
    ZenColors.error,
    ZenColors.info,
    ZenColors.foodRed,
    ZenColors.foodOrange,
    ZenColors.foodGreen,
    ZenColors.foodPurple,
    ZenColors.foodBrown,
    ZenColors.muscle,
    ZenColors.posture,
    ZenColors.coat,
    ZenColors.vitality,
    ZenColors.aura,
  ];

  test(
    'P1.13 equipment and evidence tokens are unique and reserved-lane free',
    () {
      final values = <Color>[
        for (final (_, base, soft) in equipment) ...[base, soft],
        for (final (_, base, soft) in evidence) ...[base, soft],
      ];
      expect(
        values.map((color) => color.toARGB32()).toSet().length,
        values.length,
      );
      for (final color in values) {
        expect(
          reserved.any((other) => other.toARGB32() == color.toARGB32()),
          isFalse,
          reason: 'P1.13 token $color collides with a reserved token',
        );
      }
    },
  );

  test('P1.13 chips meet WCAG contrast for labels and glyphs', () {
    for (final (name, base, soft) in equipment) {
      expect(
        _contrast(ZenColors.ink, soft),
        greaterThanOrEqualTo(4.5),
        reason: '$name chip label',
      );
      expect(
        _contrast(base, soft),
        greaterThanOrEqualTo(4.5),
        reason: '$name family glyph on soft',
      );
      expect(
        _contrast(Colors.white, base),
        greaterThanOrEqualTo(4.5),
        reason: '$name white text on base',
      );
    }
    for (final (name, base, soft) in evidence) {
      expect(
        _contrast(ZenColors.ink, soft),
        greaterThanOrEqualTo(4.5),
        reason: '$name badge label',
      );
      expect(
        _contrast(base, soft),
        greaterThanOrEqualTo(4.5),
        reason: '$name glyph on soft',
      );
      expect(
        _contrast(Colors.white, base),
        greaterThanOrEqualTo(4.5),
        reason: '$name white text on base',
      );
    }
  });
}

double _luminance(Color color) {
  final value = color.toARGB32();
  final red = ((value >> 16) & 0xFF) / 255.0;
  final green = ((value >> 8) & 0xFF) / 255.0;
  final blue = (value & 0xFF) / 255.0;
  double channel(double part) {
    if (part <= 0.04045) return part / 12.92;
    return math.pow((part + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(red) +
      0.7152 * channel(green) +
      0.0722 * channel(blue);
}

double _contrast(Color first, Color second) {
  final a = _luminance(first);
  final b = _luminance(second);
  final high = math.max(a, b);
  final low = math.min(a, b);
  return (high + 0.05) / (low + 0.05);
}

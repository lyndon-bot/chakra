import 'package:flutter/material.dart';

import 'zen_motion.dart';

/// Core light-theme tokens from docs/DESIGN.md.
class ZenColors {
  const ZenColors._();

  static const paper = Color(0xFFF7F3EA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceWarm = Color(0xFFEFE3CF);
  static const ink = Color(0xFF293832);
  static const muted = Color(0xFF5F6F66);
  static const line = Color(0xFFD8D2C6);
  static const brand = Color(0xFF4E6E5D);
  static const brandDeep = Color(0xFF34503F);
  static const gold = Color(0xFFC89B44);
  static const clay = Color(0xFFB86E52);
  static const success = Color(0xFF2F7D5B);
  static const warning = Color(0xFF9A6A1B);
  static const error = Color(0xFFB23A3A);
  static const info = Color(0xFF3F6F9E);

  static const foodRed = Color(0xFFC94E4E);
  static const foodOrange = Color(0xFFD68A3C);
  static const foodGreen = Color(0xFF5E9A65);
  static const foodPurple = Color(0xFF6C63A6);
  static const foodBrown = Color(0xFFA98B6A);

  static const muscle = Color(0xFF7F9F8A);
  static const posture = Color(0xFFC89B44);
  static const coat = Color(0xFFB0835C);
  static const vitality = Color(0xFF5E7898);
  static const aura = Color(0xFFD8B45A);

  // P1.13 — exercise equipment family colors. The base is the family identity
  // accent; soft is the chip surface. Neither is a food or avatar semantic.
  static const equipmentMachine = Color(0xFF3F5468);
  static const equipmentMachineSoft = Color(0xFFE4EAF0);
  static const equipmentFreeWeights = Color(0xFF5A4A72);
  static const equipmentFreeWeightsSoft = Color(0xFFECE7F2);
  static const equipmentWeightedCalisthenics = Color(0xFF6D5A2F);
  static const equipmentWeightedCalisthenicsSoft = Color(0xFFF0E8D8);
  static const equipmentBodyweightCalisthenics = Color(0xFF3E6358);
  static const equipmentBodyweightCalisthenicsSoft = Color(0xFFE1EBE5);
  static const equipmentBandsSuspension = Color(0xFF4F6C8A);
  static const equipmentBandsSuspensionSoft = Color(0xFFE3EAF1);
  static const equipmentCardioEquipment = Color(0xFF7A4F5D);
  static const equipmentCardioEquipmentSoft = Color(0xFFF3E5E8);
  static const equipmentConditioningFunctional = Color(0xFF6A5F2B);
  static const equipmentConditioningFunctionalSoft = Color(0xFFF0ECD8);

  // P1.13 — claim-level evidence-grade accents. Base is the glyph/stroke;
  // soft is the badge surface. Always paired with the grade code and label.
  static const evidenceE1 = Color(0xFF2F513F);
  static const evidenceE1Soft = Color(0xFFE4EDE6);
  static const evidenceE2 = Color(0xFF3C5962);
  static const evidenceE2Soft = Color(0xFFE2EBEE);
  static const evidenceE3 = Color(0xFF6F5C31);
  static const evidenceE3Soft = Color(0xFFF1EADB);
  static const evidenceE4 = Color(0xFF625F58);
  static const evidenceE4Soft = Color(0xFFECE9E2);
}

ThemeData buildZenTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: ZenColors.brand,
        brightness: Brightness.light,
      ).copyWith(
        primary: ZenColors.brand,
        onPrimary: Colors.white,
        primaryContainer: ZenColors.surfaceWarm,
        onPrimaryContainer: ZenColors.ink,
        secondary: ZenColors.gold,
        onSecondary: ZenColors.ink,
        surface: ZenColors.surface,
        onSurface: ZenColors.ink,
        onSurfaceVariant: ZenColors.muted,
        error: ZenColors.error,
        onError: Colors.white,
        outline: ZenColors.line,
        outlineVariant: ZenColors.line,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ZenColors.paper,
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: ZenColors.ink,
      displayColor: ZenColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ZenColors.paper,
      foregroundColor: ZenColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 20,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: ZenColors.surface,
      indicatorColor: ZenColors.surfaceWarm,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    pageTransitionsTheme: zenPageTransitionsTheme,
  );
}

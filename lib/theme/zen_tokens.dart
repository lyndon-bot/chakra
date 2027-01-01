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

  // Phase 7/8 facelift — tonal surfaces and a dark focus canvas for dedicated
  // workout mode. These do not replace the approved light Zen palette.
  static const surfaceSoft = Color(0xFFFCF9F2);
  static const surfaceRaised = Color(0xFFF2ECE0);
  static const focusCanvas = Color(0xFF13241D);
  static const focusSurface = Color(0xFF1D332A);
  static const focusLine = Color(0xFF355046);
  static const focusMuted = Color(0xFFA7BEB2);
  static const focusInk = Color(0xFFF4F0E5);
  static const focusAccent = Color(0xFFE3C98C);
  static const shadow = Color(0x140F1F18);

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
  final baseText = ThemeData.light().textTheme.apply(
    bodyColor: ZenColors.ink,
    displayColor: ZenColors.ink,
  );
  final textTheme = baseText.copyWith(
    displaySmall: baseText.displaySmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.08,
    ),
    headlineMedium: baseText.headlineMedium?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      height: 1.12,
    ),
    headlineSmall: baseText.headlineSmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.25,
      height: 1.15,
    ),
    titleLarge: baseText.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ZenColors.paper,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: ZenColors.paper,
      foregroundColor: ZenColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 20,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: ZenColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: ZenColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 74,
      backgroundColor: ZenColors.surface,
      indicatorColor: ZenColors.surfaceWarm,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return textTheme.labelSmall?.copyWith(
          color: selected ? ZenColors.brandDeep : ZenColors.muted,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          letterSpacing: 0.1,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? ZenColors.brandDeep : ZenColors.muted,
          size: 24,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: const BorderSide(color: ZenColors.line),
        foregroundColor: ZenColors.ink,
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ZenColors.surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.brand, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.error),
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: BorderSide(color: ZenColors.line)),
      backgroundColor: ZenColors.surface,
      selectedColor: ZenColors.surfaceWarm,
      side: const BorderSide(color: ZenColors.line),
      labelStyle: textTheme.labelMedium?.copyWith(
        color: ZenColors.ink,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? ZenColors.surfaceWarm
              : ZenColors.surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? ZenColors.brandDeep
              : ZenColors.muted;
        }),
        side: const WidgetStatePropertyAll(BorderSide(color: ZenColors.line)),
        textStyle: WidgetStatePropertyAll(
          textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ZenColors.brandDeep,
      unselectedLabelColor: ZenColors.muted,
      indicatorColor: ZenColors.brand,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: ZenColors.line,
      labelStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
      unselectedLabelStyle: textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: ZenColors.surface,
      modalBackgroundColor: ZenColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ZenColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ZenColors.ink,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ZenColors.brand,
      linearTrackColor: ZenColors.surfaceWarm,
    ),
    dividerTheme: const DividerThemeData(
      color: ZenColors.line,
      thickness: 0.8,
      space: 1,
    ),
    pageTransitionsTheme: zenPageTransitionsTheme,
  );
}

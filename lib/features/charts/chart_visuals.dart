/// Visual tokens and non-color cues for P2.7 charts.
///
/// All colors come from the accepted Zen design tokens. Every state also has
/// a distinct icon/pattern/text label so color is never the only channel.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_tokens.dart';
import 'chart_data.dart';

/// Visual treatment for one heatmap state (custom-painted pattern + icon).
final class HeatStateVisual {
  /// Creates a heatmap state visual.
  const HeatStateVisual({
    required this.icon,
    required this.ink,
    required this.iconColor,
    required this.fill,
    required this.border,
    required this.hatch,
    required this.dotted,
  });

  /// Distinct non-color state glyph.
  final IconData icon;

  /// Text/icon color with contrast against [fill].
  final Color ink;

  /// Glyph color.
  final Color iconColor;

  /// Cell fill token.
  final Color fill;

  /// Cell border token.
  final Color border;

  /// Whether to paint diagonal hatch lines (supporting state).
  final bool hatch;

  /// Whether to paint a dotted border (unknown state).
  final bool dotted;
}

/// Visual treatment for each heatmap group state.
HeatStateVisual heatStateVisual(MuscleHeatmapGroupState state) =>
    switch (state) {
      MuscleHeatmapGroupState.target => const HeatStateVisual(
        icon: Icons.check_circle,
        ink: Colors.white,
        iconColor: Colors.white,
        fill: ZenColors.brand,
        border: ZenColors.brandDeep,
        hatch: false,
        dotted: false,
      ),
      MuscleHeatmapGroupState.supporting => const HeatStateVisual(
        icon: Icons.change_history,
        ink: ZenColors.ink,
        iconColor: ZenColors.brandDeep,
        fill: ZenColors.surfaceWarm,
        border: ZenColors.brand,
        hatch: true,
        dotted: false,
      ),
      MuscleHeatmapGroupState.notLogged => const HeatStateVisual(
        icon: Icons.remove_circle_outline,
        ink: ZenColors.ink,
        iconColor: ZenColors.muted,
        fill: ZenColors.surface,
        border: ZenColors.line,
        hatch: false,
        dotted: false,
      ),
      MuscleHeatmapGroupState.unknown => const HeatStateVisual(
        icon: Icons.help_outline,
        ink: ZenColors.muted,
        iconColor: ZenColors.muted,
        fill: ZenColors.paper,
        border: ZenColors.muted,
        hatch: false,
        dotted: true,
      ),
    };

/// Visual treatment for one radar dimension.
final class RadarDimensionVisual {
  /// Creates a radar dimension visual.
  const RadarDimensionVisual({required this.color, required this.icon});

  /// DESIGN.md §4.4 dimension accent token.
  final Color color;

  /// Distinct shape cue paired with the dimension name.
  final IconData icon;
}

/// Visual treatment for the four canonical radar dimensions.
RadarDimensionVisual radarDimensionVisual(String key) => switch (key) {
  'muscle_definition' => const RadarDimensionVisual(
    color: ZenColors.muscle,
    icon: Icons.circle,
  ),
  'posture_lightness' => const RadarDimensionVisual(
    color: ZenColors.posture,
    icon: Icons.change_history,
  ),
  'coat_luster' => const RadarDimensionVisual(
    color: ZenColors.coat,
    icon: Icons.square_rounded,
  ),
  'mental_vitality' => const RadarDimensionVisual(
    color: ZenColors.vitality,
    icon: Icons.diamond,
  ),
  _ => const RadarDimensionVisual(
    color: ZenColors.brand,
    icon: Icons.help_outline,
  ),
};

/// Decorative icon for a canonical body-area section.
IconData bodyAreaIcon(String id) => switch (id) {
  'upper_body' => Icons.accessibility_new,
  'lower_body' => Icons.directions_walk,
  'core' => Icons.adjust,
  'full_body' => Icons.accessibility,
  _ => Icons.circle_outlined,
};

/// Direction arrow paired with the localized direction text.
IconData directionIcon(AnalyticsDirection direction) => switch (direction) {
  AnalyticsDirection.up => Icons.arrow_upward,
  AnalyticsDirection.down => Icons.arrow_downward,
  AnalyticsDirection.stable => Icons.trending_flat,
};

/// Coverage status glyph paired with the localized status/count text.
IconData coverageStatusIcon(AnalyticsCoverageStatus status) => switch (status) {
  AnalyticsCoverageStatus.complete => Icons.check_circle_outline,
  AnalyticsCoverageStatus.partial => Icons.timelapse,
  AnalyticsCoverageStatus.insufficient => Icons.info_outline,
  AnalyticsCoverageStatus.empty => Icons.remove_circle_outline,
  AnalyticsCoverageStatus.notApplicable => Icons.horizontal_rule,
};

/// Color for a coverage status glyph (always paired with text).
Color coverageStatusColor(AnalyticsCoverageStatus status) => switch (status) {
  AnalyticsCoverageStatus.complete => ZenColors.success,
  AnalyticsCoverageStatus.partial => ZenColors.warning,
  AnalyticsCoverageStatus.insufficient => ZenColors.muted,
  AnalyticsCoverageStatus.empty => ZenColors.muted,
  AnalyticsCoverageStatus.notApplicable => ZenColors.muted,
};

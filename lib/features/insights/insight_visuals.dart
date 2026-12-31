/// Visual tokens and non-color cues for P2.11 insight cards.
///
/// All colors come from the accepted Zen design tokens. Every state pairs its
/// color with an icon and visible text so color is never the only channel.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../theme/zen_tokens.dart';

/// Icon for one contributing action type.
IconData insightActionIcon(AnalyticsRefType type) => switch (type) {
  AnalyticsRefType.workoutSession => Icons.fitness_center,
  AnalyticsRefType.workoutSet => Icons.repeat,
  AnalyticsRefType.meal => Icons.restaurant,
  AnalyticsRefType.sleep => Icons.bedtime_outlined,
  AnalyticsRefType.water => Icons.water_drop_outlined,
  AnalyticsRefType.goal => Icons.flag_outlined,
  AnalyticsRefType.zenTransaction => Icons.toll_outlined,
  AnalyticsRefType.usageEvent => Icons.touch_app_outlined,
};

/// Direction arrow paired with localized direction text.
IconData insightDirectionIcon(AnalyticsDirection direction) =>
    switch (direction) {
      AnalyticsDirection.up => Icons.arrow_upward,
      AnalyticsDirection.down => Icons.arrow_downward,
      AnalyticsDirection.stable => Icons.trending_flat,
    };

/// Coverage status glyph paired with localized status/count text.
IconData insightCoverageIcon(AnalyticsCoverageStatus status) =>
    switch (status) {
      AnalyticsCoverageStatus.complete => Icons.check_circle_outline,
      AnalyticsCoverageStatus.partial => Icons.timelapse,
      AnalyticsCoverageStatus.insufficient => Icons.info_outline,
      AnalyticsCoverageStatus.empty => Icons.remove_circle_outline,
      AnalyticsCoverageStatus.notApplicable => Icons.horizontal_rule,
    };

/// Color for a coverage status glyph (always paired with text).
Color insightCoverageColor(AnalyticsCoverageStatus status) => switch (status) {
  AnalyticsCoverageStatus.complete => ZenColors.success,
  AnalyticsCoverageStatus.partial => ZenColors.warning,
  AnalyticsCoverageStatus.insufficient => ZenColors.muted,
  AnalyticsCoverageStatus.empty => ZenColors.muted,
  AnalyticsCoverageStatus.notApplicable => ZenColors.muted,
};

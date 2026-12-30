import 'package:flutter/material.dart';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../theme/zen_tokens.dart';

/// Display labels, design tokens, and non-color shape cues for the five
/// approved meal color tiers (SPEC §4 / DESIGN.md §4.3).
extension MealColorVisuals on MealColor {
  /// Human-readable label from DESIGN.md §4.3. Always shown with the shape.
  String get displayLabel => switch (this) {
    MealColor.red => 'Red foods',
    MealColor.orangeYellow => 'Orange / yellow foods',
    MealColor.green => 'Green foods',
    MealColor.bluePurple => 'Blue / purple foods',
    MealColor.whiteBrown => 'White / brown foods',
  };

  /// Reserved nutrition color token from `lib/theme/zen_tokens.dart`.
  Color get swatchColor => switch (this) {
    MealColor.red => ZenColors.foodRed,
    MealColor.orangeYellow => ZenColors.foodOrange,
    MealColor.green => ZenColors.foodGreen,
    MealColor.bluePurple => ZenColors.foodPurple,
    MealColor.whiteBrown => ZenColors.foodBrown,
  };

  /// Distinct shape/glyph so color is never the only signal.
  IconData get shapeIcon => switch (this) {
    MealColor.red => Icons.circle,
    MealColor.orangeYellow => Icons.square_rounded,
    MealColor.green => Icons.change_history,
    MealColor.bluePurple => Icons.diamond,
    MealColor.whiteBrown => Icons.hexagon_outlined,
  };
}

/// Display label for a meal processing level; `null` stays "Not set".
String processingLevelLabel(ProcessingLevel? level) => switch (level) {
  ProcessingLevel.whole => 'Whole',
  ProcessingLevel.minimallyProcessed => 'Minimally processed',
  ProcessingLevel.ultraProcessed => 'Ultra-processed',
  null => 'Not set',
};

/// Display label for a fiber/water ordinal rating; `null` stays "Not set".
String mealQualityRatingLabel(MealQualityRating? rating) => switch (rating) {
  MealQualityRating.low => 'Low',
  MealQualityRating.medium => 'Medium',
  MealQualityRating.high => 'High',
  null => 'Not set',
};

/// Display label for a protein-source ordinal rating; `null` stays "Not set".
String proteinSourceQualityLabel(ProteinSourceQuality? quality) =>
    switch (quality) {
      ProteinSourceQuality.low => 'Low',
      ProteinSourceQuality.mixed => 'Mixed',
      ProteinSourceQuality.high => 'High',
      null => 'Not set',
    };

/// Non-interactive color shape token. The adjacent text label always carries
/// the meaning; the shape provides a redundant non-hue cue.
class MealColorSwatch extends StatelessWidget {
  /// Creates a color swatch for [color].
  const MealColorSwatch({super.key, required this.color, this.size = 18});

  /// Approved meal color.
  final MealColor color;

  /// Swatch glyph size.
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size + 6,
        height: size + 6,
        decoration: BoxDecoration(
          color: ZenColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: ZenColors.line),
        ),
        alignment: Alignment.center,
        child: Icon(color.shapeIcon, size: size, color: color.swatchColor),
      ),
    );
  }
}

/// A small color + label pill used in meal cards and legends.
class MealColorTag extends StatelessWidget {
  /// Creates a color tag.
  const MealColorTag({super.key, required this.color});

  /// Approved meal color.
  final MealColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MealColorSwatch(color: color, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              color.displayLabel,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Flat paper card following the Zen visual system (1 dp line, 20 radius).
class NutritionCard extends StatelessWidget {
  /// Creates a card with optional padding/color.
  const NutritionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = ZenColors.surface,
  });

  /// Card content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Card fill.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Accessible section heading for the nutrition module.
class NutritionSectionTitle extends StatelessWidget {
  /// Creates a section title.
  const NutritionSectionTitle(this.title, {super.key});

  /// Visible heading text.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: ZenColors.brandDeep,
        ),
      ),
    );
  }
}

const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats a civil local date for display without locale/network packages.
String formatLocalDate(LocalDate date) =>
    '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';

/// Shifts a captured civil local date by a whole number of days.
///
/// Uses UTC civil-date arithmetic so local DST transitions cannot change the
/// calendar day. This is date navigation only; "today" still comes from the
/// injected D-07 [LocalDayService].
LocalDate shiftLocalDate(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

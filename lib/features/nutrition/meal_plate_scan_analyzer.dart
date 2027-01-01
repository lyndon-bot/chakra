/// Pure, deterministic plate-color analysis for meal photos (F-029).
///
/// This is deliberately **not** food recognition. It samples decoded RGBA
/// pixels, drops transparent/neutral/dark pixels, assigns the remaining pixels
/// to the five approved [MealColor] buckets, and suggests buckets whose share
/// of usable pixels reaches a documented threshold. The user confirms or
/// toggles the suggestion in the sheet; nothing here reads files, persists
/// photos, logs meals, or touches the network.
///
/// Thresholds (all documented so the result is predictable and testable):
/// * Pixels with alpha below [MealPlateColorAnalyzer.minimumAlpha] are ignored.
/// * Pixels darker than [MealPlateColorAnalyzer.shadowValueThreshold] are
///   ignored as shadow/black background.
/// * Pixels less saturated than
///   [MealPlateColorAnalyzer.neutralSaturationThreshold] are ignored as
///   neutral plate/background. This intentionally includes near-white and
///   grey pixels, so white/grey tableware is not reported as a food color.
/// * Hue bands (degrees, 0–360):
///   red `[300, 360) ∪ [0, 15)`, orange/yellow `[15, 75)`, green `[75, 165)`,
///   blue/purple `[165, 300)`.
///   Warm hues in `[15, 75)` with saturation ≥
///   [MealPlateColorAnalyzer.warmOrangeMinSaturation] **and** value ≥
///   [MealPlateColorAnalyzer.warmOrangeMinValue] are orange/yellow; the
///   remaining warm hues are brown/tan and map to white/brown.
/// * A color is suggested when its share of usable pixels is at least
///   [MealPlateColorAnalyzer.minimumColorShare] and there are at least
///   [MealPlateColorAnalyzer.minimumUsablePixels] usable pixels total.
/// * Large images are sampled on a deterministic stride grid of at most
///   [MealPlateColorAnalyzer.maxSampledPixels] pixels.
///
/// A white food on a white plate may therefore not be detected; that is an
/// honest limitation of this local color scan and is why the UI says to check
/// the suggestion before saving.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../../data/repositories/meal_repository.dart';

/// Immutable outcome of one local plate-color analysis.
final class MealPlateColorScanResult {
  /// Creates a scan result. [shares] contains all five approved colors.
  MealPlateColorScanResult({
    required Set<MealColor> suggestedColors,
    required Map<MealColor, double> shares,
    required this.sampledPixels,
    required this.usablePixels,
    required this.ignoredPixels,
  }) : suggestedColors = Set<MealColor>.unmodifiable(suggestedColors),
       shares = Map<MealColor, double>.unmodifiable(shares);

  /// Colors whose share of usable pixels reached the suggestion threshold.
  ///
  /// Always in [MealColor.values] order. Empty means the photo did not contain
  /// enough usable color evidence (for example a transparent, neutral, or tiny
  /// image); the user can still choose colors manually.
  final Set<MealColor> suggestedColors;

  /// Per-color share of [usablePixels] in the range 0–1. All five approved
  /// colors are present as keys.
  final Map<MealColor, double> shares;

  /// Number of pixels inspected after deterministic stride sampling.
  final int sampledPixels;

  /// Number of sampled pixels that were assigned to an approved color bucket.
  final int usablePixels;

  /// Number of sampled pixels ignored as transparent, shadow, or neutral.
  final int ignoredPixels;

  /// Whether at least one color reached the suggestion threshold.
  bool get hasSuggestion => suggestedColors.isNotEmpty;

  /// Share of sampled pixels that carried usable color evidence (0–1).
  ///
  /// This is a coverage diagnostic, not a food or health score.
  double get usableFraction =>
      sampledPixels == 0 ? 0 : usablePixels / sampledPixels;

  /// Share of usable pixels for [color]; zero when no pixel was usable.
  double shareOf(MealColor color) => shares[color] ?? 0;
}

/// Deterministic RGBA pixel-to-[MealColor] analyzer (F-029).
abstract final class MealPlateColorAnalyzer {
  const MealPlateColorAnalyzer._();

  /// Pixels with an alpha channel below this value are treated as transparent.
  static const int minimumAlpha = 128;

  /// Pixels with HSV value below this threshold are ignored as shadow/black.
  static const double shadowValueThreshold = 0.12;

  /// Pixels with HSV saturation below this threshold are ignored as neutral
  /// plate/background (including white and grey tableware).
  static const double neutralSaturationThreshold = 0.12;

  /// Minimum saturation for a warm hue to be orange/yellow rather than
  /// brown/tan (white/brown).
  static const double warmOrangeMinSaturation = 0.55;

  /// Minimum HSV value for a warm hue to be orange/yellow rather than
  /// brown/tan (white/brown).
  static const double warmOrangeMinValue = 0.55;

  /// Minimum share of usable pixels before a color is suggested.
  static const double minimumColorShare = 0.08;

  /// Minimum number of usable pixels before any color is suggested.
  static const int minimumUsablePixels = 16;

  /// Maximum number of pixels inspected; larger images use a stride grid.
  static const int maxSampledPixels = 4096;

  /// Analyzes straight (non-premultiplied) RGBA bytes in row-major order.
  ///
  /// [rgba] must contain exactly `width * height * 4` bytes. Throws a
  /// [FormatException] when the dimensions or buffer length are invalid, so
  /// callers can report an honest unreadable-image failure. A valid buffer
  /// with no usable color evidence returns a result with no suggestions.
  static MealPlateColorScanResult analyzeRgba(
    Uint8List rgba, {
    required int width,
    required int height,
  }) {
    if (width <= 0 || height <= 0) {
      throw const FormatException(
        'Meal photo analysis needs positive image dimensions.',
      );
    }
    final expectedBytes = width * height * 4;
    if (rgba.length != expectedBytes) {
      throw FormatException(
        'Meal photo analysis expected $expectedBytes RGBA bytes, '
        'received ${rgba.length}.',
      );
    }

    final totalPixels = width * height;
    final stride = totalPixels <= maxSampledPixels
        ? 1
        : math.sqrt(totalPixels / maxSampledPixels).ceil();
    final counts = List<int>.filled(MealColor.values.length, 0);
    var sampledPixels = 0;
    var usablePixels = 0;
    var ignoredPixels = 0;

    for (var y = 0; y < height; y += stride) {
      for (var x = 0; x < width; x += stride) {
        sampledPixels++;
        final offset = (y * width + x) * 4;
        if (rgba[offset + 3] < minimumAlpha) {
          ignoredPixels++;
          continue;
        }
        final color = _bucketFor(
          rgba[offset],
          rgba[offset + 1],
          rgba[offset + 2],
        );
        if (color == null) {
          ignoredPixels++;
          continue;
        }
        counts[color.index]++;
        usablePixels++;
      }
    }

    final shares = <MealColor, double>{};
    final suggested = <MealColor>{};
    for (final color in MealColor.values) {
      final share = usablePixels == 0
          ? 0.0
          : counts[color.index] / usablePixels;
      shares[color] = share;
      if (usablePixels >= minimumUsablePixels && share >= minimumColorShare) {
        suggested.add(color);
      }
    }

    return MealPlateColorScanResult(
      suggestedColors: suggested,
      shares: shares,
      sampledPixels: sampledPixels,
      usablePixels: usablePixels,
      ignoredPixels: ignoredPixels,
    );
  }

  /// Maps one opaque RGB pixel to an approved color, or `null` when ignored.
  static MealColor? _bucketFor(int r, int g, int b) {
    final maxChannel = math.max(r, math.max(g, b));
    final minChannel = math.min(r, math.min(g, b));
    final delta = maxChannel - minChannel;
    if (maxChannel == 0) return null;

    final value = maxChannel / 255;
    if (value < shadowValueThreshold) return null;

    final saturation = delta / maxChannel;
    if (saturation < neutralSaturationThreshold) return null;

    // delta is positive here because saturation passed its threshold.
    final double hue;
    if (maxChannel == r) {
      hue = 60 * ((g - b) / delta);
    } else if (maxChannel == g) {
      hue = 60 * ((b - r) / delta + 2);
    } else {
      hue = 60 * ((r - g) / delta + 4);
    }
    final normalizedHue = hue < 0 ? hue + 360 : hue;

    if (normalizedHue < 15 || normalizedHue >= 300) {
      return MealColor.red;
    }
    if (normalizedHue < 75) {
      final isBrightOrange =
          saturation >= warmOrangeMinSaturation && value >= warmOrangeMinValue;
      return isBrightOrange ? MealColor.orangeYellow : MealColor.whiteBrown;
    }
    if (normalizedHue < 165) return MealColor.green;
    return MealColor.bluePurple;
  }
}

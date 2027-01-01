import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../workout/muscle_group_visuals.dart';

/// Compile-time switch for the F-036 3D avatar and exercise-technique passes.
///
/// The accepted SVG/photo assets remain packaged as a baseline. Defaults to the
/// owner-approved 3D passes; build with
/// `--dart-define=ZEN_3D_VISUAL_PASSES=false` to compare the baseline assets.
/// The shared muscle-body map is intentionally not controlled by this switch:
/// the owner directed it to use the accepted 2D SVG diagram across the app.
const bool kUse3dVisualPasses = bool.fromEnvironment(
  'ZEN_3D_VISUAL_PASSES',
  defaultValue: true,
);

/// One breath cycle of the rendered idle flipbook.
const int kAvatarIdleFrameCount = 24;

/// Renderer-recommended flipbook cadence (~12 fps).
const Duration kAvatarIdleFrameDuration = Duration(milliseconds: 83);

/// Crossfade duration kept inside the facelift motion budget (160–320 ms).
const Duration kAvatarIdleCrossFadeDuration = Duration(milliseconds: 220);

/// Raster scene pass for [stage].
String avatarSceneAsset(int stage) => kUse3dVisualPasses
    ? 'assets/avatars/3d/stage_${stage}_scene.webp'
    : 'assets/avatars/stage_${stage}_scene.svg';

/// Raster figure pass for [stage] (used when the idle flipbook is off).
String avatarFigureAsset(int stage) => kUse3dVisualPasses
    ? 'assets/avatars/3d/stage_${stage}_figure.webp'
    : 'assets/avatars/stage_${stage}_figure.svg';

/// Raster foreground pass for [stage].
String avatarFrontAsset(int stage) => kUse3dVisualPasses
    ? 'assets/avatars/3d/stage_${stage}_front.webp'
    : 'assets/avatars/stage_${stage}_front.svg';

/// One idle frame for [stage]; frame indices wrap across
/// [kAvatarIdleFrameCount].
String avatarIdleFrameAsset(int stage, int frame) {
  final wrapped = frame % kAvatarIdleFrameCount;
  return 'assets/avatars/idle/stage_$stage/f${wrapped.toString().padLeft(4, '0')}.webp';
}

/// Legible 2D body base for [view].
///
/// Owner direction (2027-01-01): the shared body map uses the accepted 2D SVG
/// diagram across workout, coverage, search, and exercise-detail surfaces.
/// The 3D body-atlas masters remain archived under `art/renders/atlas/` but
/// are not packaged or selected by the application.
String bodyBaseDisplayAsset(MuscleBodyView view) => muscleBodyBaseAsset(view);

/// Legible staged front body base.
String bodyFrontDisplayAsset() => bodyBaseDisplayAsset(MuscleBodyView.front);

/// Legible staged back body base.
String bodyBackDisplayAsset() => bodyBaseDisplayAsset(MuscleBodyView.back);

/// Legible 2D group layer for [groupId].
String bodyLayerDisplayAssetForId(String groupId) =>
    'assets/taxonomy/layer_$groupId.svg';

/// Legible staged group layer for [visual].
String bodyLayerDisplayAsset(MuscleGroupVisual visual) =>
    bodyLayerDisplayAssetForId(visual.id);

/// Map a bundled review/gate diagram path to the staged 3D render when enabled.
String exerciseDiagramDisplayAsset(String sourceAsset) {
  const prefix = 'assets/exercises/repdb/';
  if (kUse3dVisualPasses && sourceAsset.startsWith(prefix)) {
    return 'assets/exercises/repdb_3d/${sourceAsset.substring(prefix.length)}';
  }
  return sourceAsset;
}

/// A local SVG or raster asset selected by its extension.
///
/// The staged toggle changes paths, not call sites; this widget keeps the
/// existing SVG and new raster branches in one type so tests can count the
/// visual layers regardless of the chosen asset set.
class VisualAsset extends StatelessWidget {
  /// Creates the asset widget.
  const VisualAsset(
    this.asset, {
    super.key,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
    this.excludeFromSemantics = true,
    this.semanticLabel,
    this.filterQuality = FilterQuality.medium,
  });

  /// Asset path (SVG or raster).
  final String asset;

  /// Box fit within the supplied constraints.
  final BoxFit fit;

  /// Optional width.
  final double? width;

  /// Optional height.
  final double? height;

  /// Whether to exclude the image from semantics.
  final bool excludeFromSemantics;

  /// Optional accessible image label.
  final String? semanticLabel;

  /// Raster filter quality.
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    if (asset.endsWith('.svg')) {
      return SvgPicture.asset(
        asset,
        fit: fit,
        width: width,
        height: height,
        excludeFromSemantics: excludeFromSemantics,
        semanticsLabel: semanticLabel,
      );
    }
    return Image.asset(
      asset,
      fit: fit,
      width: width,
      height: height,
      excludeFromSemantics: excludeFromSemantics,
      semanticLabel: semanticLabel,
      filterQuality: filterQuality,
      gaplessPlayback: true,
    );
  }
}

/// Full stage card art: raster passes when enabled, otherwise the accepted SVG.
class AvatarStageArt extends StatelessWidget {
  /// Creates full stage art for [stageNumber].
  const AvatarStageArt({
    super.key,
    required this.stageNumber,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
    this.excludeFromSemantics = true,
    this.semanticLabel,
  });

  /// Stage number 1–5.
  final int stageNumber;

  /// Box fit for the art.
  final BoxFit fit;

  /// Optional width.
  final double? width;

  /// Optional height.
  final double? height;

  /// Whether to exclude semantics when no [semanticLabel] is given.
  final bool excludeFromSemantics;

  /// Optional accessible image label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget art;
    if (!kUse3dVisualPasses) {
      art = VisualAsset(
        'assets/avatars/stage_$stageNumber.svg',
        fit: fit,
        width: width,
        height: height,
        excludeFromSemantics: excludeFromSemantics,
        semanticLabel: semanticLabel,
      );
    } else {
      final stack = Stack(
        fit: StackFit.expand,
        children: [
          VisualAsset(avatarSceneAsset(stageNumber), fit: fit),
          VisualAsset(avatarFigureAsset(stageNumber), fit: fit),
          VisualAsset(avatarFrontAsset(stageNumber), fit: fit),
        ],
      );
      art = (width == null && height == null)
          ? stack
          : SizedBox(width: width, height: height, child: stack);
    }
    if (semanticLabel != null) {
      return Semantics(
        image: true,
        label: semanticLabel,
        child: ExcludeSemantics(child: art),
      );
    }
    return excludeFromSemantics ? ExcludeSemantics(child: art) : art;
  }
}

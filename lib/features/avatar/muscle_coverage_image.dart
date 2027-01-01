import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../workout/muscle_group_visuals.dart';

/// Front/back body image that highlights the covered canonical muscle groups.
///
/// Coverage comes only from the existing avatar read model. The image is
/// built from the approved vendored body SVGs and group layers; it never
/// invents anatomy or recalculates coverage. [selectedGroupId] adds a stronger
/// highlight for the group tapped in the accompanying interactive grid.
class MuscleCoverageBodyMap extends StatelessWidget {
  /// Creates the coverage body image.
  const MuscleCoverageBodyMap({
    super.key,
    required this.coverage,
    this.selectedGroupId,
    this.maxHeight = 190,
    this.animate = true,
  });

  /// Canonical group id → coverage 0–1 from the avatar read model.
  final Map<String, double> coverage;

  /// Currently selected group, if any.
  final String? selectedGroupId;

  /// Maximum height of either body view.
  final double maxHeight;

  /// Whether to use the entrance reveal (disabled for image capture).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final coveredIds = {
      for (final entry in coverage.entries)
        if (entry.value >= 0.5) entry.key,
    };
    final selected = selectedGroupId;
    return Semantics(
      container: true,
      label: 'Interactive muscle-group coverage image',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: _CoverageBodyView(
                view: MuscleBodyView.front,
                label: 'Front',
                coverage: coverage,
                coveredIds: coveredIds,
                selectedGroupId: selected,
                maxHeight: maxHeight,
                animate: animate,
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: _CoverageBodyView(
                view: MuscleBodyView.back,
                label: 'Back',
                coverage: coverage,
                coveredIds: coveredIds,
                selectedGroupId: selected,
                maxHeight: maxHeight,
                animate: animate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverageBodyView extends StatelessWidget {
  const _CoverageBodyView({
    required this.view,
    required this.label,
    required this.coverage,
    required this.coveredIds,
    required this.selectedGroupId,
    required this.maxHeight,
    required this.animate,
  });

  final MuscleBodyView view;
  final String label;
  final Map<String, double> coverage;
  final Set<String> coveredIds;
  final String? selectedGroupId;
  final double maxHeight;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final layers = <({MuscleGroupVisual visual, Color color, double alpha})>[];
    for (final groupId in coveredIds) {
      final visual = muscleGroupVisual(groupId);
      if (visual == null || !visual.hasBodyLayer || visual.view != view) {
        continue;
      }
      final value = (coverage[groupId] ?? 0).clamp(0.0, 1.0).toDouble();
      layers.add((
        visual: visual,
        color: ZenColors.muscle,
        alpha: 0.35 + 0.45 * value,
      ));
    }
    final selected = selectedGroupId;
    if (selected != null) {
      final visual = muscleGroupVisual(selected);
      if (visual != null && visual.hasBodyLayer && visual.view == view) {
        layers.add((visual: visual, color: ZenColors.brand, alpha: 0.78));
      }
    }
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: AspectRatio(
            aspectRatio: muscleBodyAspectRatio(view),
            child: Stack(
              fit: StackFit.expand,
              children: [
                SvgPicture.asset(
                  muscleBodyBaseAsset(view),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                for (final layer in layers)
                  Positioned.fill(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 260),
                      opacity: layer.alpha,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          layer.color,
                          BlendMode.srcIn,
                        ),
                        child: SvgPicture.asset(
                          layer.visual.layerAsset,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: ZenColors.muted),
        ),
      ],
    );
    if (!animate) return content;
    return ZenReveal(
      beginOffset: Offset.zero,
      beginScale: 0.96,
      child: content,
    );
  }
}

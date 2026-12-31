import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/avatar/avatar_types.dart';
import '../../theme/zen_tokens.dart';
import 'avatar_stage_info.dart';

/// Layered Zen Monkey avatar rendered from the derived D-06 read model.
///
/// The approved stage SVG (`assets/avatars/stage_1.svg`–`stage_5.svg`) is the
/// base layer. The five visual dimensions are separable, token-colored,
/// decorative overlay layers whose levels are supplied by the domain (widgets
/// never compute levels or formulas). Unknown dimensions have no current layer
/// unless the domain supplied a retained last-confirmed level; the avatar art
/// itself never contains a score, stage number, or diagnostic text.
///
/// The widget is decorative and exposes one accessible label; stage name and
/// status text live in [MonkeyAvatarModuleView] outside the art.
class MonkeyAvatarView extends StatelessWidget {
  /// Creates the avatar view.
  const MonkeyAvatarView({super.key, required this.state, this.size = 260});

  /// Derived read model, or `null` before the first computation. A null model
  /// shows the neutral Stage 1 base with "not enough data" semantics.
  final AvatarDerivedState? state;

  /// Width of the avatar card; height follows the approved 600×760 asset.
  final double size;

  @override
  Widget build(BuildContext context) {
    final stageNumber = state?.displayStageNumber ?? 1;
    final stage = avatarStageInfoFor(stageNumber);
    final confirmed = state?.hasConfirmedStage ?? false;
    final levels = state?.visualLevels ?? const AvatarVisualLevels();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final label = confirmed
        ? 'Zen Monkey avatar, ${stage.name}'
        : 'Zen Monkey avatar, neutral Still Seed base, not enough data yet';
    final aspect = 760 / 600;

    final art = SizedBox(
      width: size,
      height: size * aspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: SvgPicture.asset(
                stage.asset,
                key: ValueKey('avatar-stage-${stage.number}'),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
            if (levels.zenAura != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('avatar-layer-aura'),
                    painter: _AuraLayerPainter(levels.zenAura!),
                  ),
                ),
              ),
            if (levels.muscleDefinition != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('avatar-layer-muscle'),
                    painter: _MuscleLayerPainter(levels.muscleDefinition!),
                  ),
                ),
              ),
            if (levels.postureLightness != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('avatar-layer-posture'),
                    painter: _PostureLayerPainter(levels.postureLightness!),
                  ),
                ),
              ),
            if (levels.coatLuster != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('avatar-layer-coat'),
                    painter: _CoatLayerPainter(levels.coatLuster!),
                  ),
                ),
              ),
            if (levels.mentalVitality != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('avatar-layer-mental'),
                    painter: _MentalLayerPainter(levels.mentalVitality!),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(child: art),
    );
  }
}

/// Shared painter scaling from the approved 600×760 SVG viewBox.
abstract class _ScaledLayerPainter extends CustomPainter {
  const _ScaledLayerPainter(this.level);

  /// Visual layer level 1–5 supplied by the domain.
  final int level;

  void paintScaled(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 600, size.height / 760);
    paintScaled(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScaledLayerPainter oldDelegate) =>
      oldDelegate.runtimeType != runtimeType || oldDelegate.level != level;
}

class _AuraLayerPainter extends _ScaledLayerPainter {
  const _AuraLayerPainter(super.level);

  @override
  void paintScaled(Canvas canvas) {
    final baseOpacity = 0.04 + level * 0.018;
    for (var ring = 0; ring < level; ring++) {
      final radius = 152.0 + ring * 15;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ZenColors.aura.withValues(
          alpha: (baseOpacity * (1 - ring * 0.12)).clamp(0.03, 0.16),
        );
      canvas.drawCircle(const Offset(300, 306), radius, paint);
    }
  }
}

class _MuscleLayerPainter extends _ScaledLayerPainter {
  const _MuscleLayerPainter(super.level);

  @override
  void paintScaled(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 + level * 0.25
      ..strokeCap = StrokeCap.round
      ..color = ZenColors.muscle.withValues(alpha: 0.08 + level * 0.035);
    final left = Path()
      ..moveTo(238, 408)
      ..quadraticBezierTo(258, 420, 280, 410)
      ..moveTo(226, 440)
      ..quadraticBezierTo(212, 466, 224, 492)
      ..moveTo(262, 578)
      ..quadraticBezierTo(250, 610, 262, 648);
    final right = Path()
      ..moveTo(362, 408)
      ..quadraticBezierTo(342, 420, 320, 410)
      ..moveTo(374, 440)
      ..quadraticBezierTo(388, 466, 376, 492)
      ..moveTo(338, 578)
      ..quadraticBezierTo(350, 610, 338, 648);
    canvas.drawPath(left, paint);
    canvas.drawPath(right, paint);
  }
}

class _PostureLayerPainter extends _ScaledLayerPainter {
  const _PostureLayerPainter(super.level);

  @override
  void paintScaled(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = ZenColors.posture.withValues(alpha: 0.05 + level * 0.018);
    canvas.drawLine(const Offset(300, 208), const Offset(300, 652), paint);
    canvas.drawLine(const Offset(254, 420), const Offset(346, 420), paint);
    canvas.drawLine(const Offset(264, 620), const Offset(336, 620), paint);
  }
}

class _CoatLayerPainter extends _ScaledLayerPainter {
  const _CoatLayerPainter(super.level);

  @override
  void paintScaled(Canvas canvas) {
    final center = const Offset(300, 330);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          ZenColors.coat.withValues(alpha: 0.05 + level * 0.018),
          ZenColors.coat.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 150));
    canvas.drawCircle(center, 150, glow);
    final sheen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = ZenColors.coat.withValues(alpha: 0.06 + level * 0.02);
    canvas.drawArc(
      Rect.fromCenter(center: center, width: 190, height: 220),
      -0.85,
      0.95,
      false,
      sheen,
    );
    canvas.drawArc(
      Rect.fromCenter(center: center, width: 190, height: 220),
      1.05,
      0.8,
      false,
      sheen,
    );
  }
}

class _MentalLayerPainter extends _ScaledLayerPainter {
  const _MentalLayerPainter(super.level);

  @override
  void paintScaled(Canvas canvas) {
    const center = Offset(300, 298);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          ZenColors.vitality.withValues(alpha: 0.05 + level * 0.016),
          ZenColors.vitality.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 118));
    canvas.drawCircle(center, 118, glow);
  }
}

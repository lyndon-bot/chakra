import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/avatar/avatar_types.dart';
import '../../domain/avatar/monkey_appearance.dart';
import '../../theme/zen_tokens.dart';
import 'avatar_accessory_assets.dart';
import 'avatar_stage_info.dart';
import '../visuals/visual_pass_assets.dart';

/// Layered Zen Monkey avatar rendered from the derived D-06 read model.
///
/// The accepted stage SVG stack remains the fallback. For F-036 the
/// scene/figure/front layers use 3D raster passes selected by
/// `kUse3dVisualPasses`; the five visual dimensions are separable, token-colored,
/// decorative overlay layers whose levels are supplied by the domain (widgets
/// never compute levels or formulas). Unknown dimensions have no current layer
/// unless the domain supplied a retained last-confirmed level; the avatar art
/// itself never contains a score, stage number, or diagnostic text.
///
/// The widget is decorative and exposes one accessible label; stage name and
/// status text live in [MonkeyAvatarModuleView] outside the art.
class MonkeyAvatarView extends StatelessWidget {
  /// Creates the avatar view.
  const MonkeyAvatarView({
    super.key,
    required this.state,
    this.size = 260,
    this.appearanceSeed = 0,
    this.activity = MonkeyActivitySnapshot.empty,
  });

  /// Derived read model, or `null` before the first computation. A null model
  /// shows the neutral Stage 1 base with "not enough data" semantics.
  final AvatarDerivedState? state;

  /// Width of the avatar card; height follows the approved 600×760 asset.
  final double size;

  /// Stable per-profile seed for the data-driven appearance.
  final int appearanceSeed;

  /// Local activity counts used only for visual appearance.
  final MonkeyActivitySnapshot activity;

  @override
  Widget build(BuildContext context) {
    final stageNumber = state?.displayStageNumber ?? 1;
    final stage = avatarStageInfoFor(stageNumber);
    final confirmed = state?.hasConfirmedStage ?? false;
    final levels = state?.visualLevels ?? const AvatarVisualLevels();
    final appearance = MonkeyAppearance.derive(
      seed: appearanceSeed,
      levels: levels,
      stageNumber: stageNumber,
      activity: activity,
    );
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final label = confirmed
        ? 'Zen Monkey avatar, ${stage.name}'
        : 'Zen Monkey avatar, neutral Still Seed base, not enough data yet';
    final aspect = 760 / 600;

    final stageLayer = Stack(
      fit: StackFit.expand,
      children: [
        VisualAsset(avatarSceneAsset(stage.number), fit: BoxFit.contain),
        Positioned.fill(
          child: _MonkeyFigure(
            appearance: appearance,
            stageNumber: stage.number,
          ),
        ),
        VisualAsset(avatarFrontAsset(stage.number), fit: BoxFit.contain),
      ],
    );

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
                  : const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey('avatar-stage-${stage.number}'),
                child: stageLayer,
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

/// Seeded figure layer: approved split figure, hue shift, proportions, outfit.
///
/// For F-036 the figure layer is the 24-frame idle flipbook; reduced motion
/// holds f0000 statically. Hue, clothing, and seeded
/// proportion transforms wrap the figure and are unchanged.
class _MonkeyFigure extends StatefulWidget {
  const _MonkeyFigure({required this.appearance, required this.stageNumber});

  final MonkeyAppearance appearance;
  final int stageNumber;

  @override
  State<_MonkeyFigure> createState() => _MonkeyFigureState();
}

class _MonkeyFigureState extends State<_MonkeyFigure> {
  Timer? _idleTimer;
  int _idleFrame = 0;
  bool _idleRunning = false;
  bool _reduceMotion = false;
  bool _tickerEnabled = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncIdleTimer();
  }

  @override
  void didUpdateWidget(covariant _MonkeyFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stageNumber != widget.stageNumber) {
      _idleFrame = 0;
    }
    _syncIdleTimer();
  }

  void _syncIdleTimer() {
    final shouldRun = kUse3dVisualPasses && !_reduceMotion && _tickerEnabled;
    if (shouldRun == _idleRunning) return;
    _idleRunning = shouldRun;
    _idleTimer?.cancel();
    _idleTimer = null;
    if (!shouldRun) {
      _idleFrame = 0;
      return;
    }
    _idleTimer = Timer.periodic(kAvatarIdleFrameDuration, (_) {
      if (!mounted) return;
      setState(() {
        _idleFrame = (_idleFrame + 1) % kAvatarIdleFrameCount;
      });
    });
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appearance = widget.appearance;
    final motion = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 650);
    final Widget figure;
    if (kUse3dVisualPasses) {
      final frame = _reduceMotion ? 0 : _idleFrame;
      figure = AnimatedSwitcher(
        duration: _reduceMotion ? Duration.zero : kAvatarIdleCrossFadeDuration,
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [
            for (final child in previousChildren) Positioned.fill(child: child),
            if (currentChild != null) Positioned.fill(child: currentChild),
          ],
        ),
        child: KeyedSubtree(
          key: ValueKey('avatar-idle-${widget.stageNumber}-$frame'),
          child: VisualAsset(
            avatarIdleFrameAsset(widget.stageNumber, frame),
            fit: BoxFit.contain,
          ),
        ),
      );
    } else {
      figure = VisualAsset(
        avatarFigureAsset(widget.stageNumber),
        fit: BoxFit.contain,
      );
    }
    final clothing = appearance.clothing;
    final content = Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: appearance.hueRotationDegrees),
          duration: motion,
          curve: Curves.easeOutCubic,
          builder: (context, hue, child) => ColorFiltered(
            colorFilter: ColorFilter.matrix(_hueRotationMatrix(hue)),
            child: child,
          ),
          child: figure,
        ),
        if (clothing.isNotEmpty)
          Positioned.fill(
            child: kUse3dVisualPasses
                ? AnimatedSwitcher(
                    duration: _reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final child in previousChildren)
                          Positioned.fill(child: child),
                        if (currentChild != null)
                          Positioned.fill(child: currentChild),
                      ],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.97,
                          end: 1,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(
                        'avatar-clothing-${clothing.map((item) => item.id).join('-')}',
                      ),
                      child: _MonkeyAccessoryLayers(items: clothing),
                    ),
                  )
                : CustomPaint(
                    key: ValueKey(
                      'avatar-clothing-${clothing.map((item) => item.id).join('-')}',
                    ),
                    painter: _MonkeyClothingPainter(clothing),
                  ),
          ),
      ],
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 1.0, end: appearance.widthScale),
      duration: motion,
      curve: Curves.easeOutCubic,
      builder: (context, width, child) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.9, end: appearance.heightScale),
        duration: motion,
        curve: Curves.easeOutCubic,
        builder: (context, height, child) => Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(width, height, 1),
          child: child,
        ),
        child: child,
      ),
      child: content,
    );
  }
}

List<double> _hueRotationMatrix(double degrees) {
  final radians = degrees * math.pi / 180;
  final cos = math.cos(radians);
  final sin = math.sin(radians);
  return [
    0.213 + cos * 0.787 - sin * 0.213,
    0.715 - cos * 0.715 - sin * 0.715,
    0.072 - cos * 0.072 + sin * 0.928,
    0,
    0,
    0.213 - cos * 0.213 + sin * 0.143,
    0.715 + cos * 0.285 + sin * 0.140,
    0.072 - cos * 0.072 - sin * 0.283,
    0,
    0,
    0.213 - cos * 0.213 - sin * 0.787,
    0.715 - cos * 0.715 + sin * 0.715,
    0.072 + cos * 0.928 + sin * 0.072,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}

/// 3D-rendered accessory layers, tinted per seeded item color.
///
/// The render masters are neutral grayscale with alpha; modulating by the
/// seeded color keeps the 3D shading while letting each profile own its outfit
/// palette. Layers load only when the item is worn and fade in on first decode.
class _MonkeyAccessoryLayers extends StatelessWidget {
  const _MonkeyAccessoryLayers({required this.items});

  final List<MonkeyClothingItem> items;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final item in items) ...[
              _MonkeyAccessoryImage(
                key: ValueKey('avatar-accessory-${item.id}-base'),
                asset: avatarAccessoryBaseAsset(item.kind),
                color: _accessoryItemColor(item),
              ),
              if (avatarAccessoryAccentAsset(item.kind) case final accent?)
                _MonkeyAccessoryImage(
                  key: ValueKey('avatar-accessory-${item.id}-accent'),
                  asset: accent,
                  color: _accessoryItemColor(item, accent: true),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonkeyAccessoryImage extends StatelessWidget {
  const _MonkeyAccessoryImage({
    super.key,
    required this.asset,
    required this.color,
  });

  final String asset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.modulate),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || reduceMotion) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: child,
          );
        },
      ),
    );
  }
}

Color _accessoryItemColor(MonkeyClothingItem item, {bool accent = false}) {
  return HSLColor.fromAHSL(
    1,
    accent ? item.accentHue : item.hue,
    item.saturation,
    item.lightness,
  ).toColor();
}

class _MonkeyClothingPainter extends CustomPainter {
  const _MonkeyClothingPainter(this.items);

  final List<MonkeyClothingItem> items;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 600, size.height / 760);
    for (final item in items) {
      final stroke = Paint()
        ..color = _itemColor(item)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      switch (item.kind) {
        case MonkeyClothingKind.headband:
          stroke
            ..strokeWidth = 14
            ..color = _itemColor(item, alpha: 0.94);
          final path = Path()
            ..moveTo(250, 247)
            ..quadraticBezierTo(300, 224, 350, 247);
          canvas.drawPath(path, stroke);
          canvas.drawCircle(
            const Offset(350, 247),
            9,
            Paint()..color = _itemColor(item, alpha: 0.94),
          );
        case MonkeyClothingKind.glasses:
          stroke.strokeWidth = 5;
          final lens = Paint()..color = _itemColor(item, alpha: 0.18);
          for (final center in const [Offset(263, 309), Offset(337, 309)]) {
            canvas.drawCircle(center, 24, lens);
            canvas.drawCircle(center, 24, stroke);
          }
          canvas.drawLine(
            const Offset(287, 307),
            const Offset(313, 307),
            stroke,
          );
        case MonkeyClothingKind.blossomCrown:
          for (final center in const [
            Offset(252, 229),
            Offset(300, 205),
            Offset(348, 229),
          ]) {
            _petalFlower(canvas, center, item);
          }
        case MonkeyClothingKind.scarf:
          stroke
            ..strokeWidth = 24
            ..color = _itemColor(item, alpha: 0.92);
          final wrap = Path()
            ..moveTo(248, 391)
            ..quadraticBezierTo(300, 421, 352, 391);
          canvas.drawPath(wrap, stroke);
          final tail = Path()
            ..moveTo(340, 402)
            ..quadraticBezierTo(360, 438, 338, 470);
          stroke.strokeWidth = 16;
          canvas.drawPath(tail, stroke);
        case MonkeyClothingKind.beads:
          final bead = Paint()..color = _itemColor(item, alpha: 0.95);
          final accent = Paint()
            ..color = _itemColor(item, alpha: 0.95, accent: true);
          for (var i = 0; i <= 8; i++) {
            final t = i / 8;
            final x = 250 + t * 100;
            final y = 402 + math.sin(t * math.pi) * 34;
            canvas.drawCircle(Offset(x, y), 6.5, bead);
            if (i % 2 == 0) canvas.drawCircle(Offset(x, y), 2.2, accent);
          }
        case MonkeyClothingKind.sash:
          stroke
            ..strokeWidth = 15
            ..color = _itemColor(item, alpha: 0.72);
          final sash = Path()
            ..moveTo(365, 413)
            ..quadraticBezierTo(315, 478, 237, 570);
          canvas.drawPath(sash, stroke);
        case MonkeyClothingKind.wristbands:
          final band = Paint()..color = _itemColor(item, alpha: 0.92);
          canvas.save();
          canvas.translate(204, 570);
          canvas.rotate(-0.35);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-17, -6, 34, 12),
              const Radius.circular(5),
            ),
            band,
          );
          canvas.restore();
          canvas.save();
          canvas.translate(396, 570);
          canvas.rotate(0.35);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-17, -6, 34, 12),
              const Radius.circular(5),
            ),
            band,
          );
          canvas.restore();
      }
    }
    canvas.restore();
  }

  Color _itemColor(
    MonkeyClothingItem item, {
    double alpha = 1,
    bool accent = false,
  }) {
    return HSLColor.fromAHSL(
      alpha,
      accent ? item.accentHue : item.hue,
      item.saturation,
      item.lightness,
    ).toColor();
  }

  void _petalFlower(Canvas canvas, Offset center, MonkeyClothingItem item) {
    final petal = Paint()..color = _itemColor(item, alpha: 0.9);
    final core = Paint()..color = _itemColor(item, accent: true);
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawOval(const Rect.fromLTWH(-3.2, -15, 6.4, 12), petal);
      canvas.restore();
    }
    canvas.drawCircle(center, 4.2, core);
  }

  @override
  bool shouldRepaint(covariant _MonkeyClothingPainter oldDelegate) {
    return oldDelegate.items != items;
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

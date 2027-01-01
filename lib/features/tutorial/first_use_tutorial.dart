import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../animations/zen_animation_package.dart';
import '../animations/zen_frame_animation.dart';
import 'first_use_tutorial_steps.dart';
import '../../theme/zen_buttons.dart';

export 'first_use_tutorial_steps.dart';

/// First-use guided tutorial (F-033).
///
/// A self-contained four-page walkthrough designed to sit above the app shell
/// as a full-screen modal route. It has no persistence, schema, network, or
/// permission side effects; the host owns show-once and replay integration.
///
/// [onDone] runs when the final "Begin" button is pressed. [onSkip] runs for
/// Skip, the top swipe-down gesture, or system back. The widget never pops a
/// route itself, so it can also be embedded directly when the host wants to
/// own the dismissal transition.
class FirstUseTutorial extends StatefulWidget {
  /// Creates the first-use tutorial.
  const FirstUseTutorial({
    super.key,
    required this.onDone,
    required this.onSkip,
    this.steps = firstUseTutorialSteps,
    this.initialStep = 0,
  }) : assert(steps.length > 0),
       assert(initialStep >= 0),
       assert(initialStep < steps.length);

  /// Called once when the final "Begin" button completes the walkthrough.
  final VoidCallback onDone;

  /// Called once when the walkthrough is dismissed without completing.
  final VoidCallback onSkip;

  /// Pages shown by the walkthrough; defaults to [firstUseTutorialSteps].
  final List<FirstUseTutorialStep> steps;

  /// Zero-based page shown first.
  final int initialStep;

  @override
  State<FirstUseTutorial> createState() => _FirstUseTutorialState();
}

class _FirstUseTutorialState extends State<FirstUseTutorial> {
  late int _stepIndex;
  bool _finished = false;
  int? _pendingAnnouncement;

  @override
  void initState() {
    super.initState();
    _stepIndex = widget.initialStep;
    _scheduleAnnouncement(_stepIndex);
  }

  int get _lastIndex => widget.steps.length - 1;

  void _scheduleAnnouncement(int index) {
    // Coalesce rapid taps so only the final visible step is announced once.
    _pendingAnnouncement = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingAnnouncement != index) return;
      _pendingAnnouncement = null;
      final step = widget.steps[index];
      final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
      final message =
          'Step ${index + 1} of ${widget.steps.length}. '
          '${step.module}: ${step.title}';
      unawaited(
        SemanticsService.sendAnnouncement(View.of(context), message, direction),
      );
    });
  }

  void _skip() {
    if (_finished) return;
    _finished = true;
    widget.onSkip();
  }

  void _complete() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  void _next() {
    if (_finished) return;
    if (_stepIndex >= _lastIndex) {
      _complete();
      return;
    }
    setState(() => _stepIndex += 1);
    _scheduleAnnouncement(_stepIndex);
  }

  void _back() {
    if (_finished || _stepIndex == 0) return;
    setState(() => _stepIndex -= 1);
    _scheduleAnnouncement(_stepIndex);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final step = widget.steps[_stepIndex];
    final page = KeyedSubtree(
      key: ValueKey<int>(_stepIndex),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: _TutorialStepContent(step: step),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        key: const Key('first-use-tutorial'),
        backgroundColor: ZenColors.paper,
        body: SafeArea(
          child: Column(
            children: [
              _TutorialTopBar(
                stepIndex: _stepIndex,
                stepCount: widget.steps.length,
                reduceMotion: reduceMotion,
                onSkip: _skip,
                onSwipeDown: _skip,
              ),
              Expanded(
                child: reduceMotion
                    ? page
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.025),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: page,
                      ),
              ),
              _TutorialFooter(
                stepIndex: _stepIndex,
                stepCount: widget.steps.length,
                onBack: _stepIndex == 0 ? null : _back,
                onPrimary: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top grab handle, progress text, Skip, and the segmented progress bar.
///
/// A downward swipe from the top grab region dismisses without completing, the
/// same as Skip and system back. Buttons still win over the drag recognizer for
/// normal taps.
class _TutorialTopBar extends StatefulWidget {
  const _TutorialTopBar({
    required this.stepIndex,
    required this.stepCount,
    required this.reduceMotion,
    required this.onSkip,
    required this.onSwipeDown,
  });

  final int stepIndex;
  final int stepCount;
  final bool reduceMotion;
  final VoidCallback onSkip;
  final VoidCallback onSwipeDown;

  @override
  State<_TutorialTopBar> createState() => _TutorialTopBarState();
}

class _TutorialTopBarState extends State<_TutorialTopBar> {
  double _dragDown = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDown += details.delta.dy;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final shouldDismiss = _dragDown > 64 || velocity > 500;
    _dragDown = 0;
    if (shouldDismiss) widget.onSwipeDown();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _dragDown = 0,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      child: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            key: const Key('first-use-tutorial-drag-handle'),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: ZenColors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (widget.stepIndex == 0) ...[
            const SizedBox(height: 2),
            Semantics(
              container: true,
              label: 'Swipe down to close',
              child: ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: ZenColors.focusCanvas,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ZenColors.shadow,
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Transform.rotate(
                    angle: math.pi / 2,
                    child: const ZenFrameAnimation(
                      key: Key('first-use-tutorial-coach-swipe'),
                      package: zenGestureSwipeAnimation,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 4,
              children: [
                Semantics(
                  container: true,
                  label: 'Step ${widget.stepIndex + 1} of ${widget.stepCount}',
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        '${widget.stepIndex + 1} of ${widget.stepCount}',
                        key: const Key('first-use-tutorial-progress'),
                        style: textTheme.labelLarge?.copyWith(
                          color: ZenColors.muted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),
                ZenTextButton(
                  key: const Key('first-use-tutorial-skip'),
                  onPressed: widget.onSkip,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    foregroundColor: ZenColors.muted,
                  ),
                  child: const Text('Skip'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < widget.stepCount; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i == widget.stepCount - 1 ? 0 : 6,
                        ),
                        child: AnimatedContainer(
                          duration: widget.reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= widget.stepIndex
                                ? ZenColors.brand
                                : ZenColors.surfaceWarm,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TutorialStepContent extends StatelessWidget {
  const _TutorialStepContent({required this.step});

  final FirstUseTutorialStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: _TutorialVisualFrame(step: step)),
        const SizedBox(height: 22),
        Text(
          step.module.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: ZenColors.brandDeep,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          key: const Key('first-use-tutorial-title'),
          header: true,
          child: Text(
            step.title,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.12,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          step.body,
          style: textTheme.bodyLarge?.copyWith(
            color: ZenColors.muted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        ZenCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          color: ZenColors.surfaceSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final highlight in step.highlights)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ExcludeSemantics(
                        child: Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: ZenColors.brand,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          highlight,
                          style: textTheme.bodyMedium?.copyWith(
                            color: ZenColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TutorialVisualFrame extends StatelessWidget {
  const _TutorialVisualFrame({required this.step});

  final FirstUseTutorialStep step;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 164),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: step.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: step.accent.withValues(alpha: 0.18)),
      ),
      child: Center(child: _visualFor(context)),
    );
  }

  Widget _visualFor(BuildContext context) {
    switch (step.visual) {
      case FirstUseTutorialVisual.home:
        return _HomeVisual(accent: step.accent);
      case FirstUseTutorialVisual.training:
        return _TrainingVisual(accent: step.accent);
      case FirstUseTutorialVisual.plate:
        return const _PlateVisual();
      case FirstUseTutorialVisual.wellbeing:
        return const _WellbeingVisual();
    }
  }
}

class _HomeVisual extends StatelessWidget {
  const _HomeVisual({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.75),
          ),
          child: Icon(Icons.wb_sunny_outlined, size: 44, color: accent),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DecorativeBar(width: 22, color: ZenColors.gold),
            const SizedBox(width: 8),
            _DecorativeBar(width: 62, color: ZenColors.brand),
            const SizedBox(width: 8),
            _DecorativeBar(width: 32, color: ZenColors.line),
          ],
        ),
      ],
    );
  }
}

class _TrainingVisual extends StatelessWidget {
  const _TrainingVisual({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 100,
          height: 100,
          child: Stack(
            alignment: Alignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 6,
                  ),
                ),
                child: const SizedBox.expand(),
              ),
              const Icon(
                Icons.timer_outlined,
                size: 42,
                color: ZenColors.brandDeep,
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: const ZenFrameAnimation(
                  key: Key('first-use-tutorial-coach-tap'),
                  package: zenGestureTapAnimation,
                  size: 42,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center_rounded, size: 20, color: accent),
            const SizedBox(width: 8),
            _DecorativeBar(width: 44, color: accent),
          ],
        ),
      ],
    );
  }
}

class _PlateVisual extends StatelessWidget {
  const _PlateVisual();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: const [
        _PlateColorDot(color: ZenColors.foodRed, label: 'Red'),
        _PlateColorDot(color: ZenColors.foodOrange, label: 'Orange'),
        _PlateColorDot(color: ZenColors.foodGreen, label: 'Green'),
        _PlateColorDot(color: ZenColors.foodPurple, label: 'Purple'),
        _PlateColorDot(color: ZenColors.foodBrown, label: 'Brown'),
      ],
    );
  }
}

class _PlateColorDot extends StatelessWidget {
  const _PlateColorDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: ZenColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: ZenColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _WellbeingVisual extends StatelessWidget {
  const _WellbeingVisual();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconOrb(icon: Icons.bedtime_outlined),
        SizedBox(width: 18),
        _IconOrb(icon: Icons.water_drop_outlined),
      ],
    );
  }
}

class _IconOrb extends StatelessWidget {
  const _IconOrb({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.75),
      ),
      child: Icon(icon, size: 34, color: ZenColors.info),
    );
  }
}

class _DecorativeBar extends StatelessWidget {
  const _DecorativeBar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _TutorialFooter extends StatelessWidget {
  const _TutorialFooter({
    required this.stepIndex,
    required this.stepCount,
    required this.onBack,
    required this.onPrimary,
  });

  final int stepIndex;
  final int stepCount;
  final VoidCallback? onBack;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final isLast = stepIndex == stepCount - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: 12,
        overflowSpacing: 8,
        children: [
          ZenOutlinedButton(
            key: const Key('first-use-tutorial-back'),
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(76, 52),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text('Back'),
          ),
          ZenFilledButton(
            key: Key(
              isLast ? 'first-use-tutorial-begin' : 'first-use-tutorial-next',
            ),
            onPressed: onPrimary,
            style: FilledButton.styleFrom(
              minimumSize: const Size(104, 52),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(isLast ? 'Begin' : 'Next'),
          ),
        ],
      ),
    );
  }
}

/// Builds the full-screen modal route used to show the tutorial above the app
/// shell.
///
/// The route pops itself before invoking [onDone] or [onSkip], so callers can
/// navigate or persist their show-once state in the callbacks. System back and
/// the top swipe-down gesture route through [onSkip].
Route<void> firstUseTutorialRoute({
  required VoidCallback onDone,
  required VoidCallback onSkip,
}) {
  return MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (routeContext) {
      return FirstUseTutorial(
        onDone: () {
          Navigator.of(routeContext).pop();
          onDone();
        },
        onSkip: () {
          Navigator.of(routeContext).pop();
          onSkip();
        },
      );
    },
  );
}

/// Shows the F-033 tutorial as a full-screen modal route above the shell.
///
/// Returns when the route has been dismissed. [onDone] or [onSkip] is invoked
/// exactly once for Skip, Begin, system back, or the top swipe-down gesture.
Future<void> showFirstUseTutorial(
  BuildContext context, {
  required VoidCallback onDone,
  required VoidCallback onSkip,
}) {
  return Navigator.of(
    context,
  ).push<void>(firstUseTutorialRoute(onDone: onDone, onSkip: onSkip));
}

/// Root-level finite feedback overlay for F-021 logged confirmations and
/// authoritative Zen Coin reward reveals.
///
/// The overlay listens to the shared [FeedbackService] event stream and the
/// economy service's append-only reward stream. It never computes reward
/// amounts or balances: the "+N Zen Coins" amount comes from the ledger entry
/// and the balance count-up runs from the ledger's previous balance to its
/// `balanceAfter`. Notices are driven by one finite animation controller, so
/// there is no periodic timer and `pumpAndSettle` completes. Reduced-motion
/// users see the same static card without scale/slide motion.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/economy/zen_economy_service.dart';
import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_animation_package.dart';
import '../animations/zen_frame_animation.dart';
import 'feedback_service.dart';

enum _NoticeKind { logged, reward }

final class _OverlayNotice {
  const _OverlayNotice.logged() : kind = _NoticeKind.logged, append = null;

  const _OverlayNotice.reward(this.append) : kind = _NoticeKind.reward;

  final _NoticeKind kind;
  final ZenRewardAppend? append;

  Duration get duration => switch (kind) {
    _NoticeKind.logged => const Duration(milliseconds: 900),
    _NoticeKind.reward => const Duration(milliseconds: 1700),
  };
}

/// Displays transient logged/points notices above the application routes.
class ActivityFeedbackOverlay extends StatefulWidget {
  /// Creates the overlay around [child] (normally the app Navigator).
  const ActivityFeedbackOverlay({
    super.key,
    required this.feedback,
    required this.rewardAppends,
    required this.child,
  });

  /// Shared feedback service.
  final FeedbackService feedback;

  /// Newly appended explicit-action rewards from the economy service.
  final Stream<ZenRewardAppend> rewardAppends;

  /// App content underneath the transient notice.
  final Widget child;

  @override
  State<ActivityFeedbackOverlay> createState() =>
      _ActivityFeedbackOverlayState();
}

class _ActivityFeedbackOverlayState extends State<ActivityFeedbackOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  StreamSubscription<FeedbackEvent>? _feedbackSubscription;
  StreamSubscription<ZenRewardAppend>? _rewardSubscription;
  final List<_OverlayNotice> _queue = [];
  _OverlayNotice? _current;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener(_onAnimationStatus);
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant ActivityFeedbackOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedback != widget.feedback ||
        oldWidget.rewardAppends != widget.rewardAppends) {
      unawaited(_feedbackSubscription?.cancel());
      unawaited(_rewardSubscription?.cancel());
      _feedbackSubscription = null;
      _rewardSubscription = null;
      _subscribe();
    }
  }

  @override
  void dispose() {
    unawaited(_feedbackSubscription?.cancel());
    unawaited(_rewardSubscription?.cancel());
    _controller
      ..removeStatusListener(_onAnimationStatus)
      ..dispose();
    super.dispose();
  }

  void _subscribe() {
    _feedbackSubscription = widget.feedback.events.listen(_onFeedbackEvent);
    _rewardSubscription = widget.rewardAppends.listen(_onRewardAppend);
  }

  void _onFeedbackEvent(FeedbackEvent event) {
    if (!mounted) return;
    switch (event) {
      case FeedbackEvent.logged:
        _onLogged();
    }
  }

  void _onLogged() {
    final current = _current;
    if (current == null) {
      _start(const _OverlayNotice.logged());
      return;
    }
    // Each accepted save gets its own visual confirmation, even when an
    // earlier card is still on screen (for example rapid water cups). A
    // queued plain check is upgraded in place when its reward arrives.
    _queue.add(const _OverlayNotice.logged());
  }

  void _onRewardAppend(ZenRewardAppend append) {
    if (!mounted) return;
    final notice = _OverlayNotice.reward(append);
    final current = _current;
    if (current == null) {
      _start(notice);
      return;
    }
    final currentEntryId = current.append?.entry.id;
    if (currentEntryId == append.entry.id) return;
    if (_queue.any((item) => item.append?.entry.id == append.entry.id)) {
      return;
    }
    // The save's logged confirmation is emitted immediately before its
    // reward. If an earlier card is still showing, that confirmation is the
    // newest queued logged item; upgrade it in place. Only when the logged
    // card itself is current does the reward replace it.
    final queuedLogged = _queue.lastIndexWhere(
      (item) => item.kind == _NoticeKind.logged,
    );
    if (queuedLogged != -1) {
      _queue[queuedLogged] = notice;
      return;
    }
    if (current.kind == _NoticeKind.logged) {
      _start(notice);
      return;
    }
    _queue.add(notice);
  }

  void _start(_OverlayNotice notice) {
    if (notice.kind == _NoticeKind.reward) {
      ZenSoundScope.play(context, ZenSoundEvent.chakraReward);
    }
    setState(() => _current = notice);
    _controller.duration = notice.duration;
    _controller.forward(from: 0);
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (_queue.isNotEmpty) {
      _start(_queue.removeAt(0));
      return;
    }
    setState(() => _current = null);
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (current != null)
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 12,
            child: IgnorePointer(
              child: _NoticeCard(
                key: const Key('activity-feedback-card'),
                notice: current,
                animation: _controller,
              ),
            ),
          ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({super.key, required this.notice, required this.animation});

  final _OverlayNotice notice;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final append = notice.append;
    final label = switch (notice.kind) {
      _NoticeKind.logged => 'Logged',
      _NoticeKind.reward =>
        'Logged. +${append!.amount} Zen Coins. '
            'Balance ${append.balanceAfter}.',
    };
    final card = Semantics(
      container: true,
      liveRegion: true,
      label: label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: ZenColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZenColors.line),
            boxShadow: const [
              BoxShadow(
                color: ZenColors.shadow,
                blurRadius: 22,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: switch (notice.kind) {
            _NoticeKind.logged => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _NoticeLeadingVisual(notice: notice),
                const SizedBox(width: 10),
                Text(
                  'Logged',
                  key: const Key('activity-feedback-logged'),
                  style: textTheme.titleSmall?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            _NoticeKind.reward => Row(
              children: [
                _NoticeLeadingVisual(notice: notice),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+${append!.amount} Zen Coins',
                        key: const Key('activity-feedback-reward-amount'),
                        style: textTheme.titleMedium?.copyWith(
                          color: ZenColors.brandDeep,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Balance ',
                            style: textTheme.bodySmall?.copyWith(
                              color: ZenColors.muted,
                            ),
                          ),
                          _BalanceCountUp(
                            append: append,
                            reduceMotion: reduceMotion,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          },
        ),
      ),
    );
    if (reduceMotion) return card;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = animation.value.clamp(0.0, 1.0);
        final fadeIn = (value / 0.14).clamp(0.0, 1.0);
        final fadeOut = ((1 - value) / 0.18).clamp(0.0, 1.0);
        final opacity = fadeIn < fadeOut ? fadeIn : fadeOut.toDouble();
        final enter = Curves.easeOutCubic.transform(
          (value / 0.16).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -8 * (1 - enter)),
            child: Transform.scale(scale: 0.96 + 0.04 * enter, child: child),
          ),
        );
      },
      child: card,
    );
  }
}

/// T5 leading visual: a one-shot add burst behind the existing static check
/// (logged) or behind the chakra bead ignition (reward). The burst hides under
/// reduced motion; the check remains, and the bead holds its final static frame.
class _NoticeLeadingVisual extends StatelessWidget {
  const _NoticeLeadingVisual({required this.notice});

  final _OverlayNotice notice;

  @override
  Widget build(BuildContext context) {
    final append = notice.append;
    return SizedBox(
      key: const Key('activity-feedback-leading'),
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ZenFrameAnimation(
            key: ValueKey<Object>(notice),
            package: zenDataAddBurstAnimation,
            size: 48,
          ),
          if (notice.kind == _NoticeKind.logged)
            const Icon(
              Icons.check_circle_rounded,
              size: 22,
              color: ZenColors.success,
            )
          else
            ZenFrameAnimation(
              key: ValueKey<String>('chakra-ignite-${append!.entry.id}'),
              package: zenChakraIgniteAnimation,
              size: 38,
            ),
        ],
      ),
    );
  }
}

class _BalanceCountUp extends StatelessWidget {
  const _BalanceCountUp({required this.append, required this.reduceMotion});

  final ZenRewardAppend append;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: ZenColors.ink,
      fontWeight: FontWeight.w700,
    );
    if (reduceMotion) {
      return Text(
        '${append.balanceAfter}',
        key: const Key('activity-feedback-balance'),
        style: style,
      );
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(append.entry.id),
      tween: Tween<double>(
        begin: append.balanceBefore.toDouble(),
        end: append.balanceAfter.toDouble(),
      ),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final isFinal = (value - append.balanceAfter).abs() < 0.000001;
        return Text(
          isFinal ? '${append.balanceAfter}' : '${value.round()}',
          key: const Key('activity-feedback-balance'),
          style: style,
        );
      },
    );
  }
}

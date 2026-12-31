/// Animated local encouragement card for the Home dashboard.
///
/// Reads only the existing local analytics engine and never awards rewards or
/// sends data anywhere. Messages are selected from the pure
/// [EncouragementService] and can be cycled by the user.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../data/repositories/local_day.dart';
import '../../domain/encouragement/encouragement.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';

/// Home encouragement card.
class EncouragementCard extends StatefulWidget {
  /// Creates the card.
  const EncouragementCard({
    super.key,
    required this.engine,
    required this.localDayService,
    this.refreshToken = 0,
  });

  /// Local analytics engine.
  final AnalyticsEngine engine;

  /// Shared local-day service.
  final LocalDayService localDayService;

  /// Increment to reload local metrics after a source invalidation.
  final int refreshToken;

  @override
  State<EncouragementCard> createState() => _EncouragementCardState();
}

class _EncouragementCardState extends State<EncouragementCard> {
  var _messages = EncouragementService.messagesFor(EncouragementContext.empty);
  var _index = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant EncouragementCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final today = widget.localDayService.localDateAt(
        widget.localDayService.nowUtc(),
      );
      final results = await Future.wait<AnalyticsInsight>([
        widget.engine.queryMetric(
          metricId: 'M-WRK-01',
          grain: AnalyticsGrain.rolling7,
          today: today,
        ),
        widget.engine.queryMetric(
          metricId: 'M-WRK-02',
          grain: AnalyticsGrain.rolling7,
          today: today,
        ),
        widget.engine.queryMetric(
          metricId: 'M-ECO-02',
          grain: AnalyticsGrain.week,
          today: today,
        ),
        widget.engine.queryMetric(
          metricId: 'M-WRK-03',
          grain: AnalyticsGrain.rolling7,
          today: today,
        ),
      ]);
      if (!mounted) return;
      int? intValue(AnalyticsInsight insight) {
        final value = insight.value;
        return value is num ? value.toInt() : null;
      }

      setState(() {
        _messages = EncouragementService.messagesFor(
          EncouragementContext(
            strengthSessions: intValue(results[0]),
            cardioMinutes: intValue(results[1]),
            workoutStreakDays: intValue(results[2]),
            muscleGroups: intValue(results[3]),
          ),
        );
        _index = 0;
        _loading = false;
      });
    } catch (_) {
      // Keep the generic local encouragement messages on any read failure.
      _loading = false;
    }
  }

  void _next() {
    if (_messages.length < 2) return;
    setState(() => _index = (_index + 1) % _messages.length);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = _messages[_index % _messages.length];
    return ZenCard(
      key: const ValueKey('home.encouragement.card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: ZenColors.gold.withValues(alpha: 0.16),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _iconFor(message.icon),
                  size: 19,
                  color: ZenColors.brandDeep,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'A little encouragement',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('home.encouragement.next'),
                tooltip: 'Another reminder',
                onPressed: _next,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0.02),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey('${_index}_${message.title}'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.brandDeep,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.ink,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Local encouragement from your own recent logs.',
            style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

IconData _iconFor(EncouragementIcon icon) {
  return switch (icon) {
    EncouragementIcon.breath => Icons.air_rounded,
    EncouragementIcon.strength => Icons.fitness_center_rounded,
    EncouragementIcon.movement => Icons.directions_run_rounded,
    EncouragementIcon.consistency => Icons.local_fire_department_outlined,
    EncouragementIcon.balance => Icons.spa_outlined,
    EncouragementIcon.spark => Icons.auto_awesome_outlined,
  };
}

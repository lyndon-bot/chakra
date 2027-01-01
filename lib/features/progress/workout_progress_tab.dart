/// Workout progress tab: local totals and weekly trends.
///
/// Reads persisted sessions and their completed sets through the injected
/// workout-session repository. It performs no writes, no network calls, and
/// never invents duration for sessions that lack a recorded value.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../analytics/training_load_caution.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../domain/workout/workout_progress.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_card_shimmer.dart';
import '../../theme/zen_widgets.dart';
import 'training_load_caution_card.dart';
import '../../theme/zen_buttons.dart';

/// Embeddable Workouts progress tab.
class WorkoutProgressTab extends StatefulWidget {
  /// Creates the workout progress tab.
  const WorkoutProgressTab({
    super.key,
    required this.sessionRepository,
    required this.localDayService,
    this.analyticsEngine,
  });

  /// Workout-session repository (sessions + completed sets).
  final WorkoutSessionRepository sessionRepository;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Optional local analytics engine used by the F-028 training-load check.
  ///
  /// Production ProgressPage passes the shared engine; isolated chart tests
  /// may omit it, in which case the check card is not rendered.
  final AnalyticsEngine? analyticsEngine;

  @override
  State<WorkoutProgressTab> createState() => _WorkoutProgressTabState();
}

class _WorkoutProgressTabState extends State<WorkoutProgressTab>
    with WidgetsBindingObserver {
  static const int _maxWeeks = 26;

  StreamSubscription<List<WorkoutSession>>? _subscription;
  StreamSubscription<AnalyticsSourceInvalidation>? _cautionSubscription;
  Timer? _cautionTimer;
  TrainingLoadCautionResult? _caution;
  LocalDate? _cautionToday;
  LocalDate? _dismissedWeekStart;
  int _cautionGeneration = 0;
  late LocalDate _today;
  List<WorkoutSessionDetail> _details = const [];
  int _weeks = 12;
  WorkoutProgressMetric _metric = WorkoutProgressMetric.sessions;
  bool _loading = true;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _subscribe();
    _setupCaution();
  }

  @override
  void didUpdateWidget(covariant WorkoutProgressTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionRepository != widget.sessionRepository ||
        oldWidget.localDayService != widget.localDayService) {
      _subscribe();
    }
    if (oldWidget.analyticsEngine != widget.analyticsEngine ||
        oldWidget.localDayService != widget.localDayService) {
      _setupCaution();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cautionGeneration++;
    _cautionTimer?.cancel();
    unawaited(_cautionSubscription?.cancel());
    _generation++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshCautionLocalDay();
    }
  }

  void _setupCaution() {
    _cautionGeneration++;
    unawaited(_cautionSubscription?.cancel());
    _cautionSubscription = null;
    _cautionTimer?.cancel();
    _cautionTimer = null;
    final engine = widget.analyticsEngine;
    if (engine == null) {
      _caution = null;
      _cautionToday = null;
      return;
    }
    _cautionSubscription = engine.source.invalidations.listen((event) {
      if (event.table == AnalyticsInvalidationTable.workoutSession ||
          event.table == AnalyticsInvalidationTable.workoutSet) {
        unawaited(_loadCaution());
      }
    }, onError: (Object _) {});
    _cautionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _refreshCautionLocalDay();
    });
    unawaited(_loadCaution());
  }

  void _refreshCautionLocalDay() {
    if (widget.analyticsEngine == null) return;
    final today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    if (_cautionToday == today) return;
    _cautionToday = today;
    if (today != _today) {
      _subscribe();
    }
    unawaited(_loadCaution());
  }

  Future<void> _loadCaution() async {
    final engine = widget.analyticsEngine;
    if (engine == null) return;
    final generation = ++_cautionGeneration;
    final today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _cautionToday = today;
    try {
      final result = await TrainingLoadCautionSelector(
        engine: engine,
      ).evaluate(today: today);
      if (!mounted || generation != _cautionGeneration) return;
      setState(() {
        _caution = result;
      });
    } catch (_) {
      if (!mounted || generation != _cautionGeneration) return;
      setState(() {
        _caution = TrainingLoadCautionResult.insufficientFor(today);
      });
    }
  }

  void _dismissCaution() {
    final result = _caution;
    if (result == null) return;
    setState(() {
      _dismissedWeekStart = result.weekStart;
    });
  }

  void _subscribe() {
    _generation++;
    unawaited(_subscription?.cancel());
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    final todayUtc = DateTime.utc(_today.year, _today.month, _today.day);
    final currentWeekStart = todayUtc.subtract(
      Duration(days: todayUtc.weekday - DateTime.monday),
    );
    final firstWeekStart = currentWeekStart.subtract(
      Duration(days: (_maxWeeks - 1) * 7),
    );
    final rangeStart = LocalDate(
      firstWeekStart.year,
      firstWeekStart.month,
      firstWeekStart.day,
    );
    setState(() {
      _loading = true;
      _error = null;
    });
    _subscription = widget.sessionRepository
        .watchSessions(
          dateRange: LocalDateRange(start: rangeStart, end: _today),
        )
        .listen(
          _loadDetails,
          onError: (Object error, StackTrace stackTrace) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = error;
            });
          },
        );
  }

  Future<void> _loadDetails(List<WorkoutSession> sessions) async {
    final generation = ++_generation;
    try {
      final details = <WorkoutSessionDetail>[];
      for (final session in sessions) {
        final detail = await widget.sessionRepository.readSession(session.id);
        if (detail != null) details.add(detail);
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _details = details;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _retry() {
    _subscribe();
  }

  WorkoutProgressSummary get _summary => WorkoutProgressSummary.fromDetails(
    details: _details,
    today: _today,
    weeksCount: _weeks,
  );

  @override
  Widget build(BuildContext context) {
    if (_loading && _details.isEmpty) {
      return const Center(
        child: ZenCardShimmer(label: 'Loading workout progress'),
      );
    }
    if (_error != null && _details.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          ZenInfoCard(
            icon: Icons.bar_chart_rounded,
            title: 'Workout progress is unavailable',
            message:
                'The local workout history could not be read. Nothing was '
                'changed; try again.',
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton.icon(
            key: const ValueKey('workout.progress.retry'),
            onPressed: _retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      );
    }
    final summary = _summary;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        ZenCard(
          key: const ValueKey('workout.progress.summary'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(child: ZenSectionTitle('Workout totals')),
                  PopupMenuButton<int>(
                    key: const ValueKey('workout.progress.range_menu'),
                    tooltip: 'Change range',
                    initialValue: _weeks,
                    onSelected: (weeks) => setState(() => _weeks = weeks),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 4, child: Text('Last 4 weeks')),
                      PopupMenuItem(value: 12, child: Text('Last 12 weeks')),
                      PopupMenuItem(value: 26, child: Text('Last 26 weeks')),
                    ],
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Monday–Sunday weeks ending ${_shortDate(_today)}. '
                'Showing the last $_weeks weeks.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _WorkoutStat(
                        width: tileWidth,
                        label: 'Sessions',
                        value: '${summary.sessions}',
                        numericValue: summary.sessions,
                        note: '${summary.activeDays} active days',
                      ),
                      _WorkoutStat(
                        width: tileWidth,
                        label: 'Duration',
                        value: summary.sessionsWithDuration == 0
                            ? '—'
                            : '${summary.minutes} min',
                        numericValue: summary.sessionsWithDuration == 0
                            ? null
                            : summary.minutes,
                        numberFormatter: (value) => '${value.round()} min',
                        note: summary.sessionsWithDuration == 0
                            ? 'Timer not recorded'
                            : '${summary.sessionsWithDuration} of '
                                  '${summary.sessions} sessions recorded',
                      ),
                      _WorkoutStat(
                        width: tileWidth,
                        label: 'Completed sets',
                        value: '${summary.completedSets}',
                        numericValue: summary.completedSets,
                        note: '${summary.exerciseCount} exercises',
                      ),
                      _WorkoutStat(
                        width: tileWidth,
                        label: 'External volume',
                        value: summary.volumeKg == 0
                            ? '—'
                            : '${_compactNumber(summary.volumeKg)} kg',
                        numericValue: summary.volumeKg == 0
                            ? null
                            : summary.volumeKg,
                        numberFormatter: (value) =>
                            '${_compactNumber(value.toDouble())} kg',
                        note: 'Completed weight × reps',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final kind in WorkoutKind.values)
                    if ((summary.sessionsByKind[kind] ?? 0) > 0)
                      _KindChip(
                        label:
                            '${_kindLabel(kind)} · ${summary.sessionsByKind[kind]}',
                      ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_caution != null &&
            widget.analyticsEngine != null &&
            _caution!.state != TrainingLoadCautionState.notTriggered &&
            _dismissedWeekStart != _caution!.weekStart) ...[
          TrainingLoadCautionCard(
            key: const ValueKey('workout.training_load.card'),
            result: _caution!,
            onDismiss: _dismissCaution,
          ),
          const SizedBox(height: 12),
        ],
        if (summary.sessions == 0)
          const ZenInfoCard(
            key: ValueKey('workout.progress.empty'),
            icon: Icons.insights_rounded,
            title: 'No workouts in this range yet',
            message:
                'Start a workout from Training or Home. Completed sessions '
                'appear here with weekly totals and trends.',
          )
        else
          ZenCard(
            key: const ValueKey('workout.progress.chart_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ZenSectionTitle('Weekly trend'),
                const SizedBox(height: 4),
                Text(
                  _metricDescription(_metric),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<WorkoutProgressMetric>(
                  key: const ValueKey('workout.progress.metric'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: WorkoutProgressMetric.sessions,
                      icon: Icon(Icons.event_repeat_rounded),
                      label: Text('Sessions'),
                    ),
                    ButtonSegment(
                      value: WorkoutProgressMetric.minutes,
                      icon: Icon(Icons.timer_outlined),
                      label: Text('Minutes'),
                    ),
                    ButtonSegment(
                      value: WorkoutProgressMetric.volumeKg,
                      icon: Icon(Icons.fitness_center_rounded),
                      label: Text('Volume'),
                    ),
                  ],
                  selected: {_metric},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    setState(() => _metric = selection.first);
                  },
                ),
                if (_metric == WorkoutProgressMetric.minutes &&
                    summary.sessionsWithDuration == 0) ...[
                  const SizedBox(height: 12),
                  ZenInfoCard(
                    icon: Icons.timer_off_outlined,
                    title: 'No recorded duration yet',
                    message:
                        'Sessions in this range have no app-recorded time. '
                        'Start a workout in Workout Mode to track duration; '
                        'older sessions can still be edited in history.',
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  height: 230,
                  child: AnimatedSwitcher(
                    duration:
                        (MediaQuery.maybeOf(context)?.disableAnimations ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey('$_metric-$_weeks-${summary.sessions}'),
                      child: ZenChartReveal(
                        child: ExcludeSemantics(
                          child: _WeeklyBars(summary: summary, metric: _metric),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _metricFootnote(_metric),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _metricDescription(WorkoutProgressMetric metric) => switch (metric) {
    WorkoutProgressMetric.sessions =>
      'Logged sessions in each Monday–Sunday week.',
    WorkoutProgressMetric.minutes =>
      'Recorded session minutes in each Monday–Sunday week.',
    WorkoutProgressMetric.volumeKg =>
      'Completed external and added-bodyweight volume in each week '
          '(weight × reps, converted to kg).',
    WorkoutProgressMetric.completedSets =>
      'Completed sets in each Monday–Sunday week.',
  };

  String _metricFootnote(WorkoutProgressMetric metric) => switch (metric) {
    WorkoutProgressMetric.sessions =>
      'Imported and manual sessions both count here; in-progress sessions '
          'only count completed sets.',
    WorkoutProgressMetric.minutes =>
      'Duration comes from the app timer for new sessions or the edited '
          'minutes field for older sessions.',
    WorkoutProgressMetric.volumeKg =>
      'Bodyweight, band, assisted, and unloaded sets are excluded from volume.',
    WorkoutProgressMetric.completedSets =>
      'Only sets marked complete are counted.',
  };

  String _kindLabel(WorkoutKind kind) => switch (kind) {
    WorkoutKind.strength => 'Strength',
    WorkoutKind.cardio => 'Cardio',
    WorkoutKind.mobility => 'Mobility',
    WorkoutKind.other => 'Other',
  };
}

class _WorkoutStat extends StatelessWidget {
  const _WorkoutStat({
    required this.width,
    required this.label,
    required this.value,
    required this.note,
    this.numericValue,
    this.numberFormatter,
  });

  final double width;
  final String label;
  final String value;
  final String note;
  final num? numericValue;
  final String Function(num value)? numberFormatter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: ZenColors.brandDeep,
    );
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ZenColors.surfaceWarm,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 6),
            if (numericValue != null && numberFormatter != null)
              ZenAnimatedNumber(
                value: numericValue!,
                formatter: numberFormatter!,
                style: style,
              )
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(value, key: ValueKey(value), style: style),
              ),
            const SizedBox(height: 2),
            Text(
              note,
              style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ZenColors.brandDeep,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.summary, required this.metric});

  final WorkoutProgressSummary summary;
  final WorkoutProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final values = [for (final week in summary.weeks) week.valueFor(metric)];
    final maxValue = values.fold<double>(
      0,
      (max, value) => math.max(max, value),
    );
    final maxY = maxValue <= 0 ? 1.0 : maxValue * 1.22;
    final interval = maxY / 4;
    final labelEvery = summary.weeksCount <= 4
        ? 1
        : summary.weeksCount <= 12
        ? 3
        : 6;
    final barColor = switch (metric) {
      WorkoutProgressMetric.sessions => ZenColors.brand,
      WorkoutProgressMetric.minutes => ZenColors.gold,
      WorkoutProgressMetric.volumeKg => ZenColors.clay,
      WorkoutProgressMetric.completedSets => ZenColors.info,
    };
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => ZenColors.ink,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final week = summary.weeks[group.x];
              return BarTooltipItem(
                '${_shortDate(week.start)} · '
                '${_formatMetricValue(metric, rod.toY)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: ZenColors.line, strokeWidth: 0.8),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: interval,
              getTitlesWidget: (value, meta) {
                if (value < 0 || value > maxY + 0.0001) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    _formatAxisValue(metric, value),
                    style: const TextStyle(
                      fontSize: 10,
                      color: ZenColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if ((value - index).abs() > 0.001 ||
                    index < 0 ||
                    index >= summary.weeks.length ||
                    index % labelEvery != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    _shortDate(summary.weeks[index].start),
                    style: const TextStyle(
                      fontSize: 10,
                      color: ZenColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var index = 0; index < summary.weeks.length; index++)
            BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: values[index],
                  width: summary.weeksCount <= 4 ? 24 : 12,
                  color: barColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: ZenColors.surfaceWarm,
                  ),
                ),
              ],
            ),
        ],
      ),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
    );
  }
}

String _formatAxisValue(WorkoutProgressMetric metric, double value) {
  if (metric == WorkoutProgressMetric.volumeKg) {
    return value >= 1000
        ? '${(value / 1000).toStringAsFixed(1)}k'
        : '${value.round()}';
  }
  if (metric == WorkoutProgressMetric.minutes) {
    return value >= 1000
        ? '${(value / 1000).toStringAsFixed(1)}k'
        : '${value.round()}';
  }
  return '${value.round()}';
}

String _formatMetricValue(WorkoutProgressMetric metric, double value) {
  return switch (metric) {
    WorkoutProgressMetric.sessions =>
      '${value.round()} session${value.round() == 1 ? '' : 's'}',
    WorkoutProgressMetric.minutes => '${value.round()} min',
    WorkoutProgressMetric.volumeKg => '${_compactNumber(value)} kg',
    WorkoutProgressMetric.completedSets => '${value.round()} sets',
  };
}

String _compactNumber(double value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
  return value.toStringAsFixed(value.roundToDouble() == value ? 0 : 1);
}

List<String> _monthsShort = const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _shortDate(LocalDate date) {
  final month = date.month >= 1 && date.month <= 12
      ? _monthsShort[date.month - 1]
      : '${date.month}';
  return '$month ${date.day}';
}

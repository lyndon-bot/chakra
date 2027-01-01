/// Body composition and cardio progress screen.
///
/// Shows locally stored weight, optional body-fat percentage, optional
/// self-rated muscle definition/density, derived lean mass, and deterministic
/// cardio points. The page never diagnoses or predicts; all values remain on
/// this device.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/weight_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../analytics/analytics.dart';
import '../../domain/cardio/cardio_points.dart';
import '../feedback/zen_activity_scope.dart';
import '../workout/widgets/manual_duration_stopwatch.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_card_shimmer.dart';
import '../../theme/zen_widgets.dart';
import 'muscle_progress_view.dart';
import 'workout_progress_tab.dart';
import '../../theme/zen_buttons.dart';

/// Body & Cardio progress page.
class ProgressPage extends StatelessWidget {
  /// Creates the progress page.
  const ProgressPage({
    super.key,
    required this.weightRepository,
    required this.sessionRepository,
    required this.localDayService,
    required this.preferredWeightUnit,
    this.initialTabIndex = 0,
    this.analyticsEngine,
  });

  /// Local weight/body-composition repository.
  final WeightRepository weightRepository;

  /// Workout session repository (cardio is a session kind).
  final WorkoutSessionRepository sessionRepository;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// User's preferred display unit.
  final WeightUnit preferredWeightUnit;

  /// Initial tab: 0 = Body, 1 = Cardio, 2 = Workouts, 3 = Muscle progress.
  final int initialTabIndex;

  /// Local analytics engine used by the Workouts training-load check and the
  /// Muscle progress tab. Optional for isolated Body/Cardio tests; production
  /// passes the real engine.
  final AnalyticsEngine? analyticsEngine;

  @override
  Widget build(BuildContext context) {
    final initial = initialTabIndex.clamp(0, 3);
    final engine = analyticsEngine;
    return DefaultTabController(
      length: 4,
      initialIndex: initial,
      child: Scaffold(
        key: const ValueKey('progress.page'),
        appBar: AppBar(
          title: const Text('Progress'),
          bottom: const TabBar(
            tabs: [
              Tab(
                key: ValueKey('progress.tab.body'),
                text: 'Body',
                icon: Icon(Icons.monitor_weight_outlined),
              ),
              Tab(
                key: ValueKey('progress.tab.cardio'),
                text: 'Cardio',
                icon: Icon(Icons.directions_run_outlined),
              ),
              Tab(
                key: ValueKey('progress.tab.workouts'),
                text: 'Workouts',
                icon: Icon(Icons.bar_chart_rounded),
              ),
              Tab(
                key: ValueKey('progress.tab.muscles'),
                text: 'Muscles',
                icon: Icon(Icons.accessibility_new_rounded),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _BodyTab(
              repository: weightRepository,
              localDay: localDayService,
              unit: preferredWeightUnit,
            ),
            _CardioTab(
              repository: sessionRepository,
              localDay: localDayService,
            ),
            WorkoutProgressTab(
              sessionRepository: sessionRepository,
              localDayService: localDayService,
              analyticsEngine: engine,
            ),
            engine == null
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: ZenInfoCard(
                        key: ValueKey('muscle-progress-unavailable'),
                        icon: Icons.accessibility_new_rounded,
                        title: 'Muscle progress is unavailable',
                        message:
                            'The local analytics engine is not attached to '
                            'this progress view.',
                      ),
                    ),
                  )
                : MuscleProgressView(engine: engine),
          ],
        ),
      ),
    );
  }
}

enum _BodyMetric { weight, bodyFat, muscleDensity }

class _BodyTab extends StatefulWidget {
  const _BodyTab({
    required this.repository,
    required this.localDay,
    required this.unit,
  });

  final WeightRepository repository;
  final LocalDayService localDay;
  final WeightUnit unit;

  @override
  State<_BodyTab> createState() => _BodyTabState();
}

class _BodyTabState extends State<_BodyTab> {
  late final Stream<List<WeightEntry>> _stream;
  _BodyMetric _metric = _BodyMetric.weight;

  @override
  void initState() {
    super.initState();
    _stream = widget.repository.watchEntries();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<WeightEntry>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Weight data is unavailable.'));
        }
        if (!snapshot.hasData) {
          return const Center(
            child: ZenCardShimmer(label: 'Loading weight progress'),
          );
        }
        final entries = snapshot.data!;
        final latest = entries.isEmpty ? null : entries.last;
        final textTheme = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            ZenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const ZenSectionTitle('Body composition'),
                            const SizedBox(height: 4),
                            Text(
                              'Local entries only. Body fat and muscle density '
                              'are self-entered; lean mass is derived.',
                              style: textTheme.bodySmall?.copyWith(
                                color: ZenColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ZenFilledButton.icon(
                        key: const ValueKey('body.log'),
                        onPressed: () => _openLog(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Log'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final tileWidth = (constraints.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('body.latest.weight'),
                            label: 'Latest weight',
                            value: latest == null
                                ? '—'
                                : '${_decimal(latest.weightIn(widget.unit), 1)} '
                                      '${widget.unit.name}',
                            numericValue: latest?.weightIn(widget.unit),
                            numberFormatter: (value) =>
                                '${_decimal(value.toDouble(), 1)} '
                                '${widget.unit.name}',
                            note: latest == null
                                ? 'No entry yet'
                                : _shortDate(latest.localDate),
                          ),
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('body.latest.body-fat'),
                            label: 'Body fat',
                            value: latest?.bodyFatPct == null
                                ? '—'
                                : '${_decimal(latest!.bodyFatPct!, 1)}%',
                            numericValue: latest?.bodyFatPct,
                            numberFormatter: (value) =>
                                '${_decimal(value.toDouble(), 1)}%',
                            note: 'Optional self-entry',
                          ),
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('body.latest.density'),
                            label: 'Muscle density',
                            value: latest?.muscleDensityRating == null
                                ? '—'
                                : '${latest!.muscleDensityRating}/5',
                            numericValue: latest?.muscleDensityRating,
                            numberFormatter: (value) => '${value.round()}/5',
                            note: 'Self-rating',
                          ),
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('body.latest.lean-mass'),
                            label: 'Lean mass (derived)',
                            value: latest?.leanMassIn(widget.unit) == null
                                ? '—'
                                : '${_decimal(latest!.leanMassIn(widget.unit)!, 1)} '
                                      '${widget.unit.name}',
                            numericValue: latest?.leanMassIn(widget.unit),
                            numberFormatter: (value) =>
                                '${_decimal(value.toDouble(), 1)} '
                                '${widget.unit.name}',
                            note: latest?.bodyFatPct == null
                                ? 'Needs body fat'
                                : 'From weight and body fat',
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ZenCard(
              key: const ValueKey('body.trend.card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const ZenSectionTitle('Trend'),
                      SegmentedButton<_BodyMetric>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: _BodyMetric.weight,
                            label: Text('Weight'),
                          ),
                          ButtonSegment(
                            value: _BodyMetric.bodyFat,
                            label: Text('Body fat'),
                          ),
                          ButtonSegment(
                            value: _BodyMetric.muscleDensity,
                            label: Text('Density'),
                          ),
                        ],
                        selected: {_metric},
                        onSelectionChanged: (selection) {
                          if (selection.isEmpty) return;
                          setState(() => _metric = selection.first);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _BodyTrendChart(
                      key: ValueKey(_metric),
                      entries: entries,
                      metric: _metric,
                      unit: widget.unit,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              const ZenInfoCard(
                icon: Icons.monitor_weight_outlined,
                title: 'Nothing logged yet',
                message:
                    'Log a weight to start a local trend. Body fat and muscle '
                    'density are optional.',
              )
            else
              ZenCard(
                key: const ValueKey('body.history.card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ZenSectionTitle('Recent entries'),
                    const SizedBox(height: 4),
                    for (final entry in entries.reversed) ...[
                      _WeightEntryRow(
                        key: ValueKey('body.entry.${entry.id}'),
                        entry: entry,
                        unit: widget.unit,
                        onDelete: () async {
                          await widget.repository.deleteWeight(entry.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Weight entry deleted.'),
                            ),
                          );
                        },
                      ),
                      if (entry != entries.first) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openLog(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _WeightLogSheet(
        repository: widget.repository,
        localDay: widget.localDay,
        unit: widget.unit,
      ),
    );
  }
}

class _WeightLogSheet extends StatefulWidget {
  const _WeightLogSheet({
    required this.repository,
    required this.localDay,
    required this.unit,
  });

  final WeightRepository repository;
  final LocalDayService localDay;
  final WeightUnit unit;

  @override
  State<_WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends State<_WeightLogSheet> {
  final _weight = TextEditingController();
  final _bodyFat = TextEditingController();
  int? _density;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    _bodyFat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    if (weight == null || !weight.isFinite || weight <= 0) {
      setState(() => _error = 'Enter a positive weight.');
      return;
    }
    double? fat;
    if (_bodyFat.text.trim().isNotEmpty) {
      fat = double.tryParse(_bodyFat.text.trim().replaceAll(',', '.'));
      if (fat == null || !fat.isFinite || fat < 0 || fat > 80) {
        setState(() => _error = 'Body fat must be between 0 and 80%.');
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final now = widget.localDay.nowUtc();
      await widget.repository.logWeight(
        WeightEntryDraft(
          localDate: widget.localDay.localDateAt(now),
          weightValue: weight,
          weightUnit: widget.unit,
          bodyFatPct: fat,
          muscleDensityRating: _density,
          occurredAtUtc: now,
          origin: RecordOrigin.manual,
        ),
      );
      if (!mounted) return;
      ZenActivityScope.maybeRead(context)?.feedback.confirmLogged();
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save that entry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Log weight & composition', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('body.log.weight'),
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Weight (${widget.unit.name})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('body.log.body-fat'),
              controller: _bodyFat,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Body fat % (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Muscle definition / density (optional, 1–5 self-rating)',
              style: textTheme.labelMedium?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('Not set'),
                  selected: _density == null,
                  onSelected: (_) => setState(() => _density = null),
                ),
                for (var rating = 1; rating <= 5; rating++)
                  ChoiceChip(
                    key: ValueKey('body.log.density.$rating'),
                    label: Text('$rating'),
                    selected: _density == rating,
                    onSelected: (_) => setState(() => _density = rating),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'These fields are self-reported and not a medical measurement.',
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: ZenColors.error)),
            ],
            const SizedBox(height: 12),
            ZenFilledButton.icon(
              key: const ValueKey('body.log.save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_saving ? 'Saving…' : 'Save entry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightEntryRow extends StatelessWidget {
  const _WeightEntryRow({
    super.key,
    required this.entry,
    required this.unit,
    required this.onDelete,
  });

  final WeightEntry entry;
  final WeightUnit unit;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_decimal(entry.weightIn(unit), 1)} ${unit.name}',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_shortDate(entry.localDate)}'
                  '${entry.bodyFatPct == null ? '' : ' · body fat ${_decimal(entry.bodyFatPct!, 1)}%'}'
                  '${entry.muscleDensityRating == null ? '' : ' · density ${entry.muscleDensityRating}/5'}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            key: ValueKey('body.entry.delete.${entry.id}'),
            tooltip: 'Delete entry',
            onPressed: () async => onDelete(),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    super.key,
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
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ZenColors.surfaceWarm,
          borderRadius: BorderRadius.circular(14),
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
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.brandDeep,
                ),
              )
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  value,
                  key: ValueKey(value),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.brandDeep,
                  ),
                ),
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

class _BodyTrendChart extends StatelessWidget {
  const _BodyTrendChart({
    super.key,
    required this.entries,
    required this.metric,
    required this.unit,
  });

  final List<WeightEntry> entries;
  final _BodyMetric metric;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final points = <_BodyPoint>[];
    for (final entry in entries) {
      final value = switch (metric) {
        _BodyMetric.weight => entry.weightIn(unit),
        _BodyMetric.bodyFat => entry.bodyFatPct,
        _BodyMetric.muscleDensity => entry.muscleDensityRating?.toDouble(),
      };
      if (value != null) {
        points.add(_BodyPoint(entry.localDate, value));
      }
    }
    if (points.length < 2) {
      return SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'Log at least two entries to draw a trend.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
          ),
        ),
      );
    }
    final minValue = points.map((point) => point.value).reduce(math.min);
    final maxValue = points.map((point) => point.value).reduce(math.max);
    final span = math
        .max(
          maxValue - minValue,
          metric == _BodyMetric.muscleDensity ? 1.0 : 0.5,
        )
        .toDouble();
    final minY = math.max(0.0, minValue - span * 0.25).toDouble();
    final maxY = (maxValue + span * 0.25).toDouble();
    final interval = math.max(span / 3, 0.5).toDouble();
    final lastIndex = points.length - 1;
    final labelInterval = points.length <= 5 ? 1 : 2;
    final colors = switch (metric) {
      _BodyMetric.weight => ZenColors.brand,
      _BodyMetric.bodyFat => ZenColors.clay,
      _BodyMetric.muscleDensity => ZenColors.gold,
    };
    return SizedBox(
      height: 190,
      child: ZenChartReveal(
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: lastIndex.toDouble(),
            minY: minY,
            maxY: maxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: ZenColors.line, strokeWidth: 1),
            ),
            borderData: FlBorderData(
              show: true,
              border: const Border(
                left: BorderSide(color: ZenColors.line),
                bottom: BorderSide(color: ZenColors.line),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 42,
                  interval: interval,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      _decimal(value, value >= 10 ? 0 : 1),
                      style: const TextStyle(
                        fontSize: 10,
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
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
                        index >= points.length ||
                        (labelInterval > 1 && index % labelInterval != 0)) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 4,
                      child: Text(
                        _shortDate(points[index].date),
                        style: const TextStyle(
                          fontSize: 9,
                          color: ZenColors.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: const LineTouchData(enabled: true),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < points.length; i++)
                    FlSpot(i.toDouble(), points[i].value),
                ],
                isCurved: true,
                color: colors,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 3.5,
                    color: colors,
                    strokeWidth: 1.5,
                    strokeColor: ZenColors.surface,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: colors.withValues(alpha: 0.08),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }
}

class _BodyPoint {
  const _BodyPoint(this.date, this.value);

  final LocalDate date;
  final double value;
}

class _CardioTab extends StatefulWidget {
  const _CardioTab({required this.repository, required this.localDay});

  final WorkoutSessionRepository repository;
  final LocalDayService localDay;

  @override
  State<_CardioTab> createState() => _CardioTabState();
}

class _CardioTabState extends State<_CardioTab> {
  late final LocalDate _today;
  late final Stream<List<WorkoutSession>> _stream;

  @override
  void initState() {
    super.initState();
    _today = widget.localDay.localDateAt(widget.localDay.nowUtc());
    final weekStart = _startOfWeek(_today);
    final start = _addDays(weekStart, -7 * 7);
    _stream = widget.repository.watchSessions(
      dateRange: LocalDateRange(start: start, end: _today),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<WorkoutSession>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Cardio data is unavailable.'));
        }
        if (!snapshot.hasData) {
          return const Center(
            child: ZenCardShimmer(label: 'Loading cardio progress'),
          );
        }
        final sessions = snapshot.data!;
        final summary = buildCardioPointsSummary(
          sessions: sessions,
          today: _today,
        );
        final recent = [...sessions]
          ..sort((a, b) => b.localDate.compareTo(a.localDate));
        final textTheme = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            ZenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const ZenSectionTitle('Cardio points'),
                            const SizedBox(height: 4),
                            Text(
                              'A local motivational score from cardio minutes '
                              'and effort.',
                              style: textTheme.bodySmall?.copyWith(
                                color: ZenColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ZenFilledButton.icon(
                        key: const ValueKey('cardio.log'),
                        onPressed: () => _openLog(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Log'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final tileWidth = (constraints.maxWidth - 10) / 2;
                      final improvement = summary.improvementRatio;
                      final improvementText = !summary.hasAnyData
                          ? '—'
                          : improvement == null
                          ? (summary.last7Points > 0 ? 'New' : '—')
                          : '${improvement >= 0 ? '+' : ''}'
                                '${_decimal(improvement * 100, 0)}%';
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('cardio.latest.points'),
                            label: 'Last 7 days',
                            value: _decimal(summary.last7Points, 0),
                            numericValue: summary.last7Points,
                            numberFormatter: (value) =>
                                _decimal(value.toDouble(), 0),
                            note: 'cardio points',
                          ),
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('cardio.latest.minutes'),
                            label: 'Cardio minutes',
                            value: '${summary.last7Minutes}',
                            numericValue: summary.last7Minutes,
                            numberFormatter: (value) => '${value.round()}',
                            note: '${summary.last7Sessions} sessions',
                          ),
                          _MetricTile(
                            width: tileWidth,
                            key: const ValueKey('cardio.latest.improvement'),
                            label: 'Vs prior 7 days',
                            value: improvementText,
                            numericValue:
                                summary.hasAnyData && improvement != null
                                ? improvement * 100
                                : null,
                            numberFormatter: (value) =>
                                '${value >= 0 ? '+' : ''}'
                                '${_decimal(value.toDouble(), 0)}%',
                            note:
                                '${_decimal(summary.prior7Points, 0)} pts before',
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ZenCard(
              key: const ValueKey('cardio.daily.chart'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ZenSectionTitle('Daily points'),
                  const SizedBox(height: 4),
                  Text(
                    'Last 7 days',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CardioBarChart(
                    labels: [
                      for (final day in summary.days) _weekday(day.date),
                    ],
                    values: [for (final day in summary.days) day.points],
                    highlightLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ZenCard(
              key: const ValueKey('cardio.weekly.chart'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ZenSectionTitle('Weekly points'),
                  const SizedBox(height: 4),
                  Text(
                    'Last 8 weeks',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CardioBarChart(
                    labels: [
                      for (final week in summary.weeks)
                        _shortDate(week.weekStart),
                    ],
                    values: [for (final week in summary.weeks) week.points],
                    highlightLast: true,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Points = minutes × effort weight (Light 1×, Steady 1.5×, '
                    'Hard 2×). Imported sessions count when they include a '
                    'duration. This score is not medical advice or Zen Coins.',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              const ZenInfoCard(
                icon: Icons.directions_run_outlined,
                title: 'No cardio yet',
                message: 'Log a cardio session to start building points.',
              )
            else
              ZenCard(
                key: const ValueKey('cardio.history.card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ZenSectionTitle('Recent cardio'),
                    const SizedBox(height: 4),
                    for (final session
                        in recent
                            .where(
                              (session) => session.kind == WorkoutKind.cardio,
                            )
                            .take(6)) ...[
                      _CardioSessionRow(
                        key: ValueKey('cardio.session.${session.id}'),
                        session: session,
                      ),
                      const Divider(height: 1),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openLog(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _CardioLogSheet(
        repository: widget.repository,
        localDay: widget.localDay,
      ),
    );
  }
}

class _CardioBarChart extends StatelessWidget {
  const _CardioBarChart({
    required this.labels,
    required this.values,
    required this.highlightLast,
  });

  final List<String> labels;
  final List<double> values;
  final bool highlightLast;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.isEmpty ? 0.0 : values.reduce(math.max);
    final maxY = math.max(maxValue * 1.2, 1.0).toDouble();
    return SizedBox(
      height: 170,
      child: ZenChartReveal(
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            barTouchData: BarTouchData(enabled: true),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: ZenColors.line, strokeWidth: 1),
            ),
            borderData: FlBorderData(
              show: true,
              border: const Border(
                left: BorderSide(color: ZenColors.line),
                bottom: BorderSide(color: ZenColors.line),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  interval: math.max(maxY / 3, 1).toDouble(),
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      _decimal(value, 0),
                      style: const TextStyle(
                        fontSize: 10,
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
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
                        index >= labels.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 4,
                      child: Text(
                        labels[index],
                        style: const TextStyle(
                          fontSize: 9,
                          color: ZenColors.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < values.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: values[i],
                      width: 14,
                      color: highlightLast && i == values.length - 1
                          ? ZenColors.gold
                          : ZenColors.brand,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ],
                ),
            ],
          ),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }
}

class _CardioSessionRow extends StatelessWidget {
  const _CardioSessionRow({super.key, required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final minutes = session.durationMin;
    final points = cardioPointsForSession(session);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.notes?.trim().isNotEmpty == true
                      ? session.notes!.trim()
                      : 'Cardio',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_shortDate(session.localDate)} · '
                  '${minutes == null ? 'duration unknown' : '$minutes min'}'
                  '${session.effortTier == null ? '' : ' · ${session.effortTier!.name}'}'
                  '${session.origin == RecordOrigin.imported ? ' · imported' : ''}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
            ),
          ),
          Text(
            '${_decimal(points, 1)} pts',
            style: textTheme.labelLarge?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardioLogSheet extends StatefulWidget {
  const _CardioLogSheet({required this.repository, required this.localDay});

  final WorkoutSessionRepository repository;
  final LocalDayService localDay;

  @override
  State<_CardioLogSheet> createState() => _CardioLogSheetState();
}

class _CardioLogSheetState extends State<_CardioLogSheet> {
  static const _activities = [
    'Walking',
    'Running',
    'Cycling',
    'Swimming',
    'Rowing',
    'Elliptical',
    'Other',
  ];

  String _activity = _activities.first;
  final _minutes = TextEditingController();
  final _stopwatch = ManualDurationStopwatchHandle();
  EffortTier _effort = EffortTier.steady;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final typed = int.tryParse(_minutes.text.trim());
    var minutes = typed;
    if (typed == null && _minutes.text.trim().isEmpty) {
      final runningSeconds = _stopwatch.runningDurationSeconds;
      if (runningSeconds != null) {
        minutes = math.max(1, (runningSeconds / 60).ceil());
      }
    }
    if (minutes == null || minutes <= 0) {
      setState(() => _error = 'Enter cardio minutes greater than zero.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final now = widget.localDay.nowUtc();
      await widget.repository.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.cardio,
          localDate: widget.localDay.localDateAt(now),
          startedAtUtc: now,
          durationMin: minutes,
          effortTier: _effort,
          rpe: null,
          notes: _activity,
          origin: RecordOrigin.manual,
        ),
      );
      if (!mounted) return;
      ZenActivityScope.maybeRead(context)?.feedback.confirmLogged();
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save that cardio session.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Log cardio', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('cardio.log.activity'),
              initialValue: _activity,
              decoration: const InputDecoration(
                labelText: 'Activity',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final activity in _activities)
                  DropdownMenuItem(value: activity, child: Text(activity)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _activity = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('cardio.log.minutes'),
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ManualDurationStopwatch(
              key: const ValueKey('cardio.log.stopwatch'),
              clock: () => widget.localDay.nowUtc(),
              handle: _stopwatch,
              labels: const ManualDurationStopwatchLabels(
                title: 'Cardio stopwatch',
                hint: 'Stop copies the elapsed time into Minutes (rounded up).',
              ),
              onStopped: (seconds) =>
                  _minutes.text = '${math.max(1, (seconds / 60).ceil())}',
              onReset: _minutes.clear,
            ),
            const SizedBox(height: 10),
            Text(
              'Effort',
              style: textTheme.labelMedium?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 6),
            SegmentedButton<EffortTier>(
              segments: const [
                ButtonSegment(value: EffortTier.light, label: Text('Light')),
                ButtonSegment(value: EffortTier.steady, label: Text('Steady')),
                ButtonSegment(value: EffortTier.hard, label: Text('Hard')),
              ],
              selected: {_effort},
              onSelectionChanged: (selection) {
                if (selection.isEmpty) return;
                setState(() => _effort = selection.first);
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Cardio points are a local motivational visualization, not '
              'medical advice or Zen Coins.',
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: ZenColors.error)),
            ],
            const SizedBox(height: 12),
            ZenFilledButton.icon(
              key: const ValueKey('cardio.log.save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_saving ? 'Saving…' : 'Save cardio'),
            ),
          ],
        ),
      ),
    );
  }
}

String _decimal(double value, int places) {
  if (!value.isFinite) return '—';
  if (places == 0) return value.round().toString();
  return value.toStringAsFixed(places);
}

String _shortDate(LocalDate date) => '${date.month}/${date.day}';

String _weekday(LocalDate date) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return names[DateTime.utc(date.year, date.month, date.day).weekday - 1];
}

LocalDate _startOfWeek(LocalDate date) {
  final weekday = DateTime.utc(date.year, date.month, date.day).weekday;
  return _addDays(date, -(weekday - 1));
}

LocalDate _addDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

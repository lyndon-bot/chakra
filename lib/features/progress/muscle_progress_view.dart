/// Embeddable F-023 muscle-group training-volume view.
///
/// This view consumes only the analytics-layer [MuscleProgressReport]. It
/// renders training volume by canonical muscle group with month buckets,
/// coverage/empty/insufficient states, an accessible table alternative, and
/// group → exercise drill-down. It is read-only and never awards rewards or
/// changes logs. It is intentionally not wired into ProgressPage/AppShell by
/// this feature lane; Router owns that integration.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_card_shimmer.dart';
import '../../theme/zen_widgets.dart';
import 'muscle_progress_copy.dart';
import '../../theme/zen_buttons.dart';

/// Embeddable muscle progress panel for a future Progress tab.
class MuscleProgressView extends StatefulWidget {
  /// Creates the view from the approved analytics engine.
  const MuscleProgressView({
    super.key,
    required this.engine,
    this.initialRange = MuscleProgressRange.threeMonths,
    this.exerciseNameFor,
  });

  /// Analytics engine exposing `queryMuscleProgress`.
  final AnalyticsEngine engine;

  /// Initial visible month range.
  final MuscleProgressRange initialRange;

  /// Optional approved exercise-name resolver (for example from the workout
  /// library). Falls back to a readable form of the canonical exercise ID.
  final String Function(String exerciseId)? exerciseNameFor;

  @override
  State<MuscleProgressView> createState() => _MuscleProgressViewState();
}

class _MuscleProgressViewState extends State<MuscleProgressView> {
  late MuscleProgressRange _range;
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<AnalyticsSourceInvalidation>? _subscription;
  MuscleProgressReport? _report;
  Object? _error;
  int _generation = 0;
  String? _selectedGroupId;
  String? _selectedExerciseId;
  bool _showTable = false;
  bool _showUnmapped = false;

  @override
  void initState() {
    super.initState();
    _range = widget.initialRange;
    _subscribe();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant MuscleProgressView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      _subscribe();
      unawaited(_load(clear: true));
    }
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_subscription?.cancel());
    _scrollController.dispose();
    super.dispose();
  }

  void _subscribe() {
    unawaited(_subscription?.cancel());
    _subscription = widget.engine.source.invalidations.listen((event) {
      if (event.table == AnalyticsInvalidationTable.workoutSession ||
          event.table == AnalyticsInvalidationTable.workoutSet ||
          event.table == AnalyticsInvalidationTable.exerciseTaxonomy) {
        unawaited(_load());
      }
    }, onError: (Object _) {});
  }

  Future<void> _load({bool clear = false}) async {
    final generation = ++_generation;
    if (mounted) {
      setState(() {
        if (clear) {
          _report = null;
          _error = null;
        }
      });
    }
    try {
      final report = await widget.engine.queryMuscleProgress(range: _range);
      if (!mounted || generation != _generation) return;
      setState(() {
        _report = report;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
      });
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _selectRange(MuscleProgressRange range) {
    if (_range == range) return;
    setState(() {
      _range = range;
      _report = null;
      _selectedGroupId = null;
      _selectedExerciseId = null;
      _showTable = false;
      _showUnmapped = false;
    });
    _scrollToTop();
    unawaited(_load(clear: true));
  }

  void _selectGroup(String groupId) {
    setState(() {
      _selectedGroupId = groupId;
      _selectedExerciseId = null;
      _showTable = false;
    });
    _scrollToTop();
  }

  void _selectExercise(String exerciseId) {
    setState(() {
      _selectedExerciseId = exerciseId;
      _showTable = false;
    });
    _scrollToTop();
  }

  void _backToGroups() {
    setState(() {
      _selectedGroupId = null;
      _selectedExerciseId = null;
      _showTable = false;
    });
    _scrollToTop();
  }

  void _backToGroup() {
    setState(() {
      _selectedExerciseId = null;
      _showTable = false;
    });
    _scrollToTop();
  }

  String _exerciseLabel(String exerciseId) {
    final resolver = widget.exerciseNameFor;
    if (resolver != null) {
      final resolved = resolver(exerciseId);
      if (resolved.trim().isNotEmpty) return resolved;
    }
    return humanizeExerciseId(exerciseId);
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    if (report == null) {
      if (_error != null) {
        return _frame(
          child: _stateCard(
            MuscleProgressViewState.sourceUnreadable,
            retry: true,
            onRetry: _load,
          ),
        );
      }
      return _frame(
        showRange: false,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: ZenCardShimmer(
              key: ValueKey('muscle.loading'),
              label: 'Loading muscle progress',
            ),
          ),
        ),
      );
    }
    return _frame(child: _buildReportBody(context, report));
  }

  Widget _frame({required Widget child, bool showRange = true}) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          muscleProgressTitle,
          key: const ValueKey('muscle.header'),
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          muscleProgressHeader,
          style: textTheme.bodyMedium?.copyWith(
            color: ZenColors.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        if (showRange) ...[_rangeSelector(), const SizedBox(height: 12)],
        child,
      ],
    );
  }

  Widget _rangeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final range in MuscleProgressRange.values)
          Tooltip(
            message: muscleRangeSemantics(range),
            child: ChoiceChip(
              key: ValueKey('muscle.range.${range.token}'),
              label: Text(muscleRangeLabel(range)),
              selected: _range == range,
              onSelected: (_) => _selectRange(range),
            ),
          ),
      ],
    );
  }

  Widget _buildReportBody(BuildContext context, MuscleProgressReport report) {
    if (report.state == MuscleProgressViewState.sourceUnreadable) {
      return _stateCard(
        MuscleProgressViewState.sourceUnreadable,
        retry: true,
        onRetry: _load,
      );
    }
    if (!report.hasVisibleData) {
      return _stateCard(MuscleProgressViewState.empty);
    }

    final group = _selectedGroupId == null
        ? null
        : report.groupById(_selectedGroupId!);
    if (group != null) {
      final exercise = _selectedExerciseId == null
          ? null
          : _exerciseInGroup(group, _selectedExerciseId!);
      if (exercise != null) {
        return _exerciseDetail(report, group, exercise);
      }
      return _groupDetail(report, group);
    }

    final children = <Widget>[];
    children.add(_summaryCard(report));

    if (report.state == MuscleProgressViewState.noBaseline) {
      children.add(const SizedBox(height: 12));
      children.add(_stateCard(MuscleProgressViewState.noBaseline));
    } else if (report.state == MuscleProgressViewState.insufficientMapping ||
        report.state == MuscleProgressViewState.insufficientVolume ||
        report.state == MuscleProgressViewState.noVolume) {
      children.add(const SizedBox(height: 12));
      children.add(_stateCard(report.state));
    }

    if (report.currentMonthState != report.state &&
        report.currentMonthState != MuscleProgressViewState.ready &&
        report.currentMonthState != MuscleProgressViewState.empty &&
        report.currentMonthState != MuscleProgressViewState.noBaseline) {
      children.add(const SizedBox(height: 12));
      children.add(
        _stateCard(
          report.currentMonthState,
          key: ValueKey(
            'muscle.state.current.${report.currentMonthState.token}',
          ),
        ),
      );
    }

    if (report.currentMonthState == MuscleProgressViewState.empty &&
        report.hasVisibleData) {
      children.add(const SizedBox(height: 12));
      children.add(
        const ZenInfoCard(
          key: ValueKey('muscle.current.empty'),
          icon: Icons.event_busy_rounded,
          title: 'No completed strength sets this month',
          message:
              'Earlier months in this range are still shown. Complete a '
              'strength set to add a current-month bucket.',
        ),
      );
    }

    final focusBlocked =
        report.state == MuscleProgressViewState.insufficientMapping;
    final currentBlocked =
        report.currentMonthState == MuscleProgressViewState.insufficientMapping;
    final showGroups = !focusBlocked && !currentBlocked;

    if (showGroups) {
      children.add(const SizedBox(height: 12));
      children.add(_groupsSection(report));
      if (report.unmappedExercises.isNotEmpty &&
          report.currentMonth.mappingCoverage.minimumMet) {
        children.add(const SizedBox(height: 12));
        children.add(_unmappedSection(report));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _summaryCard(MuscleProgressReport report) {
    final stats = report.focus;
    final textTheme = Theme.of(context).textTheme;
    final isAll = report.range == MuscleProgressRange.all;
    final showVolumeValue =
        stats.totalVolumeKg != null && stats.volumeCoverage.minimumMet;
    final volumeValue = showVolumeValue
        ? formatKg(stats.roundedVolumeKg!)
        : '—';
    final volumeNote = stats.completedSetCount == 0
        ? 'No completed sets'
        : stats.totalVolumeKg == null
        ? 'Volume not recorded'
        : !stats.volumeCoverage.minimumMet
        ? 'Volume coverage too low'
        : stats.roundedVolumeKg == 0
        ? 'Recorded zero'
        : 'Completed load × reps';
    final mappingValue = stats.completedSetCount == 0
        ? '—'
        : formatPercent(stats.mappingCoverage.ratio);
    final volumeCoverageValue = stats.loadBearingSetCount == 0
        ? '—'
        : formatPercent(stats.volumeCoverage.ratio);

    return ZenCard(
      key: const ValueKey('muscle.summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ZenSectionTitle(
                isAll ? 'All-time training volume' : 'This month',
              ),
              if (!isAll && report.currentMonth.partial)
                const _Pill(label: 'Partial month'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isAll
                ? 'Visible month buckets through ${report.today.iso8601}.'
                : 'Calendar month through ${report.currentMonth.end.iso8601}.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _SummaryStat(
                    key: const ValueKey('muscle.summary.volume'),
                    width: width,
                    label: 'Training volume',
                    value: volumeValue,
                    note: volumeNote,
                  ),
                  _SummaryStat(
                    key: const ValueKey('muscle.summary.sets'),
                    width: width,
                    label: 'Completed sets',
                    value: '${stats.completedSetCount}',
                    note: 'Strength sets in this window',
                  ),
                  _SummaryStat(
                    key: const ValueKey('muscle.summary.mapping'),
                    width: width,
                    label: 'Mapping coverage',
                    value: mappingValue,
                    note:
                        '${stats.mappedSetCount} of '
                        '${stats.completedSetCount} completed sets mapped',
                  ),
                  _SummaryStat(
                    key: const ValueKey('muscle.summary.volume-coverage'),
                    width: width,
                    label: 'Volume coverage',
                    value: volumeCoverageValue,
                    note:
                        '${stats.observedVolumeSetCount} of '
                        '${stats.loadBearingSetCount} load-bearing sets recorded',
                  ),
                ],
              );
            },
          ),
          if (report.hasImportedHistory) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Pill(
                  key: const ValueKey('muscle.summary.imported'),
                  label:
                      'Includes imported history '
                      '(${report.visibleWindow.importedSetCount} sets)',
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          if (isAll)
            Text(
              'All-time totals are descriptive and have no trend comparison.',
              key: const ValueKey('muscle.summary.all-time-note'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            )
          else if (report.monthTrend != null)
            _TrendLine(
              key: const ValueKey('muscle.summary.trend'),
              trend: report.monthTrend!,
              prefix: 'vs previous month same period',
              baselineLabel: 'Baseline',
            )
          else if (report.state == MuscleProgressViewState.noBaseline)
            Text(
              'No baseline comparison is shown for this month.',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Completed external and added-bodyweight sets only; weight times '
            'reps in kg. Bodyweight, band, assisted, and unloaded sets count '
            'as sets only.',
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupsSection(MuscleProgressReport report) {
    final volumeAvailable =
        report.currentMonthState == MuscleProgressViewState.ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ZenSectionTitle('Muscle groups'),
        const SizedBox(height: 4),
        Text(
          'Current month. Sorted by month volume, then completed sets, then '
          'canonical order.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: ZenColors.muted, height: 1.35),
        ),
        const SizedBox(height: 10),
        ZenCard(
          padding: const EdgeInsets.all(4),
          child: Column(
            children: [
              for (var i = 0; i < report.groups.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: ZenColors.line),
                _groupRow(report.groups[i], volumeAvailable: volumeAvailable),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _groupRow(MuscleProgressGroup group, {required bool volumeAvailable}) {
    final textTheme = Theme.of(context).textTheme;
    final slice = group.currentMonth;
    final display = _sliceDisplay(slice, volumeAvailable: volumeAvailable);
    final label = muscleGroupLabel(group.groupId);
    return Semantics(
      button: true,
      label: muscleGroupSemantics(group, volumeAvailable: volumeAvailable),
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey('muscle.group.${group.groupId}'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => _selectGroup(group.groupId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: ZenColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      display.label,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: display.recorded
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: display.recorded
                            ? ZenColors.brandDeep
                            : ZenColors.muted,
                      ),
                    ),
                    if (slice.hasMappedSets)
                      Text(
                        '${slice.setCount} '
                        '${slice.setCount == 1 ? 'set' : 'sets'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                    if (group.trend != null) _TrendChip(trend: group.trend!),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _unmappedSection(MuscleProgressReport report) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const ValueKey('muscle.unmapped'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Unmapped sets',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${report.unmappedExercises.length} exercise'
            '${report.unmappedExercises.length == 1 ? '' : 's'} have '
            'completed sets without a canonical muscle-group mapping. Their '
            'recorded volume stays in the total and is not split across '
            'groups.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: ZenTextButton.icon(
              key: const ValueKey('muscle.unmapped.toggle'),
              onPressed: () => setState(() => _showUnmapped = !_showUnmapped),
              icon: Icon(
                _showUnmapped
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(
                _showUnmapped ? 'Hide unmapped sets' : 'Show unmapped sets',
              ),
            ),
          ),
          if (_showUnmapped)
            for (final entry in report.unmappedExercises)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      _exerciseLabel(entry.exerciseId),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${entry.setCount} '
                      '${entry.setCount == 1 ? 'set' : 'sets'}',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                    if (entry.volumeKg != null)
                      Text(
                        formatKg(entry.roundedVolumeKg!),
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _groupDetail(MuscleProgressReport report, MuscleProgressGroup group) {
    final textTheme = Theme.of(context).textTheme;
    final volumeAvailable =
        report.currentMonthState == MuscleProgressViewState.ready;
    final slices = _displaySlices(report, group.months);
    final subject = muscleGroupLabel(group.groupId);
    final current = group.currentMonth;
    final display = _sliceDisplay(current, volumeAvailable: volumeAvailable);
    return Column(
      key: const ValueKey('muscle.group.detail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ZenTextButton.icon(
            key: const ValueKey('muscle.group.back'),
            onPressed: _backToGroups,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('All muscle groups'),
          ),
        ),
        Text(
          subject,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Training volume for this group this month. Supporting sets count '
          'as sets only.',
          style: textTheme.bodySmall?.copyWith(
            color: ZenColors.muted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                display.label,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: display.recorded
                      ? ZenColors.brandDeep
                      : ZenColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              if (current.hasMappedSets)
                Text(
                  '${current.setCount} completed '
                  '${current.setCount == 1 ? 'set' : 'sets'} this month',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              if (current.isSupportingOnly) ...[
                const SizedBox(height: 4),
                Text(
                  'Supporting sets only for this group; volume is not '
                  'attributed here.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
              if (group.trend != null) ...[
                const SizedBox(height: 8),
                _TrendLine(
                  trend: group.trend!,
                  prefix: 'vs previous month same period',
                  baselineLabel: 'Baseline',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _chartCard(
          report: report,
          subjectKey: group.groupId,
          subjectLabel: subject,
          months: report.months,
          slices: slices,
        ),
        const SizedBox(height: 12),
        const ZenSectionTitle('Exercises'),
        const SizedBox(height: 4),
        Text(
          'Current month, sorted by month volume, then completed sets, then '
          'exercise order.',
          style: textTheme.bodySmall?.copyWith(
            color: ZenColors.muted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        if (group.exercises.isEmpty)
          const ZenInfoCard(
            key: ValueKey('muscle.exercises.empty'),
            icon: Icons.list_alt_rounded,
            title: 'No mapped exercises for this group',
            message:
                'No completed set in this range maps to this group. Choose '
                'another group or a wider range.',
          )
        else
          ZenCard(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                for (var i = 0; i < group.exercises.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: ZenColors.line),
                  _exerciseRow(
                    report,
                    group,
                    group.exercises[i],
                    volumeAvailable: volumeAvailable,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _exerciseDetail(
    MuscleProgressReport report,
    MuscleProgressGroup group,
    MuscleProgressExercise exercise,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final volumeAvailable =
        report.currentMonthState == MuscleProgressViewState.ready;
    final slices = _displaySlices(report, exercise.months);
    final label = _exerciseLabel(exercise.exerciseId);
    final current = exercise.currentMonth;
    final display = _sliceDisplay(current, volumeAvailable: volumeAvailable);
    return Column(
      key: const ValueKey('muscle.exercise.detail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ZenTextButton.icon(
            key: const ValueKey('muscle.exercise.back'),
            onPressed: _backToGroup,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back to exercises'),
          ),
        ),
        Text(
          label,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          '${muscleGroupLabel(group.groupId)} · training volume by month',
          style: textTheme.bodySmall?.copyWith(
            color: ZenColors.muted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                display.label,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: display.recorded
                      ? ZenColors.brandDeep
                      : ZenColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              if (current.hasMappedSets)
                Text(
                  '${current.setCount} completed '
                  '${current.setCount == 1 ? 'set' : 'sets'} this month',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _chartCard(
          report: report,
          subjectKey: '${group.groupId}.${exercise.exerciseId}',
          subjectLabel: '$label · ${muscleGroupLabel(group.groupId)}',
          months: report.months,
          slices: slices,
        ),
      ],
    );
  }

  Widget _exerciseRow(
    MuscleProgressReport report,
    MuscleProgressGroup group,
    MuscleProgressExercise exercise, {
    required bool volumeAvailable,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final slice = exercise.currentMonth;
    final display = _sliceDisplay(slice, volumeAvailable: volumeAvailable);
    final label = _exerciseLabel(exercise.exerciseId);
    return Semantics(
      button: true,
      label:
          '$label. ${_sliceSemantics(slice, volumeAvailable: volumeAvailable)}',
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey(
            'muscle.exercise.${group.groupId}.${exercise.exerciseId}',
          ),
          borderRadius: BorderRadius.circular(20),
          onTap: () => _selectExercise(exercise.exerciseId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: ZenColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      display.label,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: display.recorded
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: display.recorded
                            ? ZenColors.brandDeep
                            : ZenColors.muted,
                      ),
                    ),
                    if (slice.hasMappedSets)
                      Text(
                        '${slice.setCount} '
                        '${slice.setCount == 1 ? 'set' : 'sets'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chartCard({
    required MuscleProgressReport report,
    required String subjectKey,
    required String subjectLabel,
    required List<MuscleProgressMonth> months,
    required List<MuscleProgressSlice> slices,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Monthly training volume',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              ZenTextButton.icon(
                key: const ValueKey('muscle.chart.toggle-table'),
                onPressed: () => setState(() => _showTable = !_showTable),
                icon: Icon(
                  _showTable
                      ? Icons.bar_chart_rounded
                      : Icons.table_rows_rounded,
                ),
                label: Text(_showTable ? 'Show chart' : 'Show table'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Bars show recorded training volume for $subjectLabel. A month '
            'with no mapped set has no bar; a partial month is labelled.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          if (_showTable)
            _MonthlyTable(
              subjectLabel: subjectLabel,
              months: months,
              slices: slices,
            )
          else
            _MonthlyBars(
              subjectKey: subjectKey,
              subjectLabel: subjectLabel,
              months: months,
              slices: slices,
            ),
          const SizedBox(height: 6),
          Text(
            'Monthly buckets use captured local dates. Current month is '
            'partial through ${report.today.iso8601}.',
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small presentation widgets
// ---------------------------------------------------------------------------

final class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    super.key,
    required this.width,
    required this.label,
    required this.value,
    required this.note,
  });

  final double width;
  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
            const SizedBox(height: 4),
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: ZenColors.brandDeep,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              note,
              style: textTheme.labelSmall?.copyWith(
                color: ZenColors.muted,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.label});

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

final class _TrendChip extends StatelessWidget {
  const _TrendChip({required this.trend});

  final MuscleProgressTrend trend;

  @override
  Widget build(BuildContext context) {
    final icon = switch (trend.direction) {
      AnalyticsDirection.up => Icons.trending_up_rounded,
      AnalyticsDirection.down => Icons.trending_down_rounded,
      AnalyticsDirection.stable => Icons.trending_flat_rounded,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: ZenColors.brand),
        const SizedBox(width: 3),
        Text(
          formatSignedKg(trend.roundedDeltaKg),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: ZenColors.brandDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

final class _TrendLine extends StatelessWidget {
  const _TrendLine({
    super.key,
    required this.trend,
    required this.prefix,
    required this.baselineLabel,
  });

  final MuscleProgressTrend trend;
  final String prefix;
  final String baselineLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final directionLabel = switch (trend.direction) {
      AnalyticsDirection.up => 'up',
      AnalyticsDirection.down => 'down',
      AnalyticsDirection.stable => 'no change',
    };
    final icon = switch (trend.direction) {
      AnalyticsDirection.up => Icons.trending_up_rounded,
      AnalyticsDirection.down => Icons.trending_down_rounded,
      AnalyticsDirection.stable => Icons.trending_flat_rounded,
    };
    final baseline = formatKg(roundHalfUpInt(trend.baselineVolumeKg));
    final percent = trend.deltaPercent == null
        ? null
        : '${trend.deltaPercent!.abs().toStringAsFixed(0)}%';
    final text =
        '$prefix: ${formatSignedKg(trend.roundedDeltaKg)} '
        '($directionLabel${percent == null ? '' : ', $percent'}). '
        '$baselineLabel $baseline.';
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(icon, size: 18, color: ZenColors.brand),
        Text(
          text,
          style: textTheme.bodySmall?.copyWith(
            color: ZenColors.ink,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

final class _MonthlyBars extends StatelessWidget {
  const _MonthlyBars({
    required this.subjectKey,
    required this.subjectLabel,
    required this.months,
    required this.slices,
  });

  final String subjectKey;
  final String subjectLabel;
  final List<MuscleProgressMonth> months;
  final List<MuscleProgressSlice> slices;

  @override
  Widget build(BuildContext context) {
    final maxValue = slices.fold<double>(0, (max, slice) {
      final value = slice.volumeKg;
      return value != null && value > max ? value : max;
    });
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;
    return Semantics(
      container: true,
      label: muscleChartSemantics(
        subject: subjectLabel,
        months: months,
        slices: slices,
      ),
      child: ExcludeSemantics(
        child: Column(
          key: ValueKey('muscle.chart.$subjectKey'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < months.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _MonthBar(
                subjectKey: subjectKey,
                month: months[i],
                slice: i < slices.length
                    ? slices[i]
                    : MuscleProgressSlice.empty,
                maxValue: safeMax,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.subjectKey,
    required this.month,
    required this.slice,
    required this.maxValue,
  });

  final String subjectKey;
  final MuscleProgressMonth month;
  final MuscleProgressSlice slice;
  final double maxValue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = muscleMonthLabel(month.monthStart);
    final value = slice.volumeKg;
    final valueText = _chartValueText(slice, value);
    final barFactor = value != null && value > 0
        ? (value / maxValue).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                month.partial ? '$label (partial)' : label,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                valueText,
                textAlign: TextAlign.end,
                style: textTheme.bodySmall?.copyWith(
                  color: value == null ? ZenColors.muted : ZenColors.brandDeep,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 12,
            child: ColoredBox(
              color: ZenColors.surfaceWarm,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: barFactor,
                  child: value != null && value > 0
                      ? Container(
                          key: ValueKey(
                            'muscle.bar.$subjectKey.${month.monthStart.iso8601}',
                          ),
                          decoration: BoxDecoration(
                            color: month.partial
                                ? ZenColors.brand.withValues(alpha: 0.55)
                                : ZenColors.brand,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class _MonthlyTable extends StatelessWidget {
  const _MonthlyTable({
    required this.subjectLabel,
    required this.months,
    required this.slices,
  });

  final String subjectLabel;
  final List<MuscleProgressMonth> months;
  final List<MuscleProgressSlice> slices;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'Monthly training volume table for $subjectLabel',
      child: ExcludeSemantics(
        child: Column(
          key: const ValueKey('muscle.chart.table'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < months.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: ZenColors.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    Text(
                      months[i].partial
                          ? '${muscleMonthLabel(months[i].monthStart)} '
                                '(partial)'
                          : muscleMonthLabel(months[i].monthStart),
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (i < slices.length) ...[
                      Text(
                        _chartValueText(slices[i], slices[i].volumeKg),
                        style: textTheme.bodySmall?.copyWith(
                          color: slices[i].volumeKg == null
                              ? ZenColors.muted
                              : ZenColors.brandDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${slices[i].setCount} '
                        '${slices[i].setCount == 1 ? 'set' : 'sets'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Display helpers
// ---------------------------------------------------------------------------

List<MuscleProgressSlice> _displaySlices(
  MuscleProgressReport report,
  List<MuscleProgressSlice> slices,
) {
  final result = List<MuscleProgressSlice>.of(slices);
  if (report.months.isEmpty) return result;
  final currentIndex = report.months.indexWhere(
    (month) => month.isCurrentMonth,
  );
  if (currentIndex < 0 || currentIndex >= result.length) return result;
  if (report.currentMonthState == MuscleProgressViewState.ready) return result;
  final slice = result[currentIndex];
  if (slice.volumeKg == null) return result;
  result[currentIndex] = MuscleProgressSlice(
    setCount: slice.setCount,
    targetSetCount: slice.targetSetCount,
  );
  return result;
}

String _chartValueText(MuscleProgressSlice slice, double? value) {
  if (!slice.hasMappedSets) return 'No mapped sets';
  if (value == null) return 'Volume not recorded';
  return formatKg(slice.roundedVolumeKg!);
}

({String label, bool recorded}) _sliceDisplay(
  MuscleProgressSlice slice, {
  required bool volumeAvailable,
}) {
  if (!slice.hasMappedSets) {
    return (label: 'No mapped sets this month', recorded: false);
  }
  if (slice.isSupportingOnly) {
    return (label: 'Sets recorded; volume not recorded', recorded: false);
  }
  if (slice.volumeKg == null) {
    return (label: 'Sets recorded; volume not recorded', recorded: false);
  }
  if (!volumeAvailable) {
    return (label: 'Volume not shown: coverage too low', recorded: false);
  }
  return (label: formatKg(slice.roundedVolumeKg!), recorded: true);
}

String _sliceSemantics(
  MuscleProgressSlice slice, {
  required bool volumeAvailable,
}) {
  final display = _sliceDisplay(slice, volumeAvailable: volumeAvailable);
  if (!slice.hasMappedSets) return display.label;
  final sets =
      '${slice.setCount} '
      '${slice.setCount == 1 ? 'set' : 'sets'}';
  return '${display.label}. $sets';
}

MuscleProgressExercise? _exerciseInGroup(
  MuscleProgressGroup group,
  String exerciseId,
) {
  for (final exercise in group.exercises) {
    if (exercise.exerciseId == exerciseId) return exercise;
  }
  return null;
}

Widget _stateCard(
  MuscleProgressViewState state, {
  Key? key,
  bool retry = false,
  VoidCallback? onRetry,
}) {
  final card = ZenInfoCard(
    key: key ?? ValueKey('muscle.state.${state.token}'),
    icon: _stateIcon(state),
    title: muscleStateTitle(state),
    message: muscleStateMessage(state),
  );
  if (!retry) return card;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      card,
      const SizedBox(height: 12),
      ZenOutlinedButton.icon(
        key: const ValueKey('muscle.retry'),
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Retry'),
      ),
    ],
  );
}

IconData _stateIcon(MuscleProgressViewState state) => switch (state) {
  MuscleProgressViewState.empty => Icons.inbox_rounded,
  MuscleProgressViewState.noVolume => Icons.fitness_center_rounded,
  MuscleProgressViewState.insufficientMapping => Icons.category_outlined,
  MuscleProgressViewState.insufficientVolume => Icons.rule_rounded,
  MuscleProgressViewState.noBaseline => Icons.timeline_rounded,
  MuscleProgressViewState.sourceUnreadable => Icons.error_outline_rounded,
  MuscleProgressViewState.ready => Icons.check_circle_outline_rounded,
};

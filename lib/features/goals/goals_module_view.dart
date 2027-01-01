/// Embeddable P2.8 goals, progress, and weekly/monthly summary view.
///
/// This view renders domain read models only: the active goal progress comes
/// from [GoalService], history uses stored goal rows, and summaries are built
/// by [GoalSummaries]. It owns no formulas, awards no rewards, performs no
/// network calls, and stores nothing outside the local goals repository.
/// [GoalService.reconcile] runs on open; explicit create/edit/archive/delete
/// actions delegate to the service.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../domain/goals/goal_periods.dart';
import '../../domain/goals/goal_progress.dart';
import '../../domain/goals/goal_service.dart';
import '../../domain/goals/goal_summary.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'goal_editor_page.dart';
import 'goal_format.dart';
import '../../theme/zen_buttons.dart';

/// Embeddable goals dashboard.
class GoalsModuleView extends StatefulWidget {
  /// Creates the goals view.
  const GoalsModuleView({
    super.key,
    required this.goalRepository,
    required this.goalService,
    this.embedded = false,
    this.showHeading = true,
  });

  /// Local goals repository (reactive goal list).
  final GoalRepository goalRepository;

  /// D-08 goals domain service.
  final GoalService goalService;

  /// When true renders directly without a page scroll/padding for embedding.
  final bool embedded;

  /// Whether to show the section heading/subtitle.
  final bool showHeading;

  @override
  State<GoalsModuleView> createState() => _GoalsModuleViewState();
}

class _GoalsModuleViewState extends State<GoalsModuleView> {
  StreamSubscription<List<Goal>>? _subscription;
  List<Goal> _goals = const [];
  GoalProgressSnapshot? _activeGoal;
  bool _loaded = false;
  bool _reconciling = false;
  bool _reconcilePending = false;
  bool _busy = false;
  Object? _error;
  String? _actionError;
  int _refreshGeneration = 0;
  LocalDate _today = LocalDate(2000, 1, 1);

  @override
  void initState() {
    super.initState();
    _today = widget.goalService.today();
    _subscribe();
    unawaited(_reconcileOnOpen());
  }

  @override
  void dispose() {
    _refreshGeneration++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant GoalsModuleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.goalRepository != widget.goalRepository ||
        oldWidget.goalService != widget.goalService) {
      unawaited(_subscription?.cancel());
      _subscription = null;
      _loaded = false;
      _subscribe();
      unawaited(_reconcileOnOpen());
    }
  }

  void _subscribe() {
    _subscription = widget.goalRepository.watchGoals().listen(
      (goals) {
        if (!mounted) return;
        setState(() {
          _goals = goals;
          _loaded = true;
          _error = null;
        });
        unawaited(_refreshReadOnly());
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _loaded = true;
        });
      },
    );
  }

  Future<void> _reconcileOnOpen() async {
    if (_reconciling) {
      _reconcilePending = true;
      return;
    }
    _reconciling = true;
    try {
      await widget.goalService.reconcile();
      if (!mounted) return;
      setState(() {
        _today = widget.goalService.today();
        _error = null;
      });
      await _refreshReadOnly();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      _reconciling = false;
      if (_reconcilePending && mounted) {
        _reconcilePending = false;
        unawaited(_reconcileOnOpen());
      }
    }
  }

  Future<void> _refreshReadOnly() async {
    final generation = ++_refreshGeneration;
    try {
      final today = widget.goalService.today();
      final snapshot = await widget.goalService.readActiveGoalProgress(
        today: today,
      );
      if (!mounted || generation != _refreshGeneration) return;
      setState(() {
        _today = today;
        _activeGoal = snapshot;
      });
    } catch (error) {
      if (!mounted || generation != _refreshGeneration) return;
      setState(() => _error = error);
    }
  }

  Future<void> _retry() async {
    setState(() {
      _error = null;
      _actionError = null;
      _loaded = false;
    });
    unawaited(_subscription?.cancel());
    _subscription = null;
    _subscribe();
    await _reconcileOnOpen();
  }

  Future<void> _openEditor({Goal? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            GoalEditorPage(goalService: widget.goalService, existing: existing),
      ),
    );
    if (saved != true || !mounted) return;
    setState(() => _actionError = null);
    await _reconcileOnOpen();
  }

  Future<void> _archiveGoal(Goal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ZenColors.surface,
        title: const Text('Archive this goal?'),
        content: const Text(
          'It will move to your completed and archived history. You can '
          'create a new goal afterwards. No source logs are deleted.',
        ),
        actions: [
          ZenTextButton(
            key: const Key('goal-archive-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ZenFilledButton(
            key: const Key('goal-archive-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await widget.goalService.archiveGoal(goal.id);
      if (!mounted) return;
      setState(() => _today = widget.goalService.today());
      await _refreshReadOnly();
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = 'Could not archive this goal.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteGoal(Goal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ZenColors.surface,
        title: const Text('Delete this goal?'),
        content: const Text(
          'This removes the goal record from this device. Your logged source '
          'records stay unchanged.',
        ),
        actions: [
          ZenTextButton(
            key: const Key('goal-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ZenFilledButton(
            key: const Key('goal-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await widget.goalService.deleteGoal(goal.id);
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = 'Could not delete this goal.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activeGoals = _goals
        .where((goal) => goal.status == GoalStatus.active)
        .toList();
    final hasMultipleActive = activeGoals.length > 1;
    final activeGoal = activeGoals.length == 1 ? activeGoals.single : null;
    final history = _goals
        .where((goal) => goal.status != GoalStatus.active)
        .toList()
        .reversed
        .toList();
    final weekly = GoalSummaries.weekly(
      goals: _goals,
      activeGoal: hasMultipleActive ? null : _activeGoal,
      today: _today,
    );
    final monthly = GoalSummaries.monthly(
      goals: _goals,
      activeGoal: hasMultipleActive ? null : _activeGoal,
      today: _today,
    );

    Widget content;
    if (_error != null && !_loaded) {
      content = _GoalsErrorCard(onRetry: _retry);
    } else if (!_loaded) {
      content = const _GoalsLoadingCard();
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeading) ...[
            const ZenSectionTitle('Goals'),
            const SizedBox(height: 4),
            Text(
              'One active goal at a time. Progress uses manual local logs in '
              'the current natural day, week, or month and does not add coins '
              'or rewards.',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _GoalsErrorCard(onRetry: _retry),
            ),
          if (activeGoals.isEmpty)
            _NoActiveGoalCard(onCreated: () => _openEditor())
          else if (hasMultipleActive)
            _MultipleActiveCard(
              goals: activeGoals,
              busy: _busy,
              onArchive: _archiveGoal,
            )
          else if (activeGoal == null ||
              _activeGoal == null ||
              _activeGoal!.goal.id != activeGoal.id)
            const _GoalsLoadingCard()
          else
            _ActiveGoalCard(
              snapshot: _activeGoal!,
              busy: _busy,
              onEdit: () => _openEditor(existing: activeGoal),
              onArchive: () => _archiveGoal(activeGoal),
            ),
          if (_actionError != null) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                _actionError!,
                key: const Key('goals-action-error'),
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.error,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 18),
          const ZenSectionTitle('Weekly & monthly summaries'),
          const SizedBox(height: 4),
          Text(
            'Current natural local periods. Per-period goal history is not '
            'stored in v1.0.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _GoalSummaryCard(
            key: const Key('goal-weekly-summary'),
            title: 'Weekly summary',
            summary: weekly,
          ),
          const SizedBox(height: 12),
          _GoalSummaryCard(
            key: const Key('goal-monthly-summary'),
            title: 'Monthly summary',
            summary: monthly,
          ),
          const SizedBox(height: 24),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 18),
          const ZenSectionTitle('Completed & archived'),
          const SizedBox(height: 12),
          if (history.isEmpty)
            ZenCard(
              key: const Key('goals-history-empty'),
              child: Text(
                'No completed or archived goals yet.',
                style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
              ),
            )
          else
            for (final goal in history)
              Padding(
                key: ValueKey<String>('goal-history-${goal.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: _HistoryGoalCard(
                  goal: goal,
                  busy: _busy,
                  onDelete: () => _deleteGoal(goal),
                ),
              ),
          const SizedBox(height: 12),
          Text(
            'Goals are local-only. Completed and archived goals stay in your '
            'history until you delete them.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      );
    }

    final keyed = KeyedSubtree(key: const Key('goals-module'), child: content);
    if (widget.embedded) return keyed;
    return SingleChildScrollView(
      key: const Key('goals-module'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: content,
    );
  }
}

class _NoActiveGoalCard extends StatelessWidget {
  const _NoActiveGoalCard({required this.onCreated});

  final VoidCallback onCreated;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const Key('goals-empty-active'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.flag_outlined, color: ZenColors.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No active goal yet',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create one local goal to track progress in a natural '
                      'day, week, or month period.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZenFilledButton.icon(
            key: const Key('goals-create-button'),
            onPressed: onCreated,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Create goal'),
          ),
        ],
      ),
    );
  }
}

class _MultipleActiveCard extends StatelessWidget {
  const _MultipleActiveCard({
    required this.goals,
    required this.busy,
    required this.onArchive,
  });

  final List<Goal> goals;
  final bool busy;
  final ValueChanged<Goal> onArchive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const Key('goals-multiple-active'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Multiple active goals',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Only one goal can be active at a time. Archive the extra goals '
            'below to continue. No goal was changed automatically.',
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          for (final goal in goals)
            Padding(
              key: ValueKey<String>('goal-ambiguous-${goal.id}'),
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title.isEmpty ? 'Untitled goal' : goal.title,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${GoalFormat.typeLabel(goal.type)} · '
                          '${GoalFormat.metricLabel(goal.metricKey)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: ZenColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ZenTextButton(
                    key: ValueKey<String>('goal-archive-${goal.id}'),
                    onPressed: busy ? null : () => onArchive(goal),
                    child: const Text('Archive'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveGoalCard extends StatelessWidget {
  const _ActiveGoalCard({
    required this.snapshot,
    required this.busy,
    required this.onEdit,
    required this.onArchive,
  });

  final GoalProgressSnapshot snapshot;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final goal = snapshot.goal;
    final title = goal.title.isEmpty ? 'Untitled goal' : goal.title;
    final unit = snapshot.unit;
    final ratio = snapshot.progressRatio;
    final known = ratio != null;
    final meta =
        '${GoalFormat.typeLabel(goal.type)} · '
        '${GoalFormat.metricLabel(goal.metricKey)} · '
        '${GoalFormat.periodLabel(snapshot.periodType ?? _periodFallback(goal))}';
    final periodText = snapshot.periodBounds == null
        ? 'Period not set'
        : GoalFormat.periodRangeLabel(snapshot.periodBounds!);
    final currentText = known
        ? '${GoalFormat.formatValue(snapshot.currentValue)} of '
              '${GoalFormat.formatWithUnit(snapshot.targetValue, unit)}'
        : 'Target: ${GoalFormat.formatWithUnit(snapshot.targetValue, unit)}';
    final semantics =
        '$title. $meta. ${known ? '${GoalFormat.formatPercent(ratio)} progress, $currentText.' : 'Progress not available. $currentText.'} '
        'Period $periodText.${snapshot.isPartial ? ' Period in progress.' : ''}';
    return ZenCard(
      key: ValueKey<String>('goal-active-${goal.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: semantics,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              key: const Key('goal-active-title'),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: ZenColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              meta,
                              style: textTheme.bodySmall?.copyWith(
                                color: ZenColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _StatusChip(status: GoalStatus.active),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    periodText,
                    key: const Key('goal-active-period'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (known)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        key: const Key('goal-progress-bar'),
                        value: ratio,
                        minHeight: 10,
                        backgroundColor: ZenColors.surfaceWarm,
                        color: ZenColors.brand,
                        semanticsLabel: 'Goal progress',
                        semanticsValue: GoalFormat.formatPercent(ratio),
                      ),
                    )
                  else
                    Row(
                      children: [
                        const ExcludeSemantics(
                          child: Icon(
                            Icons.info_outline,
                            size: 18,
                            color: ZenColors.muted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Progress not available yet',
                            key: const Key('goal-progress-unknown'),
                            style: textTheme.bodyMedium?.copyWith(
                              color: ZenColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          currentText,
                          key: const Key('goal-active-value'),
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (known)
                        Text(
                          GoalFormat.formatPercent(ratio),
                          key: const Key('goal-active-percent'),
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ZenColors.brandDeep,
                          ),
                        ),
                    ],
                  ),
                  if (!known) ...[
                    const SizedBox(height: 6),
                    Text(
                      GoalFormat.reasonCopy(snapshot.reasonCode),
                      key: const Key('goal-progress-reason'),
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (snapshot.isPartial)
                        const _InfoChip(
                          icon: Icons.timelapse,
                          label: 'Period in progress',
                        ),
                      if (snapshot.targetMet)
                        const _InfoChip(
                          icon: Icons.check_circle_outline,
                          label: 'Target met',
                        ),
                      _InfoChip(
                        icon: Icons.repeat,
                        label: GoalFormat.recurrenceLabel(goal.recurrence),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ZenOutlinedButton.icon(
                  key: const Key('goal-edit-button'),
                  onPressed: busy ? null : onEdit,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit goal'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ZenTextButton.icon(
                  key: const Key('goal-archive-button'),
                  onPressed: busy ? null : onArchive,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Archive goal'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static GoalPeriodType _periodFallback(Goal goal) =>
      GoalPeriodTypeToken.tryParse(goal.period) ?? GoalPeriodType.day;
}

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard({
    super.key,
    required this.title,
    required this.summary,
  });

  final String title;
  final GoalPeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final active = summary.activeGoal;
    final isWeekly = summary.periodType == GoalPeriodType.week;
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
              Text(
                GoalFormat.periodRangeLabel(summary.bounds),
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (active != null) ...[
            Text(
              active.goal.title.isEmpty ? 'Untitled goal' : active.goal.title,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              active.progressRatio == null
                  ? 'Progress not available yet · Target '
                        '${GoalFormat.formatWithUnit(active.targetValue, active.unit)}'
                  : '${GoalFormat.formatWithUnit(active.currentValue, active.unit)} of '
                        '${GoalFormat.formatWithUnit(active.targetValue, active.unit)} '
                        '· ${GoalFormat.formatPercent(active.progressRatio)}',
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 6),
          ],
          if (summary.completedGoals.isNotEmpty) ...[
            Text(
              'Completed: ${summary.completedGoals.length}',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final goal in summary.completedGoals)
              Text(
                '· ${goal.title.isEmpty ? 'Untitled goal' : goal.title}',
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            const SizedBox(height: 4),
          ],
          if (summary.archivedGoals.isNotEmpty) ...[
            Text(
              'Archived: ${summary.archivedGoals.length}',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final goal in summary.archivedGoals)
              Text(
                '· ${goal.title.isEmpty ? 'Untitled goal' : goal.title}',
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            const SizedBox(height: 4),
          ],
          if (summary.isEmpty)
            Text(
              isWeekly
                  ? 'No weekly goals or finished goals in this period yet.'
                  : 'No monthly goals or finished goals in this period yet.',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryGoalCard extends StatelessWidget {
  const _HistoryGoalCard({
    required this.goal,
    required this.busy,
    required this.onDelete,
  });

  final Goal goal;
  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final snapshot = GoalProgressSnapshot.stored(goal);
    final title = goal.title.isEmpty ? 'Untitled goal' : goal.title;
    final periodText = snapshot.periodBounds == null
        ? 'Period not set'
        : GoalFormat.periodRangeLabel(snapshot.periodBounds!);
    final meta =
        '${GoalFormat.typeLabel(goal.type)} · '
        '${GoalFormat.metricLabel(goal.metricKey)} · $periodText';
    final statusLine = goal.status == GoalStatus.completed
        ? 'Completed${goal.completedAt == null ? '' : ' ${GoalFormat.dateLabel(goal.completedAt!)}'}'
        : 'Archived';
    final progressLine = snapshot.progressRatio == null
        ? GoalFormat.reasonCopy(snapshot.reasonCode)
        : 'Recorded progress: ${GoalFormat.formatValue(snapshot.currentValue)} of '
              '${GoalFormat.formatWithUnit(snapshot.targetValue, snapshot.unit)} '
              '(${GoalFormat.formatPercent(snapshot.progressRatio)})';
    return ZenCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: goal.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statusLine,
            style: textTheme.bodySmall?.copyWith(
              color: goal.status == GoalStatus.completed
                  ? ZenColors.success
                  : ZenColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            progressLine,
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: ZenTextButton.icon(
              key: ValueKey<String>('goal-delete-${goal.id}'),
              onPressed: busy ? null : onDelete,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final GoalStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      GoalStatus.active => (ZenColors.brand, Icons.flag_outlined),
      GoalStatus.completed => (ZenColors.success, Icons.check_circle_outline),
      GoalStatus.archived => (ZenColors.muted, Icons.archive_outlined),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: color)),
          const SizedBox(width: 4),
          Text(
            GoalFormat.statusLabel(status),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 14, color: ZenColors.brandDeep),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsLoadingCard extends StatelessWidget {
  const _GoalsLoadingCard();

  @override
  Widget build(BuildContext context) {
    return ZenCard(
      key: const Key('goals-loading'),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.hourglass_empty, color: ZenColors.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Loading goals…',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsErrorCard extends StatelessWidget {
  const _GoalsErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const Key('goals-error'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.info_outline, color: ZenColors.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Goals are not available right now',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your local goal state could not be read. Try again; '
                      'nothing was changed.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton.icon(
            key: const Key('goals-retry-button'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

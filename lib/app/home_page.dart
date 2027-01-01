/// Production Home dashboard composing the Wave B feature modules.
///
/// The Home tab remains the default destination and now hosts the P2.4 monkey
/// avatar, the P2.5 Zen Coin scoreboard/spending view, the P2.8 active goal
/// and weekly/monthly summaries, the P2.7 progress charts (including the
/// canonical muscle-group heatmap), and the P2.11 weekly recap + inline
/// insight cards. All values are read from approved domain outputs and the
/// P2.10 engine; this page owns layout and refresh wiring only and never
/// computes metric, avatar, goal, or economy formulas.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../analytics/analytics.dart';
import '../data/repositories/analytics_source_repository.dart';
import '../data/repositories/economy_repository.dart';
import '../data/repositories/exercise_taxonomy_repository.dart';
import '../data/repositories/exercise_wiki_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/localization_repository.dart';
import '../data/repositories/repository_types.dart';
import '../data/repositories/weight_repository.dart';
import '../data/repositories/workout_session_repository.dart';
import '../data/repositories/workout_types.dart';
import '../domain/avatar/avatar_domain_service.dart';
import '../domain/avatar/avatar_types.dart';
import '../domain/avatar/monkey_appearance.dart';
import '../domain/economy/zen_economy_service.dart';
import '../domain/cardio/cardio_points.dart';
import '../domain/goals/goal_service.dart';
import '../features/avatar/monkey_avatar_module_page.dart';
import '../features/charts/charts_module_view.dart';
import '../features/economy/economy_scoreboard_page.dart';
import '../features/encouragement/encouragement_card.dart';
import '../features/goals/goals_module_view.dart';
import '../features/insights/insights.dart';
import '../features/progress/progress_page.dart';
import '../features/wiki/wiki_views.dart';
import '../theme/zen_animations.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';

/// Home tab with avatar, Zen Coin scoreboard, and muscle-group charts.
class HomePage extends StatefulWidget {
  /// Creates the production Home dashboard.
  const HomePage({
    super.key,
    required this.avatarService,
    required this.economyRepository,
    required this.economyService,
    required this.localDayService,
    required this.analyticsEngine,
    required this.exerciseTaxonomy,
    required this.goalRepository,
    required this.goalService,
    this.exerciseWiki,
    this.weightRepository,
    this.workoutSessionRepository,
    this.weightUnit = WeightUnit.kg,
    this.appearanceSeed = 0,
  });

  /// P2.4 avatar domain service.
  final AvatarDomainService avatarService;

  /// P2.5 local ledger repository.
  final EconomyRepository economyRepository;

  /// P2.5 economy service.
  final ZenEconomyService economyService;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// P2.10 analytics engine over production adapters.
  final AnalyticsEngine analyticsEngine;

  /// Approved canonical taxonomy read repository.
  final ExerciseTaxonomyRepository exerciseTaxonomy;

  /// P2.8 goals repository (reactive goal rows).
  final GoalRepository goalRepository;

  /// P2.8 D-08 goals domain service.
  final GoalService goalService;

  /// Optional local exercise/muscle wiki repository (P2.12). When present,
  /// heatmap cells open canonical muscle-group wiki sheets.
  final ExerciseWikiRepository? exerciseWiki;

  /// Optional local weight/body-composition repository (Phase 6).
  final WeightRepository? weightRepository;

  /// Optional workout session repository for cardio progress (Phase 6).
  final WorkoutSessionRepository? workoutSessionRepository;

  /// User's preferred weight display unit.
  final WeightUnit weightUnit;

  /// Stable per-profile seed for the data-driven monkey appearance.
  final int appearanceSeed;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<AvatarDerivedState?> _avatarStream;
  StreamSubscription<AnalyticsSourceInvalidation>? _invalidationSubscription;
  int _chartsGeneration = 0;
  bool _refreshingAvatar = false;
  Object? _avatarError;
  late Future<MonkeyActivitySnapshot> _monkeyActivityFuture;

  @override
  void initState() {
    super.initState();
    _avatarStream = widget.avatarService.watchState();
    _monkeyActivityFuture = _loadMonkeyActivity();
    _invalidationSubscription = widget.analyticsEngine.source.invalidations
        .listen(
          (_) {
            if (!mounted) return;
            setState(() {
              _chartsGeneration++;
              _monkeyActivityFuture = _loadMonkeyActivity();
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            // Chart refresh stays on the last local data; retry is available.
          },
        );
  }

  Future<MonkeyActivitySnapshot> _loadMonkeyActivity() async {
    final today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    var streak = 0;
    var completedPractice = 0;
    try {
      final scoreboard = await widget.economyRepository.readScoreboard(
        today: today,
      );
      streak = scoreboard.currentWorkoutStreak;
      completedPractice = scoreboard.completedPracticeCount;
    } catch (_) {
      // Appearance falls back to empty scoreboard activity.
    }
    var strength = 0;
    var cardio = 0;
    var mobility = 0;
    var other = 0;
    final repository = widget.workoutSessionRepository;
    if (repository != null) {
      try {
        final startUtc = DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).subtract(const Duration(days: 29));
        final sessions = await repository
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(startUtc.year, startUtc.month, startUtc.day),
                end: today,
              ),
            )
            .first;
        for (final session in sessions) {
          switch (session.kind) {
            case WorkoutKind.strength:
              strength++;
            case WorkoutKind.cardio:
              cardio++;
            case WorkoutKind.mobility:
              mobility++;
            case WorkoutKind.other:
              other++;
          }
        }
      } catch (_) {
        // Activity counts are visual-only and optional.
      }
    }
    return MonkeyActivitySnapshot(
      workoutStreak: streak,
      completedPracticeCount: completedPractice,
      strengthSessions: strength,
      cardioSessions: cardio,
      mobilitySessions: mobility,
      otherSessions: other,
    );
  }

  @override
  void dispose() {
    unawaited(_invalidationSubscription?.cancel());
    super.dispose();
  }

  Future<void> _refreshAvatar() async {
    if (_refreshingAvatar) return;
    setState(() {
      _refreshingAvatar = true;
      _avatarError = null;
    });
    try {
      await widget.avatarService.recompute();
    } catch (error) {
      if (mounted) {
        setState(() => _avatarError = error);
      }
    } finally {
      if (mounted) {
        setState(() => _refreshingAvatar = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('home-dashboard'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenPageHeading(
            title: 'Home',
            subtitle:
                'Your local practice at a glance. Nothing here leaves this '
                'device.',
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: const ZenSectionTitle('Monkey avatar'),
          ),
          const SizedBox(height: 4),
          Text(
            'A calm companion shaped by your recent logs. Missing data '
            'stays visible as not enough data.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          KeyedSubtree(
            key: const Key('home-avatar-section'),
            child: StreamBuilder<AvatarDerivedState?>(
              stream: _avatarStream,
              builder: (context, snapshot) {
                return FutureBuilder<MonkeyActivitySnapshot>(
                  future: _monkeyActivityFuture,
                  builder: (context, activitySnapshot) {
                    return MonkeyAvatarModuleView(
                      state: snapshot.data,
                      loading: _refreshingAvatar,
                      error: snapshot.hasError ? snapshot.error : _avatarError,
                      onRefresh: _refreshAvatar,
                      appearanceSeed: widget.appearanceSeed,
                      activity:
                          activitySnapshot.data ?? MonkeyActivitySnapshot.empty,
                    );
                  },
                );
              },
            ),
          ),
          if (widget.weightRepository != null &&
              widget.workoutSessionRepository != null) ...[
            const SizedBox(height: 20),
            _ProgressQuickCard(
              weightRepository: widget.weightRepository!,
              sessionRepository: widget.workoutSessionRepository!,
              localDayService: widget.localDayService,
              weightUnit: widget.weightUnit,
            ),
          ],
          const SizedBox(height: 16),
          EncouragementCard(
            engine: widget.analyticsEngine,
            localDayService: widget.localDayService,
            refreshToken: _chartsGeneration,
          ),
          const SizedBox(height: 28),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 20),
          KeyedSubtree(
            key: const Key('home-economy-section'),
            child: EconomyModuleView(
              embedded: true,
              economyRepository: widget.economyRepository,
              economyService: widget.economyService,
              localDayService: widget.localDayService,
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 20),
          KeyedSubtree(
            key: const Key('home-goals-section'),
            child: GoalsModuleView(
              embedded: true,
              goalRepository: widget.goalRepository,
              goalService: widget.goalService,
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 20),
          KeyedSubtree(
            key: const Key('home-charts-section'),
            child: ChartsModuleView(
              key: ValueKey<String>('charts-generation-$_chartsGeneration'),
              engine: widget.analyticsEngine,
              taxonomyRepository: widget.exerciseTaxonomy,
              locale: kDefaultLocale,
              onOpenMuscleGroup: widget.exerciseWiki == null
                  ? null
                  : (groupId) {
                      showMuscleGroupWikiSheet(
                        context,
                        repository: widget.exerciseWiki!,
                        groupId: groupId,
                        locale: kDefaultLocale,
                      );
                    },
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 20),
          KeyedSubtree(
            key: const Key('home-weekly-recap-section'),
            child: WeeklyRecapView(
              key: ValueKey<String>(
                'weekly-recap-generation-$_chartsGeneration',
              ),
              engine: widget.analyticsEngine,
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1, color: ZenColors.line),
          const SizedBox(height: 20),
          KeyedSubtree(
            key: const Key('home-insights-section'),
            child: InsightCardsView(
              key: ValueKey<String>('insights-generation-$_chartsGeneration'),
              engine: widget.analyticsEngine,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressQuickCard extends StatefulWidget {
  const _ProgressQuickCard({
    required this.weightRepository,
    required this.sessionRepository,
    required this.localDayService,
    required this.weightUnit,
  });

  final WeightRepository weightRepository;
  final WorkoutSessionRepository sessionRepository;
  final LocalDayService localDayService;
  final WeightUnit weightUnit;

  @override
  State<_ProgressQuickCard> createState() => _ProgressQuickCardState();
}

class _ProgressQuickCardState extends State<_ProgressQuickCard> {
  late final LocalDate _today;
  late final Stream<List<WeightEntry>> _weightStream;
  late final Stream<List<WorkoutSession>> _sessionStream;

  @override
  void initState() {
    super.initState();
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _weightStream = widget.weightRepository.watchEntries();
    _sessionStream = widget.sessionRepository.watchSessions(
      dateRange: LocalDateRange(start: _homeAddDays(_today, -6), end: _today),
    );
  }

  Future<void> _open() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProgressPage(
          weightRepository: widget.weightRepository,
          sessionRepository: widget.sessionRepository,
          localDayService: widget.localDayService,
          preferredWeightUnit: widget.weightUnit,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const ValueKey('home.progress.card'),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('home.progress.open'),
          borderRadius: BorderRadius.circular(20),
          onTap: _open,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.monitor_heart_outlined,
                      color: ZenColors.brand,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Body & cardio progress',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Weight, body fat, muscle density, lean mass, and cardio points.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StreamBuilder<List<WeightEntry>>(
                        stream: _weightStream,
                        builder: (context, snapshot) {
                          final entries = snapshot.data;
                          final latest = entries == null || entries.isEmpty
                              ? null
                              : entries.last;
                          return _MiniStat(
                            label: 'Latest weight',
                            value: latest == null
                                ? '—'
                                : '${latest.weightIn(widget.weightUnit).toStringAsFixed(1)} '
                                      '${widget.weightUnit.name}',
                            numericValue: latest?.weightIn(widget.weightUnit),
                            numberFormatter: (value) =>
                                '${value.toDouble().toStringAsFixed(1)} '
                                '${widget.weightUnit.name}',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StreamBuilder<List<WorkoutSession>>(
                        stream: _sessionStream,
                        builder: (context, snapshot) {
                          final sessions = snapshot.data;
                          if (sessions == null) {
                            return const _MiniStat(
                              label: 'Cardio · 7 days',
                              value: '…',
                            );
                          }
                          final summary = buildCardioPointsSummary(
                            sessions: sessions,
                            today: _today,
                          );
                          return _MiniStat(
                            label: 'Cardio · 7 days',
                            value:
                                '${summary.last7Points.round()} pts · '
                                '${summary.last7Minutes} min',
                            numericValue: summary.last7Points,
                            numberFormatter: (value) =>
                                '${value.round()} pts · '
                                '${summary.last7Minutes} min',
                          );
                        },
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
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    this.numericValue,
    this.numberFormatter,
  });

  final String label;
  final String value;
  final num? numericValue;
  final String Function(num value)? numberFormatter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.labelLarge?.copyWith(
      color: ZenColors.brandDeep,
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
        ),
        const SizedBox(height: 2),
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
      ],
    );
  }
}

LocalDate _homeAddDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

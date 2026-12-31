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
import '../domain/avatar/avatar_domain_service.dart';
import '../domain/avatar/avatar_types.dart';
import '../domain/economy/zen_economy_service.dart';
import '../domain/goals/goal_service.dart';
import '../features/avatar/monkey_avatar_module_page.dart';
import '../features/charts/charts_module_view.dart';
import '../features/economy/economy_scoreboard_page.dart';
import '../features/goals/goals_module_view.dart';
import '../features/insights/insights.dart';
import '../features/wiki/wiki_views.dart';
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

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<AvatarDerivedState?> _avatarStream;
  StreamSubscription<AnalyticsSourceInvalidation>? _invalidationSubscription;
  int _chartsGeneration = 0;
  bool _refreshingAvatar = false;
  Object? _avatarError;

  @override
  void initState() {
    super.initState();
    _avatarStream = widget.avatarService.watchState();
    _invalidationSubscription = widget.analyticsEngine.source.invalidations
        .listen(
          (_) {
            if (!mounted) return;
            setState(() => _chartsGeneration++);
          },
          onError: (Object error, StackTrace stackTrace) {
            // Chart refresh stays on the last local data; retry is available.
          },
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
            'A calm companion shaped by recent manual logs. Missing data '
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
                return MonkeyAvatarModuleView(
                  state: snapshot.data,
                  loading: _refreshingAvatar,
                  error: snapshot.hasError ? snapshot.error : _avatarError,
                  onRefresh: _refreshAvatar,
                );
              },
            ),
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

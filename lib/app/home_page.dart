/// Production Home dashboard composing the Wave B feature modules.
///
/// The Home tab remains the default destination. Its sections are lazy-built
/// as they approach the viewport and reveal once: a compact Today summary, a
/// Recent hub with last-5 ledger/log timelines, daily reflection, the P2.4
/// monkey avatar, P2.8 goals, P2.7 charts/heatmap, weekly recap, and P2.11
/// insights. The full P2.5 economy page is reached from the Recent ledger tab.
/// All values are read from approved domain outputs and the P2.10 engine; this
/// page owns layout and refresh wiring only and never computes metric, avatar,
/// goal, or economy formulas.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../analytics/analytics.dart';
import '../data/repositories/analytics_source_repository.dart';
import '../data/repositories/economy_repository.dart';
import '../data/repositories/exercise_taxonomy_repository.dart';
import '../data/repositories/exercise_wiki_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/repositories/hydration_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/localization_repository.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/quote_repository.dart';
import '../data/repositories/repository_types.dart';
import '../data/repositories/sleep_repository.dart';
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
import '../features/encouragement/encouragement_card.dart';
import '../features/goals/goals_module_view.dart';
import '../features/milestones/daily_quote_card.dart';
import '../features/milestones/quotes_library_page.dart';
import '../features/insights/insights.dart';
import '../features/progress/progress_page.dart';
import '../features/wiki/wiki_views.dart';
import '../theme/zen_animations.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';
import '../theme/zen_buttons.dart';
import 'home_recent_hub.dart';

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
    required this.quoteRepository,
    this.exerciseWiki,
    this.weightRepository,
    this.workoutSessionRepository,
    this.mealRepository,
    this.sleepRepository,
    this.hydrationRepository,
    this.weightUnit = WeightUnit.kg,
    this.appearanceSeed = 0,
    this.onStartWorkout,
    this.onLogMeal,
    this.onAddWater,
    this.onOpenSharedRoom,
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

  /// Local accepted quote repository used by the daily reflection card.
  final QuoteRepository quoteRepository;

  /// Optional local exercise/muscle wiki repository (P2.12). When present,
  /// heatmap cells open canonical muscle-group wiki sheets.
  final ExerciseWikiRepository? exerciseWiki;

  /// Optional local weight/body-composition repository (Phase 6).
  final WeightRepository? weightRepository;

  /// Optional workout session repository for cardio progress (Phase 6).
  final WorkoutSessionRepository? workoutSessionRepository;

  /// Optional local meal repository for the Recent logs timeline.
  final MealRepository? mealRepository;

  /// Optional local sleep repository for the Recent logs timeline.
  final SleepRepository? sleepRepository;

  /// Optional local hydration repository for the Recent logs timeline.
  final HydrationRepository? hydrationRepository;

  /// User's preferred weight display unit.
  final WeightUnit weightUnit;

  /// Stable per-profile seed for the data-driven monkey appearance.
  final int appearanceSeed;

  /// Opens the dedicated workout focus mode from the Home quick action.
  final VoidCallback? onStartWorkout;

  /// Opens the meal color editor from the Home quick action.
  final VoidCallback? onLogMeal;

  /// Logs one manual cup from the Home quick action.
  final VoidCallback? onAddWater;

  /// Opens the shared two-phone exercise room when supplied.
  final VoidCallback? onOpenSharedRoom;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<AvatarDerivedState?> _avatarStream;
  StreamSubscription<AnalyticsSourceInvalidation>? _invalidationSubscription;
  int _chartsGeneration = 0;
  bool _refreshingAvatar = false;
  Object? _avatarError;
  late Future<_HomeGlance> _glanceFuture;

  @override
  void initState() {
    super.initState();
    _avatarStream = widget.avatarService.watchState();
    _glanceFuture = _loadHomeGlance();
    _invalidationSubscription = widget.analyticsEngine.source.invalidations
        .listen(
          (_) {
            if (!mounted) return;
            setState(() {
              _chartsGeneration++;
              _glanceFuture = _loadHomeGlance();
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            // Chart refresh stays on the last local data; retry is available.
          },
        );
  }

  Future<_HomeGlance> _loadHomeGlance() async {
    final today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    int? balance;
    int? streak;
    var completedPractice = 0;
    try {
      final scoreboard = await widget.economyRepository.readScoreboard(
        today: today,
      );
      balance = scoreboard.balance;
      streak = scoreboard.currentWorkoutStreak;
      completedPractice = scoreboard.completedPracticeCount;
    } catch (_) {
      // Leave header values unknown instead of presenting a false zero.
    }
    var strength = 0;
    var cardio = 0;
    var mobility = 0;
    var other = 0;
    var recentSessions = const <WorkoutSession>[];
    int? sessionsLast7;
    int? minutesLast7;
    int? sessionsWithDurationLast7;
    final repository = widget.workoutSessionRepository;
    if (repository != null) {
      try {
        final startDate = _homeAddDays(today, -29);
        final sessions = await repository
            .watchSessions(
              dateRange: LocalDateRange(start: startDate, end: today),
            )
            .first;
        final weekStart = _homeAddDays(today, -6);
        final recent = <WorkoutSession>[];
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
          if (session.localDate.isBefore(weekStart) ||
              session.localDate.isAfter(today)) {
            continue;
          }
          final detail = await repository.readSession(session.id);
          if (detail == null) continue;
          // An empty in-progress row is not a completed/logged session for
          // the header or momentum card. Rows with time or any completed set
          // remain honest, including owner-imported sessions without timers.
          if (detail.session.durationMin == null &&
              !detail.sets.any((set) => set.isCompleted)) {
            continue;
          }
          recent.add(detail.session);
        }
        recentSessions = List.unmodifiable(recent);
        sessionsLast7 = recent.length;
        var minutes = 0;
        var withDuration = 0;
        for (final session in recent) {
          final duration = session.durationMin;
          if (duration != null) {
            minutes += duration;
            withDuration++;
          }
        }
        minutesLast7 = minutes;
        sessionsWithDurationLast7 = withDuration;
      } catch (_) {
        // Session data is unavailable; keep these values unknown.
      }
    }
    return _HomeGlance(
      activity: MonkeyActivitySnapshot(
        workoutStreak: streak ?? 0,
        completedPracticeCount: completedPractice,
        strengthSessions: strength,
        cardioSessions: cardio,
        mobilitySessions: mobility,
        otherSessions: other,
      ),
      balance: balance,
      currentWorkoutStreak: streak,
      sessionsLast7: sessionsLast7,
      minutesLast7: minutesLast7,
      sessionsWithDurationLast7: sessionsWithDurationLast7,
      recentSessions: recentSessions,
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

  Future<void> _openProgress(int initialTabIndex) async {
    final weight = widget.weightRepository;
    final sessions = widget.workoutSessionRepository;
    if (weight == null || sessions == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProgressPage(
          weightRepository: weight,
          sessionRepository: sessions,
          localDayService: widget.localDayService,
          preferredWeightUnit: widget.weightUnit,
          initialTabIndex: initialTabIndex,
          analyticsEngine: widget.analyticsEngine,
        ),
      ),
    );
  }

  Future<void> _openQuoteLibrary() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuotesLibraryPage(
          quoteRepository: widget.quoteRepository,
          initialLocale: kDefaultLocale,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    return FutureBuilder<_HomeGlance>(
      future: _glanceFuture,
      builder: (context, glanceSnapshot) {
        final glance = glanceSnapshot.data;
        final sections = <_HomeSectionSpec>[
          _HomeSectionSpec(
            id: 'header',
            builder: (context) => _HomeHeader(today: today),
          ),
          _HomeSectionSpec(
            id: 'today',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: _TodayHero(
                glance: glance,
                onStartWorkout: widget.onStartWorkout,
                onLogMeal: widget.onLogMeal,
                onAddWater: widget.onAddWater,
                onOpenSharedRoom: widget.onOpenSharedRoom,
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'recent',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: HomeRecentHub(
                economyRepository: widget.economyRepository,
                economyService: widget.economyService,
                localDayService: widget.localDayService,
                workoutSessionRepository: widget.workoutSessionRepository,
                mealRepository: widget.mealRepository,
                sleepRepository: widget.sleepRepository,
                hydrationRepository: widget.hydrationRepository,
                refreshToken: _chartsGeneration,
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'quote',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: DailyQuoteCard(
                key: const Key('home-daily-quote'),
                quoteRepository: widget.quoteRepository,
                localDayService: widget.localDayService,
                locale: kDefaultLocale,
                onBrowseAll: _openQuoteLibrary,
              ),
            ),
          ),
          if (widget.workoutSessionRepository != null)
            _HomeSectionSpec(
              id: 'momentum',
              builder: (context) => Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: _WorkoutMomentumCard(
                  key: const Key('home.workout.momentum'),
                  glance: glance,
                  today: today,
                  onOpenTrends: () => _openProgress(2),
                ),
              ),
            ),
          _HomeSectionSpec(
            id: 'avatar',
            builder: (context) {
              final textTheme = Theme.of(context).textTheme;
              return Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: const ZenSectionTitle('Monkey avatar'),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'A calm companion shaped by your recent logs. Missing '
                      'data stays visible as not enough data.',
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
                            error: snapshot.hasError
                                ? snapshot.error
                                : _avatarError,
                            onRefresh: _refreshAvatar,
                            appearanceSeed: widget.appearanceSeed,
                            activity:
                                glance?.activity ??
                                MonkeyActivitySnapshot.empty,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (widget.weightRepository != null &&
              widget.workoutSessionRepository != null)
            _HomeSectionSpec(
              id: 'progress',
              builder: (context) => Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _ProgressQuickCard(
                  weightRepository: widget.weightRepository!,
                  sessionRepository: widget.workoutSessionRepository!,
                  localDayService: widget.localDayService,
                  weightUnit: widget.weightUnit,
                  analyticsEngine: widget.analyticsEngine,
                ),
              ),
            ),
          _HomeSectionSpec(
            id: 'encouragement',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: EncouragementCard(
                engine: widget.analyticsEngine,
                localDayService: widget.localDayService,
                refreshToken: _chartsGeneration,
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'goals',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: KeyedSubtree(
                key: const Key('home-goals-section'),
                child: GoalsModuleView(
                  embedded: true,
                  goalRepository: widget.goalRepository,
                  goalService: widget.goalService,
                ),
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'charts',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: KeyedSubtree(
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
            ),
          ),
          _HomeSectionSpec(
            id: 'weekly-recap',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: KeyedSubtree(
                key: const Key('home-weekly-recap-section'),
                child: WeeklyRecapView(
                  key: ValueKey<String>(
                    'weekly-recap-generation-$_chartsGeneration',
                  ),
                  engine: widget.analyticsEngine,
                ),
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'insights',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KeyedSubtree(
                key: const Key('home-insights-section'),
                child: InsightCardsView(
                  key: ValueKey<String>(
                    'insights-generation-$_chartsGeneration',
                  ),
                  engine: widget.analyticsEngine,
                ),
              ),
            ),
          ),
          _HomeSectionSpec(
            id: 'footer',
            builder: (context) => Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: ZenColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Everything here stays on this device.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ];

        return CustomScrollView(
          key: const Key('home-dashboard'),
          cacheExtent: 400,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final section = sections[index];
                    return _HomeLazySection(
                      key: ValueKey<String>('home-section-${section.id}'),
                      builder: section.builder,
                    );
                  },
                  childCount: sections.length,
                  addAutomaticKeepAlives: true,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One lazily mounted Home section.
final class _HomeSectionSpec {
  const _HomeSectionSpec({required this.id, required this.builder});

  final String id;
  final WidgetBuilder builder;
}

/// Keeps a Home section alive after its first lazy build and reveals it once.
class _HomeLazySection extends StatefulWidget {
  const _HomeLazySection({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<_HomeLazySection> createState() => _HomeLazySectionState();
}

class _HomeLazySectionState extends State<_HomeLazySection>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ZenReveal(
      duration: const Duration(milliseconds: 380),
      beginOffset: const Offset(0, 0.025),
      beginScale: 1,
      child: widget.builder(context),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.today});

  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _homeDateLabel(today).toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              'Home',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Today, at a glance. All data stays on this device.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact local summary loaded once for the header, momentum card, and the
/// data-driven monkey appearance.
final class _HomeGlance {
  const _HomeGlance({
    required this.activity,
    required this.balance,
    required this.currentWorkoutStreak,
    required this.sessionsLast7,
    required this.minutesLast7,
    required this.sessionsWithDurationLast7,
    required this.recentSessions,
  });

  final MonkeyActivitySnapshot activity;
  final int? balance;
  final int? currentWorkoutStreak;
  final int? sessionsLast7;
  final int? minutesLast7;
  final int? sessionsWithDurationLast7;
  final List<WorkoutSession> recentSessions;
}

const List<String> _homeWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _homeMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _homeDateLabel(LocalDate date) {
  final weekday = DateTime.utc(date.year, date.month, date.day).weekday;
  final month = date.month >= 1 && date.month <= 12
      ? _homeMonths[date.month - 1]
      : '${date.month}';
  return '${_homeWeekdays[weekday - 1]} · $month ${date.day}';
}

String _homeWeekdayShort(LocalDate date) {
  final weekday = DateTime.utc(date.year, date.month, date.day).weekday;
  return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({
    required this.glance,
    this.onStartWorkout,
    this.onLogMeal,
    this.onAddWater,
    this.onOpenSharedRoom,
  });

  final _HomeGlance? glance;
  final VoidCallback? onStartWorkout;
  final VoidCallback? onLogMeal;
  final VoidCallback? onAddWater;
  final VoidCallback? onOpenSharedRoom;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasQuickActions =
        onStartWorkout != null ||
        onLogMeal != null ||
        onAddWater != null ||
        onOpenSharedRoom != null;
    return Container(
      key: const ValueKey('home.today.hero'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D4A3C), Color(0xFF1C3329), Color(0xFF13241D)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3313241D),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  size: 20,
                  color: ZenColors.focusAccent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TODAY',
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.64),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your practice, in focus',
                      style: textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Streak',
                  numericValue: glance?.currentWorkoutStreak,
                  formatter: (value) => '${value.round()} days',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroStat(
                  icon: Icons.monetization_on_outlined,
                  label: 'Zen coins',
                  numericValue: glance?.balance,
                  formatter: (value) => '${value.round()}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroStat(
                  icon: Icons.event_available_rounded,
                  label: 'Last 7 days',
                  numericValue: glance?.sessionsLast7,
                  formatter: (value) => '${value.round()}',
                ),
              ),
            ],
          ),
          if (hasQuickActions) ...[
            const SizedBox(height: 18),
            if (onStartWorkout != null)
              ZenFilledButton.icon(
                key: const ValueKey('home.quick.start'),
                onPressed: onStartWorkout,
                style: FilledButton.styleFrom(
                  backgroundColor: ZenColors.focusAccent,
                  foregroundColor: ZenColors.focusCanvas,
                  minimumSize: const Size.fromHeight(54),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start workout'),
              ),
            if (onLogMeal != null || onAddWater != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (onLogMeal != null)
                    Expanded(
                      child: _HeroSecondaryAction(
                        key: const ValueKey('home.quick.meal'),
                        icon: Icons.restaurant_outlined,
                        label: 'Log meal',
                        onTap: onLogMeal!,
                      ),
                    ),
                  if (onLogMeal != null && onAddWater != null)
                    const SizedBox(width: 8),
                  if (onAddWater != null)
                    Expanded(
                      child: _HeroSecondaryAction(
                        key: const ValueKey('home.quick.water'),
                        icon: Icons.water_drop_outlined,
                        label: 'Add water',
                        onTap: onAddWater!,
                      ),
                    ),
                ],
              ),
            ],
            if (onOpenSharedRoom != null) ...[
              const SizedBox(height: 10),
              _HeroSecondaryAction(
                key: const ValueKey('home.quick.shared-room'),
                icon: Icons.people_alt_outlined,
                label: 'Shared exercise room',
                onTap: onOpenSharedRoom!,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.icon,
    required this.label,
    required this.numericValue,
    required this.formatter,
  });

  final IconData icon;
  final String label;
  final num? numericValue;
  final String Function(num value) formatter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.titleLarge?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w800,
      height: 1.05,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 15, color: ZenColors.focusAccent),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.64),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (numericValue != null)
            ZenAnimatedNumber(
              value: numericValue!,
              formatter: formatter,
              style: style,
            )
          else
            Text('—', style: style),
        ],
      ),
    );
  }
}

class _HeroSecondaryAction extends StatelessWidget {
  const _HeroSecondaryAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ZenOutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _WorkoutMomentumCard extends StatelessWidget {
  const _WorkoutMomentumCard({
    super.key,
    required this.glance,
    required this.today,
    required this.onOpenTrends,
  });

  final _HomeGlance? glance;
  final LocalDate today;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sessionsKnown = glance?.sessionsLast7 != null;
    final hasDuration = (glance?.sessionsWithDurationLast7 ?? 0) > 0;
    return ZenCard(
      key: const ValueKey('home.workout.momentum'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  size: 19,
                  color: ZenColors.brand,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Workout momentum',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Your last 7 days, kept on this device.',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'View workout trends',
                onPressed: onOpenTrends,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MomentumStat(
                  label: 'Sessions',
                  value: glance?.sessionsLast7?.toString() ?? '—',
                  numericValue: glance?.sessionsLast7,
                  formatter: (value) => '${value.round()}',
                  note: sessionsKnown ? 'logged sessions' : 'unavailable',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MomentumStat(
                  label: 'Minutes',
                  value: hasDuration ? '${glance!.minutesLast7} min' : '—',
                  numericValue: hasDuration ? glance!.minutesLast7 : null,
                  formatter: (value) => '${value.round()} min',
                  note: !sessionsKnown
                      ? 'unavailable'
                      : hasDuration
                      ? 'app-tracked'
                      : 'timer not recorded',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 70,
            child: _MiniWeekBars(
              today: today,
              sessions: glance?.recentSessions ?? const [],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                size: 16,
                color: ZenColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'See weekly sets, minutes, and volume in Progress.',
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ),
              ZenTextButton(
                key: const ValueKey('home.workout.trends'),
                onPressed: onOpenTrends,
                child: const Text('See trends'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MomentumStat extends StatelessWidget {
  const _MomentumStat({
    required this.label,
    required this.value,
    required this.numericValue,
    required this.formatter,
    required this.note,
  });

  final String label;
  final String value;
  final num? numericValue;
  final String Function(num value) formatter;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: ZenColors.brandDeep,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
          if (numericValue != null)
            ZenAnimatedNumber(
              value: numericValue!,
              formatter: formatter,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MiniWeekBars extends StatelessWidget {
  const _MiniWeekBars({required this.today, required this.sessions});

  final LocalDate today;
  final List<WorkoutSession> sessions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final days = [
      for (var offset = 6; offset >= 0; offset--) _homeAddDays(today, -offset),
    ];
    final counts = <String, int>{};
    for (final session in sessions) {
      counts[session.localDate.iso8601] =
          (counts[session.localDate.iso8601] ?? 0) + 1;
    }
    final values = [for (final day in days) counts[day.iso8601] ?? 0];
    final maxCount = values.fold<int>(
      1,
      (max, value) => value > max ? value : max,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var index = 0; index < days.length; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('source-${today.iso8601}-$index'),
                        tween: Tween<double>(
                          begin: 0,
                          end: values[index] == 0
                              ? 0.12
                              : values[index] / maxCount,
                        ),
                        duration:
                            (MediaQuery.maybeOf(context)?.disableAnimations ??
                                false)
                            ? Duration.zero
                            : const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (context, height, child) {
                          return Container(
                            height: 8 + height * 44,
                            width: 16,
                            decoration: BoxDecoration(
                              color: values[index] == 0
                                  ? ZenColors.surfaceWarm
                                  : ZenColors.brand,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _homeWeekdayShort(days[index]),
                    style: textTheme.labelSmall?.copyWith(
                      color: ZenColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ProgressQuickCard extends StatefulWidget {
  const _ProgressQuickCard({
    required this.weightRepository,
    required this.sessionRepository,
    required this.localDayService,
    required this.weightUnit,
    required this.analyticsEngine,
  });

  final WeightRepository weightRepository;
  final WorkoutSessionRepository sessionRepository;
  final LocalDayService localDayService;
  final WeightUnit weightUnit;
  final AnalyticsEngine analyticsEngine;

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
          analyticsEngine: widget.analyticsEngine,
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

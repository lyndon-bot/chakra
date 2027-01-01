import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/repositories/economy_repository.dart';
import '../data/repositories/exercise_library_repository.dart';
import '../data/repositories/exercise_taxonomy_repository.dart';
import '../data/repositories/exercise_wiki_repository.dart';
import '../data/repositories/hydration_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/local_profile_reset.dart';
import '../data/repositories/localization_repository.dart';
import '../domain/hydration/hydration_service.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/sleep_repository.dart';
import '../data/repositories/usage_event_repository.dart';
import '../data/repositories/workout_plan_repository.dart';
import '../data/repositories/workout_session_repository.dart';
import '../domain/avatar/monkey_appearance.dart';
import '../features/feedback/zen_activity_scope.dart';
import '../features/milestones/milestones_quotes_page.dart';
import '../features/nutrition/meal_editor_page.dart';
import '../features/nutrition/nutrition_module_page.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/profile_settings_page.dart';
import '../features/sleep_water/sleep_water_module_page.dart';
import '../features/workout/workout_module_page.dart';
import '../features/workout/workout_session_page.dart';
import '../features/workout/workout_vocabulary.dart';
import '../theme/zen_tokens.dart';
import 'app_screens.dart';
import 'home_page.dart';
import 'zen_monkey_integrations.dart';

/// Production app shell with five top-level destinations.
///
/// P2.0 establishes the shell and Profile/settings flow; the Training,
/// Nutrition, and Wellbeing tabs host the merged P2.1–P2.3 module pages. The
/// Home dashboard hosts the integrated P2.4 avatar, P2.5 Zen Coin scoreboard,
/// and P2.7 charts, while the Profile tab embeds the P2.6 milestone/quote
/// cards. All content stays local to the device.
class AppShell extends StatefulWidget {
  /// Creates the shell for the current local [profile].
  const AppShell({
    super.key,
    required this.profile,
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
    required this.localDayService,
    required this.exerciseLibrary,
    required this.exerciseTaxonomy,
    required this.workoutPlanRepository,
    required this.workoutSessionRepository,
    required this.mealRepository,
    required this.sleepRepository,
    required this.hydrationRepository,
    required this.integrations,
    this.workoutVocabulary,
    this.workoutCatalog,
    this.exerciseWiki,
  });

  /// Current local profile (drives the Profile tab).
  final UserProfile profile;

  /// Local profile repository.
  final ProfileRepository profileRepository;

  /// Local usage-event repository.
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability.
  final LocalProfileReset profileReset;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Approved exercise library read repository (P2.1).
  final ExerciseLibraryRepository exerciseLibrary;

  /// Approved exercise taxonomy read repository (P2.1).
  final ExerciseTaxonomyRepository exerciseTaxonomy;

  /// Workout plan repository (P2.1).
  final WorkoutPlanRepository workoutPlanRepository;

  /// Workout session repository (P2.1).
  final WorkoutSessionRepository workoutSessionRepository;

  /// Meal repository (P2.2).
  final MealRepository mealRepository;

  /// Sleep log repository (P2.3).
  final SleepRepository sleepRepository;

  /// Hydration log repository (P2.3).
  final HydrationRepository hydrationRepository;

  /// Production Wave B analytics/avatar/economy/milestone integrations.
  final ZenMonkeyIntegrations integrations;

  /// Optional preloaded workout vocabulary (tests/embedding).
  final WorkoutVocabulary? workoutVocabulary;

  /// Optional preloaded workout taxonomy catalog (tests/embedding).
  final TaxonomyCatalog? workoutCatalog;

  /// Optional local exercise/muscle wiki repository (P2.12).
  final ExerciseWikiRepository? exerciseWiki;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  static const List<String> _screenIds = [
    AppScreens.home,
    AppScreens.training,
    AppScreens.nutrition,
    AppScreens.wellbeing,
    AppScreens.profile,
  ];
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recordScreen(_screenIds[_tabIndex]);
    _purgeExpired();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _purgeExpired();
    }
  }

  void _selectTab(int index) {
    if (index == _tabIndex) return;
    setState(() => _tabIndex = index);
    _recordScreen(_screenIds[index]);
  }

  Future<void> _recordScreen(String screenId) async {
    try {
      final now = widget.localDayService.nowUtc();
      await widget.usageEventRepository.recordScreenView(
        ScreenViewDraft(
          screenId: screenId,
          occurredAtUtc: now,
          localDate: widget.localDayService.localDateAt(now),
        ),
      );
    } catch (_) {
      // Local usage context is optional; it must never block navigation.
    }
  }

  Future<void> _purgeExpired() async {
    try {
      final now = widget.localDayService.nowUtc();
      await widget.usageEventRepository.purgeExpired(
        today: widget.localDayService.localDateAt(now),
      );
    } catch (_) {
      // Retention cleanup is best-effort and never blocks the app shell.
    }
  }

  void _openSettings() {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => ProfileSettingsPage(
            profile: widget.profile,
            profileRepository: widget.profileRepository,
            usageEventRepository: widget.usageEventRepository,
            profileReset: widget.profileReset,
            ownerJournalImporter: widget.integrations.ownerJournalImporter,
          ),
        ),
      ),
    );
  }

  Future<void> _openMealEditor() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MealEditorPage(
          mealRepository: widget.mealRepository,
          localDayService: widget.localDayService,
        ),
      ),
    );
  }

  Future<void> _addWaterCup() async {
    final activity = ZenActivityScope.maybeRead(context);
    final economy = activity?.economy;
    final hydrationService = HydrationService(
      hydrationRepository: widget.hydrationRepository,
      localDayService: widget.localDayService,
    );
    try {
      if (economy == null) {
        await hydrationService.logOneCup();
        activity?.feedback.confirmLogged();
      } else {
        final today = widget.localDayService.localDateAt(
          widget.localDayService.nowUtc(),
        );
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.hydrationTarget,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            await hydrationService.logOneCup();
            try {
              final day = await widget.hydrationRepository
                  .watchDay(today)
                  .first;
              await economy.processHydrationDay(day, profile: widget.profile);
            } catch (_) {
              // The cup was saved; reward processing is best-effort.
            }
          },
        );
      }
      if (!mounted) return;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add a cup right now.')),
      );
    }
  }

  Future<void> _openWorkoutMode() async {
    try {
      final vocabulary =
          widget.workoutVocabulary ?? await WorkoutVocabulary.load();
      final catalog =
          widget.workoutCatalog ??
          await widget.exerciseTaxonomy.readCatalog(locale: kDefaultLocale);
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => WorkoutSessionPage(
            sessionRepository: widget.workoutSessionRepository,
            planRepository: widget.workoutPlanRepository,
            library: widget.exerciseLibrary,
            catalog: catalog,
            localDayService: widget.localDayService,
            vocabulary: vocabulary,
            locale: kDefaultLocale,
            ownerImporter: widget.integrations.ownerJournalImporter,
            focusMode: true,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The workout content is unavailable right now.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        avatarService: widget.integrations.avatar,
        economyRepository: widget.integrations.economyRepository,
        economyService: widget.integrations.economy,
        localDayService: widget.localDayService,
        analyticsEngine: widget.integrations.engine,
        exerciseTaxonomy: widget.exerciseTaxonomy,
        goalRepository: widget.integrations.goalRepository,
        goalService: widget.integrations.goalService,
        quoteRepository: widget.integrations.quoteRepository,
        exerciseWiki: widget.exerciseWiki,
        weightRepository: widget.integrations.weightRepository,
        workoutSessionRepository: widget.workoutSessionRepository,
        weightUnit: widget.profile.weightUnit,
        appearanceSeed: monkeyAppearanceSeedForProfile(widget.profile),
        onStartWorkout: _openWorkoutMode,
        onLogMeal: _openMealEditor,
        onAddWater: _addWaterCup,
      ),
      WorkoutModulePage(
        exerciseLibrary: widget.exerciseLibrary,
        exerciseTaxonomy: widget.exerciseTaxonomy,
        planRepository: widget.workoutPlanRepository,
        sessionRepository: widget.workoutSessionRepository,
        localDayService: widget.localDayService,
        vocabulary: widget.workoutVocabulary,
        catalog: widget.workoutCatalog,
        wikiRepository: widget.exerciseWiki,
        ownerImporter: widget.integrations.ownerJournalImporter,
        avatarService: widget.integrations.avatar,
      ),
      NutritionModulePage(
        mealRepository: widget.mealRepository,
        localDayService: widget.localDayService,
      ),
      SleepWaterModuleView(
        sleepRepository: widget.sleepRepository,
        hydrationRepository: widget.hydrationRepository,
        profileRepository: widget.profileRepository,
        localDayService: widget.localDayService,
      ),
      ProfilePage(
        profile: widget.profile,
        onEdit: _openSettings,
        extraSection: KeyedSubtree(
          key: const Key('profile-milestones-section'),
          child: MilestonesQuotesView(
            embedded: true,
            milestoneRepository: widget.integrations.milestoneRepository,
            quoteRepository: widget.integrations.quoteRepository,
          ),
        ),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: ZenColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: _ZenTabStack(index: _tabIndex, children: pages),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: ZenColors.surface,
            border: Border(top: BorderSide(color: ZenColors.line, width: 0.8)),
            boxShadow: [
              BoxShadow(
                color: ZenColors.shadow,
                blurRadius: 24,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: _tabIndex,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: _selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.fitness_center_outlined),
                selectedIcon: Icon(Icons.fitness_center_rounded),
                label: 'Training',
              ),
              NavigationDestination(
                icon: Icon(Icons.restaurant_outlined),
                selectedIcon: Icon(Icons.restaurant_rounded),
                label: 'Nutrition',
              ),
              NavigationDestination(
                icon: Icon(Icons.self_improvement_outlined),
                selectedIcon: Icon(Icons.self_improvement_rounded),
                label: 'Wellbeing',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// State-preserving animated tab stack.
///
/// All five destinations remain mounted (like `IndexedStack`) so streams,
/// scroll positions, and in-progress local state survive tab changes. The
/// incoming destination fades/slides in; inactive destinations ignore pointer
/// events, hide semantics, and pause their tickers.
class _ZenTabStack extends StatelessWidget {
  const _ZenTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 260);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          Offstage(
            offstage: i != index,
            child: TickerMode(
              enabled: i == index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.018),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: children[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

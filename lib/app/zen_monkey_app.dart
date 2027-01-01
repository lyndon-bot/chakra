import 'dart:async';

import 'package:flutter/material.dart';

import '../data/repositories/exercise_library_repository.dart';
import '../data/repositories/exercise_taxonomy_repository.dart';
import '../data/repositories/exercise_wiki_repository.dart';
import '../data/repositories/hydration_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/local_profile_reset.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/sleep_repository.dart';
import '../data/repositories/usage_event_repository.dart';
import '../data/repositories/workout_plan_repository.dart';
import '../data/repositories/workout_session_repository.dart';
import '../features/feedback/activity_feedback_overlay.dart';
import '../features/feedback/feedback_service.dart';
import '../features/feedback/feedback_settings.dart';
import '../features/animations/app_launch_reveal.dart';
import '../features/feedback/zen_activity_scope.dart';
import '../features/milestones/boot_quote_loading_view.dart';
import '../features/notifications/daily_wisdom_notification_service.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/tutorial/first_use_tutorial.dart';
import '../features/workout/workout_vocabulary.dart';
import '../theme/zen_sound_scope.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';
import 'app_shell.dart';
import 'zen_monkey_integrations.dart';
import '../theme/zen_buttons.dart';

/// Production Zen Monkey app.
///
/// Opens directly into the local profile gate: onboarding when no profile row
/// exists, the app shell once a profile is saved. There is no review gate and
/// no network path.
class ZenMonkeyApp extends StatefulWidget {
  /// Creates the production app with injected local repositories.
  const ZenMonkeyApp({
    super.key,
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
    this.onTimeZoneChanged,
    this.workoutVocabulary,
    this.workoutCatalog,
    this.exerciseWiki,
    this.feedbackService,
    this.dailyWisdomNotifications,
    this.soundHandler,
    this.showLaunchReveal = false,
  });

  /// Local profile repository (source of truth for onboarding vs shell).
  final ProfileRepository profileRepository;

  /// Local usage-event repository.
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability used by settings.
  final LocalProfileReset profileReset;

  /// Shared local-day service used by the shell.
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

  /// Keeps a mutable local-day service in sync with the saved timezone.
  final ValueChanged<String>? onTimeZoneChanged;

  /// Optional preloaded workout vocabulary (tests/embedding). When null the
  /// workout module loads the approved local asset as usual.
  final WorkoutVocabulary? workoutVocabulary;

  /// Optional preloaded workout taxonomy catalog (tests/embedding). When null
  /// the workout module loads it through [exerciseTaxonomy].
  final TaxonomyCatalog? workoutCatalog;

  /// Optional local exercise/muscle wiki repository (P2.12). When null, P2.1
  /// library/detail surfaces remain wiki-free.
  final ExerciseWikiRepository? exerciseWiki;

  /// Optional shared F-020 feedback service.
  ///
  /// Production passes the `shared_preferences`-backed service constructed in
  /// `main.dart`. When omitted (tests/embedding), the app uses an in-memory
  /// no-platform service so widget tests stay hermetic and silent.
  final FeedbackService? feedbackService;

  /// Optional F-022 opt-in local daily-wisdom notification service.
  ///
  /// Production passes the `shared_preferences`/local-notification-backed
  /// service constructed in `main.dart`. When omitted (tests/embedding) the
  /// Profile → Edit profile & settings reminder section stays hidden and no
  /// notification platform calls are made.
  final DailyWisdomNotificationService? dailyWisdomNotifications;

  /// Optional T6 interaction-sound handler.
  ///
  /// Production `main.dart` attaches the native channel-backed service. When
  /// omitted (tests/embedding), all widgets stay silent.
  final ZenSoundHandler? soundHandler;

  /// Whether to play the T6 app-open garden reveal.
  ///
  /// `main.dart` enables it for production launches. It defaults to false for
  /// widget tests and embedding harnesses that need to interact immediately.
  final bool showLaunchReveal;

  @override
  State<ZenMonkeyApp> createState() => _ZenMonkeyAppState();
}

class _ZenMonkeyAppState extends State<ZenMonkeyApp>
    with WidgetsBindingObserver {
  late FeedbackService _feedback;
  late bool _ownsFeedback;
  bool _launchSoundMarked = false;
  bool _launchComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _useFeedback(widget.feedbackService);
    _launchComplete = !widget.showLaunchReveal;
    unawaited(widget.integrations.start());
    _scheduleNotificationStart();
    if (!widget.showLaunchReveal) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _markLaunched());
    }
  }

  void _markLaunched() {
    if (_launchSoundMarked) return;
    _launchSoundMarked = true;
    widget.soundHandler?.markLaunched();
  }

  void _onLaunchFinished() {
    _markLaunched();
    if (!mounted || _launchComplete) return;
    // Resume all underlying app tickers only after the opaque launch canvas
    // has finished fading, so its pinned loading loop, ambient backdrop, and
    // any other motion cannot burn frames behind the reveal.
    setState(() => _launchComplete = true);
  }

  /// Starts the optional reminder refresh after the first frame so the
  /// 60-day scheduling refresh never blocks `runApp` or the first frame.
  void _scheduleNotificationStart() {
    final notifications = widget.dailyWisdomNotifications;
    if (notifications == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(notifications.start());
    });
  }

  void _useFeedback(FeedbackService? supplied) {
    _ownsFeedback = supplied == null;
    _feedback =
        supplied ??
        FeedbackService(
          store: InMemoryFeedbackSettingsStore(),
          platform: const NoopFeedbackPlatform(),
        );
  }

  @override
  void didUpdateWidget(covariant ZenMonkeyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.integrations != widget.integrations) {
      unawaited(oldWidget.integrations.dispose());
      unawaited(widget.integrations.start());
    }
    if (oldWidget.feedbackService != widget.feedbackService) {
      if (_ownsFeedback) _feedback.dispose();
      _useFeedback(widget.feedbackService);
    }
    if (oldWidget.dailyWisdomNotifications != widget.dailyWisdomNotifications) {
      _scheduleNotificationStart();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.integrations.refresh());
      final notifications = widget.dailyWisdomNotifications;
      if (notifications != null) {
        unawaited(notifications.refresh());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.integrations.dispose());
    if (_ownsFeedback) _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget materialApp = MaterialApp(
      title: 'Zen Monkey',
      debugShowCheckedModeBanner: false,
      theme: _buildProductionTheme(),
      builder: (context, child) {
        final content = ActivityFeedbackOverlay(
          feedback: _feedback,
          rewardAppends: widget.integrations.economy.rewardAppends,
          child: child ?? const SizedBox.shrink(),
        );
        if (!widget.showLaunchReveal) return content;
        return Stack(
          fit: StackFit.expand,
          children: [
            TickerMode(enabled: _launchComplete, child: content),
            if (!_launchComplete)
              AppLaunchReveal(onFinished: _onLaunchFinished),
          ],
        );
      },
      home: _ProfileGate(
        profileRepository: widget.profileRepository,
        usageEventRepository: widget.usageEventRepository,
        profileReset: widget.profileReset,
        localDayService: widget.localDayService,
        exerciseLibrary: widget.exerciseLibrary,
        exerciseTaxonomy: widget.exerciseTaxonomy,
        workoutPlanRepository: widget.workoutPlanRepository,
        workoutSessionRepository: widget.workoutSessionRepository,
        mealRepository: widget.mealRepository,
        sleepRepository: widget.sleepRepository,
        hydrationRepository: widget.hydrationRepository,
        integrations: widget.integrations,
        onTimeZoneChanged: widget.onTimeZoneChanged,
        workoutVocabulary: widget.workoutVocabulary,
        workoutCatalog: widget.workoutCatalog,
        exerciseWiki: widget.exerciseWiki,
      ),
    );
    final soundHandler = widget.soundHandler;
    if (soundHandler != null) {
      materialApp = ZenSoundScope(handler: soundHandler, child: materialApp);
    }
    return ZenActivityScope(
      feedback: _feedback,
      economy: widget.integrations.economy,
      notifications: widget.dailyWisdomNotifications,
      child: materialApp,
    );
  }
}

ThemeData _buildProductionTheme() {
  final base = buildZenTheme();
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: ZenColors.line),
  );
  return base.copyWith(
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ZenColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: outline,
      enabledBorder: outline,
      disabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.brand, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.error, width: 2),
      ),
      labelStyle: const TextStyle(color: ZenColors.muted),
      helperStyle: const TextStyle(color: ZenColors.muted),
      errorStyle: const TextStyle(color: ZenColors.error),
    ),
    dividerTheme: const DividerThemeData(color: ZenColors.line),
  );
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({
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
    required this.onTimeZoneChanged,
    required this.workoutVocabulary,
    required this.workoutCatalog,
    required this.exerciseWiki,
  });

  final ProfileRepository profileRepository;
  final UsageEventRepository usageEventRepository;
  final LocalProfileReset profileReset;
  final LocalDayService localDayService;
  final ExerciseLibraryRepository exerciseLibrary;
  final ExerciseTaxonomyRepository exerciseTaxonomy;
  final WorkoutPlanRepository workoutPlanRepository;
  final WorkoutSessionRepository workoutSessionRepository;
  final MealRepository mealRepository;
  final SleepRepository sleepRepository;
  final HydrationRepository hydrationRepository;
  final ZenMonkeyIntegrations integrations;
  final ValueChanged<String>? onTimeZoneChanged;
  final WorkoutVocabulary? workoutVocabulary;
  final TaxonomyCatalog? workoutCatalog;
  final ExerciseWikiRepository? exerciseWiki;

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  StreamSubscription<UserProfile?>? _subscription;
  UserProfile? _profile;
  Object? _error;
  bool _loading = true;
  bool _initialProfileResolved = false;
  bool _tutorialScheduled = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _subscribe() {
    unawaited(_subscription?.cancel());
    _subscription = widget.profileRepository.watchProfile().listen(
      (profile) {
        if (!mounted) return;
        final wasResolved = _initialProfileResolved;
        final previousProfile = _profile;
        _initialProfileResolved = true;
        if (profile != null) {
          widget.onTimeZoneChanged?.call(profile.timeZone);
        }
        setState(() {
          _profile = profile;
          _error = null;
          _loading = false;
        });
        if (wasResolved && previousProfile == null && profile != null) {
          _scheduleFirstUseTutorial();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _loading = false;
        });
      },
    );
  }

  void _scheduleFirstUseTutorial() {
    if (_tutorialScheduled) return;
    _tutorialScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _tutorialScheduled = false;
        return;
      }
      unawaited(_showFirstUseTutorial());
    });
  }

  Future<void> _showFirstUseTutorial() async {
    if (!mounted) return;
    await showFirstUseTutorial(context, onDone: () {}, onSkip: () {});
    _tutorialScheduled = false;
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _subscribe();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      // F-032: show the deterministic local quote view while the profile
      // stream opens. The profile listener below still flips `_loading` to
      // false immediately on the first emission; quote loading never gates or
      // delays onboarding/shell resolution.
      return BootQuoteLoadingView(
        quoteRepository: widget.integrations.quoteRepository,
        localDayService: widget.localDayService,
      );
    }
    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                ZenCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.storage_outlined,
                        size: 32,
                        color: ZenColors.brand,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Local data is unavailable',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Zen Monkey could not open its local database on this '
                        'device. Nothing was sent anywhere.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: ZenColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ZenFilledButton(
                        key: const Key('profile-retry'),
                        onPressed: _retry,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return OnboardingPage(
        profileRepository: widget.profileRepository,
        usageEventRepository: widget.usageEventRepository,
      );
    }
    return AppShell(
      profile: profile,
      profileRepository: widget.profileRepository,
      usageEventRepository: widget.usageEventRepository,
      profileReset: widget.profileReset,
      localDayService: widget.localDayService,
      exerciseLibrary: widget.exerciseLibrary,
      exerciseTaxonomy: widget.exerciseTaxonomy,
      workoutPlanRepository: widget.workoutPlanRepository,
      workoutSessionRepository: widget.workoutSessionRepository,
      mealRepository: widget.mealRepository,
      sleepRepository: widget.sleepRepository,
      hydrationRepository: widget.hydrationRepository,
      integrations: widget.integrations,
      workoutVocabulary: widget.workoutVocabulary,
      workoutCatalog: widget.workoutCatalog,
      exerciseWiki: widget.exerciseWiki,
    );
  }
}

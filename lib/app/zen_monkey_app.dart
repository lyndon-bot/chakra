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
import '../features/onboarding/onboarding_page.dart';
import '../features/workout/workout_vocabulary.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';
import 'app_shell.dart';
import 'zen_monkey_integrations.dart';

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

  @override
  State<ZenMonkeyApp> createState() => _ZenMonkeyAppState();
}

class _ZenMonkeyAppState extends State<ZenMonkeyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.integrations.start());
  }

  @override
  void didUpdateWidget(covariant ZenMonkeyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.integrations != widget.integrations) {
      unawaited(oldWidget.integrations.dispose());
      unawaited(widget.integrations.start());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.integrations.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.integrations.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zen Monkey',
      debugShowCheckedModeBanner: false,
      theme: _buildProductionTheme(),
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
        if (profile != null) {
          widget.onTimeZoneChanged?.call(profile.timeZone);
        }
        setState(() {
          _profile = profile;
          _error = null;
          _loading = false;
        });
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
      return Scaffold(
        body: Center(
          child: Semantics(
            label: 'Loading local profile',
            child: const CircularProgressIndicator(color: ZenColors.brand),
          ),
        ),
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
                      FilledButton(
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

/// Production Wave B integration bundle for Zen Monkey.
///
/// This is the single construction point for the production analytics source
/// adapter, P2.10 engine, approved domain-output adapters, P2.4 avatar domain,
/// P2.5 economy domain/observer, P2.6 milestone/quote repositories and trigger
/// service, P2.8 goals repository/domain, and the source-event coordinator
/// that connects them. It creates no schema, network, permission, or
/// profile-seeding changes; the explicit seeding entry points are the
/// approved quote-library and P1.12 wiki-table seeders.
library;

import '../analytics/analytics.dart';
import '../data/app_database.dart';
import '../data/repositories/analytics_source_repository.dart';
import '../data/repositories/approved_quote_library.dart';
import '../data/repositories/drift_analytics_source_repository.dart';
import '../data/repositories/drift_avatar_state_repository.dart';
import '../data/repositories/drift_economy_repository.dart';
import '../data/repositories/drift_goal_repository.dart';
import '../data/repositories/drift_milestone_repository.dart';
import '../data/repositories/drift_milestone_source_reader.dart';
import '../data/repositories/drift_quote_library_seeder.dart';
import '../data/repositories/drift_wiki_seeder.dart';
import '../data/repositories/drift_quote_repository.dart';
import '../data/repositories/economy_repository.dart';
import '../data/repositories/exercise_reference_catalog.dart';
import '../data/repositories/exercise_taxonomy_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/repositories/hydration_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/milestone_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/quote_repository.dart';
import '../data/repositories/sleep_repository.dart';
import '../data/repositories/workout_plan_repository.dart';
import '../data/repositories/weight_repository.dart';
import '../data/repositories/drift_weight_repository.dart';
import '../data/repositories/workout_session_repository.dart';
import '../data/repositories/zen_analytics_domain_outputs.dart';
import '../domain/avatar/avatar_domain_service.dart';
import '../domain/avatar/avatar_metrics.dart';
import '../domain/economy/zen_economy_observer.dart';
import '../domain/economy/zen_economy_service.dart';
import '../domain/goals/goal_analytics_outputs.dart';
import '../domain/goals/goal_metric.dart';
import '../domain/goals/goal_service.dart';
import '../domain/milestones/milestone_service.dart';
import '../domain/owner_import/owner_journal_importer.dart';
import '../domain/recovery/sleep_recovery_service.dart';
import 'production_source_coordinator.dart';

/// Production dependency bundle for Phase 2 Wave B features.
final class ZenMonkeyIntegrations {
  /// Creates the production integration bundle over shared repositories.
  ///
  /// All repositories must be backed by the same local [database] and shared
  /// [localDayService] used by the app shell. [quoteLibrarySource] defaults to
  /// the accepted local asset source; tests may inject a validated local
  /// source. No profile/starter data is written here.
  ZenMonkeyIntegrations({
    required AppDatabase database,
    required LocalDayService localDayService,
    required ProfileRepository profileRepository,
    required WorkoutPlanRepository workoutPlanRepository,
    required WorkoutSessionRepository workoutSessionRepository,
    required MealRepository mealRepository,
    required SleepRepository sleepRepository,
    required HydrationRepository hydrationRepository,
    required ExerciseTaxonomyRepository exerciseTaxonomy,
    required ExerciseReferenceCatalog exerciseReferenceCatalog,
    QuoteLibrarySource? quoteLibrarySource,
  }) : analyticsSource = DriftAnalyticsSourceRepository(
         database,
         localDayService: localDayService,
       ),
       economyRepository = DriftEconomyRepository(database),
       goalRepository = DriftGoalRepository(database, localDayService),
       quoteRepository = DriftQuoteRepository(database, localDayService),
       milestoneRepository = DriftMilestoneRepository(database),
       weightRepository = DriftWeightRepository(database, localDayService),
       _quoteSeeder = DriftQuoteLibrarySeeder(
         database: database,
         localDay: localDayService,
         librarySource: quoteLibrarySource ?? AssetQuoteLibrarySource(),
       ),
       _wikiSeeder = DriftWikiSeeder(database: database) {
    final avatarStateRepository = DriftAvatarStateRepository(database);
    final domainOutputs = ZenAnalyticsDomainOutputs(
      economyRepository: economyRepository,
      avatarStateRepository: avatarStateRepository,
      exerciseTaxonomy: exerciseTaxonomy,
      readGoalProgress: (today) => GoalAnalyticsOutputs(
        goalService: goalService,
      ).readActiveGoal(today: today),
    );
    analyticsEngine = AnalyticsEngine(
      source: analyticsSource,
      localDayService: localDayService,
      domainOutputs: domainOutputs,
    );
    goalService = GoalService(
      goalRepository: goalRepository,
      localDayService: localDayService,
      metricEvaluator: AnalyticsGoalMetricEvaluator(
        engine: analyticsEngine,
        avatarOutputs: domainOutputs,
      ),
    );
    avatarService = AvatarDomainService(
      metricReader: AnalyticsEngineAvatarMetricReader(engine: analyticsEngine),
      profileRepository: profileRepository,
      workoutPlanRepository: workoutPlanRepository,
      avatarStateRepository: avatarStateRepository,
      localDayService: localDayService,
    );
    economyService = ZenEconomyService(
      economyRepository: economyRepository,
      localDayService: localDayService,
      profileRepository: profileRepository,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      exerciseTaxonomyRepository: exerciseTaxonomy,
    );
    economyObserver = ZenEconomyObserver(
      service: economyService,
      localDayService: localDayService,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      profileRepository: profileRepository,
    );
    milestoneService = MilestoneTriggerService(
      milestoneRepository: milestoneRepository,
      sourceReader: DriftMilestoneSourceReader(
        database,
        profileRepository: profileRepository,
        muscleGroups: CatalogMilestoneMuscleGroupResolver(
          exerciseReferenceCatalog,
        ),
      ),
      localDayService: localDayService,
    );
    final sleepRecoveryService = SleepRecoveryService(
      sleepRepository: sleepRepository,
      profileRepository: profileRepository,
      localDayService: localDayService,
    );
    _ownerImport = OwnerJournalImporter(
      database: database,
      sessionRepository: workoutSessionRepository,
      economyService: economyService,
      exerciseCatalog: exerciseReferenceCatalog,
    );
    _coordinator = ProductionSourceCoordinator(
      database: database,
      localDayService: localDayService,
      avatarService: avatarService,
      economyService: economyService,
      economyObserver: economyObserver,
      milestoneService: milestoneService,
      sleepRecoveryService: sleepRecoveryService,
      goalService: goalService,
    );
  }

  /// Read-only analytics source adapter over the schema v2 tables.
  final AnalyticsSourceRepository analyticsSource;

  /// Local append-only Zen Coin ledger repository.
  final EconomyRepository economyRepository;

  /// P2.8 local goals repository.
  final GoalRepository goalRepository;

  /// P2.8 D-08 goals domain service (progress, rollover, lifecycle).
  late final GoalService goalService;

  /// Localized quote repository over the seeded approved library.
  final QuoteRepository quoteRepository;

  /// Local milestone repository.
  final MilestoneRepository milestoneRepository;

  /// Local weight/body-composition repository (Phase 6).
  final WeightRepository weightRepository;

  final DriftQuoteLibrarySeeder _quoteSeeder;
  final DriftWikiSeeder _wikiSeeder;
  late final AvatarDomainService avatarService;
  late final OwnerJournalImporter _ownerImport;
  late final AnalyticsEngine analyticsEngine;
  late final ZenEconomyService economyService;
  late final ZenEconomyObserver economyObserver;
  late final MilestoneTriggerService milestoneService;
  late final ProductionSourceCoordinator _coordinator;

  /// P2.10 engine over the production source and domain-output adapters.
  AnalyticsEngine get engine => analyticsEngine;

  /// P2.4 avatar domain service.
  AvatarDomainService get avatar => avatarService;

  /// P2.5 economy service.
  ZenEconomyService get economy => economyService;

  /// Owner-authorized journal import (F-014 reactivation, D-50).
  OwnerJournalImporter get ownerJournalImporter => _ownerImport;

  /// P2.6 milestone trigger service.
  MilestoneTriggerService get milestones => milestoneService;

  /// Explicit local seeding/refresh of the accepted P1.8 quote library.
  ///
  /// Called once on production boot (and by integration tests). It validates
  /// the whole approved asset before writing and never seeds profiles or
  /// starter history. The UI keeps the P1.8 legal/credit/Spanish gate notice
  /// visible on every quote card.
  Future<QuoteSeedReport> seedApprovedQuotes() {
    return _quoteSeeder.seedApprovedLibrary();
  }

  /// Explicit local seeding/refresh of the accepted P1.12 wiki tables.
  ///
  /// Seeds claims, citations, direct claim-citation links, terms, aliases, and
  /// wiki localized text from approved local assets. It never seeds profiles,
  /// starter history, or owner import data and never calls the network.
  Future<WikiSeedReport> seedApprovedWiki() {
    return _wikiSeeder.seedApprovedWiki();
  }

  /// Starts source observation and one initial derived-state refresh.
  Future<void> start() => _coordinator.start();

  /// Refreshes derived state (app resume).
  Future<void> refresh() => _coordinator.refresh();

  /// Stops source observers and releases the reward-append stream.
  Future<void> dispose() async {
    await _coordinator.dispose();
    await economyService.dispose();
  }
}

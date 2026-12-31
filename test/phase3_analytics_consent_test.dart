import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';

import 'support/test_database.dart';

/// Phase 3 integration checks (P3.2/P3.4/P3.5) over real in-memory Drift rows:
/// analytics action/context-reference joins, local UI-event consent, and
/// purge without changing metric values.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AssetExerciseDataSource exerciseData;

  setUpAll(() async {
    configureTestSqlite();
    final loader = AssetExerciseDataSource();
    final data = await loader.load();
    exerciseData = AssetExerciseDataSource(preloadedData: data);
  });

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profileRepository;
  late DriftUsageEventRepository usageRepository;
  late DriftWorkoutSessionRepository workoutRepository;
  late DriftAnalyticsSourceRepository source;
  late AnalyticsEngine engine;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    usageRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: AppScreens.allowed,
    );
    workoutRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    source = DriftAnalyticsSourceRepository(
      database,
      localDayService: localDay,
    );
    engine = AnalyticsEngine(source: source, localDayService: localDay);
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> seedStrengthSession(DateTime startedAtUtc) async {
    final date = LocalDate(
      startedAtUtc.year,
      startedAtUtc.month,
      startedAtUtc.day,
    );
    final sessionId = await workoutRepository.recordSession(
      WorkoutSessionDraft(
        planId: null,
        kind: WorkoutKind.strength,
        localDate: date,
        startedAtUtc: startedAtUtc,
        durationMin: 30,
        effortTier: EffortTier.steady,
        rpe: 7,
        notes: 'synthetic Phase 3 fixture',
        origin: RecordOrigin.manual,
      ),
    );
    await workoutRepository.logSet(
      WorkoutSetDraft(
        workoutLogId: sessionId,
        blockItemId: null,
        roundIndex: null,
        exerciseId: 'Barbell_Curl',
        setIndex: 0,
        localDate: date,
        reps: 8,
        durationSeconds: null,
        load: const WorkoutLoad.none(),
        rpe: 7,
        completedAtUtc: startedAtUtc.add(const Duration(minutes: 20)),
        origin: RecordOrigin.manual,
      ),
    );
    return sessionId;
  }

  test(
    'real analytics joins action refs and gates usage context on consent/purge',
    () async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      final currentFirst = await seedStrengthSession(
        DateTime.utc(2026, 12, 25, 18),
      );
      final currentSecond = await seedStrengthSession(
        DateTime.utc(2026, 12, 26, 18),
      );
      // Previous equal-length baseline window (Dec 17-23).
      await seedStrengthSession(DateTime.utc(2026, 12, 18, 18));
      await seedStrengthSession(DateTime.utc(2026, 12, 19, 18));

      await usageRepository.enableOptIn();
      final recorded = await usageRepository.recordScreenView(
        ScreenViewDraft(
          screenId: AppScreens.home,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
          localDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(recorded.status, UsageEventRecordStatus.recorded);

      final withConsent = await engine.queryMetric(
        metricId: 'M-WRK-01',
        today: LocalDate(2026, 12, 30),
      );
      expect(withConsent.displayState, AnalyticsDisplayState.ready);
      expect(withConsent.value, 2);
      expect(withConsent.actionRefs.map((ref) => ref.type).toSet(), {
        AnalyticsRefType.workoutSession,
      });
      expect(withConsent.actionRefs.map((ref) => ref.sourceId).toSet(), {
        currentFirst,
        currentSecond,
      });
      expect(withConsent.contextRefs, hasLength(1));
      expect(withConsent.contextRefs.single.screenId, AppScreens.home);

      final purged = await usageRepository.disableAndPurge();
      expect(purged, 1);
      expect(await usageRepository.isOptInEnabled(), isFalse);
      expect(
        await source.readUsageContext(
          range: LocalDateRange(
            start: LocalDate(2026, 12, 24),
            end: LocalDate(2026, 12, 30),
          ),
        ),
        isEmpty,
      );

      final afterPurge = await engine.queryMetric(
        metricId: 'M-WRK-01',
        today: LocalDate(2026, 12, 30),
      );
      expect(afterPurge.displayState, withConsent.displayState);
      expect(afterPurge.value, withConsent.value);
      expect(afterPurge.actionRefs, withConsent.actionRefs);
      expect(afterPurge.contextRefs, isEmpty);
    },
  );
}

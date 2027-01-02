import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/app/app_shell.dart';
import 'package:zen_monkey/app/zen_monkey_app.dart';
import 'package:zen_monkey/app/zen_monkey_integrations.dart';
import 'package:zen_monkey/data/app_database.dart'
    show AppDatabase, QuotesCompanion;
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/quote_repository.dart';
import 'package:zen_monkey/domain/milestones/quote_day_index.dart';
import 'package:zen_monkey/domain/milestones/quote_release_gates.dart';
import 'package:zen_monkey/features/animations/zen_animation_package.dart';
import 'package:zen_monkey/features/milestones/boot_quote_loading_view.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/quote_test_support.dart';
import 'support/reduced_motion_tests.dart';
import 'support/test_database.dart';

final class _FakeQuoteRepository implements QuoteRepository {
  _FakeQuoteRepository(this._watch);

  final Stream<List<QuoteCard>> Function() _watch;

  @override
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  }) => _watch();

  @override
  Future<QuoteCard?> readQuote(String quoteId, {required String locale}) async {
    return null;
  }

  @override
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked) async {}
}

/// Profile repository whose watch stream only emits when the test says so.
final class _DeferredProfileRepository implements ProfileRepository {
  _DeferredProfileRepository(this._inner);

  final ProfileRepository _inner;
  final StreamController<UserProfile?> _controller =
      StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> watchProfile() => _controller.stream;

  @override
  Future<UserProfile?> readProfile() => _inner.readProfile();

  @override
  Future<void> saveProfile(ProfileSettings settings) =>
      _inner.saveProfile(settings);

  void emit(UserProfile? profile) => _controller.add(profile);

  Future<void> close() => _controller.close();
}

QuoteCard _quoteCard(String id, {required String text, String locale = 'en'}) {
  return QuoteCard(
    id: id,
    source: 'Synthetic work · $id source',
    attribution: 'Synthetic author',
    tradition: 'Pre-Qin Daoism',
    originalText: 'Synthetic original text',
    originalLanguage: 'Classical Chinese (zh)',
    text: LocalizedString(text: text, locale: locale, usedFallback: false),
    commentary: LocalizedString(
      text: 'Synthetic commentary for $id.',
      locale: locale,
      usedFallback: false,
    ),
    license: 'Synthetic license with SuttaCentral attribution.',
    provenanceUrl: 'https://example.org/$id',
    translationStatus: 'EN: synthetic; ES: synthetic',
    themes: const ['balance', 'naturalness'],
    unlocked: false,
    unlockCost: 0,
    createdAtUtc: DateTime.utc(2026, 12, 31),
    updatedAtUtc: DateTime.utc(2026, 12, 31),
  );
}

Widget _wrapView({
  required QuoteRepository repository,
  required LocalDayService localDay,
  bool disableAnimations = true,
}) {
  return MaterialApp(
    theme: buildZenTheme(),
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: child!,
      );
    },
    home: BootQuoteLoadingView(
      quoteRepository: repository,
      localDayService: localDay,
    ),
  );
}

int _dayIndexFor(LocalDate date) {
  return DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}

void main() {
  useReducedMotionInTests();

  group('BootQuoteLoadingView', () {
    late FixedLocalDayService day;

    setUp(() {
      day = FixedLocalDayService(
        instantUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
    });

    testWidgets(
      'shows the deterministic local-day quote with attribution, license, '
      'provenance, gate copy, and loading semantics',
      (tester) async {
        final cards = [
          _quoteCard('Q-001', text: 'The first synthetic reflection.'),
          _quoteCard('Q-002', text: 'The second synthetic reflection.'),
        ];
        final firstDayIndex = _dayIndexFor(LocalDate(2026, 12, 31));
        final firstExpected = cards[firstDayIndex % cards.length];
        final nextExpected = cards[(firstDayIndex + 1) % cards.length];
        final semantics = tester.ensureSemantics();
        final repository = _FakeQuoteRepository(() => Stream.value(cards));

        await tester.pumpWidget(
          _wrapView(repository: repository, localDay: day),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));

        expect(
          find.byKey(ValueKey('boot-quote-${firstExpected.id}-text')),
          findsOneWidget,
        );
        expect(find.text(firstExpected.text.text), findsOneWidget);
        expect(find.text(firstExpected.attribution!), findsOneWidget);
        expect(find.text(firstExpected.source), findsOneWidget);
        expect(find.text(firstExpected.license), findsOneWidget);
        expect(
          find.text('Provenance (text only): ${firstExpected.provenanceUrl}'),
          findsOneWidget,
        );
        expect(find.text(kQuoteRequiredAttributionLine), findsOneWidget);
        expect(
          find.text(quoteGateNotice(showingSpanish: false)),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);
        expect(find.text('Opening your local profile…'), findsOneWidget);

        final nextDay = FixedLocalDayService(
          instantUtc: DateTime.utc(2027, 1, 1, 12),
          localDate: LocalDate(2027, 1, 1),
        );
        await tester.pumpWidget(
          _wrapView(repository: repository, localDay: nextDay),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));

        expect(
          find.byKey(ValueKey('boot-quote-${nextExpected.id}-text')),
          findsOneWidget,
        );
        expect(find.text(firstExpected.text.text), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets('quote loading state keeps local-profile fallback semantics', (
      tester,
    ) async {
      final controller = StreamController<List<QuoteCard>>.broadcast();
      addTearDown(controller.close);
      final semantics = tester.ensureSemantics();
      final repository = _FakeQuoteRepository(() => controller.stream);

      await tester.pumpWidget(_wrapView(repository: repository, localDay: day));
      await tester.pump();

      expect(find.byKey(const ValueKey('boot-quote-loading')), findsOneWidget);
      expect(find.text('Finding today’s reflection…'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('empty quote library shows honest local copy', (tester) async {
      final semantics = tester.ensureSemantics();
      final repository = _FakeQuoteRepository(
        () => Stream.value(const <QuoteCard>[]),
      );

      await tester.pumpWidget(_wrapView(repository: repository, localDay: day));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(find.byKey(const ValueKey('boot-quote-empty')), findsOneWidget);
      expect(find.text('No reflections yet'), findsOneWidget);
      expect(
        find.textContaining('The local quote library is empty on this device.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('quote read error shows honest local copy', (tester) async {
      final semantics = tester.ensureSemantics();
      final repository = _FakeQuoteRepository(
        () => Stream.error(StateError('synthetic local quote read failure')),
      );

      await tester.pumpWidget(_wrapView(repository: repository, localDay: day));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(find.byKey(const ValueKey('boot-quote-error')), findsOneWidget);
      expect(find.text('The quote library is unavailable'), findsOneWidget);
      expect(
        find.text(
          'The local quote library could not be read. Your other data is '
          'unaffected.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('reduced motion skips the quote reveal animation', (
      tester,
    ) async {
      final cards = [_quoteCard('Q-001', text: 'Synthetic reflection.')];
      final repository = _FakeQuoteRepository(() => Stream.value(cards));

      await tester.pumpWidget(
        _wrapView(
          repository: repository,
          localDay: day,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(
        find.byWidgetPredicate((widget) => widget is TweenAnimationBuilder),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('boot-quote-Q-001-text')),
        findsOneWidget,
      );
    });

    testWidgets('motion-enabled quote reveal is finite and non-blocking', (
      tester,
    ) async {
      final cards = [_quoteCard('Q-001', text: 'Synthetic reflection.')];
      final repository = _FakeQuoteRepository(() => Stream.value(cards));

      await tester.pumpWidget(
        _wrapView(
          repository: repository,
          localDay: day,
          disableAnimations: false,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      final reveal = find.byWidgetPredicate(
        (widget) => widget is TweenAnimationBuilder<double>,
      );
      expect(reveal, findsOneWidget);
      expect(
        tester.widget<TweenAnimationBuilder<double>>(reveal).duration,
        const Duration(milliseconds: 320),
      );
      expect(
        find.byKey(const ValueKey('boot-quote-Q-001-text')),
        findsOneWidget,
      );
    });
  });

  test('quote day index is deterministic per local civil date', () {
    final day = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 31, 12),
      localDate: LocalDate(2026, 12, 31),
    );
    final nextDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2027, 1, 1, 12),
      localDate: LocalDate(2027, 1, 1),
    );
    final expectedDayIndex = _dayIndexFor(LocalDate(2026, 12, 31));
    final today = day.localDateAt(day.nowUtc());
    final tomorrow = nextDay.localDateAt(nextDay.nowUtc());

    expect(
      localCalendarDayIndex(DateTime(today.year, today.month, today.day)),
      expectedDayIndex,
    );
    expect(
      dailyQuoteIndexForDay(dayIndex: expectedDayIndex, quoteCount: 5),
      expectedDayIndex % 5,
    );
    expect(
      dailyQuoteIndexForDay(dayIndex: expectedDayIndex + 2, quoteCount: 5),
      (expectedDayIndex + 2) % 5,
    );
    expect(
      dailyQuoteIndexForDay(
        dayIndex: localCalendarDayIndex(
          DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
        ),
        quoteCount: 5,
      ),
      (expectedDayIndex + 1) % 5,
    );
    expect(
      () => dailyQuoteIndexForDay(dayIndex: expectedDayIndex, quoteCount: 0),
      throwsArgumentError,
    );
  });

  group('profile gate boot wiring', () {
    late ApprovedExerciseCatalogData catalogData;
    late WorkoutVocabulary workoutVocabulary;
    late TaxonomyCatalog workoutCatalog;
    late ApprovedQuoteLibrary quoteLibrary;

    setUpAll(() async {
      configureTestSqlite();
      final loader = AssetExerciseDataSource();
      catalogData = await loader.load();
      workoutVocabulary = await WorkoutVocabulary.load();
      workoutCatalog = await loader.readCatalog(locale: kDefaultLocale);
      quoteLibrary = loadAcceptedQuoteLibrary();
    });

    late AppDatabase database;
    late FixedLocalDayService localDay;
    late DriftProfileRepository profileRepository;
    late _DeferredProfileRepository deferredProfile;
    late DriftUsageEventRepository usageRepository;
    late AssetExerciseDataSource exerciseData;
    late DriftWorkoutPlanRepository workoutPlanRepository;
    late DriftWorkoutSessionRepository workoutSessionRepository;
    late DriftMealRepository mealRepository;
    late DriftSleepRepository sleepRepository;
    late DriftHydrationRepository hydrationRepository;
    late ZenMonkeyIntegrations integrations;

    setUp(() {
      database = memoryDatabase();
      localDay = FixedLocalDayService(
        instantUtc: DateTime.utc(2026, 12, 31, 12),
        localDate: LocalDate(2026, 12, 31),
      );
      profileRepository = DriftProfileRepository(database, localDay);
      deferredProfile = _DeferredProfileRepository(profileRepository);
      usageRepository = DriftUsageEventRepository(
        database,
        localDay,
        allowedScreenIds: AppScreens.allowed,
      );
      exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
      workoutPlanRepository = DriftWorkoutPlanRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      );
      workoutSessionRepository = DriftWorkoutSessionRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      );
      mealRepository = DriftMealRepository(database, localDay);
      sleepRepository = DriftSleepRepository(database, localDay);
      hydrationRepository = DriftHydrationRepository(database, localDay);
      integrations = ZenMonkeyIntegrations(
        database: database,
        localDayService: localDay,
        profileRepository: profileRepository,
        workoutPlanRepository: workoutPlanRepository,
        workoutSessionRepository: workoutSessionRepository,
        mealRepository: mealRepository,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
        exerciseTaxonomy: exerciseData,
        exerciseReferenceCatalog: exerciseData,
        quoteLibrarySource: StaticQuoteLibrarySource(quoteLibrary),
      );
    });

    tearDown(() async {
      await deferredProfile.close();
    });

    Widget buildApp({bool showLaunchReveal = false}) {
      return ZenMonkeyApp(
        profileRepository: deferredProfile,
        usageEventRepository: usageRepository,
        profileReset: profileRepository,
        localDayService: localDay,
        exerciseLibrary: exerciseData,
        exerciseTaxonomy: exerciseData,
        workoutPlanRepository: workoutPlanRepository,
        workoutSessionRepository: workoutSessionRepository,
        mealRepository: mealRepository,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
        integrations: integrations,
        workoutVocabulary: workoutVocabulary,
        workoutCatalog: workoutCatalog,
        showLaunchReveal: showLaunchReveal,
      );
    }

    Future<void> pumpBootFrames(WidgetTester tester) async {
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> disposeApp(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    }

    testWidgets(
      'production launch reveal covers the boot canvas and dismisses itself',
      (tester) async {
        await tester.pumpWidget(buildApp(showLaunchReveal: true));
        await pumpBootFrames(tester);

        expect(find.byKey(const Key('app-launch-reveal')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('zen-animation-app_launch_reveal-35')),
          findsOneWidget,
        );
        expect(find.byType(BootQuoteLoadingView), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        await tester.pump();

        expect(find.byKey(const Key('app-launch-reveal')), findsNothing);
        expect(find.byType(BootQuoteLoadingView), findsOneWidget);
        await disposeApp(tester);
      },
    );

    testWidgets(
      'profile gate shows local quote view while loading, then immediately '
      'opens onboarding on profile emission',
      (tester) async {
        await integrations.seedApprovedQuotes();
        final sorted = [...quoteLibrary.quotes]
          ..sort((a, b) => a.id.compareTo(b.id));
        final expected =
            sorted[_dayIndexFor(localDay.localDate) % sorted.length];
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(buildApp());
        await pumpBootFrames(tester);

        expect(find.byType(BootQuoteLoadingView), findsOneWidget);
        expect(
          find.byKey(const ValueKey('boot-loading-animation')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            ValueKey('zen-animation-${zenActiveLoadingAnimation.name}-0'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('boot-quote-${expected.id}-text')),
          findsOneWidget,
        );
        expect(find.text(expected.textEn), findsOneWidget);
        expect(find.text(kQuoteRequiredAttributionLine), findsOneWidget);
        expect(
          find.text(quoteGateNotice(showingSpanish: false)),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);

        // The stream microtask and the following frame resolve with zero
        // elapsed time; no minimum quote/animation duration may hold the
        // profile gate open.
        deferredProfile.emit(null);
        // The profile emission is a stream microtask. The T5 loading loop is
        // held on its static frame under reduced motion, so there is no
        // perpetual ticker to piggyback on: flush the microtask, then render
        // the next zero-duration frame. No timer or animation duration gates
        // the profile transition.
        await tester.pump();
        await tester.pump();

        expect(find.text('A calm place to begin'), findsOneWidget);
        expect(find.byType(BootQuoteLoadingView), findsNothing);
        semantics.dispose();
        await disposeApp(tester);
      },
    );

    testWidgets('profile gate immediately opens the app shell on emission', (
      tester,
    ) async {
      await integrations.seedApprovedQuotes();
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      final profile = await profileRepository.readProfile();
      expect(profile, isNotNull);

      await tester.pumpWidget(buildApp());
      await pumpBootFrames(tester);
      expect(find.byType(BootQuoteLoadingView), findsOneWidget);

      deferredProfile.emit(profile);
      // See the reduced-motion loading-frame note above: two zero-duration
      // frames flush the stream microtask and render the transition.
      await tester.pump();
      await tester.pump();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(BootQuoteLoadingView), findsNothing);
      await disposeApp(tester);
    });

    testWidgets(
      'empty quote library shows honest copy and does not block profile gate',
      (tester) async {
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(buildApp());
        await pumpBootFrames(tester);

        expect(find.byType(BootQuoteLoadingView), findsOneWidget);
        expect(find.byKey(const ValueKey('boot-quote-empty')), findsOneWidget);
        expect(find.text('No reflections yet'), findsOneWidget);
        expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);

        deferredProfile.emit(null);
        // The profile emission is a stream microtask. The T5 loading loop is
        // held on its static frame under reduced motion, so there is no
        // perpetual ticker to piggyback on: flush the microtask, then render
        // the next zero-duration frame. No timer or animation duration gates
        // the profile transition.
        await tester.pump();
        await tester.pump();

        expect(find.text('A calm place to begin'), findsOneWidget);
        expect(find.byType(BootQuoteLoadingView), findsNothing);
        semantics.dispose();
        await disposeApp(tester);
      },
    );

    testWidgets(
      'quote read error shows honest copy and does not block profile gate',
      (tester) async {
        await database
            .into(database.quotes)
            .insert(
              QuotesCompanion.insert(
                id: 'Q-BOOT-ERROR',
                source: 'Synthetic source',
                textEn: 'Synthetic text',
                commentaryEn: 'Synthetic commentary',
                license: 'Synthetic license',
                themesJson: const Value('not-json'),
              ),
            );
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(buildApp());
        await pumpBootFrames(tester);

        expect(find.byType(BootQuoteLoadingView), findsOneWidget);
        expect(find.byKey(const ValueKey('boot-quote-error')), findsOneWidget);
        expect(find.text('The quote library is unavailable'), findsOneWidget);
        expect(find.bySemanticsLabel('Loading local profile'), findsOneWidget);

        deferredProfile.emit(null);
        // The profile emission is a stream microtask. The T5 loading loop is
        // held on its static frame under reduced motion, so there is no
        // perpetual ticker to piggyback on: flush the microtask, then render
        // the next zero-duration frame. No timer or animation duration gates
        // the profile transition.
        await tester.pump();
        await tester.pump();

        expect(find.text('A calm place to begin'), findsOneWidget);
        expect(find.byType(BootQuoteLoadingView), findsNothing);
        semantics.dispose();
        await disposeApp(tester);
      },
    );
  });
}

import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/quote_repository.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_service.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_notification_settings.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_scheduler.dart';

/// Recording fake scheduler used by F-022 service/widget tests.
final class FakeDailyWisdomScheduler implements DailyWisdomScheduler {
  bool permissionGranted = true;
  bool notificationsAllowed = true;
  bool failInitialize = false;
  bool failRequest = false;
  bool failNotificationsEnabled = false;
  bool failCancel = false;
  bool failSchedule = false;
  int? scheduleFailureIndex;

  final List<String> events = [];
  final List<DailyWisdomScheduledNotification> scheduled = [];
  int initializeCalls = 0;
  int requestCalls = 0;
  int notificationsEnabledCalls = 0;
  int cancelCalls = 0;
  int scheduleCalls = 0;

  @override
  Future<void> initialize() async {
    events.add('initialize');
    initializeCalls++;
    if (failInitialize) throw StateError('initialize failed');
  }

  @override
  Future<bool> notificationsEnabled() async {
    events.add('notificationsEnabled');
    notificationsEnabledCalls++;
    if (failNotificationsEnabled) {
      throw StateError('notificationsEnabled failed');
    }
    return notificationsAllowed;
  }

  @override
  Future<bool> requestPermission() async {
    events.add('requestPermission');
    requestCalls++;
    if (failRequest) throw StateError('requestPermission failed');
    notificationsAllowed = permissionGranted;
    return permissionGranted;
  }

  @override
  Future<void> cancelAll() async {
    events.add('cancelAll');
    cancelCalls++;
    if (failCancel) throw StateError('cancelAll failed');
    scheduled.clear();
  }

  @override
  Future<void> schedule(DailyWisdomScheduledNotification notification) async {
    events.add('schedule:${notification.id}');
    scheduleCalls++;
    if (failSchedule || scheduleFailureIndex == scheduleCalls - 1) {
      throw StateError('schedule failed');
    }
    scheduled.add(notification);
  }
}

/// Fake device time-zone provider.
final class FakeDailyWisdomTimeZoneProvider
    implements DailyWisdomTimeZoneProvider {
  FakeDailyWisdomTimeZoneProvider([this.id = 'America/Mexico_City']);

  String id;
  bool fail = false;
  int calls = 0;

  @override
  Future<String> localTimeZoneId() async {
    calls++;
    if (fail) throw StateError('time zone lookup failed');
    return id;
  }
}

/// Fake localized quote repository.
final class FakeDailyWisdomQuoteRepository implements QuoteRepository {
  FakeDailyWisdomQuoteRepository(this.cards, {this.throwOnWatch = false});

  List<QuoteCard> cards;
  bool throwOnWatch;
  int watchCalls = 0;
  String? lastLocale;

  @override
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  }) async* {
    watchCalls++;
    lastLocale = locale;
    if (throwOnWatch) throw StateError('quote read failed');
    yield List<QuoteCard>.of(cards);
  }

  @override
  Future<QuoteCard?> readQuote(String quoteId, {required String locale}) async {
    for (final card in cards) {
      if (card.id == quoteId) return card;
    }
    return null;
  }

  @override
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked) async {}
}

/// Throwing preference store for load-failure tests.
final class ThrowingDailyWisdomSettingsStore
    implements DailyWisdomNotificationSettingsStore {
  ThrowingDailyWisdomSettingsStore({
    this.failLoad = false,
    this.failSave = false,
  });

  bool failLoad;
  bool failSave;
  DailyWisdomNotificationSettings settings =
      const DailyWisdomNotificationSettings();

  @override
  Future<DailyWisdomNotificationSettings> load() async {
    if (failLoad) throw StateError('load failed');
    return settings;
  }

  @override
  Future<void> save(DailyWisdomNotificationSettings settings) async {
    if (failSave) throw StateError('save failed');
    this.settings = settings;
  }
}

/// Synthetic accepted-library quote for tests.
QuoteCard dailyWisdomTestQuote(
  String id, {
  String text = 'Synthetic reflection text for the day.',
  String? attribution = 'Synthetic Author',
  String source = 'Synthetic Work · Synthetic source edition',
  String license = 'Synthetic license; attribution retained.',
  bool usedFallback = false,
}) {
  return QuoteCard(
    id: id,
    source: source,
    attribution: attribution,
    tradition: 'Synthetic tradition',
    originalText: 'Synthetic original',
    originalLanguage: 'Synthetic language',
    text: LocalizedString(text: text, locale: 'en', usedFallback: usedFallback),
    commentary: const LocalizedString(
      text: 'Synthetic commentary.',
      locale: 'en',
      usedFallback: false,
    ),
    license: license,
    provenanceUrl: null,
    translationStatus: 'Synthetic EN/ES review pending.',
    themes: const ['synthetic'],
    unlocked: false,
    unlockCost: 0,
    createdAtUtc: DateTime.utc(2026, 12, 30),
    updatedAtUtc: DateTime.utc(2026, 12, 30),
  );
}

/// Default synthetic local quote list for F-022 service/widget tests.
List<QuoteCard> defaultDailyWisdomQuotes() {
  return [
    dailyWisdomTestQuote('Q-001', text: 'First synthetic reflection.'),
    dailyWisdomTestQuote('Q-002', text: 'Second synthetic reflection.'),
    dailyWisdomTestQuote('Q-003', text: 'Third synthetic reflection.'),
  ];
}

/// Test harness wiring a service to in-memory/fake dependencies.
final class DailyWisdomTestHarness {
  DailyWisdomTestHarness({
    DateTime? nowUtc,
    List<QuoteCard>? quotes,
    bool permissionGranted = true,
    bool notificationsAllowed = true,
    DailyWisdomNotificationSettings initialSettings =
        const DailyWisdomNotificationSettings(),
    DailyWisdomNotificationSettingsStore? store,
  }) : store =
           store ??
           InMemoryDailyWisdomNotificationSettingsStore(initialSettings),
       scheduler = FakeDailyWisdomScheduler(),
       timeZone = FakeDailyWisdomTimeZoneProvider(),
       quoteRepository = FakeDailyWisdomQuoteRepository(
         quotes ?? defaultDailyWisdomQuotes(),
       ),
       nowUtc = nowUtc ?? DateTime.utc(2026, 12, 31, 13) {
    scheduler.permissionGranted = permissionGranted;
    scheduler.notificationsAllowed = notificationsAllowed;
    service = DailyWisdomNotificationService(
      store: this.store,
      scheduler: scheduler,
      timeZoneProvider: timeZone,
      quoteRepository: quoteRepository,
      nowUtc: () => this.nowUtc,
    );
  }

  final DailyWisdomNotificationSettingsStore store;
  final FakeDailyWisdomScheduler scheduler;

  /// In-memory store view for tests that use the default harness store.
  InMemoryDailyWisdomNotificationSettingsStore get memoryStore =>
      store as InMemoryDailyWisdomNotificationSettingsStore;

  final FakeDailyWisdomTimeZoneProvider timeZone;
  final FakeDailyWisdomQuoteRepository quoteRepository;
  final DateTime nowUtc;
  late final DailyWisdomNotificationService service;
}

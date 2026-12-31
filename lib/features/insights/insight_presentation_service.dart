/// Production loader/presentation service for P2.11 insights.
///
/// Queries the P2.10 [AnalyticsEngine] for inline cards and the weekly recap,
/// then copies the structured insight fields into presentation data. It never
/// recomputes metric values, windows, baselines, coverage, directions, or
/// domain scores. Local usage context is only attached/listed when the current
/// profile has opted in (D-24); the service never writes usage events.
library;

import '../../analytics/analytics.dart';
import '../../app/app_screens.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../data/repositories/local_day.dart';
import 'insight_data.dart';

/// Loads P2.10 engine outputs for the P2.11 UI.
final class InsightPresentationService {
  /// Creates a service over the local analytics engine.
  InsightPresentationService({required this.engine});

  /// Read-only P2.10 analytics engine.
  final AnalyticsEngine engine;

  /// Loads the configured inline insight cards in order.
  ///
  /// Throws [ArgumentError] for an invalid configuration; engine reads return
  /// honest empty/insufficient results instead of throwing.
  Future<InsightCardsData> loadCards({
    InsightCardsConfig config = const InsightCardsConfig(),
    LocalDate? today,
  }) async {
    config.validate();
    final consent = await _contextConsent();
    final cards = <InsightCardData>[];
    for (final entry in config.cards) {
      final insight = await engine.queryMetric(
        metricId: entry.metricId,
        grain: entry.grain,
        today: today,
      );
      cards.add(_toCard(insight, consent: consent));
    }
    return InsightCardsData(
      cards: List<InsightCardData>.unmodifiable(cards),
      contextConsentEnabled: consent,
    );
  }

  /// Loads the weekly recap (at most [maxInsights] ready week-grain insights).
  ///
  /// Selection and fixed priority ordering are owned by the P2.10 engine's
  /// `queryWeeklyRecap`; this method only copies/filters the results.
  Future<WeeklyRecapData> loadWeeklyRecap({
    LocalDate? today,
    int maxInsights = 3,
  }) async {
    final selected = await engine.queryWeeklyRecap(
      today: today,
      maxInsights: maxInsights,
    );
    // Even when no insight is ready, use one week-grain engine result for the
    // honest full/partial week window label (selection itself stays in the
    // engine).
    final windowInsight = selected.isNotEmpty
        ? selected.first
        : await engine.queryMetric(
            metricId: 'M-WRK-04',
            grain: AnalyticsGrain.week,
            today: today,
          );
    final consent = await _contextConsent();
    final cards = <InsightCardData>[
      for (final insight in selected) _toCard(insight, consent: consent),
    ];
    return WeeklyRecapData(
      cards: List<InsightCardData>.unmodifiable(cards),
      window: windowInsight.window,
      contextConsentEnabled: consent,
    );
  }

  /// Loads contributor detail for [card].
  ///
  /// Action refs are resolved through the source repository; refs whose source
  /// rows no longer exist are dropped and counted. Context refs are resolved
  /// only while opt-in consent is currently enabled and only for allowlisted
  /// screens inside the insight window.
  Future<InsightContributorData> loadContributors(InsightCardData card) async {
    final consent = await _contextConsent();
    final allowedContext = consent
        ? card.contextRefs
              .where((ref) => _contextRefAllowed(ref, card.window))
              .toList(growable: false)
        : const <AnalyticsContextRef>[];
    final contextByEventId = <int, AnalyticsContextRef>{
      for (final ref in allowedContext) ref.eventId: ref,
    };
    final refsToResolve = <AnalyticsSourceRef>[
      ...card.actionRefs,
      ...allowedContext.map((ref) => ref.sourceRef),
    ];
    if (refsToResolve.isEmpty) {
      return InsightContributorData(
        actionRecords: const [],
        contextRecords: const [],
        actionRefCount: card.actionRefCount,
        listedActionRefs: card.actionRefs.length,
        missingActionRefs: 0,
        missingContextRefs: 0,
        contextConsentEnabled: consent,
      );
    }
    final batch = await engine.source.resolveProvenance(refsToResolve);
    final recordByRef = <AnalyticsSourceRef, AnalyticsProvenanceRecord>{
      for (final record in batch.records) record.ref: record,
    };
    final actionRecords = <InsightActionRecord>[];
    for (final ref in card.actionRefs) {
      final record = recordByRef[ref];
      if (record == null) continue;
      actionRecords.add(
        InsightActionRecord(
          ref: ref,
          localDate: record.localDate,
          occurredAtUtc: record.occurredAtUtc,
          origin: record.origin,
        ),
      );
    }
    final contextRecords = <InsightContextRecord>[];
    for (final ref in allowedContext) {
      final record = recordByRef[ref.sourceRef];
      if (record == null) continue;
      contextRecords.add(
        InsightContextRecord(
          eventId: ref.eventId,
          screenId: ref.screenId,
          localDate: record.localDate,
          occurredAtUtc: record.occurredAtUtc,
        ),
      );
    }
    var missingActionRefs = 0;
    var missingContextRefs = 0;
    for (final missing in batch.missingRefs) {
      if (missing.type == AnalyticsRefType.usageEvent) {
        if (contextByEventId.containsKey(missing.sourceId)) {
          missingContextRefs++;
        }
      } else {
        missingActionRefs++;
      }
    }
    return InsightContributorData(
      actionRecords: List<InsightActionRecord>.unmodifiable(actionRecords),
      contextRecords: List<InsightContextRecord>.unmodifiable(contextRecords),
      actionRefCount: card.actionRefCount,
      listedActionRefs: card.actionRefs.length,
      missingActionRefs: missingActionRefs,
      missingContextRefs: missingContextRefs,
      contextConsentEnabled: consent,
    );
  }

  InsightCardData _toCard(AnalyticsInsight insight, {required bool consent}) {
    final contextRefs = consent
        ? insight.contextRefs
              .where((ref) => _contextRefAllowed(ref, insight.window))
              .toList(growable: false)
        : const <AnalyticsContextRef>[];
    return InsightCardData.fromInsight(
      insight,
      contextConsentEnabled: consent,
      contextRefs: contextRefs,
    );
  }

  Future<bool> _contextConsent() async {
    try {
      final profile = await engine.source.readProfileSnapshot();
      return profile?.usageEventsOptIn == true;
    } catch (_) {
      return false;
    }
  }

  bool _contextRefAllowed(AnalyticsContextRef ref, AnalyticsWindow window) {
    if (!AppScreens.allowed.contains(ref.screenId)) return false;
    return !ref.localDate.isBefore(window.start) &&
        !ref.localDate.isAfter(window.end);
  }
}

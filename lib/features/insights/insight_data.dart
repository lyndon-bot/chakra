/// Pure presentation data for P2.11 insight cards and the weekly recap.
///
/// Every metric value, window, baseline, coverage summary, display state,
/// direction, copy key, and source reference is copied from a P2.10
/// [AnalyticsInsight]. No metric, coverage, baseline, or domain formula is
/// computed here.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/analytics_source_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';

/// One configured inline insight card.
final class InsightCardSpec {
  /// Creates a card specification for [metricId] with an optional [grain].
  ///
  /// When [grain] is null the P2.10 default grain for the metric is used.
  const InsightCardSpec(this.metricId, {this.grain});

  /// Exact P2.10 metric ID.
  final String metricId;

  /// Optional window grain; must be supported by the metric.
  final AnalyticsGrain? grain;

  @override
  bool operator ==(Object other) =>
      other is InsightCardSpec &&
      other.metricId == metricId &&
      other.grain == grain;

  @override
  int get hashCode => Object.hash(metricId, grain);

  @override
  String toString() => grain == null ? metricId : '$metricId:${grain!.token}';
}

/// Configuration for the inline insight-card surface.
///
/// The default list is a bounded, representative set of implemented local
/// metrics. Hosts may configure any approved metric/grain, including all 18
/// registry metrics.
final class InsightCardsConfig {
  /// Creates a card configuration.
  const InsightCardsConfig({this.cards = defaultCards});

  /// Ordered cards to load.
  final List<InsightCardSpec> cards;

  /// Default inline cards used on the production Home surface.
  static const List<InsightCardSpec> defaultCards = [
    InsightCardSpec('M-WRK-04', grain: AnalyticsGrain.week),
    InsightCardSpec('M-WRK-01'),
    InsightCardSpec('M-SLP-02'),
    InsightCardSpec('M-NUT-02'),
    InsightCardSpec('M-HYD-01'),
    InsightCardSpec('M-ECO-01', grain: AnalyticsGrain.week),
  ];

  /// Validates metric IDs and grains.
  void validate() {
    for (final card in cards) {
      final spec = AnalyticsMetricRegistry.requireMetric(card.metricId);
      final grain = card.grain;
      if (spec.id == 'M-GOAL-01') {
        if (grain != null && grain != AnalyticsGrain.goalPeriod) {
          throw ArgumentError.value(
            grain,
            'grain',
            'M-GOAL-01 uses the active goal period and accepts no other grain',
          );
        }
        continue;
      }
      if (grain == null) continue;
      if (grain == AnalyticsGrain.goalPeriod ||
          !spec.supportedGrains.contains(grain)) {
        throw ArgumentError.value(
          grain,
          'grain',
          'Unsupported grain for ${spec.id}',
        );
      }
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! InsightCardsConfig) return false;
    if (other.cards.length != cards.length) return false;
    for (var index = 0; index < cards.length; index++) {
      if (other.cards[index] != cards[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cards);
}

/// Presentation copy of one P2.10 insight.
///
/// Fields are copied verbatim from the engine result; only context refs are
/// filtered by the presentation service according to D-24 consent and the
/// insight window.
final class InsightCardData {
  /// Creates card data.
  const InsightCardData({
    required this.insightId,
    required this.metricId,
    required this.window,
    required this.value,
    required this.unit,
    required this.valueComponents,
    required this.baseline,
    required this.target,
    required this.delta,
    required this.deltaPercent,
    required this.direction,
    required this.improvementSign,
    required this.coverage,
    required this.actionRefs,
    required this.actionRefCount,
    required this.contextRefs,
    required this.copyKey,
    required this.displayState,
    required this.reasonCode,
    required this.generatedAt,
    required this.primaryOrigin,
    required this.importedSourceRowCount,
    required this.contextConsentEnabled,
  });

  /// Copies a P2.10 [insight].
  ///
  /// [contextRefs] defaults to the insight's own refs; callers that enforce
  /// consent/window filtering pass the filtered list explicitly.
  factory InsightCardData.fromInsight(
    AnalyticsInsight insight, {
    bool contextConsentEnabled = false,
    Iterable<AnalyticsContextRef>? contextRefs,
  }) {
    final refs = contextConsentEnabled
        ? List<AnalyticsContextRef>.unmodifiable(
            contextRefs ?? insight.contextRefs,
          )
        : const <AnalyticsContextRef>[];
    return InsightCardData(
      insightId: insight.insightId,
      metricId: insight.metricId,
      window: insight.window,
      value: insight.value,
      unit: insight.unit,
      valueComponents: insight.valueComponents,
      baseline: insight.baseline,
      target: insight.target,
      delta: insight.delta,
      deltaPercent: insight.deltaPercent,
      direction: insight.direction,
      improvementSign: insight.improvementSign,
      coverage: insight.coverage,
      actionRefs: List<AnalyticsSourceRef>.unmodifiable(insight.actionRefs),
      actionRefCount: insight.actionRefCount,
      contextRefs: refs,
      copyKey: insight.copyKey,
      displayState: insight.displayState,
      reasonCode: insight.reasonCode,
      generatedAt: insight.generatedAt,
      primaryOrigin: insight.primaryOrigin,
      importedSourceRowCount: insight.importedSourceRowCount,
      contextConsentEnabled: contextConsentEnabled,
    );
  }

  /// Deterministic engine insight ID.
  final String insightId;

  /// P2.10 metric ID.
  final String metricId;

  /// Engine current window.
  final AnalyticsWindow window;

  /// Engine current value, or null when unknown/insufficient/empty.
  final num? value;

  /// Stable unit token.
  final String unit;

  /// Structured value components copied from the engine.
  final Map<String, Object?>? valueComponents;

  /// Previous equal-length baseline, when reportable.
  final AnalyticsBaseline? baseline;

  /// Current personal target, when present.
  final AnalyticsTarget? target;

  /// Engine-computed delta, when ready with a baseline.
  final num? delta;

  /// Engine-computed percent delta, when ready with a non-zero baseline.
  final double? deltaPercent;

  /// Observed direction, when ready with a baseline.
  final AnalyticsDirection? direction;

  /// Metric improvement sign copied from the registry.
  final AnalyticsImprovementSign improvementSign;

  /// Engine coverage summary for the current window.
  final AnalyticsCoverage coverage;

  /// Bounded contributing action refs copied from the engine.
  final List<AnalyticsSourceRef> actionRefs;

  /// Complete contributing action count reported by the engine.
  final int actionRefCount;

  /// Consent/window-filtered local usage context refs.
  final List<AnalyticsContextRef> contextRefs;

  /// Stable localization copy key from the engine.
  final String copyKey;

  /// Engine display state.
  final AnalyticsDisplayState displayState;

  /// Optional stable reason code.
  final String? reasonCode;

  /// Engine generation timestamp (UTC, from the injected clock).
  final DateTime generatedAt;

  /// Primary origin copied from the engine (`manual` for v1.0).
  final RecordOrigin primaryOrigin;

  /// Imported-origin rows excluded from the primary value.
  final int importedSourceRowCount;

  /// Whether local usage-event consent was on when this card was loaded.
  final bool contextConsentEnabled;

  /// Whether this window is a partial period.
  bool get isPartial => window.partial;

  /// Whether the card has attached contributing action refs.
  bool get hasActionRefs => actionRefs.isNotEmpty;

  /// Whether the inset has consent-approved context refs to list.
  bool get hasContextRefs => contextRefs.isNotEmpty;

  /// Whether engine action refs were capped by the contract (50 max).
  bool get actionsCapped => actionRefCount > actionRefs.length;
}

/// Loaded inline-card surface.
final class InsightCardsData {
  /// Creates loaded card data.
  const InsightCardsData({
    required this.cards,
    required this.contextConsentEnabled,
  });

  /// Cards in configured order.
  final List<InsightCardData> cards;

  /// Whether local usage-event consent was on at load time.
  final bool contextConsentEnabled;
}

/// Loaded weekly recap: up to three ready week-grain insights.
final class WeeklyRecapData {
  /// Creates weekly recap data.
  const WeeklyRecapData({
    required this.cards,
    required this.window,
    required this.contextConsentEnabled,
  });

  /// Selected ready insights in the engine's fixed priority order.
  final List<InsightCardData> cards;

  /// Current local calendar-week window used by the recap.
  final AnalyticsWindow window;

  /// Whether local usage-event consent was on at load time.
  final bool contextConsentEnabled;

  /// Whether the recap window is a partial week.
  bool get isPartial => window.partial;
}

/// One resolved action reference with safe source metadata.
final class InsightActionRecord {
  /// Creates an action record.
  const InsightActionRecord({
    required this.ref,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// Stable engine reference.
  final AnalyticsSourceRef ref;

  /// Captured local date, when resolved.
  final LocalDate? localDate;

  /// UTC event timestamp, when resolved.
  final DateTime? occurredAtUtc;

  /// Row origin, when the source table carries one.
  final RecordOrigin? origin;
}

/// One resolved/consent-filtered local usage-context reference.
final class InsightContextRecord {
  /// Creates a context record.
  const InsightContextRecord({
    required this.eventId,
    required this.screenId,
    required this.localDate,
    required this.occurredAtUtc,
  });

  /// Local usage-event row ID.
  final int eventId;

  /// Allowlisted screen ID.
  final String screenId;

  /// Captured local date, when resolved.
  final LocalDate? localDate;

  /// UTC event timestamp, when resolved.
  final DateTime? occurredAtUtc;
}

/// Contributor detail data for one insight card.
final class InsightContributorData {
  /// Creates contributor detail data.
  const InsightContributorData({
    required this.actionRecords,
    required this.contextRecords,
    required this.actionRefCount,
    required this.listedActionRefs,
    required this.missingActionRefs,
    required this.missingContextRefs,
    required this.contextConsentEnabled,
  });

  /// Resolved (still-present) contributing actions.
  final List<InsightActionRecord> actionRecords;

  /// Consent-approved, resolved local usage-context refs.
  final List<InsightContextRecord> contextRecords;

  /// Complete contributing action count reported by the engine.
  final int actionRefCount;

  /// Number of action refs included in the insight object (may be capped at 50).
  final int listedActionRefs;

  /// Listed action refs whose source rows are no longer available.
  final int missingActionRefs;

  /// Context refs whose source rows are no longer available.
  final int missingContextRefs;

  /// Whether local usage-event consent is currently on.
  final bool contextConsentEnabled;

  /// Whether the engine capped the listed refs below the complete count.
  bool get isCapped => actionRefCount > listedActionRefs;

  /// Local fallback when no provenance loader is available.
  ///
  /// Shows only refs already present in the engine insight; no date or origin
  /// is invented.
  factory InsightContributorData.unresolvedFromCard(InsightCardData card) {
    return InsightContributorData(
      actionRecords: [
        for (final ref in card.actionRefs)
          InsightActionRecord(
            ref: ref,
            localDate: null,
            occurredAtUtc: null,
            origin: null,
          ),
      ],
      contextRecords: [
        if (card.contextConsentEnabled)
          for (final ref in card.contextRefs)
            InsightContextRecord(
              eventId: ref.eventId,
              screenId: ref.screenId,
              localDate: ref.localDate,
              occurredAtUtc: null,
            ),
      ],
      actionRefCount: card.actionRefCount,
      listedActionRefs: card.actionRefs.length,
      missingActionRefs: 0,
      missingContextRefs: 0,
      contextConsentEnabled: card.contextConsentEnabled,
    );
  }
}

/// Loads contributor detail for one card.
typedef InsightContributorLoader =
    Future<InsightContributorData> Function(InsightCardData card);

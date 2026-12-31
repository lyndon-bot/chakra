import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/features/insights/insights.dart';

import 'insight_test_support.dart';

final _forbiddenCopy = RegExp(
  r'\b(calorie|calories|kcal|burn|burned|weight|weigh|pounds?|lbs?|'
  r'because|caused|causes|diagnos\w*|treatment|treat|cure|medical|clinical|'
  r'deficit|grams?|bodyweight|body-weight|peso|calor[ií]a\w*|quemar|'
  r'diagn[oó]stico|tratamiento|m[eé]dico|cl[ií]nic\w*|d[eé]ficit|gramos?|'
  r'porque|causad\w*)\b',
  caseSensitive: false,
  unicode: true,
);

void main() {
  group('InsightCopy localization', () {
    test('every copy key resolves in EN and ES without fallback', () {
      final en = const InsightCopy('en');
      final es = const InsightCopy('es');
      expect(InsightCopy.localizationKeys, isNotEmpty);
      for (final key in InsightCopy.localizationKeys) {
        final enValue = en.resolve(key);
        final esValue = es.resolve(key);
        expect(enValue.text, isNot(key), reason: 'missing EN for $key');
        expect(esValue.text, isNot(key), reason: 'missing ES for $key');
        expect(enValue.usedFallback, isFalse, reason: 'EN fallback for $key');
        expect(esValue.usedFallback, isFalse, reason: 'ES fallback for $key');
      }
    });

    test('all P2.10 metric IDs and engine copy keys resolve', () {
      final en = const InsightCopy('en');
      final es = const InsightCopy('es');
      for (final spec in AnalyticsMetricRegistry.metrics) {
        for (final kind in InsightCopy.copyKinds) {
          final key = 'insight.${spec.id}.$kind';
          final enValue = en.resolve(key);
          final esValue = es.resolve(key);
          expect(enValue.usedFallback, isFalse, reason: key);
          expect(esValue.usedFallback, isFalse, reason: key);
          expect(enValue.text, isNot(key), reason: key);
          expect(esValue.text, isNot(key), reason: key);
          expect(enValue.text, contains(en.metricLabel(spec.id)), reason: key);
          expect(esValue.text, contains(es.metricLabel(spec.id)), reason: key);
        }
        expect(en.metricLabel(spec.id), isNot(spec.id));
        expect(es.metricLabel(spec.id), isNot(spec.id));
      }
      expect(
        en.copyKeyKindText('insight.M-WRK-01.vs_previous'),
        'current window compared with the previous equal-length window',
      );
      expect(
        en.copyKeyText('insight.M-WRK-01.vs_previous'),
        'Strength sessions: current window compared with the previous '
        'equal-length window',
      );
      expect(
        es.copyKeyKindText('insight.M-WRK-01.vs_previous'),
        'ventana actual frente a la ventana anterior equivalente',
      );
    });

    test('unknown copy keys fall back to the key itself', () {
      final copy = const InsightCopy('en');
      expect(
        copy.resolve('insight.M-UNKNOWN.vs_previous').text,
        'insight.M-UNKNOWN.vs_previous',
      );
      expect(copy.resolve('insights.missing.key').text, 'insights.missing.key');
      expect(
        copy.copyKeyKindText('insight.M-WRK-01.unknown_kind'),
        'insight.M-WRK-01.unknown_kind',
      );
    });

    test('copy avoids calorie, body-weight, and causal/medical claims', () {
      for (final locale in ['en', 'es']) {
        final copy = InsightCopy(locale);
        for (final key in InsightCopy.localizationKeys) {
          final text = copy.text(key);
          expect(
            _forbiddenCopy.hasMatch(text),
            isFalse,
            reason: '$locale/$key has forbidden copy: $text',
          );
        }
        final dynamicTexts = [
          copy.actionCount(1),
          copy.actionCount(4),
          copy.contextCount(1),
          copy.contextCount(3),
          copy.viewContributorsLabel(1),
          copy.viewContributorsLabel(2),
          copy.cappedContributors(50, 120),
          copy.missingContributors(1),
          copy.missingContext(2),
          copy.importedExcluded(2),
          copy.recapCount(0),
          copy.recapCount(1),
          copy.recapCount(3),
        ];
        for (final text in dynamicTexts) {
          expect(
            _forbiddenCopy.hasMatch(text),
            isFalse,
            reason: '$locale dynamic copy has forbidden text: $text',
          );
        }
      }
    });

    test('fallback locale is explicit', () {
      final resolved = const InsightCopy('fr').resolve('insights.current');
      expect(resolved.usedFallback, isTrue);
      expect(resolved.text, 'Current');
      expect(resolved.locale, 'en');
    });

    test('metric copy keys are localized by metric and state', () {
      final en = const InsightCopy('en');
      final es = const InsightCopy('es');
      expect(
        en.copyKeyText('insight.M-WRK-04.empty'),
        'Strength training volume: nothing logged in this window',
      );
      expect(
        es.copyKeyText('insight.M-NUT-02.no_baseline'),
        'Comidas con 3+ colores: ventana actual; aún no hay línea base',
      );
      expect(
        en.copyKeyText('insight.M-AV-01.current'),
        contains('Avatar and Zen Stability'),
      );
      expect(es.metricLabel('M-SLP-02'), 'Puntuación media de recuperación');
    });
  });

  group('formatters and semantics', () {
    test('metric values use registry precision and locale separators', () {
      const en = InsightCopy('en');
      const es = InsightCopy('es');
      expect(formatInsightMetricValue(1234, 'M-WRK-04', en), '1234 kg');
      expect(formatInsightMetricValue(62.4, 'M-AV-01', en), '62.4 points');
      expect(formatInsightMetricValue(62.4, 'M-AV-01', es), '62,4 puntos');
      expect(formatInsightMetricValue(0.3, 'M-NUT-03', en), '0.3 ratio');
      expect(formatInsightMetricValue(12, 'M-WRK-01', en), '12 sessions');
      expect(formatInsightNumber(62.4, 1, es), '62,4');
    });

    test('metric values never display body-weight or calorie units', () {
      const copy = InsightCopy('en');
      for (final spec in AnalyticsMetricRegistry.metrics) {
        final text = formatInsightMetricValue(
          12.5,
          spec.id,
          copy,
        ).toLowerCase();
        expect(text.contains('calorie'), isFalse, reason: spec.id);
        expect(text.contains('kcal'), isFalse, reason: spec.id);
        expect(text.contains('weight'), isFalse, reason: spec.id);
        expect(text.contains('lb'), isFalse, reason: spec.id);
      }
    });

    test('window ranges localize EN/ES and mark partial periods', () {
      final window = insightWeekWindow();
      expect(
        formatInsightWindow(window, const InsightCopy('en')),
        'Dec 28–30, 2026',
      );
      expect(
        formatInsightWindow(window, const InsightCopy('es')),
        '28–30 dic 2026',
      );
      expect(
        formatInsightWindow(
          window,
          const InsightCopy('en'),
          includePartial: true,
        ),
        'Dec 28–30, 2026 · Partial period',
      );
      expect(
        formatInsightWindow(
          window,
          const InsightCopy('es'),
          includePartial: true,
        ),
        '28–30 dic 2026 · Periodo parcial',
      );
    });

    test('coverage and directions pair text with status', () {
      const calendar = AnalyticsCoverage(
        mode: AnalyticsCoverageMode.calendar,
        observed: 5,
        expected: 7,
        ratio: 5 / 7,
        status: AnalyticsCoverageStatus.partial,
        minimumMet: true,
      );
      expect(
        formatInsightCoverage(calendar, const InsightCopy('en')),
        '5 of 7 days · Partial',
      );
      expect(
        formatInsightCoverage(calendar, const InsightCopy('es')),
        '5 de 7 días · Parcial',
      );
      const records = AnalyticsCoverage(
        mode: AnalyticsCoverageMode.records,
        observed: 3,
        expected: 4,
        ratio: 0.75,
        status: AnalyticsCoverageStatus.insufficient,
        minimumMet: false,
      );
      expect(
        formatInsightCoverage(records, const InsightCopy('en')),
        '3 of 4 records · Insufficient',
      );
      const authoritative = AnalyticsCoverage(
        mode: AnalyticsCoverageMode.authoritative,
        observed: null,
        expected: null,
        ratio: null,
        status: AnalyticsCoverageStatus.complete,
        minimumMet: true,
      );
      expect(
        formatInsightCoverage(authoritative, const InsightCopy('en')),
        'Complete',
      );
    });

    test('target formatting uses target units', () {
      const en = InsightCopy('en');
      const sleepTarget = AnalyticsTarget.range(
        min: 420,
        max: 540,
        unit: 'minutes',
        source: 'profile',
        sourceId: 1,
      );
      const waterTarget = AnalyticsTarget.value(
        value: 8,
        unit: 'cups',
        source: 'profile',
        sourceId: 1,
      );
      expect(formatInsightTarget(sleepTarget, en), '420–540 minutes');
      expect(formatInsightTarget(waterTarget, en), '8 cups');
    });

    test('semantics include metric, window, baseline, coverage, partial', () {
      final data = insightCardData(
        metricId: 'M-WRK-01',
        window: insightWeekWindow(),
        value: 3,
        actionRefs: [
          const AnalyticsSourceRef(
            type: AnalyticsRefType.workoutSession,
            sourceId: 1,
          ),
        ],
        contextRefs: [insightContextRef(eventId: 9)],
        contextConsentEnabled: true,
      );
      final text = insightSemantics(data, const InsightCopy('en'));
      expect(text, contains('Strength sessions'));
      expect(text, contains('Dec 28–30, 2026'));
      expect(text, contains('Baseline'));
      expect(text, contains('Coverage'));
      expect(text, contains('Partial period'));
      expect(text, contains('contributing action'));
      expect(text, contains('local screen view'));
      expect(_forbiddenCopy.hasMatch(text), isFalse);
    });

    test('context rows show only screen label and local date', () {
      const copy = InsightCopy('en');
      final record = InsightContextRecord(
        eventId: 1,
        screenId: 'home',
        localDate: LocalDate(2026, 12, 28),
        occurredAtUtc: null,
      );
      expect(formatInsightContextRecord(record, copy), 'Home · Dec 28, 2026');
      expect(
        formatInsightContextRecord(record, const InsightCopy('es')),
        'Inicio · 28 dic 2026',
      );
    });
  });
}

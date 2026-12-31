import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/features/charts/charts.dart';

import 'chart_test_support.dart';

void main() {
  group('ChartCopy localization', () {
    test('every chart copy key resolves in EN and ES without fallback', () {
      final en = ChartCopy('en');
      final es = ChartCopy('es');
      expect(ChartCopy.localizationKeys, isNotEmpty);
      for (final key in ChartCopy.localizationKeys) {
        final enValue = en.resolve(key);
        final esValue = es.resolve(key);
        expect(enValue.text, isNot(key), reason: 'missing EN for $key');
        expect(esValue.text, isNot(key), reason: 'missing ES for $key');
        expect(enValue.usedFallback, isFalse, reason: 'EN fallback for $key');
        expect(esValue.usedFallback, isFalse, reason: 'ES fallback for $key');
      }
    });

    test('all registry metrics have EN and ES labels', () {
      final en = ChartCopy('en');
      final es = ChartCopy('es');
      for (final spec in AnalyticsMetricRegistry.metrics) {
        final key = 'charts.metric.${spec.id}';
        expect(en.resolve(key).usedFallback, isFalse, reason: spec.id);
        expect(es.resolve(key).usedFallback, isFalse, reason: spec.id);
        expect(en.metricLabel(spec.id), isNot(spec.id));
        expect(es.metricLabel(spec.id), isNot(spec.id));
      }
      expect(en.metricLabel('M-WRK-04'), 'Strength training volume');
      expect(es.metricLabel('M-WRK-04'), 'Volumen de entrenamiento de fuerza');
    });

    test('copy avoids calorie, body-weight, and causal/medical claims', () {
      final forbidden = RegExp(
        r'\b(calorie|calories|kcal|burn|burned|weight|weigh|pounds?|lbs?|'
        r'because|caused|causes|diagnos\w*|treatment|treat|cure|medical|'
        r'clinical|deficit|grams?|bodyweight|body-weight|peso|calor[ií]a\w*|'
        r'quemar|diagn[oó]stico|tratamiento|m[eé]dico|cl[ií]nic\w*|'
        r'd[eé]ficit|gramos?|porque|causad\w*)\b',
        caseSensitive: false,
        unicode: true,
      );
      for (final locale in ['en', 'es']) {
        final copy = ChartCopy(locale);
        for (final key in ChartCopy.localizationKeys) {
          final text = copy.text(key);
          expect(
            forbidden.hasMatch(text),
            isFalse,
            reason: '$locale/$key has forbidden copy: $text',
          );
        }
      }
    });

    test('fallback locale is explicit', () {
      final resolved = const ChartCopy('fr').resolve('charts.current');
      expect(resolved.usedFallback, isTrue);
      expect(resolved.text, 'Current');
      expect(resolved.locale, 'en');
    });
  });

  group('formatting', () {
    test('metric values use registry precision and locale separators', () {
      final en = ChartCopy('en');
      final es = ChartCopy('es');
      expect(formatChartMetricValue(1234, 'M-WRK-04', en), '1234 kg');
      expect(formatChartMetricValue(1234, 'M-WRK-04', es), '1234 kg');
      expect(formatChartMetricValue(62.4, 'M-AV-01', en), '62.4 points');
      expect(formatChartMetricValue(62.4, 'M-AV-01', es), '62,4 puntos');
      expect(formatChartMetricValue(0.3, 'M-NUT-03', en), '0.3 ratio');
      expect(formatChartMetricValue(12, 'M-WRK-01', en), '12 sessions');
      expect(formatChartNumber(62.4, 1, en), '62.4');
      expect(formatChartNumber(62.4, 1, es), '62,4');
    });

    test('metric values never display body-weight or calorie units', () {
      final copy = ChartCopy('en');
      for (final spec in AnalyticsMetricRegistry.metrics) {
        final text = formatChartMetricValue(12.5, spec.id, copy).toLowerCase();
        expect(text.contains('calorie'), isFalse, reason: spec.id);
        expect(text.contains('kcal'), isFalse, reason: spec.id);
        expect(text.contains('weight'), isFalse, reason: spec.id);
        expect(text.contains('lb'), isFalse, reason: spec.id);
      }
    });

    test('window ranges localize EN/ES and mark partial periods', () {
      final window = AnalyticsWindow(
        grain: AnalyticsGrain.rolling7,
        start: LocalDate(2026, 12, 24),
        end: LocalDate(2026, 12, 30),
        partial: false,
      );
      expect(formatChartWindow(window, ChartCopy('en')), 'Dec 24–30, 2026');
      expect(formatChartWindow(window, ChartCopy('es')), '24–30 dic 2026');
      final partial = AnalyticsWindow(
        grain: AnalyticsGrain.week,
        start: LocalDate(2026, 12, 28),
        end: LocalDate(2026, 12, 30),
        partial: true,
      );
      expect(
        formatChartWindow(partial, ChartCopy('en'), includePartial: true),
        'Dec 28–30, 2026 · Partial period',
      );
      expect(
        formatChartWindow(partial, ChartCopy('es'), includePartial: true),
        '28–30 dic 2026 · Periodo parcial',
      );
      final crossYear = AnalyticsWindow(
        grain: AnalyticsGrain.week,
        start: LocalDate(2026, 12, 29),
        end: LocalDate(2027, 1, 4),
        partial: false,
      );
      expect(
        formatChartWindow(crossYear, ChartCopy('en')),
        'Dec 29, 2026 – Jan 4, 2027',
      );
      expect(
        formatChartWindow(crossYear, ChartCopy('es')),
        '29 dic 2026 – 4 ene 2027',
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
        formatChartCoverage(calendar, ChartCopy('en')),
        '5 of 7 days · Partial',
      );
      expect(
        formatChartCoverage(calendar, ChartCopy('es')),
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
        formatChartCoverage(records, ChartCopy('en')),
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
      expect(formatChartCoverage(authoritative, ChartCopy('en')), 'Complete');
      expect(formatChartCoverage(authoritative, ChartCopy('es')), 'Completa');
      const meta = AnalyticsCoverage(
        mode: AnalyticsCoverageMode.meta,
        observed: null,
        expected: null,
        ratio: null,
        status: AnalyticsCoverageStatus.notApplicable,
        minimumMet: false,
      );
      expect(formatChartCoverage(meta, ChartCopy('en')), 'Not applicable');
      expect(formatChartCoverage(meta, ChartCopy('es')), 'No aplica');
      expect(ChartCopy('en').directionLabel(AnalyticsDirection.up), 'Up');
      expect(ChartCopy('es').directionLabel(AnalyticsDirection.down), 'Baja');
      expect(
        ChartCopy('en').directionLabel(AnalyticsDirection.stable),
        'Steady',
      );
    });

    test('targets and state messages use neutral precision', () {
      const range = AnalyticsTarget.range(
        min: 420,
        max: 540,
        unit: 'minutes',
        source: 'profile',
        sourceId: 1,
      );
      expect(formatChartTarget(range, ChartCopy('en')), '420–540 minutes');
      expect(formatChartTarget(range, ChartCopy('es')), '420–540 minutos');
      const cups = AnalyticsTarget.value(
        value: 8,
        unit: 'cups',
        source: 'profile',
        sourceId: 1,
      );
      expect(formatChartTarget(cups, ChartCopy('en')), '8 cups');
      expect(formatChartTarget(cups, ChartCopy('es')), '8 tazas');
      expect(
        chartStateMessage(
          AnalyticsDisplayState.insufficientData,
          'no_target',
          ChartCopy('en'),
        ),
        'This metric needs a personal target.',
      );
      expect(
        chartStateMessage(
          AnalyticsDisplayState.insufficientData,
          'no_target',
          ChartCopy('es'),
        ),
        'Esta métrica necesita un objetivo personal.',
      );
      expect(
        chartStateMessage(AnalyticsDisplayState.empty, null, ChartCopy('en')),
        'Nothing logged in this window',
      );
      expect(
        chartStateMessage(
          AnalyticsDisplayState.noBaseline,
          null,
          ChartCopy('en'),
        ),
        'No baseline yet',
      );
    });

    test(
      'insight semantics carry metric, window, value, baseline, coverage',
      () {
        final insight = volumeReadyInsight();
        final text = chartInsightSemantics(
          insight,
          ChartCopy('en'),
          title: 'Strength training volume trend',
        );
        expect(text, contains('Strength training volume trend'));
        expect(text, contains('Metric: Strength training volume'));
        expect(text, contains('Window: Dec 21–27, 2026'));
        expect(text, contains('Current: 100 kg'));
        expect(text, contains('Previous: 80 kg'));
        expect(text, contains('Up'));
        expect(text, contains('Coverage: 2 of 2 records · Complete'));
        expect(text.toLowerCase(), isNot(contains('calorie')));
        expect(text.toLowerCase(), isNot(contains('weight')));

        final partial = chartInsightSemantics(
          chartInsight(
            metricId: 'M-WRK-04',
            window: AnalyticsWindow(
              grain: AnalyticsGrain.week,
              start: LocalDate(2026, 12, 28),
              end: LocalDate(2026, 12, 30),
              partial: true,
            ),
            value: 600,
            displayState: AnalyticsDisplayState.noBaseline,
          ),
          ChartCopy('es'),
          title: 'Tendencia',
        );
        expect(partial, contains('Ventana: 28–30 dic 2026'));
        expect(partial, contains('Actual: 600 kg'));
        expect(partial, contains('Periodo parcial'));
        expect(partial, contains('Aún no hay línea base'));
      },
    );

    test(
      'radar and comparison semantics include unknown dimensions and labels',
      () {
        final radar = radarIncompleteInsight();
        final radarData = DimensionRadarData.fromInsight(radar);
        final radarText = radarSemantics(radarData, ChartCopy('en'));
        expect(radarText, contains('Four-dimension balance'));
        expect(radarText, contains('Muscle Definition: 80.0 / 100'));
        expect(radarText, contains('Mental Vitality: Not enough data'));
        expect(radarText, contains('Coverage: Insufficient'));

        final comparison = ComparisonBarData.fromInsight(volumeReadyInsight());
        final comparisonText = comparisonSemantics(comparison, ChartCopy('en'));
        expect(comparisonText, contains('Current: 100 kg'));
        expect(comparisonText, contains('Previous: 80 kg'));
        expect(comparisonText, contains('Window: Dec 21–27, 2026'));
        expect(comparisonText, contains('Coverage: 2 of 2 records · Complete'));
      },
    );
  });

  group('non-color visuals', () {
    test('each heatmap state has a distinct icon, label, and pattern', () {
      final copy = ChartCopy('en');
      final states = MuscleHeatmapGroupState.values;
      expect(
        states.map((state) => heatStateVisual(state).icon).toSet(),
        hasLength(states.length),
      );
      expect(
        states.map(copy.heatmapStateLabel).toSet(),
        hasLength(states.length),
      );
      expect(
        states.map((state) => heatStateVisual(state).fill).toSet().length,
        greaterThanOrEqualTo(3),
      );
      expect(states.where((state) => heatStateVisual(state).hatch), [
        MuscleHeatmapGroupState.supporting,
      ]);
      expect(states.where((state) => heatStateVisual(state).dotted), [
        MuscleHeatmapGroupState.unknown,
      ]);
    });

    test('each radar dimension has a distinct icon, color, and label', () {
      final copy = ChartCopy('en');
      final keys = kRadarDimensionKeys;
      expect(
        keys.map((key) => radarDimensionVisual(key).icon).toSet(),
        hasLength(keys.length),
      );
      expect(
        keys.map((key) => radarDimensionVisual(key).color).toSet(),
        hasLength(keys.length),
      );
      expect(
        keys.map(copy.radarDimensionLabel).toSet(),
        hasLength(keys.length),
      );
      expect(keys.map(copy.radarShortLabel).toSet(), hasLength(keys.length));
      for (final key in keys) {
        expect(
          copy.resolve('charts.radar.dimension.$key').usedFallback,
          isFalse,
        );
        expect(copy.resolve('charts.radar.short.$key').usedFallback, isFalse);
      }
    });

    test('direction and coverage glyphs are distinct and text-paired', () {
      expect(
        AnalyticsDirection.values.map(directionIcon).toSet(),
        hasLength(AnalyticsDirection.values.length),
      );
      expect(
        AnalyticsCoverageStatus.values.map(coverageStatusIcon).toSet(),
        hasLength(AnalyticsCoverageStatus.values.length),
      );
    });
  });
}

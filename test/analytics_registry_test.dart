import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';

void main() {
  group('analytics metric registry', () {
    const expectedIds = [
      'M-WRK-01',
      'M-WRK-02',
      'M-WRK-03',
      'M-WRK-04',
      'M-SLP-01',
      'M-SLP-02',
      'M-NUT-01',
      'M-NUT-02',
      'M-NUT-03',
      'M-NUT-04a',
      'M-NUT-04b',
      'M-NUT-04c',
      'M-HYD-01',
      'M-ECO-01',
      'M-ECO-02',
      'M-GOAL-01',
      'M-AV-01',
      'M-COV-01',
    ];

    test('exactly the 18 confirmed metric IDs are registered', () {
      expect(AnalyticsMetricRegistry.metricIds, expectedIds);
      expect(AnalyticsMetricRegistry.metricIds.toSet().length, 18);
      expect(
        AnalyticsMetricRegistry.metrics.every(
          (spec) => spec.id == AnalyticsMetricRegistry.byId[spec.id]!.id,
        ),
        isTrue,
      );
      expect(
        () => AnalyticsMetricRegistry.requireMetric('M-WRK-99'),
        throwsArgumentError,
      );
    });

    test('weekly recap priority contains every metric exactly once', () {
      expect(AnalyticsMetricRegistry.weeklyRecapPriority, [
        'M-WRK-04',
        'M-WRK-01',
        'M-SLP-02',
        'M-NUT-02',
        'M-HYD-01',
        'M-ECO-01',
        'M-GOAL-01',
        'M-AV-01',
        'M-WRK-02',
        'M-WRK-03',
        'M-SLP-01',
        'M-NUT-01',
        'M-NUT-03',
        'M-NUT-04a',
        'M-NUT-04b',
        'M-NUT-04c',
        'M-ECO-02',
        'M-COV-01',
      ]);
      expect(
        AnalyticsMetricRegistry.weeklyRecapPriority.toSet(),
        expectedIds.toSet(),
      );
      expect(AnalyticsMetricRegistry.weeklyRecapPriority.length, 18);
    });

    test(
      'units, precision, default grains, and coverage modes match contract',
      () {
        final specs = AnalyticsMetricRegistry.byId;
        expect(specs['M-WRK-01']!.unit, 'sessions');
        expect(specs['M-WRK-01']!.defaultGrain, AnalyticsGrain.rolling7);
        expect(specs['M-WRK-01']!.coverageMode, AnalyticsCoverageMode.records);
        expect(specs['M-WRK-01']!.coverageRatioGate, 0.8);
        expect(specs['M-WRK-01']!.minimumValidSessions, 2);

        expect(specs['M-WRK-02']!.unit, 'minutes');
        expect(specs['M-WRK-02']!.storedDecimalPlaces, 0);

        expect(specs['M-WRK-03']!.unit, 'groups');
        expect(specs['M-WRK-03']!.minimumValidSessions, 2);

        expect(specs['M-WRK-04']!.unit, 'kg');
        expect(specs['M-WRK-04']!.defaultGrain, AnalyticsGrain.week);
        expect(specs['M-WRK-04']!.storedDecimalPlaces, 0);
        expect(specs['M-WRK-04']!.minimumValidSessions, 2);
        expect(specs['M-WRK-04']!.minimumValidRecords, 1);

        expect(specs['M-SLP-01']!.unit, 'nights');
        expect(specs['M-SLP-01']!.coverageMode, AnalyticsCoverageMode.calendar);
        expect(specs['M-SLP-01']!.coverageRatioGate, 0.5);
        expect(
          specs['M-SLP-01']!.targetRequirement,
          AnalyticsTargetRequirement.sleepRange,
        );

        expect(specs['M-SLP-02']!.unit, 'domain_points');
        expect(specs['M-SLP-02']!.storedDecimalPlaces, 1);

        expect(specs['M-NUT-01']!.unit, 'colors_per_meal');
        expect(specs['M-NUT-01']!.storedDecimalPlaces, 1);
        expect(specs['M-NUT-02']!.unit, 'meals');
        expect(specs['M-NUT-03']!.unit, 'ratio');
        expect(specs['M-NUT-03']!.storedDecimalPlaces, isNull);
        expect(
          specs['M-NUT-03']!.improvementSign,
          AnalyticsImprovementSign.down,
        );
        expect(specs['M-NUT-04a']!.unit, 'ordinal_average');
        expect(specs['M-NUT-04b']!.componentKeys, contains('mixed'));
        expect(specs['M-NUT-04c']!.unit, 'ordinal_average');

        expect(specs['M-HYD-01']!.unit, 'days');
        expect(
          specs['M-HYD-01']!.targetRequirement,
          AnalyticsTargetRequirement.waterCups,
        );

        expect(specs['M-ECO-01']!.unit, 'coins');
        expect(specs['M-ECO-01']!.defaultGrain, AnalyticsGrain.week);
        expect(
          specs['M-ECO-01']!.coverageMode,
          AnalyticsCoverageMode.authoritative,
        );
        expect(
          specs['M-ECO-01']!.improvementSign,
          AnalyticsImprovementSign.neutral,
        );
        expect(specs['M-ECO-02']!.unit, 'days');
        expect(specs['M-ECO-02']!.defaultGrain, AnalyticsGrain.week);

        expect(specs['M-GOAL-01']!.unit, 'ratio');
        expect(specs['M-GOAL-01']!.defaultGrain, AnalyticsGrain.goalPeriod);
        expect(specs['M-GOAL-01']!.requiresBaseline, isFalse);
        expect(
          specs['M-GOAL-01']!.improvementSign,
          AnalyticsImprovementSign.towardTarget,
        );

        expect(specs['M-AV-01']!.unit, 'domain_points');
        expect(specs['M-AV-01']!.defaultGrain, AnalyticsGrain.week);
        expect(specs['M-AV-01']!.requiresBaseline, isFalse);
        expect(
          specs['M-AV-01']!.improvementSign,
          AnalyticsImprovementSign.domainDefined,
        );

        expect(specs['M-COV-01']!.unit, 'ratio');
        expect(specs['M-COV-01']!.coverageMode, AnalyticsCoverageMode.meta);
        expect(specs['M-COV-01']!.requiresBaseline, isFalse);
        expect(
          specs['M-COV-01']!.improvementSign,
          AnalyticsImprovementSign.neutral,
        );
      },
    );

    test(
      'every metric encodes supported grains, gates, components, and refs',
      () {
        for (final spec in AnalyticsMetricRegistry.metrics) {
          expect(spec.supportedGrains, isNotEmpty, reason: spec.id);
          expect(spec.name, isNotEmpty, reason: spec.id);
          expect(spec.definition, isNotEmpty, reason: spec.id);
          expect(spec.displayDecimalPlaces, greaterThanOrEqualTo(0));
          switch (spec.coverageMode) {
            case AnalyticsCoverageMode.calendar:
              expect(spec.coverageRatioGate, 0.5, reason: spec.id);
              expect(spec.minimumValidSessions, isNull, reason: spec.id);
              expect(spec.minimumValidRecords, isNull, reason: spec.id);
            case AnalyticsCoverageMode.records:
              expect(spec.coverageRatioGate, 0.8, reason: spec.id);
              expect(
                spec.minimumValidSessions != null ||
                    spec.minimumValidRecords != null,
                isTrue,
                reason: spec.id,
              );
            case AnalyticsCoverageMode.authoritative:
            case AnalyticsCoverageMode.meta:
              expect(spec.coverageRatioGate, isNull, reason: spec.id);
              expect(spec.minimumValidSessions, isNull, reason: spec.id);
              expect(spec.minimumValidRecords, isNull, reason: spec.id);
          }
          if (spec.coverageMode == AnalyticsCoverageMode.meta) {
            expect(spec.requiresBaseline, isFalse);
          }
          if (spec.actionRefTypes.isEmpty) {
            expect(
              spec.family,
              anyOf('economy', 'avatar', 'meta'),
              reason: '${spec.id} has no action refs',
            );
          }
        }
      },
    );

    test('canonical muscle group list is the accepted 24-group set', () {
      expect(AnalyticsMetricRegistry.canonicalMuscleGroupIds.length, 24);
      expect(AnalyticsMetricRegistry.canonicalMuscleGroupIdSet.length, 24);
      expect(
        AnalyticsMetricRegistry.canonicalMuscleGroupIds,
        containsAll(['chest', 'quadriceps', 'upper-back', 'obliques']),
      );
    });

    test('ref and context caps match the contract', () {
      expect(analyticsActionRefLimit, 50);
      expect(analyticsContextRefLimit, 20);
      expect(analyticsInsightSchemaVersion, 1);
    });
  });
}

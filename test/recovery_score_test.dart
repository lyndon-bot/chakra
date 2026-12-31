import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/recovery/recovery_score.dart';

const _calculator = RecoveryScoreCalculator();

RecoveryEvaluation _evaluate({
  int? targetMin = 420,
  int? targetMax = 540,
  DateTime? sleepStart,
  DateTime? sleepEnd,
  int? durationMin = 480,
  int? qualityScore = 3,
  int? recoveryFeeling = 3,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return _calculator.evaluate(
    sleepStartUtc: sleepStart ?? DateTime.utc(2026, 12, 29, 23),
    sleepEndUtc: sleepEnd ?? DateTime.utc(2026, 12, 30, 7),
    durationMin: durationMin,
    qualityScore: qualityScore,
    recoveryFeeling: recoveryFeeling,
    targetMinMinutes: targetMin,
    targetMaxMinutes: targetMax,
    origin: origin,
  );
}

void main() {
  group('D-08 recovery score formula', () {
    test('in-range night uses D = 100 and yields 76.0 (example 14)', () {
      final result = _evaluate(
        targetMin: 420,
        targetMax: 540,
        durationMin: 480,
        qualityScore: 3,
        recoveryFeeling: 3,
      );
      expect(result.isKnown, isTrue);
      expect(result.score, 76.0);
      expect(result.durationComponent, closeTo(100, 1e-9));
      expect(result.qualityComponent, 60);
      expect(result.feelingComponent, 60);
      expect(result.unknownReason, isNull);
    });

    test(
      'below-target night decays smoothly and rounds half-up to 82.3 (example 15)',
      () {
        final result = _evaluate(
          targetMin: 420,
          targetMax: 540,
          durationMin: 360,
          qualityScore: 4,
          recoveryFeeling: 4,
        );
        expect(result.durationComponent, closeTo(36000 / 420, 1e-9));
        expect(result.score, 82.3);
      },
    );

    test('above-target night decays smoothly and yields 72.0 (example 16)', () {
      final result = _evaluate(
        targetMin: 420,
        targetMax: 540,
        durationMin: 600,
        qualityScore: 3,
        recoveryFeeling: 3,
      );
      expect(result.durationComponent, closeTo(90, 1e-9));
      expect(result.score, 72.0);
    });

    test('duration at either target bound is fully in range', () {
      expect(
        _evaluate(durationMin: 420, qualityScore: 5, recoveryFeeling: 5).score,
        100.0,
      );
      expect(
        _evaluate(durationMin: 540, qualityScore: 1, recoveryFeeling: 1).score,
        52.0,
      );
    });

    test('1–5 ratings map linearly to 20–100', () {
      final low = _evaluate(qualityScore: 1, recoveryFeeling: 1);
      final high = _evaluate(qualityScore: 5, recoveryFeeling: 5);
      expect(low.qualityComponent, 20);
      expect(low.feelingComponent, 20);
      expect(high.qualityComponent, 100);
      expect(high.feelingComponent, 100);
      expect(low.score, 52.0);
      expect(high.score, 100.0);
    });

    test('half-up rounding resolves an exact decimal tie upward', () {
      // D = 100 × 1 / 800 = 0.125; R = 12.05 exactly.
      final result = _evaluate(
        targetMin: 800,
        targetMax: 900,
        durationMin: 1,
        qualityScore: 1,
        recoveryFeeling: 1,
      );
      expect(result.durationComponent, 0.125);
      expect(result.score, 12.1);
    });

    test('stored duration takes precedence over elapsed times', () {
      final result = _evaluate(
        durationMin: 360,
        qualityScore: 1,
        recoveryFeeling: 1,
      );
      expect(result.durationComponent, closeTo(36000 / 420, 1e-9));
      expect(result.score, 46.3);
    });

    test(
      'derives duration half-up to the nearest minute when stored duration is null',
      () {
        final start = DateTime.utc(2026, 12, 29, 23);
        final result = _evaluate(
          durationMin: null,
          sleepStart: start,
          sleepEnd: start.add(const Duration(hours: 8, seconds: 30)),
        );
        // 480.5 minutes rounds half-up to 481, still inside 420–540 → D=100.
        expect(result.score, 76.0);

        final belowTarget = _evaluate(
          targetMin: 480,
          targetMax: 600,
          durationMin: null,
          sleepStart: start,
          sleepEnd: DateTime.utc(2026, 12, 30, 7, 0, 30),
          qualityScore: 1,
          recoveryFeeling: 1,
        );
        // 480.5 rounds to 481, which is inside 480–600; D = 100.
        expect(belowTarget.score, 52.0);

        final roundedDown = _evaluate(
          targetMin: 481,
          targetMax: 600,
          durationMin: null,
          sleepStart: start,
          sleepEnd: DateTime.utc(2026, 12, 30, 6, 59, 30),
          qualityScore: 1,
          recoveryFeeling: 1,
        );
        // 479.5 minutes rounds half-up to 480; 480 < 481 so D = 100 × 480 / 481.
        expect(roundedDown.durationComponent, closeTo(48000 / 481, 1e-9));
      },
    );

    test('duration 1440 is accepted and 1441 is rejected', () {
      final max = _evaluate(
        durationMin: 1440,
        qualityScore: 1,
        recoveryFeeling: 1,
      );
      expect(max.isKnown, isTrue);
      expect(max.score, 27.0);
      final tooLong = _evaluate(
        durationMin: 1441,
        qualityScore: 1,
        recoveryFeeling: 1,
      );
      expect(tooLong.score, isNull);
      expect(tooLong.unknownReason, RecoveryUnknownReason.invalidDuration);
    });
  });

  group('unknown inputs are null, never zero or renormalized', () {
    test('missing target bounds produce noTarget', () {
      for (final target in [
        _evaluate(targetMin: null, targetMax: 540),
        _evaluate(targetMin: 420, targetMax: null),
        _evaluate(targetMin: null, targetMax: null),
      ]) {
        expect(target.score, isNull);
        expect(target.durationComponent, isNull);
        expect(target.unknownReason, RecoveryUnknownReason.noTarget);
      }
    });

    test('invalid target bounds produce invalidTarget', () {
      for (final target in [
        _evaluate(targetMin: 0, targetMax: 540),
        _evaluate(targetMin: -60, targetMax: 540),
        _evaluate(targetMin: 540, targetMax: 420),
      ]) {
        expect(target.score, isNull);
        expect(target.unknownReason, RecoveryUnknownReason.invalidTarget);
      }
    });

    test('missing or invalid quality produces an explicit reason', () {
      final missing = _evaluate(qualityScore: null, recoveryFeeling: 4);
      expect(missing.score, isNull);
      expect(missing.unknownReason, RecoveryUnknownReason.missingQuality);

      for (final rating in [0, 6, -1]) {
        final invalid = _evaluate(qualityScore: rating, recoveryFeeling: 4);
        expect(invalid.score, isNull);
        expect(invalid.unknownReason, RecoveryUnknownReason.invalidQuality);
      }
    });

    test('missing or invalid recovery feeling produces an explicit reason', () {
      final missing = _evaluate(recoveryFeeling: null, qualityScore: 4);
      expect(missing.score, isNull);
      expect(missing.unknownReason, RecoveryUnknownReason.missingFeeling);

      for (final rating in [0, 6, -1]) {
        final invalid = _evaluate(recoveryFeeling: rating, qualityScore: 4);
        expect(invalid.score, isNull);
        expect(invalid.unknownReason, RecoveryUnknownReason.invalidFeeling);
      }
    });

    test('invalid durations produce invalidDuration', () {
      for (final result in [
        _evaluate(durationMin: 0),
        _evaluate(durationMin: -1),
        _evaluate(durationMin: 1441),
        _evaluate(durationMin: null, sleepEnd: DateTime.utc(2026, 12, 29, 23)),
        _evaluate(
          durationMin: null,
          sleepStart: DateTime.utc(2026, 12, 30, 7),
          sleepEnd: DateTime.utc(2026, 12, 29, 23),
        ),
        _evaluate(
          durationMin: null,
          sleepStart: DateTime.utc(2026, 12, 29, 23),
          sleepEnd: DateTime.utc(2026, 12, 29, 23, 0, 10),
        ),
      ]) {
        expect(result.score, isNull);
        expect(result.unknownReason, RecoveryUnknownReason.invalidDuration);
      }
    });

    test('imported nights are excluded even with valid inputs', () {
      final result = _evaluate(origin: RecordOrigin.imported);
      expect(result.score, isNull);
      expect(result.unknownReason, RecoveryUnknownReason.imported);
    });

    test('target validation happens before other missing inputs', () {
      final result = _evaluate(
        targetMin: null,
        targetMax: null,
        qualityScore: null,
        recoveryFeeling: null,
      );
      expect(result.unknownReason, RecoveryUnknownReason.noTarget);
    });
  });

  group('shared duration derivation and target helper', () {
    test(
      'deriveSleepDurationMinutes rounds half-up and rejects non-positive spans',
      () {
        final start = DateTime.utc(2026, 12, 29, 23);
        expect(
          deriveSleepDurationMinutes(start, DateTime.utc(2026, 12, 30, 7)),
          480,
        );
        expect(
          deriveSleepDurationMinutes(
            start,
            DateTime.utc(2026, 12, 30, 7, 0, 30),
          ),
          481,
        );
        expect(
          deriveSleepDurationMinutes(
            start,
            DateTime.utc(2026, 12, 30, 6, 59, 30),
          ),
          480,
        );
        expect(
          deriveSleepDurationMinutes(
            start,
            DateTime.utc(2026, 12, 30, 6, 59, 29),
          ),
          479,
        );
        expect(deriveSleepDurationMinutes(start, start), isNull);
        expect(
          deriveSleepDurationMinutes(
            start,
            start.subtract(const Duration(minutes: 1)),
          ),
          isNull,
        );
      },
    );

    test('SleepTargetRange requires both ordered positive bounds', () {
      expect(
        SleepTargetRange.tryCreate(
          minMinutes: 420,
          maxMinutes: 540,
        )!.contains(480),
        isTrue,
      );
      expect(
        SleepTargetRange.tryCreate(
          minMinutes: 420,
          maxMinutes: 540,
        )!.contains(420),
        isTrue,
      );
      expect(
        SleepTargetRange.tryCreate(
          minMinutes: 420,
          maxMinutes: 540,
        )!.contains(541),
        isFalse,
      );
      expect(
        SleepTargetRange.tryCreate(minMinutes: 420, maxMinutes: null),
        isNull,
      );
      expect(
        SleepTargetRange.tryCreate(minMinutes: null, maxMinutes: 540),
        isNull,
      );
      expect(
        SleepTargetRange.tryCreate(minMinutes: 0, maxMinutes: 540),
        isNull,
      );
      expect(
        SleepTargetRange.tryCreate(minMinutes: 540, maxMinutes: 420),
        isNull,
      );
    });
  });
}

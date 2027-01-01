import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/progress/training_load_caution_copy.dart';

const String _allowedDisclaimer =
    'General activity information, not medical advice.';

final RegExp _forbiddenCopy = RegExp(
  r'\b(safe\w*|all\s+clear|severity|injury\w*|risk\w*|warning\w*|'
  r'monitor\w*|medical\w*|diagnos\w*|treatment|treat|cure)\b',
  caseSensitive: false,
  unicode: true,
);

void main() {
  group('F-028 training-load caution copy', () {
    test(
      'uses the exact contract title, body, detail, labels, and value line',
      () {
        expect(trainingLoadCautionTitle, 'Training load check');
        expect(
          trainingLoadCautionBody,
          'Strength volume for this week so far is above the same days of your '
          'recent four weeks. Pace yourself and adjust to how you feel. General '
          'activity information, not medical advice.',
        );
        expect(
          trainingLoadCautionDetail,
          'Week to date · compared with the same days of each of the previous '
          'four weeks.',
        );
        expect(
          trainingLoadCautionImportedIncludes,
          'Includes imported workout history.',
        );
        expect(
          trainingLoadCautionImportedBasedOn,
          'Based on imported workout history.',
        );
        expect(
          trainingLoadCautionValueLine(currentKg: 30, baselineAverageKg: 20),
          '30 kg vs 20 kg average',
        );
        expect(trainingLoadCautionInsufficientBody, isNotEmpty);
        expect(trainingLoadCautionInsufficientBody, contains('No comparison'));
      },
    );

    test(
      'contains no forbidden safety, severity, injury, warning, monitoring, or medical copy',
      () {
        final candidates = <String>[
          trainingLoadCautionTitle,
          trainingLoadCautionBody,
          trainingLoadCautionDetail,
          trainingLoadCautionImportedIncludes,
          trainingLoadCautionImportedBasedOn,
          trainingLoadCautionInsufficientBody,
          trainingLoadCautionDismissLabel,
          trainingLoadCautionValueLine(currentKg: 250, baselineAverageKg: 213),
          trainingLoadCautionValueLine(currentKg: 0, baselineAverageKg: 0),
        ];
        for (final text in candidates) {
          final stripped = text.replaceAll(_allowedDisclaimer, '');
          expect(
            _forbiddenCopy.hasMatch(stripped),
            isFalse,
            reason: 'forbidden copy in: $text',
          );
        }
      },
    );

    test(
      'the exact disclaimer sentence is the only medical-advice occurrence',
      () {
        final allText = [
          trainingLoadCautionTitle,
          trainingLoadCautionBody,
          trainingLoadCautionDetail,
          trainingLoadCautionImportedIncludes,
          trainingLoadCautionImportedBasedOn,
          trainingLoadCautionInsufficientBody,
          trainingLoadCautionDismissLabel,
          trainingLoadCautionValueLine(currentKg: 250, baselineAverageKg: 213),
        ].join('\n');
        final occurrences = 'medical advice'
            .allMatches(allText.toLowerCase())
            .length;
        expect(occurrences, 1);
        expect(trainingLoadCautionBody, contains(_allowedDisclaimer));
        expect(trainingLoadCautionBody.split(_allowedDisclaimer).length - 1, 1);
      },
    );
  });
}

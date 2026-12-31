import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_document.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';

import 'support/owner_journal_fixture.dart';

void main() {
  test('parses the owner-journal preview shape and preserves dates/flags', () {
    final document = OwnerJournalParser.parseBytes(
      syntheticOwnerJournalBytes(),
    );

    expect(document.sessions.length, 5);
    expect(
      document.sessions.where((session) => session.localDate != null).length,
      4,
    );
    expect(
      document.sessions.where((session) => session.inferredDate).length,
      1,
    );
    expect(
      document.sessions
          .where((session) => session.inferredDate)
          .single
          .localDate,
      LocalDate(2025, 12, 30),
    );
    expect(document.undatedEntryCount, 2);
    expect(document.yearIsInferred, isTrue);
    expect(document.metaYearRecorded, isFalse);
    expect(document.metaYearInferred, isTrue);
    expect(document.metaInferredYear, 2026);
    expect(document.metaDatedSessionCount, 3);

    final recorded = document.sessions.first;
    expect(recorded.dateIso, '2026-01-04');
    expect(recorded.dateLabel, 'Jan 4');
    expect(recorded.focus, 'Synthetic push focus');
    expect(recorded.inferredDate, isFalse);
    expect(recorded.entries.length, 5);
    final legPress = recorded.entries[1];
    expect(legPress.kind, 'exercise');
    expect(legPress.sets, 3);
    expect(legPress.reps, 10);
    expect(legPress.loadKg, 40.0);
    expect(recorded.entries[2].canonicalId, 'Plank');
    expect(recorded.entries[2].reportedSetCount, 2);
    expect(recorded.entries[3].reportedSetCount, 4);
    expect(recorded.entries[4].reportedSetCount, 0);
    expect(recorded.sourceKey, 'owner_import:session:2026-01-04');
    expect(
      document.sessions.firstWhere((session) => session.inferredDate).sourceKey,
      'owner_import:inferred:2025-12-30',
    );
  });

  test('keeps the journal muscle-group tags on each entry', () {
    final json = syntheticOwnerJournalJson();
    final sessions = json['sessions'] as List<dynamic>;
    final entries =
        (sessions.first as Map<String, dynamic>)['entries'] as List<dynamic>;
    final legPress = entries[1] as Map<String, dynamic>;
    legPress['groups'] = ['quadriceps', 'glutes', 42, '', '  '];

    final document = OwnerJournalParser.parseString(jsonEncode(json));
    expect(document.sessions.first.entries[1].groups, ['quadriceps', 'glutes']);
    expect(document.sessions.first.entries[0].groups, isEmpty);
  });

  test('derives reported set counts only from honest source metrics', () {
    const withSets = OwnerJournalEntry(
      raw: '',
      name: 'x',
      kind: 'exercise',
      canonicalId: null,
      canonicalName: null,
      sets: 3,
      reps: 10,
      loadKg: null,
    );
    const withoutSets = OwnerJournalEntry(
      raw: '',
      name: 'x',
      kind: 'exercise',
      canonicalId: null,
      canonicalName: null,
      sets: 3,
      reps: null,
      loadKg: null,
    );
    const singleSet = OwnerJournalEntry(
      raw: '',
      name: 'x',
      kind: 'exercise',
      canonicalId: null,
      canonicalName: null,
      sets: null,
      reps: 8,
      loadKg: null,
    );
    const zeroSets = OwnerJournalEntry(
      raw: '',
      name: 'x',
      kind: 'exercise',
      canonicalId: null,
      canonicalName: null,
      sets: 0,
      reps: 8,
      loadKg: null,
    );
    expect(withSets.reportedSetCount, 3);
    expect(withoutSets.reportedSetCount, 0);
    expect(singleSet.reportedSetCount, 1);
    expect(zeroSets.reportedSetCount, 0);
  });

  test('missing/invalid date_iso stays undated and is never fabricated', () {
    final json = syntheticOwnerJournalJson();
    final sessions = json['sessions'] as List<dynamic>;
    final withoutDate =
        sessions.firstWhere(
              (session) =>
                  (session as Map<String, dynamic>)['date_iso'] == null,
            )
            as Map<String, dynamic>;
    withoutDate['date_iso'] = '2026-02-30'; // impossible civil date

    final document = OwnerJournalParser.parseString(jsonEncode(json));
    final invalid = document.sessions.firstWhere(
      (session) => session.dateIso == '2026-02-30',
    );
    expect(invalid.localDate, isNull);
    expect(invalid.sourceKey, isNull);
  });

  test('accepts a UTF-8 BOM and unknown extra keys', () {
    final json = syntheticOwnerJournalJson()..['extra'] = {'note': 'synthetic'};
    final bytes = utf8.encode('\uFEFF${jsonEncode(json)}');
    final document = OwnerJournalParser.parseBytes(bytes);
    expect(document.sessions.length, 5);
  });

  test('rejects malformed top-level shape', () {
    expect(
      () => OwnerJournalParser.parseBytes(utf8.encode('not json')),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(utf8.encode('[]')),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(jsonEncode({'sessions': []})),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(jsonEncode({'meta': {}, 'sessions': {}})),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(
          jsonEncode({'meta': {}, 'sessions': [], 'inferred_sessions': {}}),
        ),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(
          jsonEncode({
            'meta': {},
            'sessions': [
              {'entries': 'not a list'},
            ],
          }),
        ),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(
          jsonEncode({
            'meta': {},
            'sessions': ['not an object'],
          }),
        ),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => OwnerJournalParser.parseBytes(
        utf8.encode(
          jsonEncode({
            'meta': {},
            'sessions': [
              {
                'entries': ['not an object'],
              },
            ],
          }),
        ),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('note marker and source-key helpers round-trip', () {
    final marker = ownerImportNotesMarker('owner_import:session:2026-01-04');
    final notes = '$marker\nFocus: synthetic\nEntries:';
    expect(
      ownerImportSourceKeyFromNotes(notes),
      'owner_import:session:2026-01-04',
    );
    expect(ownerImportSourceKeyFromNotes('Ordinary manual note'), isNull);
    expect(ownerImportSourceKeyFromNotes(null), isNull);
  });
}

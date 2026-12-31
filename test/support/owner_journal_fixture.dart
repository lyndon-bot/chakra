import 'dart:convert';

/// Synthetic owner-journal preview fixture.
///
/// Contains no real journal content. The structure mirrors the accepted local
/// preview shape so parser/mapper/importer/UI tests never touch the private
/// owner file.
Map<String, dynamic> syntheticOwnerJournalJson({
  bool includeUndatedSession = true,
  bool includeDuplicateSession = false,
}) {
  final sessions = <Map<String, dynamic>>[
    {
      'date_label': 'Jan 4',
      'date_iso': '2026-01-04',
      'focus': 'Synthetic push focus',
      'heading': 'Synthetic heading Jan 4',
      'year_inferred': true,
      'entries': [
        _entry(raw: 'Synthetic header line', kind: 'header'),
        _entry(
          raw: 'Synthetic leg press 3x10 at 40 kg',
          name: 'Leg press',
          kind: 'exercise',
          sets: 3,
          reps: 10,
          loadKg: 40.0,
        ),
        _entry(
          raw: 'Synthetic plank 2x30',
          name: 'Plank',
          kind: 'exercise',
          canonicalId: 'Plank',
          canonicalName: 'Plank',
          sets: 2,
          reps: 30,
        ),
        _entry(
          raw: 'Synthetic unmapped movement 4x8 at 10 kg',
          name: 'Synthetic Unmapped Movement',
          kind: 'exercise',
          sets: 4,
          reps: 8,
          loadKg: 10.0,
        ),
        _entry(raw: 'Synthetic note line', kind: 'note'),
      ],
    },
    {
      'date_label': 'Jan 5',
      'date_iso': '2026-01-05',
      'focus': 'Synthetic cardio focus',
      'heading': 'Synthetic heading Jan 5',
      'year_inferred': true,
      'entries': [
        _entry(
          raw: 'Synthetic cardio block',
          name: 'Cardio',
          kind: 'cardio',
          tags: ['cardio'],
        ),
        _entry(raw: 'Synthetic recovery note', kind: 'note'),
      ],
    },
    {
      'date_label': 'Jan 6',
      'date_iso': '2026-01-06',
      'focus': 'Synthetic core focus',
      'heading': 'Synthetic heading Jan 6',
      'year_inferred': true,
      'entries': [
        _entry(
          raw: 'Synthetic russian twists 2x15',
          name: 'Russian twists',
          kind: 'exercise',
          sets: 2,
          reps: 15,
        ),
        _entry(
          raw: 'Synthetic ab roller 1x10',
          name: 'Ab Roller',
          kind: 'exercise',
          canonicalId: 'Ab_Roller',
          canonicalName: 'Ab Roller',
          sets: 1,
          reps: 10,
        ),
      ],
    },
    if (includeUndatedSession)
      {
        'date_label': 'Undated recorded section',
        'focus': 'Synthetic undated focus',
        'entries': [
          _entry(
            raw: 'Synthetic undated exercise',
            name: 'Synthetic Undated Movement',
            kind: 'exercise',
            sets: 1,
            reps: 5,
          ),
        ],
      },
    if (includeDuplicateSession)
      {
        'date_label': 'Jan 6 duplicate',
        'date_iso': '2026-01-06',
        'focus': 'Synthetic duplicate focus',
        'entries': [
          _entry(
            raw: 'Synthetic duplicate plank',
            name: 'Plank',
            kind: 'exercise',
            canonicalId: 'Plank',
            sets: 1,
            reps: 30,
          ),
        ],
      },
  ];

  return {
    'meta': {
      'title': 'Synthetic owner journal preview',
      'dated_sessions': 3,
      'year_recorded': false,
      'year_inferred': true,
      'inferred_year': 2026,
      'undated_entries': 2,
      'inferred_early_sessions': 1,
      'inferred_early_confidence': 'low',
      'entry_count': 999,
    },
    'top_groups': [
      {'id': 'abs', 'count': 2},
    ],
    'sessions': sessions,
    'inferred_sessions': [
      {
        'date_label': 'Dec 30 (inferred)',
        'date_iso': '2025-12-30',
        'date_confidence': 'low',
        'inferred_date': true,
        'date_basis': 'synthetic',
        'focus': 'Synthetic inferred focus',
        'entries': [
          _entry(
            raw: 'Synthetic barbell curl 2x12 at 20 kg',
            name: 'Barbell curl',
            kind: 'exercise',
            sets: 2,
            reps: 12,
            loadKg: 20.0,
          ),
        ],
      },
    ],
    'undated_entries': [
      _entry(
        raw: 'Synthetic undated provenance line one',
        name: 'Synthetic provenance one',
        kind: 'exercise',
        sets: 1,
        reps: 5,
      ),
      _entry(raw: 'Synthetic undated provenance note two', kind: 'note'),
    ],
  };
}

/// UTF-8 encoded synthetic fixture bytes.
List<int> syntheticOwnerJournalBytes() =>
    utf8.encode(jsonEncode(syntheticOwnerJournalJson()));

Map<String, dynamic> _entry({
  required String raw,
  String name = '',
  String kind = 'note',
  String? canonicalId,
  String? canonicalName,
  int? sets,
  int? reps,
  double? loadKg,
  List<String> groups = const [],
  List<String> tags = const [],
}) {
  return {
    'raw': raw,
    'name': name,
    'kind': kind,
    'groups': groups,
    'tags': tags,
    'canonical_id': canonicalId,
    'canonical_name': canonicalName,
    'sets': sets,
    'reps': reps,
    'load_kg': loadKg,
  };
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _expectedGroupIds = <String>[
  'abductors',
  'abs',
  'adductors',
  'biceps',
  'calves',
  'chest',
  'core',
  'deltoids',
  'forearms',
  'glutes',
  'hamstrings',
  'hip-flexors',
  'lower-back',
  'neck',
  'obliques',
  'quadriceps',
  'ribs',
  'rotator-cuff',
  'serratus',
  'shins',
  'tendons',
  'trapezius',
  'triceps',
  'upper-back',
];

const _expectedRegionIds = <String>[
  'upper-chest',
  'mid-chest',
  'pectoralis-minor',
  'front-deltoid',
  'side-deltoid',
  'rear-deltoid',
  'upper-trapezius',
  'middle-trapezius',
  'lower-trapezius',
  'latissimus-dorsi',
  'supraspinatus',
  'infraspinatus',
  'teres-minor',
  'subscapularis',
  'teres-major',
  'rhomboids',
  'levator-scapulae',
  'erector-spinae',
  'quadratus-lumborum',
  'biceps-long-head',
  'biceps-short-head',
  'brachialis',
  'triceps-long-head',
  'triceps-lateral-head',
  'triceps-medial-head',
  'brachioradialis',
  'wrist-flexors',
  'pronators',
  'wrist-extensors',
  'upper-abs',
  'lower-abs',
  'obliques',
  'transversus-abdominis',
  'serratus-anterior',
  'intercostals',
  'sternocleidomastoid',
  'deep-neck',
  'gluteus-maximus',
  'gluteus-medius',
  'gluteus-minimus',
  'deep-hip-rotators',
  'tensor-fasciae-latae',
  'iliopsoas',
  'sartorius',
  'rectus-femoris',
  'vastus-lateralis',
  'vastus-medialis',
  'vastus-intermedius',
  'main-adductors',
  'gracilis',
  'biceps-femoris',
  'semitendinosus',
  'semimembranosus',
  'calf-medial-head',
  'calf-lateral-head',
  'soleus',
  'popliteus',
  'deep-calf',
  'tibialis-anterior',
  'toe-extensors',
  'fibularis',
  'iliotibial-band',
  'achilles-tendon',
];

const _validGrades = {'E1', 'E2', 'E3', 'E4'};
const _validClaimTypes = {
  'definition',
  'anatomy_function',
  'classification',
  'muscle_target',
  'technique',
  'equipment',
  'training_effect',
  'safety_consideration',
};
const _validSourceKinds = {
  'journal',
  'institutional_education',
  'reference_work',
};
const _validBodyAreas = {'upper_body', 'lower_body', 'core'};
const _validReviewStates = {'draft', 'reviewed', 'approved', 'deprecated'};
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

Map<String, dynamic> _loadDataset() {
  final file = File('assets/data/muscle_wiki.json');
  expect(
    file.existsSync(),
    isTrue,
    reason: 'assets/data/muscle_wiki.json must exist',
  );
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<Map<String, dynamic>> _records(Map<String, dynamic> parent, String key) {
  return (parent[key] as List).cast<Map<String, dynamic>>();
}

bool _hasLocalized(dynamic value) {
  if (value is! Map) return false;
  bool ok(dynamic field) {
    if (field is String) return field.trim().isNotEmpty;
    if (field is List) {
      return field.isNotEmpty &&
          field.every((item) => item is String && item.trim().isNotEmpty);
    }
    return false;
  }

  return ok(value['en']) && ok(value['es']);
}

void main() {
  test('dataset has the canonical 24 groups and 63 regions', () {
    final data = _loadDataset();
    final groups = _records(data, 'groups');
    final regions = _records(data, 'regions');

    expect(groups.length, 24);
    expect(regions.length, 63);
    expect(
      groups.map((g) => g['id'] as String).toSet(),
      _expectedGroupIds.toSet(),
    );
    expect(
      regions.map((r) => r['id'] as String).toSet(),
      _expectedRegionIds.toSet(),
    );
    expect(
      groups.map((g) => g['id']).toSet().length,
      24,
      reason: 'group IDs must be unique',
    );
    expect(
      regions.map((r) => r['id']).toSet().length,
      63,
      reason: 'region IDs must be unique',
    );
    // The taxonomy documents one intentional group/region slug collision.
    expect(
      groups.any((g) => g['id'] == 'obliques') &&
          regions.any((r) => r['id'] == 'obliques'),
      isTrue,
    );
    expect(data['schema_version'], '1.0');
    expect(data['task'], 'P1.12');
    expect(data['feature'], 'F-017');
  });

  test('entity names, summaries, memberships, and tissue types are complete',
      () {
    final data = _loadDataset();
    final groups = _records(data, 'groups');
    final regions = _records(data, 'regions');
    final groupById = {for (final g in groups) g['id']: g};

    for (final g in groups) {
      expect(g['kind'], 'muscle_group');
      expect(_hasLocalized(g['display_name']), isTrue, reason: '${g['id']}');
      expect(_hasLocalized(g['anatomical_name']), isTrue, reason: '${g['id']}');
      expect(_hasLocalized(g['common_names']), isTrue, reason: '${g['id']}');
      expect(_hasLocalized(g['summary']), isTrue, reason: '${g['id']}');
      expect((g['member_region_ids'] as List), isNotEmpty);
      expect((g['claim_ids'] as List), isNotEmpty);
      expect(_validReviewStates.contains(g['review_state']), isTrue);
      expect(_datePattern.hasMatch(g['last_reviewed'] as String), isTrue);
      for (final area in g['body_areas'] as List) {
        expect(_validBodyAreas.contains(area), isTrue);
      }
    }

    final memberships = <String, Set<String>>{};
    for (final r in regions) {
      expect(r['kind'], 'muscle_region');
      expect(r['tissue_type'], anyOf('muscle', 'tendon'));
      expect(_hasLocalized(r['canonical_name']), isTrue, reason: '${r['id']}');
      expect(_hasLocalized(r['short_name']), isTrue, reason: '${r['id']}');
      expect(_hasLocalized(r['anatomical_name']), isTrue, reason: '${r['id']}');
      expect(_hasLocalized(r['common_names']), isTrue, reason: '${r['id']}');
      expect(_hasLocalized(r['summary']), isTrue, reason: '${r['id']}');
      expect((r['claim_ids'] as List), isNotEmpty);
      expect(_validReviewStates.contains(r['review_state']), isTrue);
      expect(_datePattern.hasMatch(r['last_reviewed'] as String), isTrue);
      expect(groupById.containsKey(r['primary_group_id']), isTrue);
      final groupIds = (r['group_ids'] as List).cast<String>();
      expect(groupIds, isNotEmpty);
      expect(groupIds.contains(r['primary_group_id']), isTrue);
      for (final gid in groupIds) {
        expect(groupById.containsKey(gid), isTrue);
        memberships.putIfAbsent(gid, () => <String>{}).add(r['id'] as String);
      }
      for (final area in r['body_areas'] as List) {
        expect(_validBodyAreas.contains(area), isTrue);
      }
    }

    for (final g in groups) {
      final expected = memberships[g['id']] ?? <String>{};
      expect(
        (g['member_region_ids'] as List).cast<String>().toSet(),
        expected,
        reason: 'group ${g['id']} member list must match region memberships',
      );
    }
    expect(regions.where((r) => r['tissue_type'] == 'muscle').length, 61);
    expect(regions.where((r) => r['tissue_type'] == 'tendon').length, 2);
  });

  test('claims resolve, are localized, and use valid grades and types', () {
    final data = _loadDataset();
    final claims = _records(data, 'claims');
    final groups = _records(data, 'groups');
    final regions = _records(data, 'regions');
    final claimById = <String, Map<String, dynamic>>{};
    final groupIds = groups.map((g) => g['id']).toSet();
    final regionIds = regions.map((r) => r['id']).toSet();

    for (final claim in claims) {
      final id = claim['claim_id'] as String;
      expect(claimById.containsKey(id), isFalse, reason: 'duplicate $id');
      claimById[id] = claim;
      expect(_validClaimTypes.contains(claim['claim_type']), isTrue);
      expect(_validGrades.contains(claim['evidence_grade']), isTrue);
      expect(_hasLocalized(claim['claim_text']), isTrue, reason: id);
      expect(_hasLocalized(claim['caveat']), isTrue, reason: id);
      expect(claim['citation_ids'], isA<List>());
      expect(_validReviewStates.contains(claim['review_state']), isTrue);
      expect(
        _datePattern.hasMatch(claim['last_reviewed'] as String),
        isTrue,
      );

      final subjectKind = claim['subject_kind'];
      final subjectId = claim['subject_id'];
      if (subjectKind == 'muscle_group') {
        expect(groupIds.contains(subjectId), isTrue, reason: id);
      } else if (subjectKind == 'muscle_region') {
        expect(regionIds.contains(subjectId), isTrue, reason: id);
      } else {
        fail('$id has unexpected subject kind $subjectKind');
      }
    }

    for (final entity in [...groups, ...regions]) {
      for (final claimId in entity['claim_ids'] as List) {
        final claim = claimById[claimId];
        expect(claim, isNotNull, reason: 'missing $claimId');
        expect(claim!['subject_id'], entity['id']);
        expect(
          claim['subject_kind'],
          entity['kind'] == 'muscle_group'
              ? 'muscle_group'
              : 'muscle_region',
        );
      }
    }
  });

  test('citations are complete and referential integrity holds', () {
    final data = _loadDataset();
    final claims = _records(data, 'claims');
    final citations = _records(data, 'citations');
    final citationById = <String, Map<String, dynamic>>{};

    for (final citation in citations) {
      final id = citation['citation_id'] as String;
      expect(citationById.containsKey(id), isFalse, reason: 'duplicate $id');
      citationById[id] = citation;
      for (final field in [
        'title',
        'authors_or_org',
        'venue',
        'language',
        'review_state',
      ]) {
        expect(
          (citation[field] as String?)?.trim().isNotEmpty,
          isTrue,
          reason: '$id missing $field',
        );
      }
      expect(citation['year'], isA<int>());
      expect(_validSourceKinds.contains(citation['source_kind']), isTrue);
      expect(_validReviewStates.contains(citation['review_state']), isTrue);
      expect(_hasLocalized(citation['takeaway']), isTrue, reason: id);
      expect(
        _datePattern.hasMatch(citation['last_verified'] as String),
        isTrue,
      );
      final url = citation['url'] as String?;
      final identifier = citation['doi_or_pmid'] as String?;
      expect(
        (url != null && url.trim().isNotEmpty) ||
            (identifier != null && identifier.trim().isNotEmpty),
        isTrue,
        reason: '$id needs a stable URL or DOI/PMID',
      );
    }

    final usedCitationIds = <String>{};
    for (final claim in claims) {
      for (final citationId in claim['citation_ids'] as List) {
        expect(
          citationById.containsKey(citationId),
          isTrue,
          reason: '${claim['claim_id']} references missing $citationId',
        );
        usedCitationIds.add(citationId as String);
      }
    }
    expect(
      usedCitationIds,
      citationById.keys.toSet(),
      reason: 'every citation should be used at least once',
    );
  });

  test('D-23: E1-E3 claims have journal and institutional citations; E4 may omit',
      () {
    final data = _loadDataset();
    final claims = _records(data, 'claims');
    final citations = _records(data, 'citations');
    final citationById = {
      for (final c in citations) c['citation_id'] as String: c,
    };

    for (final claim in claims) {
      final grade = claim['evidence_grade'] as String;
      final citationIds = (claim['citation_ids'] as List).cast<String>();
      final kinds = citationIds
          .map((id) => citationById[id]!['source_kind'] as String)
          .toSet();
      if (grade == 'E4') {
        // To-D-32 E4 claims may omit citations. If present, keep them
        // distinguishable as optional/indirect in the completeness report.
        continue;
      }
      expect(
        kinds.contains('journal'),
        isTrue,
        reason: '${claim['claim_id']} ($grade) needs a journal citation',
      );
      expect(
        kinds.contains('institutional_education'),
        isTrue,
        reason:
            '${claim["claim_id"]} ($grade) needs an institutional_education citation',
      );
      expect(
        citationIds.isNotEmpty,
        isTrue,
        reason: '${claim['claim_id']} ($grade) needs citations',
      );
    }

    for (final claim in claims) {
      if ((claim['citation_ids'] as List).isEmpty) {
        expect(
          claim['evidence_grade'],
          'E4',
          reason: 'only E4 claims may omit citations',
        );
      }
    }
  });

  test('alias registry is complete and resolves to canonical entities', () {
    final data = _loadDataset();
    final aliases = _records(data, 'aliases');
    final groups = _records(data, 'groups');
    final regions = _records(data, 'regions');
    final groupIds = groups.map((g) => g['id']).toSet();
    final regionIds = regions.map((r) => r['id']).toSet();
    final seenAliases = <String>{};

    expect(aliases.length, 89);
    for (final alias in aliases) {
      final value = alias['alias'] as String;
      expect(seenAliases.add(value), isTrue, reason: 'duplicate alias $value');
      final targets = (alias['canonical_targets'] as List).cast<String>();
      expect(targets, isNotEmpty);
      for (final target in targets) {
        final parts = target.split(':');
        expect(parts.length, 2, reason: 'bad target $target');
        if (parts[0] == 'group') {
          expect(groupIds.contains(parts[1]), isTrue, reason: target);
        } else if (parts[0] == 'region') {
          expect(regionIds.contains(parts[1]), isTrue, reason: target);
        } else {
          fail('bad target prefix $target');
        }
      }
      expect(alias['hotlink_candidate'], targets.length == 1);
      expect(alias['search_only'], targets.length > 1);
    }
    expect(
      aliases.where((a) => a['hotlink_candidate'] == true).length,
      72,
    );
    expect(aliases.where((a) => a['search_only'] == true).length, 17);
  });

  // These counts cover the accepted P1.12 24-group/63-region slice.
  test('summary counts match the dataset and review states are honest', () {
    final data = _loadDataset();
    final groups = _records(data, 'groups');
    final regions = _records(data, 'regions');
    final claims = _records(data, 'claims');
    final citations = _records(data, 'citations');
    final summary = data['summary'] as Map<String, dynamic>;

    expect(summary['groups'], groups.length);
    expect(summary['regions'], regions.length);
    expect(summary['claims'], claims.length);
    expect(summary['citations'], citations.length);
    expect(summary['journal_citations'],
        citations.where((c) => c['source_kind'] == 'journal').length);
    expect(
      summary['institutional_citations'],
      citations
          .where((c) => c['source_kind'] == 'institutional_education')
          .length,
    );
    expect(summary['reference_work_citations'], 0);
    expect(summary['claims_without_citations'], 24);
    expect(summary['e1_e3_all_have_journal_and_institutional'], isTrue);

    final grades = <String, int>{};
    for (final claim in claims) {
      final grade = claim['evidence_grade'] as String;
      grades[grade] = (grades[grade] ?? 0) + 1;
    }
    expect(grades, {'E2': 96, 'E3': 54, 'E4': 24});
    expect(data['status'], 'accepted');
    expect(data['review_state'], 'approved');
    expect(data['last_reviewed'], '2026-12-30');
    expect(
      groups.every((g) => g['review_state'] == 'approved'),
      isTrue,
      reason: 'accepted group entities must be approved',
    );
    expect(
      regions.every((r) => r['review_state'] == 'approved'),
      isTrue,
      reason: 'accepted region entities must be approved',
    );
    expect(
      claims.every((c) => c['review_state'] == 'approved'),
      isTrue,
      reason: 'all accepted claims must be approved',
    );
    expect(
      citations.every((c) => c['review_state'] == 'reviewed'),
      isTrue,
      reason: 'citation verification state stays reviewed',
    );
    final review = data['review'] as Map<String, dynamic>;
    expect(review['status'], 'approved');
    expect(review['claim_review_states'], {'approved': claims.length});
    expect(review['citation_review_states'], {'reviewed': citations.length});
  });
}

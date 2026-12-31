import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_wiki_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_wiki_repository.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/features/wiki/wiki_copy.dart';
import 'package:zen_monkey/features/wiki/wiki_hotlink.dart';

HotlinkAlias _alias(
  String text, {
  String targetId = 'term.target',
  HotlinkTargetKind kind = HotlinkTargetKind.wikiTerm,
  String locale = 'en',
}) {
  return HotlinkAlias(
    termId: targetId,
    targetId: targetId,
    targetKind: kind,
    label: LocalizedValue(
      key: 'label.$targetId',
      text: targetId,
      locale: locale,
      usedFallback: false,
    ),
    alias: text,
    normalizedAlias: text.toLowerCase(),
    requestedLocale: locale,
    sourceLocale: locale,
    usedFallback: false,
    sortOrder: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hotlinks match longest approved alias first and whole tokens only', () {
    final aliases = [
      _alias('range', targetId: 'term.range'),
      _alias('range of motion', targetId: 'term.rom'),
      _alias('RPE', targetId: 'term.rpe'),
      _alias('set', targetId: 'term.set'),
      _alias('bicep', targetId: 'term.bicep'),
    ];

    final spans = WikiHotlinkMatcher.find(
      'Use a full range of motion with RPE; RPEs and sets are not linked. '
      'The biceps is not bicep.',
      aliases,
    );
    expect(spans.map((span) => span.text).toList(), [
      'range of motion',
      'RPE',
      'bicep',
    ]);
    expect(spans[0].alias.targetId, 'term.rom');
    expect(spans[1].alias.targetId, 'term.rpe');
    expect(spans[2].start, greaterThan(spans[1].end));
    expect(spans[2].alias.targetId, 'term.bicep');
  });

  test('hotlinks are case- and accent-insensitive across locales', () {
    final aliases = [
      _alias(
        'biceps',
        targetId: 'group.biceps',
        kind: HotlinkTargetKind.muscleGroup,
      ),
      _alias(
        'bíceps',
        targetId: 'group.biceps',
        kind: HotlinkTargetKind.muscleGroup,
        locale: 'es',
      ),
      _alias('anti-extension', targetId: 'term.anti_extension'),
    ];
    final spans = WikiHotlinkMatcher.find(
      'BÍCEPS y biceps; anti extension and Anti-Extension.',
      aliases,
    );
    expect(spans.map((span) => span.text).toList(), [
      'BÍCEPS',
      'biceps',
      'anti extension',
      'Anti-Extension',
    ]);
    expect(
      spans.every(
        (span) =>
            span.alias.targetId == 'group.biceps' ||
            span.alias.targetId == 'term.anti_extension',
      ),
      isTrue,
    );
  });

  test('ambiguous multi-target aliases are not linked', () {
    final ambiguous = [
      _alias('cardio', targetId: 'term.class.cardio'),
      _alias('cardio', targetId: 'term.category.cardio'),
      _alias('superset', targetId: 'term.superset'),
    ];
    final spans = WikiHotlinkMatcher.find('Cardio and superset.', ambiguous);
    expect(spans.map((span) => span.text).toList(), ['superset']);
  });

  test('same normalized alias with the same target remains linkable', () {
    final aliases = [
      _alias('Superset', targetId: 'term.superset'),
      _alias('superset', targetId: 'term.superset'),
    ];
    final spans = WikiHotlinkMatcher.find('A SUPERSET.', aliases);
    expect(spans.single.text, 'SUPERSET');
  });

  test('explicit app copy links only curated terms', () async {
    final repository = AssetExerciseWikiRepository(
      library: AssetExerciseDataSource(),
    );
    final enAliases = await repository.readHotlinkAliases(locale: 'en');
    final enSpans = WikiHotlinkMatcher.find(
      const WikiCopy('en').text('wiki.library.intro'),
      enAliases,
    );
    expect(enSpans.map((span) => span.alias.targetKind).toSet(), {
      HotlinkTargetKind.wikiTerm,
    });
    expect(enSpans.map((span) => span.alias.normalizedAlias).toSet(), {
      'superset',
      'circuit',
      'rpe',
      'range of motion',
    });

    final esAliases = await repository.readHotlinkAliases(locale: 'es');
    final esSpans = WikiHotlinkMatcher.find(
      const WikiCopy('es').text('wiki.library.intro'),
      esAliases,
    );
    expect(esSpans.map((span) => span.alias.normalizedAlias).toSet(), {
      'superserie',
      'circuito',
      'rpe',
      'rango de movimiento',
    });
  });
}

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/drift_wiki_seeder.dart';

import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  test(
    'seeds accepted wiki tables idempotently and preserves non-wiki rows',
    () async {
      final database = memoryDatabase();
      addTearDown(database.close);
      final seeder = DriftWikiSeeder(database: database);

      final first = await seeder.seedApprovedWiki();
      expect(first.skipped, isFalse);
      expect(first.claims, 2985);
      expect(first.citations, 106);
      expect(first.claimCitations, 4115);
      expect(first.terms, 120);
      expect(first.aliases, 748);
      expect(first.localizedText, 12402);

      expect(await database.select(database.wikiClaims).get(), hasLength(2985));
      expect(
        await database.select(database.wikiCitations).get(),
        hasLength(106),
      );
      expect(
        await database.select(database.wikiClaimCitations).get(),
        hasLength(4115),
      );
      expect(await database.select(database.wikiTerms).get(), hasLength(120));
      expect(
        await database.select(database.wikiTermAliases).get(),
        hasLength(748),
      );
      expect(
        await database.select(database.localizedText).get(),
        hasLength(12402),
      );

      // Explicitly stored claim text key and citation joins.
      final claim =
          await (database.select(database.wikiClaims)..where(
                (table) => table.claimTextKey.equals(
                  'wiki.exercise.3_4_sit-up.claim.classification',
                ),
              ))
              .getSingle();
      expect(claim.evidenceGrade, 'E4');
      expect(claim.subjectKind, 'exercise');
      expect(claim.subjectId, '3_4_Sit-Up');
      expect(claim.reviewState, 'approved');

      final links = await (database.select(
        database.wikiClaimCitations,
      )..where((table) => table.claimId.equals(claim.id))).get();
      final citationIds = {for (final link in links) link.citationId};
      final cited = await (database.select(
        database.wikiCitations,
      )..where((table) => table.id.isIn(citationIds))).get();
      expect(cited, hasLength(2));
      expect(cited.map((citation) => citation.sourceKind).toSet(), {
        'reference_work',
      });

      // Muscle E3 claims preserve their required journal + institutional
      // source pair through direct seeded citation links.
      final nonE4 = await (database.select(
        database.wikiClaims,
      )..where((table) => table.evidenceGrade.isNotValue('E4'))).get();
      expect(nonE4, isNotEmpty);
      for (final nonE4Claim in nonE4) {
        final claimLinks = await (database.select(
          database.wikiClaimCitations,
        )..where((table) => table.claimId.equals(nonE4Claim.id))).get();
        final ids = {for (final link in claimLinks) link.citationId};
        final kindsRows = await (database.select(
          database.wikiCitations,
        )..where((table) => table.id.isIn(ids))).get();
        final kinds = {for (final row in kindsRows) row.sourceKind};
        expect(
          kinds.containsAll({'journal', 'institutional_education'}),
          isTrue,
          reason: 'claim ${nonE4Claim.claimTextKey} lacks its source pair',
        );
      }

      // Terms, aliases, and copied localized text.
      final hotlinkRows = await database
          .customSelect(
            'SELECT COUNT(*) AS c FROM wiki_term_aliases '
            'WHERE hotlink_enabled = 1',
          )
          .getSingle();
      expect(hotlinkRows.read<int>('c'), 301);
      // A seeded alias can resolve a hotlink/search target and its label from
      // the local tables without re-reading the asset.
      final aliasLookup = await database
          .customSelect(
            "SELECT t.id AS term_id, lt.text AS label "
            'FROM wiki_term_aliases a '
            'JOIN wiki_terms t ON t.id = a.term_id '
            'JOIN localized_text lt ON lt."key" = t.label_key '
            'AND lt.locale = a.locale '
            "WHERE a.locale = 'en' AND a.normalized_alias = 'superset' "
            'AND a.hotlink_enabled = 1',
          )
          .getSingle();
      expect(aliasLookup.read<String>('term_id'), 'term.superset');
      expect(aliasLookup.read<String>('label'), 'Superset');
      final termLabel =
          await (database.select(database.localizedText)..where(
                (table) =>
                    table.key.equals('wiki.term.workout_block.label') &
                    table.locale.equals('en'),
              ))
              .getSingle();
      expect(termLabel.valueText, 'Workout block');
      final termSummaryEs =
          await (database.select(database.localizedText)..where(
                (table) =>
                    table.key.equals('wiki.term.workout_block.summary') &
                    table.locale.equals('es'),
              ))
              .getSingle();
      expect(termSummaryEs.reviewState, 'approved');
      final exerciseName =
          await (database.select(database.localizedText)..where(
                (table) =>
                    table.key.equals('wiki.exercise.3_4_sit-up.name') &
                    table.locale.equals('es'),
              ))
              .getSingle();
      expect(exerciseName.valueText, 'Abdominal 3/4');

      // A second pass uses the count fast path and does not rewrite rows.
      final second = await seeder.seedApprovedWiki();
      expect(second.skipped, isTrue);
      expect(second.claims, 2985);
      expect(second.localizedText, 12402);

      // Non-wiki localized text survives a forced full refresh.
      await database
          .into(database.localizedText)
          .insert(
            LocalizedTextCompanion.insert(
              key: 'taxonomy.test.marker',
              locale: 'en',
              valueText: 'marker',
              reviewState: 'approved',
              lastReviewed: const Value('2026-12-30'),
            ),
          );
      await (database.delete(
        database.wikiClaims,
      )..where((table) => table.id.equals(claim.id))).go();
      final refreshed = await seeder.seedApprovedWiki();
      expect(refreshed.skipped, isFalse);
      expect(await database.select(database.wikiClaims).get(), hasLength(2985));
      final marker =
          await (database.select(database.localizedText)
                ..where((table) => table.key.equals('taxonomy.test.marker')))
              .getSingle();
      expect(marker.valueText, 'marker');
    },
  );
}

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';

import 'support/test_database.dart';

/// Phase 3 P3.2/P3.5 direct Drift checks for the accepted taxonomy, exercise
/// reference, evidence/wiki, term/alias, and localized-text tables. These
/// tables are not production-seeded; the fixtures are synthetic.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(configureTestSqlite);

  late AppDatabase database;

  setUp(() {
    database = memoryDatabase();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> seedEquipmentAndExercise() async {
    await database
        .into(database.equipmentFamilies)
        .insert(
          EquipmentFamiliesCompanion.insert(
            id: 'free_weights',
            displayNameKey: 'equipment.family.free_weights',
          ),
        );
    await database
        .into(database.equipmentSubtypes)
        .insert(
          EquipmentSubtypesCompanion.insert(
            id: 'barbell',
            familyId: 'free_weights',
            displayNameKey: 'equipment.subtype.barbell',
          ),
        );
    await database
        .into(database.exerciseEntries)
        .insert(
          ExerciseEntriesCompanion.insert(
            id: 'Synthetic_Curl',
            sourceId: 'synthetic-curl',
            sourceName: 'Synthetic Curl',
            sourceRef: 'synthetic@1',
            canonicalNameKey: 'exercise.synthetic.name',
            exerciseClass: 'isolation',
            trainingCategory: 'strength',
            movementPattern: 'joint_action',
            jointAction: const Value('elbow_flexion'),
            primaryEquipmentSubtypeId: 'barbell',
            summaryKey: 'exercise.synthetic.summary',
            techniqueSummaryKey: 'exercise.synthetic.technique',
            reviewState: 'approved',
            lastReviewed: const Value('2026-12-30'),
          ),
        );
  }

  Future<int> seedApprovedClaim() {
    return database
        .into(database.wikiClaims)
        .insert(
          WikiClaimsCompanion.insert(
            subjectKind: 'exercise',
            subjectId: 'Synthetic_Curl',
            claimType: 'classification',
            claimTextKey: 'wiki.claim.synthetic.classification',
            evidenceGrade: 'E2',
            reviewState: 'approved',
            lastReviewed: const Value('2026-12-30'),
          ),
        );
  }

  Future<int> seedCitation() {
    return database
        .into(database.wikiCitations)
        .insert(
          WikiCitationsCompanion.insert(
            title: 'Synthetic journal citation',
            authorsOrOrg: 'Synthetic authors',
            year: 2026,
            venue: 'Synthetic venue',
            doiOrPmid: const Value('PMID: 00000001'),
            url: const Value('https://example.test/synthetic'),
            sourceKind: 'journal',
            language: 'en',
            takeawayKey: 'citation.synthetic.takeaway',
            lastVerified: '2026-12-30',
            reviewState: 'reviewed',
          ),
        );
  }

  test(
    'equipment, exercise, evidence, terms, aliases, and localized text round-trip and join',
    () async {
      await seedEquipmentAndExercise();
      final claimId = await seedApprovedClaim();
      final citationId = await seedCitation();
      await database
          .into(database.wikiClaimCitations)
          .insert(
            WikiClaimCitationsCompanion.insert(
              claimId: claimId,
              citationId: citationId,
            ),
          );
      await database
          .into(database.wikiTerms)
          .insert(
            WikiTermsCompanion.insert(
              id: 'term.superset',
              termType: 'workout_structure',
              labelKey: 'wiki.term.superset.label',
              summaryKey: 'wiki.term.superset.summary',
              reviewState: 'approved',
              lastReviewed: const Value('2026-12-30'),
            ),
          );
      await database
          .into(database.wikiTermAliases)
          .insert(
            WikiTermAliasesCompanion.insert(
              termId: 'term.superset',
              locale: 'en',
              alias: 'Superset',
              normalizedAlias: 'superset',
              hotlinkEnabled: const Value(true),
            ),
          );
      await database
          .into(database.localizedText)
          .insert(
            LocalizedTextCompanion.insert(
              key: 'wiki.term.superset.summary',
              locale: 'en',
              valueText: 'Synthetic superset definition',
              reviewState: 'approved',
              lastReviewed: const Value('2026-12-30'),
            ),
          );

      final equipment = await database.select(database.exerciseEntries).join([
        innerJoin(
          database.equipmentSubtypes,
          database.equipmentSubtypes.id.equalsExp(
            database.exerciseEntries.primaryEquipmentSubtypeId,
          ),
        ),
        innerJoin(
          database.equipmentFamilies,
          database.equipmentFamilies.id.equalsExp(
            database.equipmentSubtypes.familyId,
          ),
        ),
      ]).get();
      expect(equipment, hasLength(1));
      expect(
        equipment.single.readTable(database.exerciseEntries).id,
        'Synthetic_Curl',
      );
      expect(
        equipment.single.readTable(database.equipmentSubtypes).id,
        'barbell',
      );
      expect(
        equipment.single.readTable(database.equipmentFamilies).id,
        'free_weights',
      );

      final evidence = await database.select(database.wikiClaims).join([
        innerJoin(
          database.wikiClaimCitations,
          database.wikiClaimCitations.claimId.equalsExp(database.wikiClaims.id),
        ),
        innerJoin(
          database.wikiCitations,
          database.wikiCitations.id.equalsExp(
            database.wikiClaimCitations.citationId,
          ),
        ),
      ]).get();
      expect(evidence, hasLength(1));
      expect(
        evidence.single.readTable(database.wikiClaims).evidenceGrade,
        'E2',
      );
      expect(
        evidence.single.readTable(database.wikiClaims).reviewState,
        'approved',
      );
      expect(
        evidence.single.readTable(database.wikiCitations).sourceKind,
        'journal',
      );
      expect(
        evidence.single.readTable(database.wikiCitations).title,
        'Synthetic journal citation',
      );

      final aliases = await database.select(database.wikiTermAliases).join([
        innerJoin(
          database.wikiTerms,
          database.wikiTerms.id.equalsExp(database.wikiTermAliases.termId),
        ),
      ]).get();
      expect(aliases, hasLength(1));
      expect(
        aliases.single.readTable(database.wikiTermAliases).normalizedAlias,
        'superset',
      );
      expect(
        aliases.single.readTable(database.wikiTermAliases).hotlinkEnabled,
        isTrue,
      );
      expect(aliases.single.readTable(database.wikiTerms).id, 'term.superset');

      final localized = await database.select(database.localizedText).get();
      expect(localized.single.valueText, 'Synthetic superset definition');
      expect(localized.single.reviewState, 'approved');

      // Deleting the claim cascades to the claim-citation join without
      // deleting the citation record itself.
      await (database.delete(
        database.wikiClaims,
      )..where((table) => table.id.equals(claimId))).go();
      expect(await database.select(database.wikiClaimCitations).get(), isEmpty);
      expect(await database.select(database.wikiCitations).get(), hasLength(1));
    },
  );

  test(
    'wiki evidence constraints reject missing review dates, bad grades, and duplicate aliases',
    () async {
      await seedEquipmentAndExercise();

      await expectLater(
        database
            .into(database.wikiClaims)
            .insert(
              WikiClaimsCompanion.insert(
                subjectKind: 'exercise',
                subjectId: 'Synthetic_Curl',
                claimType: 'classification',
                claimTextKey: 'wiki.claim.synthetic.missing_date',
                evidenceGrade: 'E2',
                reviewState: 'approved',
              ),
            ),
        throwsA(anything),
      );

      await expectLater(
        database
            .into(database.wikiClaims)
            .insert(
              WikiClaimsCompanion.insert(
                subjectKind: 'exercise',
                subjectId: 'Synthetic_Curl',
                claimType: 'classification',
                claimTextKey: 'wiki.claim.synthetic.bad_grade',
                evidenceGrade: 'E9',
                reviewState: 'approved',
                lastReviewed: const Value('2026-12-30'),
              ),
            ),
        throwsA(anything),
      );

      await database
          .into(database.wikiTerms)
          .insert(
            WikiTermsCompanion.insert(
              id: 'term.one',
              termType: 'workout_structure',
              labelKey: 'wiki.term.one.label',
              summaryKey: 'wiki.term.one.summary',
              reviewState: 'approved',
              lastReviewed: const Value('2026-12-30'),
            ),
          );
      await database
          .into(database.wikiTermAliases)
          .insert(
            WikiTermAliasesCompanion.insert(
              termId: 'term.one',
              locale: 'en',
              alias: 'Superset',
              normalizedAlias: 'superset',
            ),
          );
      await expectLater(
        database
            .into(database.wikiTermAliases)
            .insert(
              WikiTermAliasesCompanion.insert(
                termId: 'term.one',
                locale: 'en',
                alias: 'SUPERSET',
                normalizedAlias: 'superset',
              ),
            ),
        throwsA(anything),
      );
    },
  );
}

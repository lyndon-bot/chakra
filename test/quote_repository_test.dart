import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';
import 'package:zen_monkey/data/repositories/drift_quote_library_seeder.dart';
import 'package:zen_monkey/data/repositories/drift_quote_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/quote_test_support.dart';
import 'support/test_database.dart';

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late ApprovedQuoteLibrary library;
  late DriftQuoteRepository repository;
  late DriftQuoteLibrarySeeder seeder;

  setUpAll(() {
    library = loadAcceptedQuoteLibrary();
  });

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    repository = DriftQuoteRepository(database, localDay);
    seeder = DriftQuoteLibrarySeeder(
      database: database,
      localDay: localDay,
      librarySource: StaticQuoteLibrarySource(library),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'seeder inserts the approved library and preserves provenance',
    () async {
      final report = await seeder.seedApprovedLibrary();
      expect(report.inserted, 62);
      expect(report.updated, 0);
      expect(report.unchanged, 0);
      expect(report.total, 62);

      final row = await (database.select(
        database.quotes,
      )..where((table) => table.id.equals('Q-001'))).getSingle();
      expect(row.attribution, contains('Buddha'));
      expect(row.source, contains('Dhammapada (Khuddakanikāya)'));
      expect(row.source, contains('Dhammapada 1–2'));
      expect(row.source, contains('SuttaCentral bilara-data'));
      expect(row.originalLanguage, 'Pali (pi)');
      expect(row.originalText, contains('Manopubbaṅgamā'));
      expect(row.textEn, contains('Mind precedes all things'));
      expect(row.textEs, contains('La mente precede a todas las cosas'));
      expect(row.commentaryEn, contains('Before a session is logged'));
      expect(row.commentaryEs, contains('Antes de registrar una sesión'));
      expect(row.license, contains('SuttaCentral'));
      expect(row.provenanceUrl, contains('suttacentral.net'));
      expect(row.tradition, 'Zen / Buddhism');
      expect(jsonDecode(row.themesJson!) as List, [
        'attention',
        'practice',
        'equanimity',
      ]);
      expect(row.unlocked, isFalse);
      expect(row.unlockCost, 0);

      final all = await (database.select(
        database.quotes,
      )..orderBy([(table) => OrderingTerm.asc(table.id)])).get();
      expect(all, hasLength(62));
      expect(all.first.id, 'Q-001');
      expect(all.last.id, 'Q-062');
    },
  );

  test(
    'seeding is idempotent, refreshes content, and keeps unlock state',
    () async {
      await seeder.seedApprovedLibrary();
      final before = await (database.select(
        database.quotes,
      )..where((table) => table.id.equals('Q-001'))).getSingle();
      await repository.setQuoteUnlocked('Q-001', true);
      localDay.instantUtc = DateTime.utc(2026, 12, 31, 12);
      final unchanged = await seeder.seedApprovedLibrary();
      expect(unchanged.inserted, 0);
      expect(unchanged.updated, 0);
      expect(unchanged.unchanged, 62);
      final afterUnchanged = await (database.select(
        database.quotes,
      )..where((table) => table.id.equals('Q-001'))).getSingle();
      expect(afterUnchanged.unlocked, isTrue);
      expect(afterUnchanged.createdAt, before.createdAt);
      expect(afterUnchanged.updatedAt, before.updatedAt);

      await (database.update(database.quotes)
            ..where((table) => table.id.equals('Q-001')))
          .write(const QuotesCompanion(textEn: Value('locally tampered text')));
      final refreshed = await seeder.seedApprovedLibrary();
      expect(refreshed.inserted, 0);
      expect(refreshed.updated, 1);
      expect(refreshed.unchanged, 61);
      final afterRefresh = await (database.select(
        database.quotes,
      )..where((table) => table.id.equals('Q-001'))).getSingle();
      expect(afterRefresh.textEn, before.textEn);
      expect(afterRefresh.unlocked, isTrue);
      expect(afterRefresh.unlockCost, before.unlockCost);
      expect(afterRefresh.createdAt, before.createdAt);
      expect(afterRefresh.updatedAt.isAfter(before.updatedAt), isTrue);
    },
  );

  test(
    'seeder writes nothing when the source is not the approved library',
    () async {
      final failingSeeder = DriftQuoteLibrarySeeder(
        database: database,
        localDay: localDay,
        librarySource: const ThrowingQuoteLibrarySource(
          QuoteLibraryValidationException(
            'quote_not_approved',
            'synthetic draft quote',
          ),
        ),
      );
      await expectLater(
        failingSeeder.seedApprovedLibrary(),
        throwsA(
          isA<QuoteLibraryValidationException>().having(
            (error) => error.code,
            'code',
            'quote_not_approved',
          ),
        ),
      );
      final rows = await database.select(database.quotes).get();
      expect(rows, isEmpty);
    },
  );

  test('repository resolves EN/ES and marks fallback explicitly', () async {
    await seeder.seedApprovedLibrary();

    final english = await repository.readQuote('Q-001', locale: 'en');
    expect(english, isNotNull);
    expect(english!.text.locale, 'en');
    expect(english.text.usedFallback, isFalse);
    expect(english.text.text, startsWith('Mind precedes all things'));
    expect(english.commentary.locale, 'en');
    expect(english.commentary.usedFallback, isFalse);
    expect(english.attribution, contains('Buddha'));
    expect(english.license, contains('SuttaCentral'));
    expect(english.originalLanguage, 'Pali (pi)');
    expect(english.themes, ['attention', 'practice', 'equanimity']);
    expect(english.unlocked, isFalse);

    final spanish = await repository.readQuote('Q-001', locale: 'es');
    expect(spanish, isNotNull);
    expect(spanish!.text.locale, 'es');
    expect(spanish.text.usedFallback, isFalse);
    expect(spanish.text.text, contains('La mente precede'));
    expect(spanish.commentary.locale, 'es');
    expect(spanish.commentary.usedFallback, isFalse);
    expect(spanish.commentary.text, contains('Antes de registrar'));

    final regionalSpanish = await repository.readQuote(
      'Q-001',
      locale: 'es-MX',
    );
    expect(regionalSpanish!.text.locale, 'es');
    expect(regionalSpanish.text.usedFallback, isFalse);

    final unsupported = await repository.readQuote('Q-001', locale: 'fr');
    expect(unsupported!.text.locale, 'en');
    expect(unsupported.text.usedFallback, isTrue);
    expect(unsupported.commentary.usedFallback, isTrue);

    await (database.update(
      database.quotes,
    )..where((table) => table.id.equals('Q-001'))).write(
      const QuotesCompanion(textEs: Value(null), commentaryEs: Value(null)),
    );
    final fallbackSpanish = await repository.readQuote('Q-001', locale: 'es');
    expect(fallbackSpanish!.text.locale, 'en');
    expect(fallbackSpanish.text.usedFallback, isTrue);
    expect(fallbackSpanish.text.text, startsWith('Mind precedes'));
    expect(fallbackSpanish.commentary.locale, 'en');
    expect(fallbackSpanish.commentary.usedFallback, isTrue);

    expect(await repository.readQuote('Q-999', locale: 'en'), isNull);
  });

  test(
    'unlocked state is filtered/updated independently from milestone rows',
    () async {
      await seeder.seedApprovedLibrary();
      final all = await repository.watchQuotes(locale: 'en').first;
      expect(all, hasLength(62));
      expect(all.map((quote) => quote.id).toList(), [
        for (var i = 1; i <= 62; i++) 'Q-${i.toString().padLeft(3, '0')}',
      ]);
      final locked = await repository
          .watchQuotes(locale: 'en', unlockedOnly: false)
          .first;
      expect(locked, hasLength(62));
      expect(
        await repository.watchQuotes(locale: 'en', unlockedOnly: true).first,
        isEmpty,
      );

      final before = await repository.readQuote('Q-049', locale: 'en');
      localDay.instantUtc = DateTime.utc(2026, 12, 31, 12);
      await repository.setQuoteUnlocked('Q-049', true);
      final unlocked = await repository
          .watchQuotes(locale: 'en', unlockedOnly: true)
          .first;
      expect(unlocked.map((quote) => quote.id), ['Q-049']);
      expect(unlocked.single.unlocked, isTrue);
      expect(unlocked.single.text.text, before!.text.text);
      expect(unlocked.single.updatedAtUtc.isAfter(before.updatedAtUtc), isTrue);
      expect(await database.select(database.milestones).get(), isEmpty);
      expect(
        await repository.watchQuotes(locale: 'en', unlockedOnly: false).first,
        hasLength(61),
      );

      await expectLater(
        repository.setQuoteUnlocked('Q-999', true),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'quote_not_found',
          ),
        ),
      );
      expect(
        (await repository.readQuote('Q-049', locale: 'en'))!.unlocked,
        isTrue,
      );
    },
  );

  test('LocalizedString fallback metadata and KDefaultLocale are explicit', () {
    expect(kDefaultLocale, 'en');
    final fallback = LocalizedString(
      text: 'English',
      locale: kDefaultLocale,
      usedFallback: true,
    );
    expect(fallback.usedFallback, isTrue);
  });
}

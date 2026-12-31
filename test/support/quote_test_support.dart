import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';

/// Loads the real accepted P1.8 asset from the repository.
ApprovedQuoteLibrary loadAcceptedQuoteLibrary() {
  final raw = jsonDecode(File('assets/data/quotes.json').readAsStringSync());
  return ApprovedQuoteLibrary.fromJson(Map<String, dynamic>.from(raw as Map));
}

/// Static in-memory quote-library source for seeder/repository tests.
final class StaticQuoteLibrarySource implements QuoteLibrarySource {
  const StaticQuoteLibrarySource(this.library);

  final ApprovedQuoteLibrary library;

  @override
  Future<ApprovedQuoteLibrary> load() async => library;
}

/// Quote-library source that fails before seeding.
final class ThrowingQuoteLibrarySource implements QuoteLibrarySource {
  const ThrowingQuoteLibrarySource(this.error);

  final Object error;

  @override
  Future<ApprovedQuoteLibrary> load() async => throw error;
}

/// Inserts a minimal approved-looking quote row for FK tests.
Future<void> insertMinimalQuote(
  AppDatabase database,
  String id, {
  String source = 'Synthetic source edition',
  String license = 'Synthetic license attribution',
  String textEn = 'Synthetic English quote text.',
  String? textEs = 'Texto sintético en español.',
  String commentaryEn = 'Synthetic commentary.',
  String? commentaryEs = 'Comentario sintético.',
}) {
  return database
      .into(database.quotes)
      .insert(
        QuotesCompanion.insert(
          id: id,
          source: source,
          attribution: const Value('Synthetic author'),
          tradition: const Value('Synthetic tradition'),
          originalText: const Value('Original synthetic text'),
          originalLanguage: const Value('Synthetic (xx)'),
          textEn: textEn,
          textEs: Value(textEs),
          commentaryEn: commentaryEn,
          commentaryEs: Value(commentaryEs),
          license: license,
          provenanceUrl: const Value('https://example.org/source'),
          translationStatus: const Value('EN: synthetic; ES: synthetic'),
          themesJson: Value(jsonEncode(['practice'])),
          unlocked: const Value(false),
          unlockCost: const Value(0),
        ),
      );
}

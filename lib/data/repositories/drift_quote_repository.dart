import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'localization_repository.dart';
import 'quote_repository.dart';
import 'repository_types.dart';

/// Drift-backed production [QuoteRepository] over the schema's `quotes` table.
///
/// Reads are localized with the requested locale → `en` fallback and expose
/// the effective locale plus a fallback marker on each [LocalizedString].
/// Unlock state (`quotes.unlocked`) is the spending-state field owned by the
/// economy flow; milestone unlock state lives in `milestones` and is never
/// conflated with this flag. This repository never awards or spends coins.
class DriftQuoteRepository implements QuoteRepository {
  /// Creates the repository over [database] and the injected D-07 date service.
  DriftQuoteRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  }) {
    final query = _database.select(_database.quotes);
    if (unlockedOnly == true) {
      query.where((table) => table.unlocked.equals(true));
    } else if (unlockedOnly == false) {
      query.where((table) => table.unlocked.equals(false));
    }
    query.orderBy([(table) => OrderingTerm.asc(table.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _mapQuote(row, locale)],
    );
  }

  @override
  Future<QuoteCard?> readQuote(String quoteId, {required String locale}) async {
    final query = _database.select(_database.quotes)
      ..where((table) => table.id.equals(quoteId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapQuote(row, locale);
  }

  @override
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked) async {
    if (quoteId.trim().isEmpty) {
      throw const RepositoryInvariantException(
        'quote_id_required',
        'A quote ID is required.',
      );
    }
    final updated =
        await (_database.update(
          _database.quotes,
        )..where((table) => table.id.equals(quoteId))).write(
          db.QuotesCompanion(
            unlocked: Value(unlocked),
            updatedAt: Value(_localDay.nowUtc().toUtc()),
          ),
        );
    if (updated == 0) {
      throw RepositoryInvariantException(
        'quote_not_found',
        'Quote $quoteId is not present in the local quote library.',
      );
    }
  }

  QuoteCard _mapQuote(db.Quote row, String locale) {
    final text = _resolveText(
      locale,
      english: row.textEn,
      other: row.textEs,
      otherLanguage: 'es',
    );
    final commentary = _resolveText(
      locale,
      english: row.commentaryEn,
      other: row.commentaryEs,
      otherLanguage: 'es',
    );
    return QuoteCard(
      id: row.id,
      source: row.source,
      attribution: row.attribution,
      tradition: row.tradition,
      originalText: row.originalText,
      originalLanguage: row.originalLanguage,
      text: text,
      commentary: commentary,
      license: row.license,
      provenanceUrl: row.provenanceUrl,
      translationStatus: row.translationStatus,
      themes: _decodeThemes(row),
      unlocked: row.unlocked,
      unlockCost: row.unlockCost,
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  List<String> _decodeThemes(db.Quote row) {
    final raw = row.themesJson;
    if (raw == null || raw.trim().isEmpty) return const [];
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw RepositoryInvariantException(
        'quote_themes_invalid',
        'Quote ${row.id} has invalid themes JSON.',
      );
    }
    if (decoded is! List) {
      throw RepositoryInvariantException(
        'quote_themes_invalid',
        'Quote ${row.id} themes must be a JSON array.',
      );
    }
    final themes = <String>[];
    for (final item in decoded) {
      if (item is! String || item.trim().isEmpty) {
        throw RepositoryInvariantException(
          'quote_themes_invalid',
          'Quote ${row.id} themes must be non-empty strings.',
        );
      }
      themes.add(item);
    }
    return List<String>.unmodifiable(themes);
  }

  LocalizedString _resolveText(
    String requestedLocale, {
    required String english,
    required String? other,
    required String otherLanguage,
  }) {
    final language = _languageOf(requestedLocale);
    if (language == otherLanguage) {
      final translated = other?.trim();
      if (translated != null && translated.isNotEmpty) {
        return LocalizedString(
          text: other!,
          locale: otherLanguage,
          usedFallback: false,
        );
      }
      return LocalizedString(
        text: english,
        locale: kDefaultLocale,
        usedFallback: true,
      );
    }
    return LocalizedString(
      text: english,
      locale: kDefaultLocale,
      usedFallback: language != kDefaultLocale,
    );
  }

  String _languageOf(String locale) {
    final normalized = locale.trim().toLowerCase().replaceAll('_', '-');
    if (normalized.isEmpty) return '';
    return normalized.split('-').first;
  }
}

import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'approved_quote_library.dart';
import 'local_day.dart';

/// Result of one explicit approved-library seeding pass.
final class QuoteSeedReport {
  /// Creates a seed report.
  const QuoteSeedReport({
    required this.inserted,
    required this.updated,
    required this.unchanged,
  });

  /// Newly inserted quote rows.
  final int inserted;

  /// Existing rows whose approved content was refreshed.
  final int updated;

  /// Existing rows already matching the approved content.
  final int unchanged;

  /// Total quote rows examined.
  int get total => inserted + updated + unchanged;
}

/// Explicit local seeding of the accepted P1.8 quote library.
///
/// Seeding is intentionally separate from [DriftQuoteRepository] and from the
/// UI: callers invoke [seedApprovedLibrary] once on an explicit local boot/
/// feature-enable path. Only the validated, approved 62-quote asset can be
/// written. Existing `unlocked`, `unlock_cost`, and `created_at` state is
/// preserved so the spending flag remains independent of milestone unlock
/// state. No network is used.
final class DriftQuoteLibrarySeeder {
  /// Creates the seeder over [database], [localDay], and [librarySource].
  DriftQuoteLibrarySeeder({
    required db.AppDatabase database,
    required LocalDayService localDay,
    required QuoteLibrarySource librarySource,
  }) : _database = database,
       _localDay = localDay,
       _librarySource = librarySource;

  final db.AppDatabase _database;
  final LocalDayService _localDay;
  final QuoteLibrarySource _librarySource;

  /// Seeds/refreshes the approved quote content idempotently.
  ///
  /// The entire library is validated before the transaction starts. Throws
  /// [QuoteLibraryValidationException] without writing when the source is not
  /// the accepted approved library.
  Future<QuoteSeedReport> seedApprovedLibrary() async {
    final library = await _librarySource.load();
    library.requireSeedingEligible();

    final now = _localDay.nowUtc().toUtc();
    var inserted = 0;
    var updated = 0;
    var unchanged = 0;

    await _database.transaction(() async {
      final existingRows = await _database.select(_database.quotes).get();
      final existingById = {for (final row in existingRows) row.id: row};

      for (final entry in library.quotes) {
        final content = _contentCompanion(entry, now);
        final existing = existingById[entry.id];
        if (existing == null) {
          await _database
              .into(_database.quotes)
              .insert(
                content.copyWith(
                  id: Value(entry.id),
                  unlocked: const Value(false),
                  unlockCost: const Value(0),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
          inserted++;
          continue;
        }
        if (_matchesExisting(existing, entry)) {
          unchanged++;
          continue;
        }
        await (_database.update(
          _database.quotes,
        )..where((table) => table.id.equals(entry.id))).write(content);
        updated++;
      }
    });

    return QuoteSeedReport(
      inserted: inserted,
      updated: updated,
      unchanged: unchanged,
    );
  }

  db.QuotesCompanion _contentCompanion(ApprovedQuoteEntry entry, DateTime now) {
    return db.QuotesCompanion(
      source: Value(entry.sourceDisplay),
      attribution: Value(entry.author),
      tradition: Value(entry.tradition),
      originalText: Value(entry.originalText),
      originalLanguage: Value(entry.originalLanguageDisplay),
      textEn: Value(entry.textEn),
      textEs: Value(entry.textEs),
      commentaryEn: Value(entry.commentaryEn),
      commentaryEs: Value(entry.commentaryEs),
      license: Value(entry.license),
      provenanceUrl: Value(entry.provenanceUrl),
      translationStatus: Value(entry.translationStatusDisplay),
      themesJson: Value(jsonEncode(entry.themes)),
      updatedAt: Value(now),
    );
  }

  bool _matchesExisting(db.Quote row, ApprovedQuoteEntry entry) {
    return row.source == entry.sourceDisplay &&
        row.attribution == entry.author &&
        row.tradition == entry.tradition &&
        row.originalText == entry.originalText &&
        row.originalLanguage == entry.originalLanguageDisplay &&
        row.textEn == entry.textEn &&
        row.textEs == entry.textEs &&
        row.commentaryEn == entry.commentaryEn &&
        row.commentaryEs == entry.commentaryEs &&
        row.license == entry.license &&
        row.provenanceUrl == entry.provenanceUrl &&
        row.translationStatus == entry.translationStatusDisplay &&
        row.themesJson == jsonEncode(entry.themes);
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';
import 'package:zen_monkey/domain/milestones/milestone_definitions.dart';
import 'package:zen_monkey/domain/milestones/quote_release_gates.dart';

import 'support/quote_test_support.dart';

Map<String, dynamic> _deepCopy(Map<String, dynamic> value) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(value)) as Map);

void main() {
  late Map<String, dynamic> raw;
  late ApprovedQuoteLibrary library;

  setUpAll(() {
    final decoded = jsonDecode(
      File('assets/data/quotes.json').readAsStringSync(),
    );
    raw = Map<String, dynamic>.from(decoded as Map);
    library = ApprovedQuoteLibrary.fromJson(_deepCopy(raw));
  });

  test('accepted library carries 62 attributed, licensed, EN/ES quotes', () {
    expect(library.schemaVersion, '1.0');
    expect(library.libraryId, 'zen-monkey-quote-library');
    expect(library.reviewState, 'approved');
    expect(library.count, 62);
    expect(library.quotes, hasLength(62));
    expect(library.quotesById, hasLength(62));
    expect(library.quotes.map((quote) => quote.id).toList(), [
      for (var i = 1; i <= 62; i++) 'Q-${i.toString().padLeft(3, '0')}',
    ]);
    expect(library.traditionCounts, {
      'Zen / Buddhism': 16,
      'Greek philosophy': 16,
      'Stoicism': 15,
      'Pre-Qin Daoism': 15,
    });
    expect(library.sourceFamilyCounts, {
      'sutta-central': 8,
      'chinese-wikisource': 23,
      'perseus': 26,
      'latin-library': 5,
    });

    final providerByFamily = {
      'sutta-central': 'SuttaCentral',
      'chinese-wikisource': 'Wikisource',
      'perseus': 'Perseus',
      'latin-library': 'Latin Library',
    };
    for (final quote in library.quotes) {
      expect(quote.reviewState, 'approved', reason: quote.id);
      expect(quote.author.trim(), isNotEmpty, reason: quote.id);
      expect(quote.work.trim(), isNotEmpty, reason: quote.id);
      expect(quote.locator.trim(), isNotEmpty, reason: quote.id);
      expect(quote.sourceEdition.trim(), isNotEmpty, reason: quote.id);
      expect(quote.originalLanguage.trim(), isNotEmpty, reason: quote.id);
      expect(quote.originalLanguageCode.trim(), isNotEmpty, reason: quote.id);
      expect(quote.originalText.trim(), isNotEmpty, reason: quote.id);
      expect(quote.textEn.trim(), isNotEmpty, reason: quote.id);
      expect(quote.textEs.trim(), isNotEmpty, reason: quote.id);
      expect(quote.commentaryEn.trim(), isNotEmpty, reason: quote.id);
      expect(quote.commentaryEs.trim(), isNotEmpty, reason: quote.id);
      expect(quote.toneReview.trim(), isNotEmpty, reason: quote.id);
      expect(quote.license.trim(), isNotEmpty, reason: quote.id);
      expect(quote.provenanceUrl, startsWith('https://'), reason: quote.id);
      expect(quote.themes, isNotEmpty, reason: quote.id);
      expect(
        quote.themes.every(library.themeVocabulary.contains),
        isTrue,
        reason: quote.id,
      );
      expect(
        library.sourceFamilies.containsKey(quote.sourceFamily),
        isTrue,
        reason: quote.id,
      );
      expect(
        quote.license,
        contains(providerByFamily[quote.sourceFamily]!),
        reason: quote.id,
      );
      final combinedCopy =
          '${quote.textEn} ${quote.textEs} ${quote.commentaryEn} '
                  '${quote.commentaryEs}'
              .toLowerCase();
      expect(
        combinedCopy.contains('let food be thy medicine'),
        isFalse,
        reason: '${quote.id} must not carry the apocryphal line',
      );
    }
  });

  test('milestone crosswalk matches the approved P2.6 definitions', () {
    expect(library.milestoneCrosswalk.keys.toSet(), MilestoneKeys.all.toSet());
    expect(library.milestoneCrosswalk.keys.toSet(), {
      ...kApprovedMilestoneCrosswalkKeys,
    });
    for (final definition in MilestoneDefinitions.all) {
      final crosswalk = library.milestoneCrosswalk[definition.key];
      expect(crosswalk, isNotNull, reason: definition.key);
      expect(
        definition.primaryQuoteId,
        crosswalk!.recommendedQuoteIds.first,
        reason: definition.key,
      );
      expect(
        definition.recommendedQuoteIds,
        crosswalk.recommendedQuoteIds,
        reason: definition.key,
      );
      expect(library.quotesById.containsKey(definition.primaryQuoteId), isTrue);
    }
    expect(MilestoneDefinitions.canonicalMuscleGroups, hasLength(24));
    expect(
      MilestoneDefinitions.thirtyConsecutiveDaysFourOrMoreColors.direction,
      contains('food, regimen, and attention'),
    );
    expect(
      MilestoneDefinitions.thirtyConsecutiveDaysFourOrMoreColors.direction
          .toLowerCase()
          .contains('food as medicine'),
      isFalse,
    );
  });

  test('parser rejects unapproved, incomplete, or mismatched library data', () {
    QuoteLibraryValidationException failure(Map<String, dynamic> value) {
      try {
        ApprovedQuoteLibrary.fromJson(value);
      } on QuoteLibraryValidationException catch (error) {
        return error;
      }
      fail('Expected QuoteLibraryValidationException');
    }

    final draft = _deepCopy(raw);
    (draft['quotes'] as List)[0]['review_state'] = 'draft';
    expect(failure(draft).code, 'quote_not_approved');

    final missingLicense = _deepCopy(raw);
    (missingLicense['quotes'] as List)[0]['license'] = '';
    expect(failure(missingLicense).code, 'field_required');

    final missingCommentary = _deepCopy(raw);
    (missingCommentary['quotes'] as List)[0]['commentary_es'] = '';
    expect(failure(missingCommentary).code, 'field_required');

    final duplicate = _deepCopy(raw);
    final quotes = duplicate['quotes'] as List;
    (quotes[1] as Map)['id'] = (quotes[0] as Map)['id'];
    expect(failure(duplicate).code, 'quote_duplicate_id');

    final wrongCount = _deepCopy(raw);
    wrongCount['count'] = 61;
    expect(failure(wrongCount).code, 'count_mismatch');

    final unknownTheme = _deepCopy(raw);
    (unknownTheme['quotes'] as List)[0]['themes'] = ['not-a-theme'];
    expect(failure(unknownTheme).code, 'quote_theme_unknown');

    final editorialDraft = _deepCopy(raw);
    editorialDraft['review_state'] = 'draft';
    expect(failure(editorialDraft).code, 'library_not_approved');
  });

  test(
    'P1.8 legal, credit, and Spanish gates are surfaced and not claimed closed',
    () {
      expect(kP18QuoteReleaseGates.hasOpenGates, isTrue);
      expect(kP18QuoteReleaseGates.legalReviewPending, isTrue);
      expect(kP18QuoteReleaseGates.releaseCreditsPending, isTrue);
      expect(kP18QuoteReleaseGates.spanishLocalizationPending, isTrue);
      for (final provider in kQuoteRequiredCreditSources) {
        expect(kQuoteRequiredAttributionLine, contains(provider));
      }
      final englishNotice = quoteGateNotice();
      expect(englishNotice, contains('legal review'));
      expect(englishNotice, contains('release credits'));
      expect(englishNotice, contains('Spanish localization review'));
      expect(englishNotice, contains('no final legal or Spanish approval'));
      final spanishNotice = quoteGateNotice(showingSpanish: true);
      expect(spanishNotice, contains('original project copy'));
      expect(
        quoteFallbackNotice(requestedLocale: 'es'),
        contains('showing English fallback'),
      );
      expect(
        loadAcceptedQuoteLibrary().quotesById['Q-032']!.author,
        'Hippocrates',
      );
    },
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/quote_repository.dart';
import 'package:zen_monkey/domain/milestones/quote_release_gates.dart';
import 'package:zen_monkey/features/milestones/daily_quote_card.dart';
import 'package:zen_monkey/features/milestones/quotes_library_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

final class _FakeQuoteRepository implements QuoteRepository {
  _FakeQuoteRepository({required this.enCards, required this.esCards});

  final List<QuoteCard> enCards;
  final List<QuoteCard> esCards;

  @override
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  }) async* {
    yield locale.startsWith('es') ? esCards : enCards;
  }

  @override
  Future<QuoteCard?> readQuote(String quoteId, {required String locale}) async {
    for (final card in locale.startsWith('es') ? esCards : enCards) {
      if (card.id == quoteId) return card;
    }
    return null;
  }

  @override
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked) async {}
}

final class _FixedDayService implements LocalDayService {
  _FixedDayService(this._nowUtc);

  final DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) {
    final local = utcInstant.toLocal();
    return LocalDate(local.year, local.month, local.day);
  }
}

QuoteCard _quoteCard(
  String id, {
  required String text,
  required String commentary,
  String locale = 'en',
}) {
  return QuoteCard(
    id: id,
    source: 'Synthetic work · $id source',
    attribution: 'Synthetic author',
    tradition: 'Pre-Qin Daoism',
    originalText: 'Synthetic original text',
    originalLanguage: 'Classical Chinese (zh)',
    text: LocalizedString(text: text, locale: locale, usedFallback: false),
    commentary: LocalizedString(
      text: commentary,
      locale: locale,
      usedFallback: false,
    ),
    license: 'Synthetic license with SuttaCentral attribution.',
    provenanceUrl: 'https://example.org/$id',
    translationStatus: 'EN: synthetic; ES: synthetic',
    themes: const ['balance', 'naturalness'],
    unlocked: false,
    unlockCost: 0,
    createdAtUtc: DateTime.utc(2026, 12, 30),
    updatedAtUtc: DateTime.utc(2026, 12, 30),
  );
}

void main() {
  late _FakeQuoteRepository repository;
  late _FixedDayService day;

  setUp(() {
    day = _FixedDayService(DateTime.utc(2026, 12, 31, 18));
    repository = _FakeQuoteRepository(
      enCards: [
        _quoteCard(
          'Q-001',
          text: 'The highest goodness is like water.',
          commentary: 'Water benefits without contending.',
        ),
        _quoteCard(
          'Q-002',
          text: 'A journey of a thousand miles begins below your feet.',
          commentary: 'Begin with what is close.',
        ),
      ],
      esCards: [
        _quoteCard(
          'Q-001',
          text: 'La bondad más alta es como el agua.',
          commentary: 'El agua beneficia sin competir.',
          locale: 'es',
        ),
        _quoteCard(
          'Q-002',
          text: 'Un viaje de mil millas empieza bajo tus pies.',
          commentary: 'Empieza por lo cercano.',
          locale: 'es',
        ),
      ],
    );
  });

  testWidgets('daily quote is stable per day, can cycle, and keeps gate copy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final index =
        DateTime.utc(2026, 12, 31).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay %
        repository.enCards.length;
    final first = repository.enCards[index];
    final second = repository.enCards[(index + 1) % repository.enCards.length];

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: DailyQuoteCard(
              quoteRepository: repository,
              localDayService: day,
              onBrowseAll: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily reflection'), findsOneWidget);
    expect(
      find.byKey(ValueKey('daily-quote-${first.id}-text')),
      findsOneWidget,
    );
    expect(find.text(first.text.text), findsOneWidget);
    expect(find.text(kQuoteRequiredAttributionLine), findsOneWidget);
    expect(find.text(quoteGateNotice(showingSpanish: false)), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-quote-browse')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('daily-quote-next')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('daily-quote-${second.id}-text')),
      findsOneWidget,
    );
    expect(find.text(second.text.text), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('daily-quote-commentary')));
    await tester.pumpAndSettle();
    expect(find.text(second.commentary.text), findsOneWidget);
  });

  testWidgets('quote library searches, filters, and opens full provenance', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: QuotesLibraryPage(quoteRepository: repository),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Quote library'), findsOneWidget);
    expect(find.text('2 sourced reflections'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('quote-library-item-Q-001')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('quote-library-item-Q-002')),
      findsOneWidget,
    );
    expect(find.text(kQuoteRequiredAttributionLine), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('quotes-library-search')),
      'water',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('quote-library-item-Q-001')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('quote-library-item-Q-002')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('quote-library-item-Q-001')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('quote-library-detail-Q-001')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('quote-Q-001-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('quote-Q-001-license')), findsOneWidget);
  });
}

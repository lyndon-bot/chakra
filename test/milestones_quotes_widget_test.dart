import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/milestone_repository.dart';
import 'package:zen_monkey/data/repositories/quote_repository.dart';
import 'package:zen_monkey/domain/milestones/milestone_definitions.dart';
import 'package:zen_monkey/features/milestones/milestones_quotes_page.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

class _FakeMilestoneRepository implements MilestoneRepository {
  _FakeMilestoneRepository(List<Milestone> milestones)
    : _milestones = List.of(milestones);

  List<Milestone> _milestones;
  final StreamController<List<Milestone>> _controller =
      StreamController<List<Milestone>>.broadcast();
  bool failWatch = false;
  bool failMark = false;
  final List<int> markedSeen = [];
  int markAllCalls = 0;

  @override
  Stream<List<Milestone>> watchMilestones({bool? unseenOnly}) {
    if (failWatch) {
      return Stream<List<Milestone>>.error(
        StateError('synthetic milestone read failure'),
      );
    }
    return _watch(unseenOnly);
  }

  Stream<List<Milestone>> _watch(bool? unseenOnly) async* {
    yield _visible(unseenOnly);
    await for (final _ in _controller.stream) {
      yield _visible(unseenOnly);
    }
  }

  List<Milestone> _visible(bool? unseenOnly) {
    if (unseenOnly == null) return List.of(_milestones);
    return [
      for (final milestone in _milestones)
        if (milestone.seen == !unseenOnly) milestone,
    ];
  }

  void _emit() {
    if (!_controller.isClosed) _controller.add(List.of(_milestones));
  }

  @override
  Future<Milestone?> findMilestone(String milestoneKey) async {
    for (final milestone in _milestones) {
      if (milestone.milestoneKey == milestoneKey) return milestone;
    }
    return null;
  }

  @override
  Future<MilestoneRecordResult> recordMilestone(MilestoneDraft draft) async {
    throw UnimplementedError();
  }

  @override
  Future<void> markSeen(int milestoneId) async {
    if (failMark) throw StateError('synthetic mark failure');
    markedSeen.add(milestoneId);
    _milestones = [
      for (final milestone in _milestones)
        milestone.id == milestoneId
            ? Milestone(
                id: milestone.id,
                milestoneKey: milestone.milestoneKey,
                triggeredAtUtc: milestone.triggeredAtUtc,
                quoteId: milestone.quoteId,
                seen: true,
              )
            : milestone,
    ];
    _emit();
  }

  @override
  Future<void> markAllSeen() async {
    markAllCalls++;
    _milestones = [
      for (final milestone in _milestones)
        Milestone(
          id: milestone.id,
          milestoneKey: milestone.milestoneKey,
          triggeredAtUtc: milestone.triggeredAtUtc,
          quoteId: milestone.quoteId,
          seen: true,
        ),
    ];
    _emit();
  }

  Future<void> dispose() => _controller.close();
}

class _FakeQuoteRepository implements QuoteRepository {
  _FakeQuoteRepository({required this.enCards, required this.esCards});

  List<QuoteCard> enCards;
  List<QuoteCard> esCards;
  bool failWatch = false;

  @override
  Stream<List<QuoteCard>> watchQuotes({
    required String locale,
    bool? unlockedOnly,
  }) async* {
    if (failWatch) {
      throw StateError('synthetic quote read failure');
    }
    yield locale.startsWith('es') ? esCards : enCards;
  }

  @override
  Future<QuoteCard?> readQuote(String quoteId, {required String locale}) async {
    final cards = locale.startsWith('es') ? esCards : enCards;
    for (final card in cards) {
      if (card.id == quoteId) return card;
    }
    return null;
  }

  @override
  Future<void> setQuoteUnlocked(String quoteId, bool unlocked) async {}
}

QuoteCard _quoteCard(
  String id, {
  required String text,
  required String commentary,
  String textLocale = 'en',
  String commentaryLocale = 'en',
  bool textFallback = false,
  bool commentaryFallback = false,
  String license = 'Synthetic license with SuttaCentral attribution.',
}) {
  return QuoteCard(
    id: id,
    source: 'Synthetic work · locator · source edition',
    attribution: 'Synthetic author',
    tradition: 'Pre-Qin Daoism',
    originalText: 'Synthetic original text',
    originalLanguage: 'Classical Chinese (zh)',
    text: LocalizedString(
      text: text,
      locale: textLocale,
      usedFallback: textFallback,
    ),
    commentary: LocalizedString(
      text: commentary,
      locale: commentaryLocale,
      usedFallback: commentaryFallback,
    ),
    license: license,
    provenanceUrl: 'https://example.org/provenance',
    translationStatus: 'EN: synthetic; ES: synthetic',
    themes: const ['balance', 'naturalness'],
    unlocked: false,
    unlockCost: 0,
    createdAtUtc: DateTime.utc(2026, 12, 30),
    updatedAtUtc: DateTime.utc(2026, 12, 30),
  );
}

Milestone _milestone({
  int id = 1,
  String key = MilestoneKeys.sevenConsecutiveFourDimensionTargets,
  String? quoteId = 'Q-049',
  bool seen = false,
}) {
  return Milestone(
    id: id,
    milestoneKey: key,
    triggeredAtUtc: DateTime.utc(2026, 12, 30, 12),
    quoteId: quoteId,
    seen: seen,
  );
}

void main() {
  late _FakeMilestoneRepository milestoneRepository;
  late _FakeQuoteRepository quoteRepository;

  setUp(() {
    milestoneRepository = _FakeMilestoneRepository(const []);
    quoteRepository = _FakeQuoteRepository(
      enCards: [
        _quoteCard(
          'Q-049',
          text: 'The highest goodness is like water.',
          commentary: 'A quiet image of balance that does not contend.',
        ),
      ],
      esCards: [
        _quoteCard(
          'Q-049',
          text: 'La bondad más alta es como el agua.',
          commentary: 'Una imagen serena de equilibrio que no compite.',
          textLocale: 'es',
          commentaryLocale: 'es',
        ),
      ],
    );
  });

  tearDown(() async {
    await milestoneRepository.dispose();
  });

  Widget buildPage() {
    return MaterialApp(
      theme: buildZenTheme(),
      home: MilestonesQuotesPage(
        milestoneRepository: milestoneRepository,
        quoteRepository: quoteRepository,
      ),
    );
  }

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(buildPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
  }

  testWidgets('empty state stays calm and shows the release gates', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.text('Zen Awakening'), findsWidgets);
    expect(find.byKey(const Key('milestones-empty')), findsOneWidget);
    expect(find.text('No milestones yet'), findsOneWidget);
    expect(find.byKey(const Key('milestone-gate-summary')), findsOneWidget);
    expect(
      find.textContaining('no final legal or Spanish approval'),
      findsOneWidget,
    );
    expect(find.textContaining('Nothing is backdated'), findsOneWidget);
    final copy = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
        .join(' ')
        .toLowerCase();
    for (final forbidden in [
      'calorie',
      'calories',
      'diagnose',
      'guilt',
      'medical advice',
    ]) {
      expect(copy.contains(forbidden), isFalse, reason: forbidden);
    }
  });

  testWidgets(
    'unseen milestone shows card, attribution, gates, and mark seen',
    (tester) async {
      milestoneRepository = _FakeMilestoneRepository([_milestone()]);
      await pumpPage(tester);

      expect(find.text('Seven balanced days'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('quote-Q-049-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('quote-Q-049-text')),
        findsOneWidget,
      );
      expect(find.text('The highest goodness is like water.'), findsOneWidget);
      expect(
        find.text('A quiet image of balance that does not contend.'),
        findsOneWidget,
      );
      expect(find.text('Synthetic author'), findsOneWidget);
      expect(find.textContaining('Synthetic work'), findsOneWidget);
      expect(find.textContaining('Synthetic original text'), findsOneWidget);
      expect(
        find.textContaining('Synthetic license with SuttaCentral attribution'),
        findsOneWidget,
      );
      expect(find.textContaining('example.org/provenance'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('quote-Q-049-gate-note')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('quote-Q-049-gate-note')),
          matching: find.textContaining('no final legal or Spanish approval'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('SuttaCentral'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('quote-Q-049-text-fallback')),
        findsNothing,
      );

      await tapKey(tester, const ValueKey<String>('mark-milestone-seen-1'));
      expect(milestoneRepository.markedSeen, [1]);
      expect(find.text('Seen'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('mark-milestone-seen-1')),
        findsNothing,
      );
      expect(find.text('All awakenings are marked as seen.'), findsOneWidget);
    },
  );

  testWidgets('mark all seen updates every new awakening', (tester) async {
    quoteRepository.esCards = [
      _quoteCard(
        'Q-049',
        text: 'La bondad más alta es como el agua.',
        commentary: 'Una imagen serena de equilibrio que no compite.',
        textLocale: 'es',
        commentaryLocale: 'es',
      ),
      _quoteCard(
        'Q-033',
        text: 'No tenemos poco tiempo; hemos desperdiciado mucho.',
        commentary: 'Una invitación a notar el tiempo que ya está aquí.',
        textLocale: 'es',
        commentaryLocale: 'es',
      ),
    ];
    milestoneRepository = _FakeMilestoneRepository([
      _milestone(),
      _milestone(
        id: 2,
        key: MilestoneKeys.hundredCumulativeWorkouts,
        quoteId: 'Q-033',
      ),
    ]);
    quoteRepository.enCards = [
      ...quoteRepository.enCards,
      _quoteCard(
        'Q-033',
        text: 'We do not have little time; we have wasted much of it.',
        commentary: 'An invitation to notice the time already here.',
      ),
    ];
    await pumpPage(tester);
    expect(find.text('New'), findsNWidgets(2));
    await tapKey(tester, const Key('mark-all-milestones-seen'));
    expect(milestoneRepository.markAllCalls, 1);
    expect(find.text('All awakenings are marked as seen.'), findsOneWidget);
    expect(find.text('New'), findsNothing);
  });

  testWidgets('language toggle switches quote/commentary to Spanish', (
    tester,
  ) async {
    milestoneRepository = _FakeMilestoneRepository([_milestone()]);
    await pumpPage(tester);
    await tapKey(tester, const Key('milestones-language-es'));

    expect(find.text('La bondad más alta es como el agua.'), findsOneWidget);
    expect(
      find.text('Una imagen serena de equilibrio que no compite.'),
      findsOneWidget,
    );
    expect(find.textContaining('El español'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('quote-Q-049-gate-note')),
        matching: find.textContaining(
          'Spanish rendering and commentary are original',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('quote-Q-049-text-fallback')),
      findsNothing,
    );
  });

  testWidgets('missing Spanish content is labelled as an English fallback', (
    tester,
  ) async {
    milestoneRepository = _FakeMilestoneRepository([_milestone()]);
    quoteRepository.esCards = [
      _quoteCard(
        'Q-049',
        text: 'The highest goodness is like water.',
        commentary: 'A quiet image of balance that does not contend.',
        textLocale: 'en',
        commentaryLocale: 'en',
        textFallback: true,
        commentaryFallback: true,
      ),
    ];
    await pumpPage(tester);
    await tapKey(tester, const Key('milestones-language-es'));

    expect(
      find.byKey(const ValueKey<String>('quote-Q-049-text-fallback')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('quote-Q-049-commentary-fallback')),
      findsOneWidget,
    );
    expect(find.textContaining('showing English fallback'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey<String>('quote-Q-049-fallback-summary')),
      findsOneWidget,
    );
    expect(find.text('The highest goodness is like water.'), findsOneWidget);
  });

  testWidgets('milestone and quote errors expose local retry states', (
    tester,
  ) async {
    milestoneRepository = _FakeMilestoneRepository([_milestone()]);
    milestoneRepository.failWatch = true;
    await pumpPage(tester);
    expect(find.text('Milestones could not be loaded'), findsOneWidget);
    milestoneRepository.failWatch = false;
    await tapKey(tester, const Key('retry-milestones'));
    expect(find.text('Seven balanced days'), findsOneWidget);

    quoteRepository.failWatch = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: MilestonesQuotesView(
            key: const Key('rebuilt-view'),
            milestoneRepository: milestoneRepository,
            quoteRepository: quoteRepository,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Quote cards could not be loaded'), findsOneWidget);
    quoteRepository.failWatch = false;
    await tapKey(tester, const Key('retry-quotes'));
    expect(find.text('The highest goodness is like water.'), findsOneWidget);
  });

  testWidgets(
    'missing linked quote and failed seen write are handled locally',
    (tester) async {
      milestoneRepository = _FakeMilestoneRepository([
        _milestone(quoteId: 'Q-999'),
      ]);
      await pumpPage(tester);
      expect(
        find.byKey(
          const ValueKey<String>(
            'milestone-seven_consecutive_four_dimension_targets-quote-missing',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('not in the local quote library'),
        findsOneWidget,
      );

      milestoneRepository.dispose;
      await milestoneRepository.dispose();
      milestoneRepository = _FakeMilestoneRepository([_milestone()]);
      milestoneRepository.failMark = true;
      await pumpPage(tester);
      await tapKey(tester, const ValueKey<String>('mark-milestone-seen-1'));
      expect(find.byKey(const Key('milestone-action-error')), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
    },
  );
}

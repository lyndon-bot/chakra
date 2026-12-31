/// Curated hotlink matching for explicit app copy surfaces.
///
/// Only aliases supplied by [ExerciseWikiRepository.readHotlinkAliases] (which
/// already filters to single-target `hotlink_enabled` rows for the locale) are
/// matched. Matching is whole-token, case/accent-insensitive, and longest
/// approved phrase first; ambiguous aliases that resolve to different targets
/// are skipped entirely.
library;

import '../../data/repositories/exercise_wiki_repository.dart';
import '../../data/repositories/localized_labels.dart';

/// A matched hotlink range in the original text.
final class WikiHotlinkSpan {
  /// Creates a matched span.
  const WikiHotlinkSpan({
    required this.start,
    required this.end,
    required this.text,
    required this.alias,
  });

  /// Inclusive UTF-16 start index in the original text.
  final int start;

  /// Exclusive UTF-16 end index in the original text.
  final int end;

  /// Original matched text (casing/accents preserved).
  final String text;

  /// Approved curated alias that matched.
  final HotlinkAlias alias;
}

/// Pure longest-match hotlink matcher.
final class WikiHotlinkMatcher {
  const WikiHotlinkMatcher._();

  /// Finds non-overlapping hotlink spans in [text].
  static List<WikiHotlinkSpan> find(String text, List<HotlinkAlias> aliases) {
    if (text.isEmpty || aliases.isEmpty) return const [];
    final tokens = _tokenize(text);
    if (tokens.isEmpty) return const [];
    final byFirst = <String, List<_PreparedAlias>>{};
    for (final alias in aliases) {
      final aliasTokens = _tokenize(
        alias.alias,
      ).map((token) => token.normalized).toList(growable: false);
      if (aliasTokens.isEmpty) continue;
      final prepared = _PreparedAlias(
        alias: alias,
        tokens: aliasTokens,
        length: alias.alias.length,
      );
      byFirst.putIfAbsent(aliasTokens.first, () => []).add(prepared);
    }
    if (byFirst.isEmpty) return const [];

    final spans = <WikiHotlinkSpan>[];
    var index = 0;
    while (index < tokens.length) {
      final candidates = byFirst[tokens[index].normalized];
      if (candidates == null) {
        index++;
        continue;
      }
      _PreparedAlias? best;
      for (final candidate in candidates) {
        if (!_matchesAt(tokens, index, candidate.tokens)) continue;
        if (best == null ||
            candidate.tokens.length > best.tokens.length ||
            (candidate.tokens.length == best.tokens.length &&
                candidate.length > best.length)) {
          best = candidate;
        }
      }
      if (best == null) {
        index++;
        continue;
      }
      // Same normalized phrase on the same longest match resolving to
      // different canonical targets is ambiguous; do not link it.
      final tied = candidates.where(
        (candidate) =>
            candidate.tokens.length == best!.tokens.length &&
            candidate.length == best.length &&
            _matchesAt(tokens, index, candidate.tokens),
      );
      final targets = <String>{
        for (final candidate in tied)
          '${candidate.alias.targetKind.name}:${candidate.alias.targetId}',
      };
      if (targets.length > 1) {
        index += best.tokens.length;
        continue;
      }
      final startToken = tokens[index];
      final endToken = tokens[index + best.tokens.length - 1];
      spans.add(
        WikiHotlinkSpan(
          start: startToken.start,
          end: endToken.end,
          text: text.substring(startToken.start, endToken.end),
          alias: best.alias,
        ),
      );
      index += best.tokens.length;
    }
    return List.unmodifiable(spans);
  }

  static bool _matchesAt(
    List<_Token> textTokens,
    int index,
    List<String> aliasTokens,
  ) {
    if (index + aliasTokens.length > textTokens.length) return false;
    for (var offset = 0; offset < aliasTokens.length; offset++) {
      if (textTokens[index + offset].normalized != aliasTokens[offset]) {
        return false;
      }
    }
    return true;
  }

  static List<_Token> _tokenize(String text) {
    final tokens = <_Token>[];
    final buffer = StringBuffer();
    int? start;
    var offset = 0;
    for (final rune in text.runes) {
      final character = String.fromCharCode(rune);
      final folded = LocalizedLabels.normalizeSearch(character);
      final isToken =
          folded.isNotEmpty && RegExp(r'^[a-z0-9]+$').hasMatch(folded);
      if (isToken) {
        start ??= offset;
        buffer.write(folded);
      } else if (start != null) {
        tokens.add(_Token(buffer.toString(), start, offset));
        buffer.clear();
        start = null;
      }
      offset += character.length;
    }
    if (start != null) {
      tokens.add(_Token(buffer.toString(), start, offset));
    }
    return tokens;
  }
}

final class _PreparedAlias {
  const _PreparedAlias({
    required this.alias,
    required this.tokens,
    required this.length,
  });

  final HotlinkAlias alias;
  final List<String> tokens;
  final int length;
}

final class _Token {
  const _Token(this.normalized, this.start, this.end);

  final String normalized;
  final int start;
  final int end;
}

/// Inline hotlinked app copy using the curated local wiki alias registry.
///
/// This widget is used only on explicit app-authored copy surfaces. It never
/// scans arbitrary content globally, never fetches remote content, and opens
/// linked targets through the caller's local navigation callback.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_wiki_repository.dart';
import '../../theme/zen_tokens.dart';
import 'wiki_hotlink.dart';

/// Text with curated hotlinks resolved from the local alias registry.
class WikiLinkedText extends StatefulWidget {
  /// Creates hotlinked text.
  const WikiLinkedText({
    super.key,
    required this.text,
    required this.locale,
    required this.repository,
    required this.onOpenAlias,
    this.style,
  });

  /// Explicit app-authored copy to scan for curated aliases.
  final String text;

  /// Requested locale.
  final String locale;

  /// Local wiki repository supplying approved `hotlink_enabled` aliases.
  final ExerciseWikiRepository repository;

  /// Opens the linked target locally (sheet/page with back path).
  final ValueChanged<HotlinkAlias> onOpenAlias;

  /// Base text style.
  final TextStyle? style;

  @override
  State<WikiLinkedText> createState() => _WikiLinkedTextState();
}

class _WikiLinkedTextState extends State<WikiLinkedText> {
  late Future<List<HotlinkAlias>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.readHotlinkAliases(locale: widget.locale);
  }

  @override
  void didUpdateWidget(covariant WikiLinkedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale ||
        oldWidget.repository != widget.repository) {
      _future = widget.repository.readHotlinkAliases(locale: widget.locale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle =
        widget.style ??
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45);
    return FutureBuilder<List<HotlinkAlias>>(
      future: _future,
      builder: (context, snapshot) {
        final aliases = snapshot.data;
        if (aliases == null || aliases.isEmpty) {
          return Text(widget.text, style: baseStyle);
        }
        final spans = WikiHotlinkMatcher.find(widget.text, aliases);
        if (spans.isEmpty) {
          return Text(widget.text, style: baseStyle);
        }
        final children = <InlineSpan>[];
        var cursor = 0;
        var linkIndex = 0;
        for (final span in spans) {
          if (span.start > cursor) {
            children.add(
              TextSpan(text: widget.text.substring(cursor, span.start)),
            );
          }
          children.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _HotlinkInline(
                key: ValueKey('wiki.hotlink.$linkIndex'),
                alias: span.alias,
                displayText: span.text,
                style: baseStyle,
                onTap: () => widget.onOpenAlias(span.alias),
              ),
            ),
          );
          cursor = span.end;
          linkIndex++;
        }
        if (cursor < widget.text.length) {
          children.add(TextSpan(text: widget.text.substring(cursor)));
        }
        return Text.rich(
          TextSpan(style: baseStyle, children: children),
          textScaler: MediaQuery.textScalerOf(context),
        );
      },
    );
  }
}

class _HotlinkInline extends StatelessWidget {
  const _HotlinkInline({
    super.key,
    required this.alias,
    required this.displayText,
    required this.style,
    required this.onTap,
  });

  final HotlinkAlias alias;
  final String displayText;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final linkStyle = (style ?? const TextStyle()).copyWith(
      color: ZenColors.brandDeep,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: ZenColors.brandDeep,
      decorationThickness: 1.5,
      fontWeight: FontWeight.w600,
    );
    return Semantics(
      button: true,
      hint: alias.label.text,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(displayText, style: linkStyle),
                const SizedBox(width: 2),
                ExcludeSemantics(
                  child: Icon(
                    Icons.link_rounded,
                    size: 14,
                    color: ZenColors.brandDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

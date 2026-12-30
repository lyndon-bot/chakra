import 'package:flutter/material.dart';

import 'zen_tokens.dart';

/// Flat paper card from the Zen visual system: a 1 dp outline, 20 radius, and
/// no shadow.
class ZenCard extends StatelessWidget {
  /// Creates a Zen card with optional [padding] and [color].
  const ZenCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = ZenColors.surface,
  });

  /// Card content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Card fill; defaults to the white surface token.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A quiet information card with an icon, title, and body copy.
class ZenInfoCard extends StatelessWidget {
  /// Creates an information card.
  const ZenInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  /// Leading icon.
  final IconData icon;

  /// Short heading.
  final String title;

  /// Supporting body copy.
  final String message;

  @override
  Widget build(BuildContext context) {
    return ZenCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: ZenColors.surfaceWarm,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: ZenColors.brand),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page heading with an optional supporting line.
class ZenPageHeading extends StatelessWidget {
  /// Creates a page heading.
  const ZenPageHeading({super.key, required this.title, this.subtitle});

  /// Visible heading text.
  final String title;

  /// Optional supporting text.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Section label used inside cards and forms.
class ZenSectionTitle extends StatelessWidget {
  /// Creates a section title.
  const ZenSectionTitle(this.title, {super.key});

  /// Visible section title.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: ZenColors.brandDeep,
        ),
      ),
    );
  }
}

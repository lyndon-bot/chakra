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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line.withValues(alpha: 0.8)),
        boxShadow: const [
          BoxShadow(
            color: ZenColors.shadow,
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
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

/// Page heading with a single large title, optional eyebrow, supporting line,
/// and an optional trailing widget. Every top-level destination uses exactly
/// one of these instead of a second shell AppBar heading.
class ZenPageHeading extends StatelessWidget {
  /// Creates a page heading.
  const ZenPageHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.trailing,
  });

  /// Visible heading text.
  final String title;

  /// Optional supporting text.
  final String? subtitle;

  /// Optional small uppercase context line above the title.
  final String? eyebrow;

  /// Optional trailing action or status widget aligned with the title.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.muted,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
    if (trailing == null) return heading;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: heading),
        const SizedBox(width: 12),
        trailing!,
      ],
    );
  }
}

/// Section label used inside cards and forms.
class ZenSectionTitle extends StatelessWidget {
  /// Creates a section title.
  const ZenSectionTitle(this.title, {super.key, this.trailing});

  /// Visible section title.
  final String title;

  /// Optional trailing action.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final label = Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: ZenColors.brandDeep,
          letterSpacing: -0.1,
        ),
      ),
    );
    if (trailing == null) return label;
    return Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: 8),
        trailing!,
      ],
    );
  }
}

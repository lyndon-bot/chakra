import 'package:flutter/material.dart';

import '../../theme/zen_tokens.dart';

/// Feature-local flat paper card using the shared Zen visual tokens.
///
/// P2.3 is self-contained so the module can be reviewed before the P2.0 shell
/// lands; Phase 3 integration may swap this for the shared `ZenCard` without
/// changing behavior.
class SleepWaterCard extends StatelessWidget {
  const SleepWaterCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = ZenColors.surface,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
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

/// Page heading with an optional supporting line.
class SleepWaterPageHeading extends StatelessWidget {
  const SleepWaterPageHeading({super.key, required this.title, this.subtitle});

  final String title;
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

/// Section heading inside the sleep/water module.
class SleepWaterSectionTitle extends StatelessWidget {
  const SleepWaterSectionTitle(this.title, {super.key});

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

/// Quiet information card with icon, title, and neutral supporting copy.
class SleepWaterInfoCard extends StatelessWidget {
  const SleepWaterInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return SleepWaterCard(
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

/// A labelled row used for compact context (target, quality, duration, etc.).
class SleepWaterDetailRow extends StatelessWidget {
  const SleepWaterDetailRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

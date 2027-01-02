import 'package:flutter/material.dart';

import '../theme/zen_sound_scope.dart';
import '../theme/zen_tokens.dart';

/// Actions reachable from the quick-log sheet.
enum QuickLogAction {
  /// Open a focused workout session.
  workout,

  /// Open the meal editor.
  meal,

  /// Add one cup of water to today.
  water,
}

/// Opens the progressive quick-log sheet and resolves the chosen action.
///
/// Returning the action (rather than invoking navigation from the sheet)
/// keeps the sheet a presentation-only surface and lets the shell own all
/// navigation and logging side effects.
Future<QuickLogAction?> showQuickLogSheet(BuildContext context) {
  final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showModalBottomSheet<QuickLogAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    barrierColor: ZenColors.ink.withValues(alpha: 0.36),
    sheetAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
    builder: (context) => const QuickLogSheet(),
  );
}

/// Bottom-sheet content for the app's three most frequent capture actions.
class QuickLogSheet extends StatelessWidget {
  /// Creates a quick-log sheet.
  const QuickLogSheet({super.key});

  void _choose(BuildContext context, QuickLogAction action) {
    ZenSoundScope.play(context, ZenSoundEvent.buttonPress);
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
        child: Column(
          key: const Key('quick-log-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ZenColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Quick log',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add to today without losing your place.',
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('quick-log-close'),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: ZenColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _QuickLogTile(
              key: const Key('quick-log-workout'),
              icon: Icons.fitness_center_rounded,
              accent: ZenColors.brand,
              title: 'Start workout',
              subtitle: 'Open a focused session',
              onTap: () => _choose(context, QuickLogAction.workout),
            ),
            const SizedBox(height: 10),
            _QuickLogTile(
              key: const Key('quick-log-meal'),
              icon: Icons.restaurant_rounded,
              accent: ZenColors.clay,
              title: 'Log meal',
              subtitle: 'Search or scan something you ate',
              onTap: () => _choose(context, QuickLogAction.meal),
            ),
            const SizedBox(height: 10),
            _QuickLogTile(
              key: const Key('quick-log-water'),
              icon: Icons.water_drop_rounded,
              accent: ZenColors.info,
              title: 'Add water',
              subtitle: 'Add one cup to today',
              onTap: () => _choose(context, QuickLogAction.water),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: ZenColors.muted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Everything stays on this device.',
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: ZenColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickLogTile extends StatelessWidget {
  const _QuickLogTile({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      button: true,
      label: '$title. $subtitle',
      child: ExcludeSemantics(
        child: Material(
          color: ZenColors.surfaceSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: ZenColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: ZenColors.muted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: ZenColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

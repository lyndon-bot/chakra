import 'package:flutter/material.dart';

import 'zen_tokens.dart';

/// One option in a [ZenSegmentedTabs] tray.
class ZenSegmentOption<T> {
  /// Creates a segmented option.
  const ZenSegmentOption({required this.value, required this.label, this.icon});

  /// Value returned when this option is chosen.
  final T value;

  /// Visible, short label.
  final String label;

  /// Optional leading icon.
  final IconData? icon;
}

/// A compact segmented tab tray with a gliding selection pill.
///
/// Use for two to four views of the same content (for example, Training's
/// Plans/Library/Log sections). The selected pill settles with an ease-out
/// curve, labels and icons remain visible, and selected state is exposed to
/// semantics. Reduced motion jumps directly to the chosen segment.
class ZenSegmentedTabs<T> extends StatelessWidget {
  /// Creates animated segmented tabs.
  const ZenSegmentedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  }) : assert(options.length > 0);

  /// Options in visual order.
  final List<ZenSegmentOption<T>> options;

  /// Currently selected value.
  final T selected;

  /// Called when the user chooses another option.
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final motion = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final selectedIndex = options.indexWhere(
      (option) => option.value == selected,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ZenColors.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line.withValues(alpha: 0.85)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slot = constraints.maxWidth / options.length;
            return Stack(
              children: [
                if (selectedIndex >= 0)
                  AnimatedPositioned(
                    duration: motion,
                    curve: Curves.easeOutCubic,
                    left: selectedIndex * slot + 2,
                    width: slot - 4,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ZenColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: ZenColors.line.withValues(alpha: 0.7),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: ZenColors.shadow,
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      Expanded(
                        child: _ZenSegmentButton<T>(
                          option: options[i],
                          selected: i == selectedIndex,
                          onTap: () => onChanged(options[i].value),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ZenSegmentButton<T> extends StatelessWidget {
  const _ZenSegmentButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ZenSegmentOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final foreground = selected ? ZenColors.brandDeep : ZenColors.muted;
    final label = Text(
      option.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textTheme.labelLarge?.copyWith(
        color: foreground,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        height: 1.1,
      ),
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: option.label,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (option.icon != null) ...[
                          Icon(option.icon, size: 18, color: foreground),
                          const SizedBox(width: 6),
                        ],
                        label,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

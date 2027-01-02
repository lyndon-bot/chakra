import 'package:flutter/material.dart';

import '../theme/zen_tokens.dart';

const Duration _dockMotion = Duration(milliseconds: 280);
const Duration _profileMotion = Duration(milliseconds: 220);
const Duration _pressMotion = Duration(milliseconds: 90);

/// One primary destination in the floating navigation dock.
class ZenDockDestination {
  /// Creates a dock destination.
  const ZenDockDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  /// Stable identifier used for keys and tests.
  final String id;

  /// Visible, single-word destination label.
  final String label;

  /// Unselected icon.
  final IconData icon;

  /// Selected icon.
  final IconData selectedIcon;
}

/// The four primary app destinations.
///
/// Profile lives in the top bar as the account/identity affordance rather than
/// as a primary destination, and quick logging is a separate action beside the
/// dock. The dock therefore stays navigation-only.
const List<ZenDockDestination> zenDockDestinations = [
  ZenDockDestination(
    id: 'home',
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  ZenDockDestination(
    id: 'training',
    label: 'Training',
    icon: Icons.fitness_center_outlined,
    selectedIcon: Icons.fitness_center_rounded,
  ),
  ZenDockDestination(
    id: 'nutrition',
    label: 'Nutrition',
    icon: Icons.restaurant_outlined,
    selectedIcon: Icons.restaurant_rounded,
  ),
  ZenDockDestination(
    id: 'wellbeing',
    label: 'Wellbeing',
    icon: Icons.self_improvement_outlined,
    selectedIcon: Icons.self_improvement_rounded,
  ),
];

/// Compact identity bar above the primary surfaces.
///
/// The brand anchors the page; the only action is the account/profile avatar.
/// Keeping page titles in the page bodies avoids a second competing heading.
class ZenTopBar extends StatelessWidget {
  /// Creates the compact top bar.
  const ZenTopBar({
    super.key,
    required this.profileName,
    required this.profileSelected,
    required this.onProfileTap,
  });

  /// Local profile name used for the avatar initial.
  final String profileName;

  /// Whether the Profile surface is currently visible.
  final bool profileSelected;

  /// Opens the Profile surface.
  final VoidCallback onProfileTap;

  String? get _initial {
    final trimmed = profileName.trim();
    if (trimmed.isEmpty) return null;
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final motion = reduceMotion ? Duration.zero : _profileMotion;
    final initial = _initial;
    return SizedBox(
      key: const Key('zen-top-bar'),
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: ZenColors.brandDeep,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  size: 15,
                  color: ZenColors.focusAccent,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Zen Monkey',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: ZenColors.brandDeep,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Profile',
              excludeFromSemantics: true,
              child: Semantics(
                container: true,
                button: true,
                selected: profileSelected,
                label: 'Profile',
                child: ExcludeSemantics(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: const Key('app-profile-avatar'),
                      customBorder: const CircleBorder(),
                      onTap: onProfileTap,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: AnimatedContainer(
                            duration: motion,
                            curve: Curves.easeOutCubic,
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: profileSelected
                                  ? ZenColors.brandDeep
                                  : ZenColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: profileSelected
                                    ? ZenColors.gold
                                    : ZenColors.line,
                                width: profileSelected ? 1.8 : 1,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: ZenColors.shadow,
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: initial != null
                                ? AnimatedDefaultTextStyle(
                                    duration: motion,
                                    curve: Curves.easeOutCubic,
                                    style:
                                        Theme.of(
                                          context,
                                        ).textTheme.labelLarge?.copyWith(
                                          color: profileSelected
                                              ? ZenColors.focusAccent
                                              : ZenColors.ink,
                                          fontWeight: FontWeight.w800,
                                          height: 1,
                                        ) ??
                                        const TextStyle(height: 1),
                                    child: Text(initial),
                                  )
                                : Icon(
                                    Icons.person_rounded,
                                    size: 19,
                                    color: profileSelected
                                        ? ZenColors.focusAccent
                                        : ZenColors.ink,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating, navigation-only primary dock with a gliding selection pill.
///
/// The pill follows the selected destination with an ease-out settle inspired
/// by sliding tab indicators. It keeps its last slot while Profile is active
/// and fades out instead of snapping, then glides back on return.
class ZenDock extends StatefulWidget {
  /// Creates the primary navigation dock.
  const ZenDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(destinations.length > 0);

  /// Destinations in visual order.
  final List<ZenDockDestination> destinations;

  /// Selected destination index, or -1 when no dock destination is selected.
  final int selectedIndex;

  /// Called with the tapped destination index.
  final ValueChanged<int> onSelected;

  @override
  State<ZenDock> createState() => _ZenDockState();
}

class _ZenDockState extends State<ZenDock> {
  int _lastSelectedIndex = 0;

  bool _valid(int index) => index >= 0 && index < widget.destinations.length;

  @override
  void initState() {
    super.initState();
    if (_valid(widget.selectedIndex)) {
      _lastSelectedIndex = widget.selectedIndex;
    }
  }

  @override
  void didUpdateWidget(covariant ZenDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_valid(widget.selectedIndex)) {
      _lastSelectedIndex = widget.selectedIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final motion = reduceMotion ? Duration.zero : _dockMotion;
    final destinations = widget.destinations;
    final activeIndex = widget.selectedIndex;
    final hasSelection = _valid(activeIndex);
    final indicatorIndex = hasSelection
        ? activeIndex
        : _lastSelectedIndex.clamp(0, destinations.length - 1);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Main navigation',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ZenColors.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: ZenColors.line.withValues(alpha: 0.9)),
          boxShadow: const [
            BoxShadow(
              color: ZenColors.shadow,
              blurRadius: 26,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Material(
              type: MaterialType.transparency,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final slot = constraints.maxWidth / destinations.length;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: motion,
                        curve: Curves.easeOutCubic,
                        left: indicatorIndex * slot + 2,
                        width: slot - 4,
                        top: 0,
                        bottom: 0,
                        child: AnimatedOpacity(
                          key: const Key('zen-dock-indicator'),
                          duration: motion,
                          opacity: hasSelection ? 1 : 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: ZenColors.brand.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(21),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            Expanded(
                              child: _ZenDockItem(
                                destination: destinations[i],
                                selected: i == activeIndex,
                                motion: motion,
                                onTap: () => widget.onSelected(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZenDockItem extends StatelessWidget {
  const _ZenDockItem({
    required this.destination,
    required this.selected,
    required this.motion,
    required this.onTap,
  });

  final ZenDockDestination destination;
  final bool selected;
  final Duration motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: selected ? ZenColors.brandDeep : ZenColors.muted,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.15,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: destination.label,
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey<String>('zen-dock-${destination.id}'),
          borderRadius: BorderRadius.circular(21),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 7, 2, 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  duration: motion,
                  curve: Curves.easeOutCubic,
                  scale: selected ? 1.06 : 1,
                  child: Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 22,
                    color: selected ? ZenColors.brandDeep : ZenColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(destination.label, style: labelStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular, tactile quick-log action shown beside the navigation dock.
///
/// It is an action, not a tab: it never receives selected state. The button
/// presses in/down with a small spring-like scale and opens the progressive
/// quick-log sheet.
class ZenQuickLogButton extends StatefulWidget {
  /// Creates the quick-log action.
  const ZenQuickLogButton({super.key, required this.onPressed});

  /// Opens the quick-log sheet.
  final VoidCallback onPressed;

  @override
  State<ZenQuickLogButton> createState() => _ZenQuickLogButtonState();
}

class _ZenQuickLogButtonState extends State<ZenQuickLogButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final motion = reduceMotion ? Duration.zero : _pressMotion;
    return Tooltip(
      message: 'Quick log',
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        label: 'Quick log',
        hint: 'Start a workout, log a meal, or add water',
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1,
            duration: motion,
            curve: Curves.easeOutCubic,
            child: Material(
              color: ZenColors.brandDeep,
              elevation: 5,
              shadowColor: ZenColors.brandDeep.withValues(alpha: 0.25),
              shape: const CircleBorder(
                side: BorderSide(color: ZenColors.gold, width: 1.4),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('zen-quick-log'),
                customBorder: const CircleBorder(),
                onTap: widget.onPressed,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                child: const SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(
                    Icons.add_rounded,
                    size: 27,
                    color: ZenColors.focusAccent,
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

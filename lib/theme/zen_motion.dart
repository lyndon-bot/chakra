import 'package:flutter/material.dart';

/// Quiet shared page transition used across Zen Monkey.
///
/// A short fade plus small horizontal slide keeps navigation lively without
/// drawing attention away from content. It uses Flutter's standard route
/// animation, so reduced-motion and test behavior remain predictable.
class ZenPageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the Zen page transition builder.
  const ZenPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.035, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Adds gentle fade/slide transitions for all routes in the app theme.
const PageTransitionsTheme zenPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: ZenPageTransitionsBuilder(),
    TargetPlatform.iOS: ZenPageTransitionsBuilder(),
    TargetPlatform.macOS: ZenPageTransitionsBuilder(),
    TargetPlatform.linux: ZenPageTransitionsBuilder(),
    TargetPlatform.windows: ZenPageTransitionsBuilder(),
  },
);

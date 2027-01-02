import 'dart:async';

import 'package:flutter/material.dart';

import '../features/animations/zen_tab_wipe.dart';

/// State-preserving, lazy-loading tab stack with a real crossfade.
///
/// A tab builder is called for the first time only when that tab is selected.
/// Once built, a tab stays mounted (offstage when inactive) so streams, scroll
/// positions, and in-progress local state survive tab changes. During a switch
/// the outgoing tab remains onstage and fades out while the incoming tab fades
/// and slides in; both are driven by one controller. Inactive tabs ignore
/// pointers and pause their tickers.
class ZenTabStack extends StatefulWidget {
  /// Creates a lazy tab stack.
  const ZenTabStack({
    super.key,
    required this.index,
    required this.builders,
    this.transitionDuration = const Duration(milliseconds: 300),
    this.showTabWipe = true,
  }) : assert(builders.length > 0);

  /// Currently selected tab index.
  final int index;

  /// Lazy builders for each tab, in display order.
  final List<WidgetBuilder> builders;

  /// Crossfade duration (zero under reduced motion).
  final Duration transitionDuration;

  /// Whether the T6 gold-mist wipe overlays a tab change.
  final bool showTabWipe;

  @override
  State<ZenTabStack> createState() => _ZenTabStackState();
}

class _ZenTabStackState extends State<ZenTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _fadeIn;
  late final Animation<double> _fadeOut;
  late final Animation<Offset> _slideIn;
  late final Animation<Offset> _slideOut;
  late final Set<int> _builtTabs;

  int? _previousIndex;
  Timer? _wipeTimer;
  bool _wipeVisible = false;
  int _wipeSerial = 0;
  bool _reduceMotion = false;

  static final Animation<double> _visible = AlwaysStoppedAnimation<double>(1);
  static final Animation<Offset> _rest = AlwaysStoppedAnimation<Offset>(
    Offset.zero,
  );

  @override
  void initState() {
    super.initState();
    _builtTabs = {widget.index};
    _controller = AnimationController(
      vsync: this,
      duration: widget.transitionDuration,
      value: 1,
    )..addStatusListener(_onStatus);
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _fadeOut = ReverseAnimation(_fadeIn);
    _slideIn = Tween<Offset>(
      begin: const Offset(0, 0.018),
      end: Offset.zero,
    ).animate(_fadeIn);
    _slideOut = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, -0.008),
    ).animate(_fadeIn);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    _controller.duration = _reduceMotion
        ? Duration.zero
        : widget.transitionDuration;
  }

  @override
  void didUpdateWidget(covariant ZenTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.transitionDuration != oldWidget.transitionDuration) {
      _controller.duration = _reduceMotion
          ? Duration.zero
          : widget.transitionDuration;
    }
    if (widget.index == oldWidget.index) return;
    _builtTabs.add(widget.index);
    _wipeTimer?.cancel();
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 1;
      _previousIndex = null;
      _wipeVisible = false;
      return;
    }
    _previousIndex = oldWidget.index;
    if (widget.showTabWipe) {
      _wipeSerial++;
      _wipeVisible = true;
      _wipeTimer = Timer(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        setState(() => _wipeVisible = false);
      });
    } else {
      _wipeVisible = false;
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _wipeTimer?.cancel();
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    _fadeIn.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _previousIndex == null) return;
    if (!mounted) return;
    setState(() => _previousIndex = null);
  }

  Widget _buildSlot(int index) {
    if (!_builtTabs.contains(index)) {
      // Keep one stable slot per tab so a tab built on first visit occupies its
      // own permanent position in the stack.
      return const Offstage(offstage: true, child: SizedBox.shrink());
    }
    final isActive = index == widget.index;
    final isPrevious = index == _previousIndex;
    final isOnstage = isActive || isPrevious;
    final page = KeyedSubtree(
      key: ValueKey<String>('zen-tab-$index'),
      child: widget.builders[index](context),
    );
    final Animation<double> opacity = isActive
        ? _fadeIn
        : isPrevious
        ? _fadeOut
        : _visible;
    final Animation<Offset> slide = isActive
        ? _slideIn
        : isPrevious
        ? _slideOut
        : _rest;
    return Offstage(
      offstage: !isOnstage,
      child: TickerMode(
        enabled: isActive,
        child: IgnorePointer(
          ignoring: !isActive,
          child: FadeTransition(
            opacity: opacity,
            child: SlideTransition(position: slide, child: page),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.builders.length;
    if (widget.index < 0 || widget.index >= count) {
      return const SizedBox.shrink();
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < count; i++) _buildSlot(i),
        if (_wipeVisible && widget.showTabWipe)
          Positioned.fill(
            child: ZenTabMistWipe(key: ValueKey<int>(_wipeSerial)),
          ),
      ],
    );
  }
}

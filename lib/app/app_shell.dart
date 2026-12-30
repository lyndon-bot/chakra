import 'dart:async';

import 'package:flutter/material.dart';

import '../data/repositories/local_day.dart';
import '../data/repositories/local_profile_reset.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/usage_event_repository.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/profile_settings_page.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';
import 'app_screens.dart';

/// Production app shell with five top-level destinations.
///
/// P2.0 establishes Home/Training/Nutrition/Wellbeing placeholders and the
/// working Profile/settings flow. Module features arrive in later tasks.
class AppShell extends StatefulWidget {
  /// Creates the shell for the current local [profile].
  const AppShell({
    super.key,
    required this.profile,
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
    required this.localDayService,
  });

  /// Current local profile (drives the Profile tab).
  final UserProfile profile;

  /// Local profile repository.
  final ProfileRepository profileRepository;

  /// Local usage-event repository.
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability.
  final LocalProfileReset profileReset;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  static const List<String> _screenIds = [
    AppScreens.home,
    AppScreens.training,
    AppScreens.nutrition,
    AppScreens.wellbeing,
    AppScreens.profile,
  ];
  static const List<String> _labels = [
    'Home',
    'Training',
    'Nutrition',
    'Wellbeing',
    'Profile',
  ];

  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recordScreen(_screenIds[_tabIndex]);
    _purgeExpired();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _purgeExpired();
    }
  }

  void _selectTab(int index) {
    if (index == _tabIndex) return;
    setState(() => _tabIndex = index);
    _recordScreen(_screenIds[index]);
  }

  Future<void> _recordScreen(String screenId) async {
    try {
      final now = widget.localDayService.nowUtc();
      await widget.usageEventRepository.recordScreenView(
        ScreenViewDraft(
          screenId: screenId,
          occurredAtUtc: now,
          localDate: widget.localDayService.localDateAt(now),
        ),
      );
    } catch (_) {
      // Local usage context is optional; it must never block navigation.
    }
  }

  Future<void> _purgeExpired() async {
    try {
      final now = widget.localDayService.nowUtc();
      await widget.usageEventRepository.purgeExpired(
        today: widget.localDayService.localDateAt(now),
      );
    } catch (_) {
      // Retention cleanup is best-effort and never blocks the app shell.
    }
  }

  void _openSettings() {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => ProfileSettingsPage(
            profile: widget.profile,
            profileRepository: widget.profileRepository,
            usageEventRepository: widget.usageEventRepository,
            profileReset: widget.profileReset,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _ModulePlaceholderPage(
        title: 'Home',
        icon: Icons.home_outlined,
        message:
            'A calm home for your daily practice. Overview cards and insights '
            'will appear here as modules arrive.',
      ),
      const _ModulePlaceholderPage(
        title: 'Training',
        icon: Icons.fitness_center_outlined,
        message:
            'Workout plans and session logging will appear here in a later '
            'update.',
      ),
      const _ModulePlaceholderPage(
        title: 'Nutrition',
        icon: Icons.restaurant_outlined,
        message:
            'Meal color logging and food-color reflection will appear here in '
            'a later update.',
      ),
      const _ModulePlaceholderPage(
        title: 'Wellbeing',
        icon: Icons.self_improvement_outlined,
        message:
            'Sleep, recovery, and hydration will appear here in a later update.',
      ),
      ProfilePage(profile: widget.profile, onEdit: _openSettings),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.spa_outlined, size: 20, color: ZenColors.brand),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _labels[_tabIndex],
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Training',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: 'Nutrition',
          ),
          NavigationDestination(
            icon: Icon(Icons.self_improvement_outlined),
            selectedIcon: Icon(Icons.self_improvement),
            label: 'Wellbeing',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _ModulePlaceholderPage extends StatelessWidget {
  const _ModulePlaceholderPage({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZenPageHeading(title: title),
          const SizedBox(height: 24),
          ZenCard(
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: ZenColors.surfaceWarm,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 28, color: ZenColors.brand),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Nothing logged here yet',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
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

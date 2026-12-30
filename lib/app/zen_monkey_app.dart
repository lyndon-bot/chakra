import 'dart:async';

import 'package:flutter/material.dart';

import '../data/repositories/local_day.dart';
import '../data/repositories/local_profile_reset.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/usage_event_repository.dart';
import '../features/onboarding/onboarding_page.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';
import 'app_shell.dart';

/// Production Zen Monkey app.
///
/// Opens directly into the local profile gate: onboarding when no profile row
/// exists, the app shell once a profile is saved. There is no review gate and
/// no network path.
class ZenMonkeyApp extends StatelessWidget {
  /// Creates the production app with injected local repositories.
  const ZenMonkeyApp({
    super.key,
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
    required this.localDayService,
    this.onTimeZoneChanged,
  });

  /// Local profile repository (source of truth for onboarding vs shell).
  final ProfileRepository profileRepository;

  /// Local usage-event repository.
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability used by settings.
  final LocalProfileReset profileReset;

  /// Shared local-day service used by the shell.
  final LocalDayService localDayService;

  /// Keeps a mutable local-day service in sync with the saved timezone.
  final ValueChanged<String>? onTimeZoneChanged;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zen Monkey',
      debugShowCheckedModeBanner: false,
      theme: _buildProductionTheme(),
      home: _ProfileGate(
        profileRepository: profileRepository,
        usageEventRepository: usageEventRepository,
        profileReset: profileReset,
        localDayService: localDayService,
        onTimeZoneChanged: onTimeZoneChanged,
      ),
    );
  }
}

ThemeData _buildProductionTheme() {
  final base = buildZenTheme();
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: ZenColors.line),
  );
  return base.copyWith(
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ZenColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: outline,
      enabledBorder: outline,
      disabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.brand, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: ZenColors.error, width: 2),
      ),
      labelStyle: const TextStyle(color: ZenColors.muted),
      helperStyle: const TextStyle(color: ZenColors.muted),
      errorStyle: const TextStyle(color: ZenColors.error),
    ),
    dividerTheme: const DividerThemeData(color: ZenColors.line),
  );
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
    required this.localDayService,
    required this.onTimeZoneChanged,
  });

  final ProfileRepository profileRepository;
  final UsageEventRepository usageEventRepository;
  final LocalProfileReset profileReset;
  final LocalDayService localDayService;
  final ValueChanged<String>? onTimeZoneChanged;

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  StreamSubscription<UserProfile?>? _subscription;
  UserProfile? _profile;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _subscribe() {
    unawaited(_subscription?.cancel());
    _subscription = widget.profileRepository.watchProfile().listen(
      (profile) {
        if (!mounted) return;
        if (profile != null) {
          widget.onTimeZoneChanged?.call(profile.timeZone);
        }
        setState(() {
          _profile = profile;
          _error = null;
          _loading = false;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() {
          _error = error;
          _loading = false;
        });
      },
    );
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _subscribe();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Center(
          child: Semantics(
            label: 'Loading local profile',
            child: const CircularProgressIndicator(color: ZenColors.brand),
          ),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                ZenCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.storage_outlined,
                        size: 32,
                        color: ZenColors.brand,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Local data is unavailable',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Zen Monkey could not open its local database on this '
                        'device. Nothing was sent anywhere.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: ZenColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('profile-retry'),
                        onPressed: _retry,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return OnboardingPage(
        profileRepository: widget.profileRepository,
        usageEventRepository: widget.usageEventRepository,
      );
    }
    return AppShell(
      profile: profile,
      profileRepository: widget.profileRepository,
      usageEventRepository: widget.usageEventRepository,
      profileReset: widget.profileReset,
      localDayService: widget.localDayService,
    );
  }
}

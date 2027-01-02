import 'package:flutter/material.dart';

import '../data/repositories/economy_repository.dart';
import '../data/repositories/hydration_repository.dart';
import '../data/repositories/local_day.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/sleep_repository.dart';
import '../data/repositories/workout_session_repository.dart';
import '../domain/economy/zen_economy_service.dart';
import '../features/activity/local_log_timeline.dart';
import '../features/activity/local_logs.dart';
import '../features/activity/recent_logs_page.dart';
import '../features/animations/zen_card_shimmer.dart';
import '../features/economy/economy_scoreboard_page.dart';
import '../features/economy/economy_timeline.dart';
import '../theme/zen_buttons.dart';
import '../theme/zen_segmented_tabs.dart';
import '../theme/zen_tokens.dart';
import '../theme/zen_widgets.dart';

/// Recent ledger and local-log previews, shown as a small tabbed timeline.
///
/// Only the selected tab loads: Ledger subscribes immediately; Logs starts its
/// four-repository read the first time the Logs segment is chosen. Ledger stays
/// live through a stream; Logs refreshes when [refreshToken] changes after an
/// analytics source invalidation.
class HomeRecentHub extends StatefulWidget {
  /// Creates the Home recent hub.
  const HomeRecentHub({
    super.key,
    required this.economyRepository,
    required this.economyService,
    required this.localDayService,
    this.workoutSessionRepository,
    this.mealRepository,
    this.sleepRepository,
    this.hydrationRepository,
    this.refreshToken = 0,
  });

  /// Local ledger repository.
  final EconomyRepository economyRepository;

  /// Local economy service used by the full ledger page.
  final ZenEconomyService economyService;

  /// Shared local-day service.
  final LocalDayService localDayService;

  /// Optional workout sessions.
  final WorkoutSessionRepository? workoutSessionRepository;

  /// Optional meals.
  final MealRepository? mealRepository;

  /// Optional sleep nights.
  final SleepRepository? sleepRepository;

  /// Optional hydration logs.
  final HydrationRepository? hydrationRepository;

  /// Increment to reload after a local source invalidation.
  final int refreshToken;

  @override
  State<HomeRecentHub> createState() => _HomeRecentHubState();
}

class _HomeRecentHubState extends State<HomeRecentHub> {
  int _tab = 0;
  Stream<List<ZenLedgerEntry>>? _ledgerStream;
  Future<LocalLogsSnapshot>? _logsFuture;

  @override
  void initState() {
    super.initState();
    _ledgerStream = _loadLedger();
  }

  @override
  void didUpdateWidget(covariant HomeRecentHub oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken == oldWidget.refreshToken) return;
    if (_tab == 1) {
      _logsFuture = _loadLogs();
    }
  }

  Stream<List<ZenLedgerEntry>> _loadLedger() {
    return widget.economyRepository.watchEntries(limit: 5);
  }

  Future<LocalLogsSnapshot> _loadLogs() {
    return LocalLogsService(
      localDayService: widget.localDayService,
      workoutSessionRepository: widget.workoutSessionRepository,
      mealRepository: widget.mealRepository,
      sleepRepository: widget.sleepRepository,
      hydrationRepository: widget.hydrationRepository,
    ).load(limit: 5);
  }

  void _selectTab(int tab) {
    if (tab == _tab) return;
    setState(() {
      _tab = tab;
      if (tab == 1) _logsFuture ??= _loadLogs();
    });
  }

  void _retry() {
    setState(() {
      if (_tab == 0) {
        _ledgerStream = _loadLedger();
      } else {
        _logsFuture = _loadLogs();
      }
    });
  }

  void _openLedger() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EconomyScoreboardPage(
          economyRepository: widget.economyRepository,
          economyService: widget.economyService,
          localDayService: widget.localDayService,
        ),
      ),
    );
  }

  void _openLogs() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RecentLogsPage(
          localDayService: widget.localDayService,
          workoutSessionRepository: widget.workoutSessionRepository,
          mealRepository: widget.mealRepository,
          sleepRepository: widget.sleepRepository,
          hydrationRepository: widget.hydrationRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final motion = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return Column(
      key: const Key('home-recent-hub'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: ZenColors.surfaceWarm,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.timeline_rounded,
                size: 19,
                color: ZenColors.brand,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: ZenColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Your last 5 local updates',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: ZenColors.brand.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: ZenColors.brand.withValues(alpha: 0.22),
                ),
              ),
              child: Text(
                'LAST 5',
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.brandDeep,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ZenSegmentedTabs<int>(
          options: const [
            ZenSegmentOption(
              value: 0,
              icon: Icons.receipt_long_outlined,
              label: 'Ledger',
            ),
            ZenSegmentOption(
              value: 1,
              icon: Icons.timeline_rounded,
              label: 'Logs',
            ),
          ],
          selected: _tab,
          onChanged: _selectTab,
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: motion,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey<int>(_tab),
            child: _tab == 0 ? _buildLedger() : _buildLogs(),
          ),
        ),
      ],
    );
  }

  Widget _buildLedger() {
    return KeyedSubtree(
      key: const Key('home-economy-section'),
      child: StreamBuilder<List<ZenLedgerEntry>>(
        stream: _ledgerStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _HubError(
              message: 'Could not load the recent ledger.',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData) {
            return const ZenCardShimmer(label: 'Loading recent ledger');
          }
          final entries = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (entries.isEmpty)
                const ZenCard(
                  key: Key('economy-ledger-empty'),
                  child: Text('No ledger entries yet'),
                )
              else
                ZenCard(
                  padding: const EdgeInsets.fromLTRB(14, 18, 16, 0),
                  child: ZenLedgerTimeline(entries: entries),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entries.isEmpty
                          ? 'Add activity to start earning'
                          : 'Latest 5 transactions',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ZenTextButton.icon(
                    key: const Key('home-open-ledger'),
                    onPressed: _openLedger,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('Open ledger'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLogs() {
    return KeyedSubtree(
      key: const Key('home-logs-section'),
      child: FutureBuilder<LocalLogsSnapshot>(
        future: _logsFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _HubError(
              message: 'Could not load your recent logs.',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData) {
            return const ZenCardShimmer(label: 'Loading recent logs');
          }
          final data = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (data.isEmpty)
                const ZenCard(
                  key: Key('recent-logs-empty'),
                  child: Text('No local logs yet'),
                )
              else
                ZenCard(
                  padding: const EdgeInsets.fromLTRB(14, 18, 16, 0),
                  child: LocalLogTimeline(entries: data.entries),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      data.isEmpty
                          ? 'Log water, meals, sleep, or a workout'
                          : data.totalCount > 5
                          ? 'Showing 5 of ${data.totalCount} local logs'
                          : 'Latest local logs',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ZenTextButton.icon(
                    key: const Key('home-open-logs'),
                    onPressed: _openLogs,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('View all logs'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HubError extends StatelessWidget {
  const _HubError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          ZenTextButton(
            key: const Key('home-recent-retry'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

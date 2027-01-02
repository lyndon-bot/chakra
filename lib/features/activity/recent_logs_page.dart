import 'package:flutter/material.dart';

import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../animations/zen_card_shimmer.dart';
import '../../theme/zen_buttons.dart';
import 'local_log_timeline.dart';
import 'local_logs.dart';

/// Full local activity log view reached from Home's "View all logs" action.
class RecentLogsPage extends StatefulWidget {
  /// Creates the full recent-logs page.
  const RecentLogsPage({
    super.key,
    required this.localDayService,
    this.workoutSessionRepository,
    this.mealRepository,
    this.sleepRepository,
    this.hydrationRepository,
  });

  /// Shared local-day source.
  final LocalDayService localDayService;

  /// Optional local workout repository.
  final WorkoutSessionRepository? workoutSessionRepository;

  /// Optional local meal repository.
  final MealRepository? mealRepository;

  /// Optional local sleep repository.
  final SleepRepository? sleepRepository;

  /// Optional local hydration repository.
  final HydrationRepository? hydrationRepository;

  @override
  State<RecentLogsPage> createState() => _RecentLogsPageState();
}

class _RecentLogsPageState extends State<RecentLogsPage> {
  late Future<LocalLogsSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<LocalLogsSnapshot> _load() {
    return LocalLogsService(
      localDayService: widget.localDayService,
      workoutSessionRepository: widget.workoutSessionRepository,
      mealRepository: widget.mealRepository,
      sleepRepository: widget.sleepRepository,
      hydrationRepository: widget.hydrationRepository,
    ).load(days: 30);
  }

  void _retry() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: ZenColors.paper,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.timeline_rounded, size: 20, color: ZenColors.brand),
            SizedBox(width: 8),
            Text('Recent logs', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<LocalLogsSnapshot>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ZenCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: ZenColors.muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Could not load your logs right now.',
                          textAlign: TextAlign.center,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ZenOutlinedButton.icon(
                          key: const Key('recent-logs-retry'),
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: ZenCardShimmer(label: 'Loading recent logs'),
                ),
              );
            }
            final data = snapshot.data!;
            if (data.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ZenCard(
                    key: const Key('recent-logs-empty'),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timeline_rounded,
                          size: 28,
                          color: ZenColors.brand,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No local logs yet',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Workouts, meals, sleep, and water will appear here '
                          'as you log them. Nothing leaves this device.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: ZenColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Last 30 days · ${data.totalCount} ${data.totalCount == 1 ? 'log' : 'logs'}',
                    style: textTheme.labelMedium?.copyWith(
                      color: ZenColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ZenCard(
                    padding: const EdgeInsets.fromLTRB(14, 18, 16, 2),
                    child: LocalLogTimeline(entries: data.entries),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

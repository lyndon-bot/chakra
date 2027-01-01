import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../domain/hydration/hydration_service.dart';
import '../../domain/recovery/recovery_score.dart';
import '../../domain/recovery/sleep_recovery_service.dart';
import '../../domain/sleep_water/local_time.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'sleep_night_editor_page.dart';
import 'sleep_water_format.dart';
import 'sleep_water_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Standalone integration entrypoint for the P2.3 sleep/water module.
///
/// Wraps [SleepWaterModuleView] in a Scaffold for navigation/testing. The
/// P2.0 shell can embed [SleepWaterModuleView] directly in the Wellbeing tab
/// to avoid a nested app bar. No routing, economy, goals, analytics, network,
/// or seeding logic is implemented here.
class SleepWaterModulePage extends StatelessWidget {
  const SleepWaterModulePage({
    super.key,
    required this.sleepRepository,
    required this.hydrationRepository,
    required this.profileRepository,
    required this.localDayService,
  });

  final SleepRepository sleepRepository;
  final HydrationRepository hydrationRepository;
  final ProfileRepository profileRepository;
  final LocalDayService localDayService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.spa_outlined, size: 20, color: ZenColors.brand),
            SizedBox(width: 8),
            Text(
              'Sleep & water',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SleepWaterModuleView(
          sleepRepository: sleepRepository,
          hydrationRepository: hydrationRepository,
          profileRepository: profileRepository,
          localDayService: localDayService,
        ),
      ),
    );
  }
}

/// Embeddable sleep/recovery and hydration feature view.
///
/// Watches the local profile, the rolling-7 sleep nights ending today, and
/// today's hydration rows. All scores/progress come from the domain services;
/// this widget renders state and forwards user actions.
class SleepWaterModuleView extends StatefulWidget {
  const SleepWaterModuleView({
    super.key,
    required this.sleepRepository,
    required this.hydrationRepository,
    required this.profileRepository,
    required this.localDayService,
  });

  final SleepRepository sleepRepository;
  final HydrationRepository hydrationRepository;
  final ProfileRepository profileRepository;
  final LocalDayService localDayService;

  @override
  State<SleepWaterModuleView> createState() => _SleepWaterModuleViewState();
}

class _SleepWaterModuleViewState extends State<SleepWaterModuleView> {
  late final SleepRecoveryService _recoveryService;
  late final HydrationService _hydrationService;
  late final LocalDate _today;
  late final LocalDateRange _nightRange;

  StreamSubscription<UserProfile?>? _profileSubscription;
  StreamSubscription<List<SleepLog>>? _sleepSubscription;
  StreamSubscription<HydrationDay>? _waterSubscription;

  UserProfile? _profile;
  bool _profileLoaded = false;
  List<SleepLog> _sleepLogs = const [];
  bool _sleepLoaded = false;
  HydrationDay? _waterDay;
  bool _waterLoaded = false;
  Object? _error;
  bool _addingWater = false;
  String? _waterError;
  bool _reconciling = false;
  bool _reconcilePending = false;

  @override
  void initState() {
    super.initState();
    _recoveryService = SleepRecoveryService(
      sleepRepository: widget.sleepRepository,
      profileRepository: widget.profileRepository,
      localDayService: widget.localDayService,
    );
    _hydrationService = HydrationService(
      hydrationRepository: widget.hydrationRepository,
      localDayService: widget.localDayService,
    );
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _nightRange = LocalDateRange(
      start: localDateAddDays(_today, -6),
      end: _today,
    );
    _subscribe();
  }

  @override
  void dispose() {
    unawaited(_profileSubscription?.cancel());
    unawaited(_sleepSubscription?.cancel());
    unawaited(_waterSubscription?.cancel());
    super.dispose();
  }

  void _subscribe() {
    _profileSubscription = widget.profileRepository.watchProfile().listen(
      _onProfile,
      onError: _onError,
    );
    _sleepSubscription = widget.sleepRepository
        .watchSleepLogs(nightRange: _nightRange)
        .listen(_onSleep, onError: _onError);
    _waterSubscription = widget.hydrationRepository
        .watchDay(_today)
        .listen(_onWater, onError: _onError);
  }

  Future<void> _cancelSubscriptions() async {
    await _profileSubscription?.cancel();
    await _sleepSubscription?.cancel();
    await _waterSubscription?.cancel();
    _profileSubscription = null;
    _sleepSubscription = null;
    _waterSubscription = null;
  }

  void _onProfile(UserProfile? profile) {
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _profileLoaded = true;
      _error = null;
    });
    unawaited(_reconcileScores());
  }

  void _onSleep(List<SleepLog> logs) {
    if (!mounted) return;
    setState(() {
      _sleepLogs = logs;
      _sleepLoaded = true;
      _error = null;
    });
  }

  void _onWater(HydrationDay day) {
    if (!mounted) return;
    setState(() {
      _waterDay = day;
      _waterLoaded = true;
      _error = null;
    });
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (!mounted) return;
    setState(() {
      _error = error;
    });
  }

  Future<void> _retry() async {
    await _cancelSubscriptions();
    if (!mounted) return;
    setState(() {
      _error = null;
      _profileLoaded = false;
      _sleepLoaded = false;
      _waterLoaded = false;
    });
    _subscribe();
  }

  /// Re-evaluates cached recovery scores for the visible rolling-7 window
  /// after profile/target changes. The domain service owns the formula; this
  /// is a best-effort cache reconciliation and never blocks the UI.
  Future<void> _reconcileScores() async {
    if (_reconciling) {
      _reconcilePending = true;
      return;
    }
    _reconciling = true;
    try {
      await _recoveryService.reconcileScores(
        nightRange: _nightRange,
        profile: _profile,
      );
    } catch (_) {
      // Source rows remain authoritative; the cache is retried on a later
      // profile change or module open.
    }
    _reconciling = false;
    if (!mounted) return;
    if (_reconcilePending) {
      _reconcilePending = false;
      unawaited(_reconcileScores());
    }
  }

  Future<void> _addCup() async {
    if (_addingWater) return;
    final activity = ZenActivityScope.maybeRead(context);
    setState(() {
      _addingWater = true;
      _waterError = null;
    });
    try {
      final economy = activity?.economy;
      if (economy == null) {
        await _hydrationService.logOneCup();
        if (mounted) activity?.feedback.confirmLogged();
      } else {
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.hydrationTarget,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            await _hydrationService.logOneCup();
            try {
              final day = await widget.hydrationRepository
                  .watchDay(_today)
                  .first;
              await economy.processHydrationDay(day, profile: _profile);
            } catch (_) {
              // The cup was saved; reward processing is best-effort.
            }
          },
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _waterError = 'Could not save that cup. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _addingWater = false);
      }
    }
  }

  Future<void> _openSleepEditor([SleepLog? log]) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => SleepNightEditorPage(
          recoveryService: _recoveryService,
          localDayService: widget.localDayService,
          profile: _profile,
          today: _today,
          initialLog: log,
          sleepRepository: widget.sleepRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final loaded = _profileLoaded && _sleepLoaded && _waterLoaded;
    return SingleChildScrollView(
      key: const Key('sleep-water-module'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SleepWaterPageHeading(
            title: 'Sleep & water',
            subtitle:
                'Log sleep nights, see recovery context, and add a cup with '
                'one tap. Everything stays on this device.',
          ),
          const SizedBox(height: 20),
          if (_error != null)
            _buildErrorCard(textTheme)
          else if (!loaded)
            _buildLoadingCard(textTheme)
          else ...[
            _buildSleepSection(textTheme),
            const SizedBox(height: 28),
            _buildHydrationSection(textTheme),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard(TextTheme textTheme) {
    return SleepWaterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.storage_outlined, size: 32, color: ZenColors.brand),
          const SizedBox(height: 12),
          Text(
            'Local sleep and water data is unavailable',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Zen Monkey could not read its local sleep or water rows on this '
            'device. Nothing was sent anywhere.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ZenFilledButton(
            key: const Key('sleep-water-retry'),
            onPressed: () => unawaited(_retry()),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard(TextTheme textTheme) {
    return SleepWaterCard(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          children: [
            Semantics(
              label: 'Loading sleep and water data',
              child: const CircularProgressIndicator(color: ZenColors.brand),
            ),
            const SizedBox(height: 12),
            Text(
              'Loading sleep and water data…',
              style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSleepSection(TextTheme textTheme) {
    final target = _recoveryService.targetFor(_profile);
    final orderedLogs = _sleepLogs.reversed.toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SleepWaterSectionTitle('Sleep & recovery'),
        const SizedBox(height: 8),
        SleepWaterCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SleepWaterDetailRow(
                label: 'Personal sleep target',
                value: formatSleepTarget(target),
              ),
              if (target == null) ...[
                const SizedBox(height: 4),
                Text(
                  'Add both sleep target bounds in Profile to enable recovery '
                  'scores. A night without a valid target stays unknown.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        ZenFilledButton.icon(
          key: const Key('sleep-add-button'),
          onPressed: _openSleepEditor,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(Icons.add),
          label: const Text('Log a night'),
        ),
        const SizedBox(height: 12),
        if (orderedLogs.isEmpty)
          const SleepWaterInfoCard(
            icon: Icons.bedtime_outlined,
            title: 'No sleep logged yet',
            message:
                'Log a night to see its recovery context. If a rating or '
                'target is missing, the recovery score stays unknown rather '
                'than zero.',
          )
        else
          for (final log in orderedLogs) ...[
            _buildSleepLogCard(log, textTheme),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildSleepLogCard(SleepLog log, TextTheme textTheme) {
    final evaluation = _recoveryService.evaluateLog(log, _profile);
    final durationMinutes =
        log.durationMin ??
        deriveSleepDurationMinutes(log.sleepStartUtc, log.sleepEndUtc);
    final wallClock = LocalWallClock(_profile?.timeZone ?? 'local');
    final startTime = wallClock.clockTimeAt(log.sleepStartUtc);
    final wakeTime = wallClock.clockTimeAt(log.sleepEndUtc);
    return SleepWaterCard(
      key: Key('sleep-log-${log.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Night ending ${log.localNightDate.iso8601}',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatClockTime(startTime)} – '
                      '${formatClockTime(wakeTime)} · ${wallClock.label}',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              ZenTextButton.icon(
                key: Key('sleep-edit-${log.id}'),
                onPressed: () => _openSleepEditor(log),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
            ],
          ),
          const Divider(height: 20, color: ZenColors.line),
          SleepWaterDetailRow(
            label: 'Duration',
            value: durationMinutes == null
                ? 'Not available'
                : formatSleepDurationMinutes(durationMinutes),
          ),
          SleepWaterDetailRow(
            label: 'Sleep quality',
            value: formatRating(log.qualityScore),
          ),
          SleepWaterDetailRow(
            label: 'Recovery feeling',
            value: formatRating(log.recoveryFeeling),
          ),
          const SizedBox(height: 8),
          if (evaluation.isKnown)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.spa_outlined,
                    size: 18,
                    color: ZenColors.brand,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recovery score: '
                    '${formatRecoveryScore(evaluation.score!)} / 100',
                    key: Key('sleep-recovery-score-${log.id}'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          else ...[
            Text(
              'Recovery score not available',
              key: Key('sleep-recovery-unknown-${log.id}'),
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              recoveryUnknownCopy(evaluation.unknownReason!),
              key: Key('sleep-recovery-reason-${log.id}'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
          ],
          if (log.origin == RecordOrigin.imported) ...[
            const SizedBox(height: 6),
            Text(
              'Imported night',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.info,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (log.notes != null && log.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Notes: ${log.notes!.trim()}',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHydrationSection(TextTheme textTheme) {
    final day =
        _waterDay ??
        HydrationDay(localDate: _today, totalCups: 0, logs: const []);
    final progress = _hydrationService.progressFor(day, _profile);
    final wallClock = LocalWallClock(_profile?.timeZone ?? 'local');
    final manualLogs = [
      for (final log in day.logs)
        if (log.origin == RecordOrigin.manual) log,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SleepWaterSectionTitle('Hydration'),
        const SizedBox(height: 8),
        SleepWaterCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Today · ${progress.localDate.iso8601}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (progress.hasTarget) ...[
                Text(
                  '${progress.manualCups} of ${progress.targetCups} cups',
                  key: const Key('water-progress-text'),
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  label: 'Daily water progress',
                  value:
                      '${progress.manualCups} of ${progress.targetCups} cups',
                  child: ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        key: const Key('water-progress'),
                        value: progress.progressRatio,
                        minHeight: 10,
                        backgroundColor: ZenColors.surfaceWarm,
                        color: ZenColors.brand,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (progress.targetMet == true) ...[
                      const ExcludeSemantics(
                        child: Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: ZenColors.success,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        progress.targetMet == true
                            ? 'Daily target reached for today.'
                            : 'Daily target: '
                                  '${formatCups(progress.targetCups!)}',
                        key: const Key('water-target-status'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Text(
                  '${formatCups(progress.manualCups)} logged today',
                  key: const Key('water-progress-text'),
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'No daily water target set. You can add one in Profile.',
                  key: const Key('water-target-status'),
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (progress.importedCups > 0) ...[
                const SizedBox(height: 6),
                Text(
                  '${formatCups(progress.importedCups)} imported, kept '
                  'separate from daily progress.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (progress.cupMl != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Cup size: ${progress.cupMl} ml',
                  key: const Key('water-cup-size'),
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              if (progress.manualCups == 0) ...[
                const SizedBox(height: 6),
                Text(
                  'No cups logged yet today.',
                  key: const Key('water-empty-state'),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (manualLogs.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  "Today's log",
                  style: textTheme.labelLarge?.copyWith(
                    color: ZenColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                for (final log in manualLogs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '${formatCups(log.cups)} · '
                      '${formatClockTime(wallClock.clockTimeAt(log.occurredAtUtc))}',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              ZenFilledButton.icon(
                key: const Key('water-add-cup'),
                onPressed: _addingWater ? null : _addCup,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.local_drink_outlined),
                label: Text(_addingWater ? 'Adding…' : 'Add 1 cup'),
              ),
              const SizedBox(height: 6),
              Text(
                'One tap logs one cup for today in your local time zone.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              if (_waterError != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _waterError!,
                    key: const Key('water-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

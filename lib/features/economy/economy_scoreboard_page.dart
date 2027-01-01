import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../domain/economy/zen_coin_rules.dart';
import '../../domain/economy/zen_economy_service.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_animation_package.dart';
import '../animations/zen_frame_animation.dart';
import '../../theme/zen_widgets.dart';
import 'economy_format.dart';
import '../../theme/zen_buttons.dart';

/// Standalone integration entrypoint for the P2.5 economy/scoreboard module.
///
/// Wraps [EconomyModuleView] in a Scaffold for navigation/testing. The P2.0
/// shell can embed [EconomyModuleView] directly in a tab or card. This module
/// reads and writes only the local append-only ledger through the approved
/// domain/repository; it performs no network calls and imports no review code.
class EconomyScoreboardPage extends StatelessWidget {
  /// Creates the standalone economy scoreboard page.
  const EconomyScoreboardPage({
    super.key,
    required this.economyRepository,
    required this.economyService,
    required this.localDayService,
  });

  /// Local ledger repository (read streams and scoreboard).
  final EconomyRepository economyRepository;

  /// D-07 economy service (trigger reconcile and spending controls).
  final ZenEconomyService economyService;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.monetization_on_outlined,
              size: 20,
              color: ZenColors.gold,
            ),
            SizedBox(width: 8),
            Text('Zen coins', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: SafeArea(
        child: EconomyModuleView(
          economyRepository: economyRepository,
          economyService: economyService,
          localDayService: localDayService,
        ),
      ),
    );
  }
}

/// Embeddable Zen Coin balance, streak, ledger history, and spending view.
///
/// All amounts, streak/scoreboard state, and target decisions come from the
/// approved D-07 domain and repository read models. The view never fabricates
/// rewards or computes formulas in widgets.
class EconomyModuleView extends StatefulWidget {
  /// Creates the embeddable economy view.
  const EconomyModuleView({
    super.key,
    required this.economyRepository,
    required this.economyService,
    required this.localDayService,
    this.embedded = false,
  });

  /// Local ledger repository.
  final EconomyRepository economyRepository;

  /// D-07 economy service.
  final ZenEconomyService economyService;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// When true the view renders its content directly (no nested scroll view
  /// or page padding) so a host such as the Home dashboard can embed it inside
  /// its own scrollable layout.
  final bool embedded;

  @override
  State<EconomyModuleView> createState() => _EconomyModuleViewState();
}

class _EconomyModuleViewState extends State<EconomyModuleView> {
  late final LocalDate _today;
  StreamSubscription<List<ZenLedgerEntry>>? _entriesSubscription;

  List<ZenLedgerEntry> _entries = const [];
  ZenScoreboard? _scoreboard;
  ZenRetroactiveAllowance? _allowance;
  bool _entriesLoaded = false;
  Object? _error;
  int _derivedGeneration = 0;
  bool _purchasing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _subscribe();
    unawaited(_reconcileOnOpen());
  }

  @override
  void dispose() {
    _derivedGeneration++;
    unawaited(_cancelSubscriptions());
    super.dispose();
  }

  void _subscribe() {
    _entriesSubscription = widget.economyRepository
        .watchEntries(limit: 50)
        .listen((entries) {
          if (!mounted) return;
          setState(() {
            _entries = entries;
            _entriesLoaded = true;
            _error = null;
          });
          unawaited(_refreshDerived());
        }, onError: _onError);
  }

  Future<void> _cancelSubscriptions() async {
    await _entriesSubscription?.cancel();
    _entriesSubscription = null;
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (!mounted) return;
    setState(() {
      _error = error;
    });
  }

  Future<void> _reconcileOnOpen() async {
    try {
      await widget.economyService.reconcileCurrentWeek();
    } catch (_) {
      // Source reconciliation is best-effort; the ledger remains readable and
      // the next open/observer refresh will retry.
    }
  }

  Future<void> _refreshDerived() async {
    final generation = ++_derivedGeneration;
    try {
      final scoreboard = await widget.economyRepository.readScoreboard(
        today: _today,
      );
      final allowance = await widget.economyService.readRetroactiveAllowance(
        today: _today,
      );
      if (!mounted || generation != _derivedGeneration) return;
      setState(() {
        _scoreboard = scoreboard;
        _allowance = allowance;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _derivedGeneration) return;
      setState(() {
        _error = error;
      });
    }
  }

  Future<void> _retry() async {
    _derivedGeneration++;
    await _cancelSubscriptions();
    if (!mounted) return;
    setState(() {
      _error = null;
      _entriesLoaded = false;
      _scoreboard = null;
      _allowance = null;
    });
    _subscribe();
  }

  Future<void> _purchaseRetroactiveLog() async {
    if (_purchasing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ZenColors.surface,
          title: const Text('Record retroactive log?'),
          content: Text(
            'This records a $zenRetroactiveLogCost coin fee in the append-only '
            'ledger. Up to $zenMaxRetroactiveLogsPerWeek retroactive logs are '
            'allowed each Monday–Sunday local week. Ledger entries cannot be '
            'edited or deleted.',
          ),
          actions: [
            ZenTextButton(
              key: const Key('economy-retroactive-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ZenFilledButton(
              key: const Key('economy-retroactive-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Record'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _purchasing = true;
      _statusMessage = null;
    });
    ZenSpendOutcome? outcome;
    try {
      outcome = await widget.economyService.purchaseRetroactiveLog(
        localDate: _today,
        occurredAtUtc: widget.localDayService.nowUtc(),
      );
    } catch (_) {
      outcome = null;
    }
    if (!mounted) return;
    final message = switch (outcome) {
      ZenSpendRecorded(:final result) =>
        result is ZenLedgerDuplicateSourceEvent
            ? 'Already recorded.'
            : 'Retroactive log recorded. $zenRetroactiveLogCost coins spent.',
      ZenSpendRejected(:final reason) => switch (reason) {
        ZenSpendRejectionReason.insufficientBalance =>
          'Not enough Zen Coins for that spend.',
        ZenSpendRejectionReason.retroactiveWeeklyLimit =>
          'Weekly limit reached. You can record at most '
              '$zenMaxRetroactiveLogsPerWeek retroactive logs per local week.',
        ZenSpendRejectionReason.invalidKind ||
        ZenSpendRejectionReason.invalidAmount ||
        ZenSpendRejectionReason.costOutOfRange ||
        ZenSpendRejectionReason.invalidSourceEventId =>
          'Could not record that spend.',
      },
      null => 'Could not record that spend. Please try again.',
    };
    setState(() {
      _purchasing = false;
      _statusMessage = message;
    });
    await _refreshDerived();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_error != null) {
      return _EconomyLoadError(onRetry: _retry);
    }
    final scoreboard = _scoreboard;
    final allowance = _allowance;
    if (!_entriesLoaded || scoreboard == null || allowance == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Semantics(
            label: 'Loading Zen Coins',
            child: const CircularProgressIndicator(),
          ),
        ),
      );
    }

    final limitReached = allowance.limitReached;
    final canAfford = scoreboard.balance >= allowance.cost;
    final canPurchase = !_purchasing && !limitReached && canAfford;
    final helperText = limitReached
        ? 'Weekly limit reached. You used ${allowance.usedThisWeek} of '
              '${allowance.maxPerWeek} retroactive logs this week.'
        : !canAfford
        ? 'You need ${allowance.cost} Zen Coins for this spend.'
        : 'This records the ${allowance.cost} coin fee in the append-only '
              'ledger. The backdated entry is still logged in its source '
              'module.';

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ZenPageHeading(
          title: 'Zen coins',
          subtitle:
              'Your local, append-only coin ledger. Rewards come only from '
              'new in-app events; imported or starter history never earns '
              'coins, streaks, or weekly bonuses.',
          trailing: ZenFrameAnimation(
            key: Key('economy-chakra-idle-glow'),
            package: zenChakraIdleGlowAnimation,
            size: 44,
          ),
        ),
        const SizedBox(height: 16),
        _BalanceCard(balance: scoreboard.balance, scoreboard: scoreboard),
        const SizedBox(height: 16),
        const ZenInfoCard(
          key: Key('economy-idempotency-note'),
          icon: Icons.lock_outline,
          title: 'Recorded once',
          message:
              'Each source event can earn one reward. Ledger entries are '
              'append-only and cannot be edited or deleted.',
        ),
        const SizedBox(height: 16),
        _RulesCard(),
        const SizedBox(height: 20),
        const ZenSectionTitle('Recent ledger'),
        const SizedBox(height: 12),
        if (_entries.isEmpty)
          const ZenCard(
            key: Key('economy-ledger-empty'),
            child: Text('No ledger entries yet'),
          )
        else
          for (final entry in _entries)
            Padding(
              key: ValueKey<int>(entry.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: _LedgerEntryCard(entry: entry),
            ),
        const SizedBox(height: 12),
        ZenCard(
          key: const Key('economy-spending-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Spending'),
              const SizedBox(height: 8),
              Text(
                'Week of '
                '${zenWeekRangeLabel(allowance.weekStart, allowance.weekEnd)}',
                key: const Key('economy-retroactive-week'),
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
              const SizedBox(height: 4),
              Text(
                'Used this week: ${allowance.usedThisWeek} of '
                '${allowance.maxPerWeek}',
                key: const Key('economy-retroactive-usage'),
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Retroactive log: ${allowance.cost} coins, up to '
                '${allowance.maxPerWeek} per local week (Monday–Sunday).',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenFilledButton.icon(
                key: const Key('economy-retroactive-button'),
                onPressed: canPurchase ? _purchaseRetroactiveLog : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.history),
                label: Text(
                  _purchasing
                      ? 'Recording…'
                      : 'Record retroactive log · -${allowance.cost}',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                helperText,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _statusMessage!,
                    key: const Key('economy-spending-status'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.brandDeep,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Philosophy Cards ($zenPhilosophyCardMinCost–'
                '$zenPhilosophyCardMaxCost coins) and monkey decorations are '
                'not available yet.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (widget.embedded) {
      return KeyedSubtree(key: const Key('economy-module'), child: content);
    }
    return SingleChildScrollView(
      key: const Key('economy-module'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: content,
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.scoreboard});

  final int balance;
  final ZenScoreboard scoreboard;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lastPractice = scoreboard.lastWorkoutLocalDate == null
        ? 'None yet'
        : zenLocalDateLabel(scoreboard.lastWorkoutLocalDate!);
    return ZenCard(
      key: const Key('economy-balance-card'),
      child: Semantics(
        container: true,
        label:
            'Zen Coin balance $balance. Lifetime earned '
            '${scoreboard.totalEarned}. Lifetime spent '
            '${scoreboard.totalSpent}. Day streak '
            '${scoreboard.currentWorkoutStreak}. Completed practice '
            '${scoreboard.completedPracticeCount}. Last practice '
            '$lastPractice.',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Balance',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ZenAnimatedNumber(
                    value: balance,
                    formatter: (value) => '${value.round()}',
                    textKey: const Key('economy-balance-value'),
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: ZenColors.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Zen Coins',
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              if (balance == 0) ...[
                const SizedBox(height: 8),
                Text(
                  'No Zen Coins yet',
                  key: const Key('economy-empty-state'),
                  style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 20,
                runSpacing: 12,
                children: [
                  _StatTile(
                    label: 'Lifetime earned',
                    value: '${scoreboard.totalEarned}',
                    valueKey: const Key('economy-earned-value'),
                    numericValue: scoreboard.totalEarned,
                    numberFormatter: (value) => '${value.round()}',
                  ),
                  _StatTile(
                    label: 'Lifetime spent',
                    value: '${scoreboard.totalSpent}',
                    valueKey: const Key('economy-spent-value'),
                    numericValue: scoreboard.totalSpent,
                    numberFormatter: (value) => '${value.round()}',
                  ),
                  _StatTile(
                    label: 'Day streak',
                    value: '${scoreboard.currentWorkoutStreak}',
                    valueKey: const Key('economy-streak-value'),
                    numericValue: scoreboard.currentWorkoutStreak,
                    numberFormatter: (value) => '${value.round()}',
                  ),
                  _StatTile(
                    label: 'Completed practice',
                    value: '${scoreboard.completedPracticeCount}',
                    valueKey: const Key('economy-practice-value'),
                    numericValue: scoreboard.completedPracticeCount,
                    numberFormatter: (value) => '${value.round()}',
                  ),
                  _StatTile(
                    label: 'Last practice',
                    value: lastPractice,
                    valueKey: const Key('economy-last-practice-value'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.valueKey,
    this.numericValue,
    this.numberFormatter,
  });

  final String label;
  final String value;
  final Key valueKey;
  final num? numericValue;
  final String Function(num value)? numberFormatter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: ZenColors.ink,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
        ),
        const SizedBox(height: 2),
        if (numericValue != null && numberFormatter != null)
          ZenAnimatedNumber(
            value: numericValue!,
            formatter: numberFormatter!,
            textKey: valueKey,
            style: style,
          )
        else
          Text(value, key: valueKey, style: style),
      ],
    );
  }
}

class _RulesCard extends StatelessWidget {
  const _RulesCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rules = [
      'Workout · Light +$zenWorkoutLightReward, Steady +$zenWorkoutSteadyReward, '
          'Hard +$zenWorkoutHardReward',
      'Meal with $zenMealMinimumColors+ colors +$zenMealReward',
      'Sleep target +$zenSleepTargetReward',
      'Hydration target +$zenHydrationTargetReward',
      '$zenWeeklyAttendanceMinimumDays+ workout days in a week '
          '+$zenWeeklyAttendanceReward',
      'All $zenCanonicalMuscleGroupCount muscle groups in a week '
          '+$zenBlindSpotWeekReward',
    ];
    return ZenCard(
      key: const Key('economy-rules-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ZenSectionTitle('How coins are earned'),
          const SizedBox(height: 8),
          for (final rule in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                rule,
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.ink,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LedgerEntryCard extends StatelessWidget {
  const _LedgerEntryCard({required this.entry});

  final ZenLedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final kindLabel = zenTransactionKindLabel(entry.kind);
    final detail = zenLedgerEntryDetail(entry);
    final date = zenLocalDateLabel(entry.localDate);
    final amountText = zenLedgerAmountText(entry.amount);
    final amountColor = entry.amount > 0 ? ZenColors.success : ZenColors.error;
    final semanticLabel =
        '$kindLabel${detail == null ? '' : ', $detail'}, $date, '
        '${zenLedgerAmountSemantics(entry.amount)}';
    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: ZenCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kindLabel,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        style: textTheme.bodySmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      date,
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                amountText,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EconomyLoadError extends StatelessWidget {
  const _EconomyLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: ZenCard(
        key: const Key('economy-load-error'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: const Text(
                'Could not load Zen Coins',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'The local ledger could not be read. Your data stays on this '
              'device; try again.',
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ZenOutlinedButton(
              key: const Key('economy-retry-button'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

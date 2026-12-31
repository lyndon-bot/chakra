import 'package:flutter/material.dart';

import '../../domain/avatar/avatar_types.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'avatar_stage_info.dart';
import 'avatar_taxonomy_labels.dart';
import 'monkey_avatar_view.dart';

/// Standalone review route for the P2.4 avatar module.
///
/// The production Home integration should embed [MonkeyAvatarModuleView]
/// directly inside the P2.0 Home tab rather than pushing this page. This page
/// exists for inspection and widget tests.
class MonkeyAvatarModulePage extends StatelessWidget {
  /// Creates the standalone avatar page.
  const MonkeyAvatarModulePage({
    super.key,
    required this.state,
    this.loading = false,
    this.error,
    this.onRefresh,
  });

  /// Derived avatar read model, or `null` before data/first computation.
  final AvatarDerivedState? state;

  /// Whether a refresh/recompute is currently running.
  final bool loading;

  /// Optional refresh error from the integration hook.
  final Object? error;

  /// Optional recompute callback (usually `AvatarDomainService.recompute`).
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZenColors.paper,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.self_improvement_outlined,
              size: 20,
              color: ZenColors.brand,
            ),
            SizedBox(width: 8),
            Text(
              'Monkey avatar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ZenPageHeading(
              title: 'Your monkey',
              subtitle:
                  'A calm companion that reflects your recent practice. '
                  'Missing logs stay visible as not enough data.',
            ),
            const SizedBox(height: 20),
            MonkeyAvatarModuleView(
              state: state,
              loading: loading,
              error: error,
              onRefresh: onRefresh,
            ),
          ],
        ),
      ),
    );
  }
}

/// Embeddable P2.4 avatar module for the P2.0 Home tab.
///
/// Pass the derived read model from [AvatarDomainService.watchState] /
/// `readState`. The view never computes D-06 scores or levels; it renders the
/// domain read model, approved stage SVGs, and canonical muscle-group labels.
class MonkeyAvatarModuleView extends StatelessWidget {
  /// Creates the embeddable avatar module view.
  const MonkeyAvatarModuleView({
    super.key,
    required this.state,
    this.loading = false,
    this.error,
    this.onRefresh,
    this.showMuscleCoverage = true,
  });

  /// Derived avatar read model, or `null` before first computation.
  final AvatarDerivedState? state;

  /// Whether a refresh/recompute is currently running.
  final bool loading;

  /// Optional refresh error from the integration hook.
  final Object? error;

  /// Optional recompute callback (usually `AvatarDomainService.recompute`).
  final Future<void> Function()? onRefresh;

  /// Whether to show the canonical 24-group coverage section.
  final bool showMuscleCoverage;

  @override
  Widget build(BuildContext context) {
    final avatarState = state;
    final stage = avatarStageInfoFor(avatarState?.displayStageNumber);
    final confirmed = avatarState?.hasConfirmedStage ?? false;
    final hasUnknownDetails = avatarState?.hasUnknownDetails ?? true;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: MonkeyAvatarView(state: state, size: 220)),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  stage.name,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                confirmed
                    ? hasUnknownDetails
                          ? 'Not enough data for some details'
                          : 'All four domains have enough data'
                    : 'Not enough data yet',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                confirmed
                    ? stage.tagline
                    : 'Log workouts, meals, sleep, and water to begin your '
                          'garden.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              if (avatarState != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Rolling 7 days ending ${avatarState.asOfLocalDate.iso8601}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  'The avatar could not refresh right now. Showing the last '
                  'local state.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.warning,
                  ),
                ),
              ],
              if (onRefresh != null) ...[
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton.icon(
                    key: const Key('avatar-refresh'),
                    onPressed: loading ? null : onRefresh,
                    icon: loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 18),
                    label: Text(loading ? 'Refreshing' : 'Refresh avatar'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'The avatar is a companion, not a diagnosis. Missing logs are '
                'shown as not enough data.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _DimensionsCard(state: state),
        const SizedBox(height: 20),
        _BalanceCard(state: state),
        if (showMuscleCoverage) ...[
          const SizedBox(height: 20),
          _MuscleCoverageCard(state: state),
        ],
      ],
    );
  }
}

class _DimensionsCard extends StatelessWidget {
  const _DimensionsCard({required this.state});

  final AvatarDerivedState? state;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Visual dimensions'),
          const SizedBox(height: 4),
          Text(
            'Each dimension is scored 0–100 from the last 7 days.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _ScoreRow(
            rowKey: const Key('avatar-dimension-muscle_definition'),
            label: 'Muscle Definition',
            score: state?.muscleDefinition,
            accent: ZenColors.muscle,
          ),
          const Divider(height: 24, color: ZenColors.line),
          _ScoreRow(
            rowKey: const Key('avatar-dimension-posture_lightness'),
            label: 'Posture Lightness',
            score: state?.postureLightness,
            accent: ZenColors.posture,
          ),
          const Divider(height: 24, color: ZenColors.line),
          _ScoreRow(
            rowKey: const Key('avatar-dimension-coat_luster'),
            label: 'Coat Luster',
            score: state?.coatLuster,
            accent: ZenColors.coat,
          ),
          const Divider(height: 24, color: ZenColors.line),
          _ScoreRow(
            rowKey: const Key('avatar-dimension-mental_vitality'),
            label: 'Mental Vitality',
            score: state?.mentalVitality,
            accent: ZenColors.vitality,
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.state});

  final AvatarDerivedState? state;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Balance'),
          const SizedBox(height: 4),
          Text(
            'Aura balances the four visual dimensions. Stability balances '
            'exercise, nutrition, sleep, and hydration and drives the stage.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _ScoreRow(
            rowKey: const Key('avatar-score-zen_aura'),
            label: 'Zen Aura',
            score: state?.zenAura,
            accent: ZenColors.aura,
          ),
          const Divider(height: 24, color: ZenColors.line),
          _ScoreRow(
            rowKey: const Key('avatar-score-zen_stability'),
            label: 'Zen Stability',
            score: state?.zenStability,
            accent: ZenColors.brand,
          ),
          const Divider(height: 24, color: ZenColors.line),
          _ScoreRow(
            rowKey: const Key('avatar-score-hydration'),
            label: 'Hydration',
            score: state?.hydration,
            accent: ZenColors.info,
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.rowKey,
    required this.label,
    required this.score,
    required this.accent,
  });

  final Key rowKey;
  final String label;
  final AvatarScore? score;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final value = score;
    final known = value?.isKnown ?? false;
    final scoreText = known
        ? '${value!.score!.toStringAsFixed(1)} · Level ${value.level} of 5'
        : 'Not enough data';
    final reasonText = known
        ? null
        : _unknownReasonText(
            value?.reason ?? AvatarUnknownReason.noAvatarState,
          );
    return Semantics(
      label: known
          ? '$label, $scoreText'
          : '$label, not enough data. ${reasonText ?? ''}',
      child: ExcludeSemantics(
        child: Row(
          key: rowKey,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 6,
              height: 40,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: ZenColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    scoreText,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: known ? ZenColors.ink : ZenColors.muted,
                      height: 1.3,
                    ),
                  ),
                  if (reasonText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      reasonText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MuscleCoverageCard extends StatelessWidget {
  const _MuscleCoverageCard({required this.state});

  final AvatarDerivedState? state;

  @override
  Widget build(BuildContext context) {
    final coverage = state?.muscleGroupCoverage ?? const <String, double>{};
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Muscle-group coverage'),
          const SizedBox(height: 4),
          Text(
            'Canonical 24 groups trained in the last 7 days.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (coverage.isEmpty)
            Text(
              'Not enough data yet. Coverage appears after completed strength '
              'sessions resolve to canonical muscle groups.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            )
          else ...[
            for (final area in avatarBodyAreaInfos) ...[
              _BodyAreaCoverage(
                area: area,
                groups: avatarMuscleGroupInfos
                    .where((group) => group.bodyAreaId == area.id)
                    .toList(),
                coverage: coverage,
              ),
              if (area != avatarBodyAreaInfos.last) const SizedBox(height: 16),
            ],
          ],
        ],
      ),
    );
  }
}

class _BodyAreaCoverage extends StatelessWidget {
  const _BodyAreaCoverage({
    required this.area,
    required this.groups,
    required this.coverage,
  });

  final AvatarBodyAreaInfo area;
  final List<AvatarMuscleGroupInfo> groups;
  final Map<String, double> coverage;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: Key('avatar-body-area-${area.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            area.label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.brandDeep,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final group in groups)
              _MuscleGroupChip(
                group: group,
                covered: (coverage[group.id] ?? 0) >= 0.5,
              ),
          ],
        ),
      ],
    );
  }
}

class _MuscleGroupChip extends StatelessWidget {
  const _MuscleGroupChip({required this.group, required this.covered});

  final AvatarMuscleGroupInfo group;
  final bool covered;

  @override
  Widget build(BuildContext context) {
    final foreground = covered ? ZenColors.ink : ZenColors.muted;
    return Semantics(
      label:
          '${group.label}, ${group.bodyAreaLabel}, '
          '${covered ? 'covered this week' : 'not covered this week'}',
      child: ExcludeSemantics(
        child: Container(
          key: Key('avatar-muscle-group-${group.id}'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: covered
                ? ZenColors.muscle.withValues(alpha: 0.18)
                : ZenColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: covered ? ZenColors.muscle : ZenColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                covered ? Icons.check_circle_outline : Icons.circle_outlined,
                size: 14,
                color: covered ? ZenColors.muscle : ZenColors.muted,
              ),
              const SizedBox(width: 4),
              Text(
                group.label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: foreground,
                  fontWeight: covered ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _unknownReasonText(AvatarUnknownReason reason) => switch (reason) {
  AvatarUnknownReason.noTarget => 'No target set.',
  AvatarUnknownReason.insufficientCoverage =>
    'Not enough data in the last 7 days.',
  AvatarUnknownReason.insufficientColorTaggedMeals =>
    'Needs at least 3 color-tagged meals.',
  AvatarUnknownReason.noRecoveryScores => 'No recovery scores yet.',
  AvatarUnknownReason.incompleteDimensions => 'Waiting for the other details.',
  AvatarUnknownReason.noWaterDays => 'No water days logged yet.',
  AvatarUnknownReason.noAvatarState => 'Not enough data yet.',
};

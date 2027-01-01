import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/avatar/avatar_types.dart';
import '../../domain/avatar/monkey_appearance.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../workout/muscle_group_visuals.dart';
import 'muscle_coverage_image.dart';
import 'avatar_stage_info.dart';
import 'avatar_taxonomy_labels.dart';
import 'monkey_avatar_view.dart';
import '../../theme/zen_buttons.dart';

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
    this.appearanceSeed = 0,
    this.activity = MonkeyActivitySnapshot.empty,
  });

  /// Derived avatar read model, or `null` before data/first computation.
  final AvatarDerivedState? state;

  /// Whether a refresh/recompute is currently running.
  final bool loading;

  /// Optional refresh error from the integration hook.
  final Object? error;

  /// Optional recompute callback (usually `AvatarDomainService.recompute`).
  final Future<void> Function()? onRefresh;

  /// Stable local seed for the data-driven appearance.
  final int appearanceSeed;

  /// Local activity snapshot for the appearance.
  final MonkeyActivitySnapshot activity;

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
              appearanceSeed: appearanceSeed,
              activity: activity,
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
    this.appearanceSeed = 0,
    this.activity = MonkeyActivitySnapshot.empty,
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

  /// Stable local seed for the monkey's appearance.
  final int appearanceSeed;

  /// Local activity snapshot for the monkey's appearance.
  final MonkeyActivitySnapshot activity;

  @override
  Widget build(BuildContext context) {
    final avatarState = state;
    final stage = avatarStageInfoFor(avatarState?.displayStageNumber);
    final confirmed = avatarState?.hasConfirmedStage ?? false;
    final hasUnknownDetails = avatarState?.hasUnknownDetails ?? true;
    final textTheme = Theme.of(context).textTheme;
    final appearance = MonkeyAppearance.derive(
      seed: appearanceSeed,
      levels: avatarState?.visualLevels ?? const AvatarVisualLevels(),
      stageNumber: avatarState?.displayStageNumber ?? 1,
      activity: activity,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ZenReveal(
                beginOffset: Offset.zero,
                beginScale: 0.94,
                child: Center(
                  child: MonkeyAvatarView(
                    state: state,
                    size: 220,
                    appearanceSeed: appearanceSeed,
                    activity: activity,
                  ),
                ),
              ),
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
              const SizedBox(height: 10),
              _StagePath(currentStage: stage.number),
              const SizedBox(height: 8),
              Wrap(
                key: const Key('avatar-appearance-summary'),
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  _AppearanceChip(
                    key: const Key('avatar-appearance-form'),
                    icon: Icons.auto_awesome_outlined,
                    label: '${appearance.formLabel} form',
                  ),
                  _AppearanceChip(
                    key: const Key('avatar-appearance-palette'),
                    icon: Icons.palette_outlined,
                    label: '${appearance.paletteName} palette',
                  ),
                  _AppearanceChip(
                    key: const Key('avatar-appearance-outfit'),
                    icon: Icons.checkroom_outlined,
                    label: appearance.outfitLabel,
                  ),
                ],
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
                  child: ZenOutlinedButton.icon(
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

class _StagePath extends StatelessWidget {
  const _StagePath({required this.currentStage});

  final int currentStage;

  @override
  Widget build(BuildContext context) {
    final stage = avatarStageInfoFor(currentStage);
    return Semantics(
      label: 'Garden progression: ${stage.name}',
      child: ExcludeSemantics(
        child: Row(
          key: const Key('avatar-stage-path'),
          children: [
            for (var node = 1; node <= 5; node++) ...[
              if (node > 1)
                Expanded(
                  child: AnimatedContainer(
                    key: Key('avatar-stage-path-link-$node'),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    height: 2,
                    color: node <= currentStage
                        ? ZenColors.muscle.withValues(alpha: 0.65)
                        : ZenColors.line,
                  ),
                ),
              AnimatedContainer(
                key: Key('avatar-stage-path-$node'),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                width: node == currentStage ? 18 : 10,
                height: node == currentStage ? 18 : 10,
                decoration: BoxDecoration(
                  color: node == currentStage
                      ? ZenColors.muscle
                      : node < currentStage
                      ? ZenColors.muscle.withValues(alpha: 0.45)
                      : ZenColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: node <= currentStage
                        ? ZenColors.muscle
                        : ZenColors.line,
                  ),
                ),
                child: node == currentStage
                    ? const Icon(
                        Icons.local_florist,
                        size: 11,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AppearanceChip extends StatelessWidget {
  const _AppearanceChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: ZenColors.brand),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: ZenColors.brandDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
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
                  if (known)
                    ZenAnimatedNumber(
                      value: value!.score!,
                      formatter: (animated) =>
                          '${animated.toDouble().toStringAsFixed(1)} · '
                          'Level ${value.level} of 5',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: known ? ZenColors.ink : ZenColors.muted,
                        height: 1.3,
                      ),
                    )
                  else
                    Text(
                      scoreText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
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

class _MuscleCoverageCard extends StatefulWidget {
  const _MuscleCoverageCard({required this.state});

  final AvatarDerivedState? state;

  @override
  State<_MuscleCoverageCard> createState() => _MuscleCoverageCardState();
}

class _MuscleCoverageCardState extends State<_MuscleCoverageCard> {
  String? _selectedGroupId;

  @override
  Widget build(BuildContext context) {
    final coverage =
        widget.state?.muscleGroupCoverage ?? const <String, double>{};
    final pendingNames = [
      for (final group in avatarMuscleGroupInfos)
        if (muscleGroupVisual(group.id)?.hasBodyLayer == false) group.label,
    ];
    final textTheme = Theme.of(context).textTheme;
    AvatarMuscleGroupInfo? selected;
    for (final group in avatarMuscleGroupInfos) {
      if (group.id == _selectedGroupId) selected = group;
    }
    return ZenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Muscle-group coverage'),
          const SizedBox(height: 4),
          Text(
            'Canonical 24 groups trained in the last 7 days. Tap a group image '
            'to inspect its weekly coverage.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (coverage.isEmpty)
            Text(
              'Not enough data yet. Coverage appears after completed strength '
              'sessions resolve to canonical muscle groups.',
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
          const SizedBox(height: 12),
          MuscleCoverageBodyMap(
            coverage: coverage,
            selectedGroupId: _selectedGroupId,
          ),
          if (pendingNames.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Pending atlas layers: ${pendingNames.join(', ')}. Their group '
              'images remain selectable below.',
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (final area in avatarBodyAreaInfos) ...[
            _BodyAreaCoverage(
              area: area,
              groups: avatarMuscleGroupInfos
                  .where((group) => group.bodyAreaId == area.id)
                  .toList(),
              coverage: coverage,
              selectedGroupId: _selectedGroupId,
              onSelect: (id) => setState(() => _selectedGroupId = id),
            ),
            if (area != avatarBodyAreaInfos.last) const SizedBox(height: 16),
          ],
          if (selected != null) ...[
            const SizedBox(height: 14),
            _SelectedCoverageDetail(
              group: selected,
              coverage: coverage[selected.id] ?? 0,
            ),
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
    required this.selectedGroupId,
    required this.onSelect,
  });

  final AvatarBodyAreaInfo area;
  final List<AvatarMuscleGroupInfo> groups;
  final Map<String, double> coverage;
  final String? selectedGroupId;
  final ValueChanged<String> onSelect;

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
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 460
                ? 6
                : width >= 360
                ? 5
                : 4;
            const spacing = 8.0;
            final tileWidth = (width - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final group in groups)
                  SizedBox(
                    width: tileWidth,
                    child: _MuscleGroupImageTile(
                      group: group,
                      covered: (coverage[group.id] ?? 0) >= 0.5,
                      selected: group.id == selectedGroupId,
                      onTap: () => onSelect(group.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MuscleGroupImageTile extends StatelessWidget {
  const _MuscleGroupImageTile({
    required this.group,
    required this.covered,
    required this.selected,
    required this.onTap,
  });

  final AvatarMuscleGroupInfo group;
  final bool covered;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = muscleGroupVisual(group.id);
    final hasBodyLayer = visual?.hasBodyLayer ?? true;
    final asset =
        visual?.illustrationAsset ?? 'assets/taxonomy/group_${group.id}.svg';
    final foreground = covered ? ZenColors.ink : ZenColors.muted;
    final semanticsLabel =
        '${group.label}, ${group.bodyAreaLabel}, '
        '${covered ? 'covered this week' : 'not covered this week'}';
    return Semantics(
      key: Key('avatar-muscle-group-${group.id}'),
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: selected ? ZenColors.surfaceWarm : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 42,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: covered
                          ? ZenColors.muscle.withValues(alpha: 0.16)
                          : ZenColors.surface,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: selected
                            ? ZenColors.brand
                            : covered
                            ? ZenColors.muscle
                            : ZenColors.line,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ZenReveal(
                          beginOffset: Offset.zero,
                          beginScale: 0.92,
                          child: SvgPicture.asset(
                            asset,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                        Positioned(
                          top: 3,
                          right: 3,
                          child: Icon(
                            covered
                                ? Icons.check_circle_outline
                                : Icons.circle_outlined,
                            size: 13,
                            color: covered ? ZenColors.muscle : ZenColors.muted,
                          ),
                        ),
                        if (!hasBodyLayer)
                          const Positioned(
                            left: 3,
                            bottom: 3,
                            child: Icon(
                              Icons.layers_clear_outlined,
                              size: 12,
                              color: ZenColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    group.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: foreground,
                      fontWeight: covered ? FontWeight.w700 : FontWeight.w500,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedCoverageDetail extends StatelessWidget {
  const _SelectedCoverageDetail({required this.group, required this.coverage});

  final AvatarMuscleGroupInfo group;
  final double coverage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (coverage.clamp(0.0, 1.0) * 100).round();
    return Container(
      key: const Key('avatar-muscle-coverage-selected'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        children: [
          Icon(
            coverage >= 0.5
                ? Icons.check_circle_outline
                : Icons.circle_outlined,
            color: coverage >= 0.5 ? ZenColors.muscle : ZenColors.muted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.label,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  group.bodyAreaLabel,
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
            ),
          ),
          ZenAnimatedNumber(
            value: percent,
            formatter: (value) => '${value.round()}%',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: coverage >= 0.5 ? ZenColors.brandDeep : ZenColors.muted,
            ),
          ),
        ],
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

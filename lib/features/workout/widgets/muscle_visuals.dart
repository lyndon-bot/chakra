/// Visual muscle-group widgets for P2.15 (F-018 extension).
///
/// Everything here is local: approved `assets/taxonomy` SVG artwork plus the
/// canonical 24-group taxonomy labels supplied by the caller. No network,
/// camera, photo recognition, or review-only data is used. Group-level artwork
/// is the approved runtime level; a proposed 63-region visual-ID map (28 mapped,
/// 35 explicitly unresolved, Design review pending) is data-only at
/// `assets/data/body_region_visual_map.json`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../data/repositories/exercise_library_repository.dart';
import '../../../data/repositories/exercise_taxonomy_repository.dart';
import '../../../theme/zen_animations.dart';
import '../../../theme/zen_tokens.dart';
import '../muscle_group_visuals.dart';
import '../workout_vocabulary.dart';
import 'workout_widgets.dart';

/// Tappable group illustration used inside the visual muscle search sheet.
class MuscleGroupSearchTile extends StatelessWidget {
  /// Creates a tappable group illustration.
  const MuscleGroupSearchTile({
    super.key,
    required this.group,
    required this.selected,
    required this.onTap,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical muscle group (label/order from the taxonomy catalog).
  final MuscleGroup group;

  /// Whether this group is the active filter.
  final bool selected;

  /// Selects this group.
  final VoidCallback onTap;

  /// Localized UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final meta = muscleGroupVisual(group.id);
    final hasBodyLayer = meta?.hasBodyLayer ?? false;
    final asset =
        meta?.illustrationAsset ?? 'assets/taxonomy/group_${group.id}.svg';
    final baseLabel = vocabulary
        .text('workout.library.muscle_search.group_semantics', locale)
        .replaceAll('{group}', group.displayName.text);
    final semanticsLabel = hasBodyLayer
        ? baseLabel
        : '$baseLabel. ${vocabulary.text('workout.library.muscle_search.pending_semantics', locale)}';
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      key: ValueKey('workout.muscle.group.${group.id}'),
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? ZenColors.surfaceWarm : ZenColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? ZenColors.brand : ZenColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: ZenColors.brand.withValues(alpha: 0.14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 84,
                      width: double.infinity,
                      child: ZenReveal(
                        beginOffset: Offset.zero,
                        beginScale: 0.92,
                        child: SvgPicture.asset(
                          asset,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: ZenColors.brand,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(2),
                          child: const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (!hasBodyLayer)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: ZenColors.paper,
                            shape: BoxShape.circle,
                            border: Border.all(color: ZenColors.line),
                          ),
                          padding: const EdgeInsets.all(3),
                          child: const Icon(
                            Icons.layers_clear_outlined,
                            size: 14,
                            color: ZenColors.muted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  group.displayName.text,
                  textAlign: TextAlign.center,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(height: 3),
                  Text(
                    vocabulary.text(
                      'workout.library.muscle_search.selected',
                      locale,
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      color: ZenColors.brandDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sheet with the 24 tappable group illustrations and match-mode controls.
class MuscleSearchSheet extends StatefulWidget {
  /// Creates the visual search sheet.
  const MuscleSearchSheet({
    super.key,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.initialGroupId,
    required this.initialMatch,
    required this.onGroupSelected,
    required this.onMatchChanged,
    required this.onClear,
  });

  /// Canonical taxonomy catalog (labels and 24-group order).
  final TaxonomyCatalog catalog;

  /// Localized UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Active muscle-group filter when the sheet opens.
  final String? initialGroupId;

  /// Match semantics when the sheet opens.
  final MuscleGroupMatch initialMatch;

  /// Called with the selected canonical group ID.
  final ValueChanged<String> onGroupSelected;

  /// Called when the target/supporting match mode changes.
  final ValueChanged<MuscleGroupMatch> onMatchChanged;

  /// Clears the active muscle-group filter.
  final VoidCallback onClear;

  @override
  State<MuscleSearchSheet> createState() => _MuscleSearchSheetState();
}

class _MuscleSearchSheetState extends State<MuscleSearchSheet> {
  String? _selectedGroupId;
  late MuscleGroupMatch _match;

  @override
  void initState() {
    super.initState();
    _selectedGroupId = widget.initialGroupId;
    _match = widget.initialMatch;
  }

  void _select(String groupId) {
    setState(() => _selectedGroupId = groupId);
    widget.onGroupSelected(groupId);
    Navigator.of(context).pop();
  }

  void _changeMatch(MuscleGroupMatch match) {
    if (_match == match) return;
    setState(() => _match = match);
    widget.onMatchChanged(match);
  }

  void _clear() {
    setState(() {
      _selectedGroupId = null;
      _match = MuscleGroupMatch.targetsOnly;
    });
    widget.onClear();
  }

  @override
  Widget build(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final groups = [...widget.catalog.muscleGroups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    MuscleGroup? selectedGroup;
    for (final group in groups) {
      if (group.id == _selectedGroupId) selectedGroup = group;
    }
    final pendingNames = [
      for (final group in groups)
        if (muscleGroupVisual(group.id)?.hasBodyLayer == false)
          group.displayName.text,
    ];
    final textTheme = Theme.of(context).textTheme;
    final matchModeLabel = _matchModeLabel(vocab, locale, _match);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: WorkoutSectionTitle(
                  vocab.text('workout.library.muscle_search.title', locale),
                ),
              ),
              IconButton(
                key: const ValueKey('workout.muscle_search.close'),
                tooltip: vocab.text('workout.close', locale),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  vocab.text(
                    'workout.library.muscle_search.description',
                    locale,
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      key: const ValueKey('workout.muscle.match.targets_only'),
                      label: Text(
                        vocab.text(
                          'workout.library.muscle_search.match_targets',
                          locale,
                        ),
                      ),
                      selected: _match == MuscleGroupMatch.targetsOnly,
                      selectedColor: ZenColors.surfaceWarm,
                      onSelected: (_) =>
                          _changeMatch(MuscleGroupMatch.targetsOnly),
                    ),
                    ChoiceChip(
                      key: const ValueKey(
                        'workout.muscle.match.targets_and_supporting',
                      ),
                      label: Text(
                        vocab.text(
                          'workout.library.muscle_search.match_all',
                          locale,
                        ),
                      ),
                      selected: _match == MuscleGroupMatch.targetsAndSupporting,
                      selectedColor: ZenColors.surfaceWarm,
                      onSelected: (_) =>
                          _changeMatch(MuscleGroupMatch.targetsAndSupporting),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  vocab.text(
                    'workout.library.muscle_search.match_help',
                    locale,
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
                if (selectedGroup != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        vocab
                            .text(
                              'workout.library.muscle_search.filtering',
                              locale,
                            )
                            .replaceAll(
                              '{group}',
                              selectedGroup.displayName.text,
                            )
                            .replaceAll('{mode}', matchModeLabel),
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('workout.muscle_search.clear'),
                        onPressed: _clear,
                        icon: const Icon(
                          Icons.filter_alt_off_outlined,
                          size: 18,
                        ),
                        label: Text(
                          vocab.text(
                            'workout.library.muscle_search.clear',
                            locale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (pendingNames.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    vocab
                        .text(
                          'workout.library.muscle_search.pending_layers',
                          locale,
                        )
                        .replaceAll('{groups}', pendingNames.join(', ')),
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 640
                            ? 5
                            : width >= 480
                            ? 4
                            : width >= 340
                            ? 3
                            : 2;
                        const spacing = 10.0;
                        final tileWidth =
                            (width - spacing * (columns - 1)) / columns;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final group in groups)
                              SizedBox(
                                width: tileWidth,
                                child: MuscleGroupSearchTile(
                                  group: group,
                                  selected: group.id == _selectedGroupId,
                                  onTap: () => _select(group.id),
                                  vocabulary: vocab,
                                  locale: locale,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Static front/back body map for one exercise's canonical muscle mapping.
///
/// Target and supporting group sets come from the P2.1 exercise summary; the
/// widget does not recompute group roll-ups or map regions on its own.
class MuscleBodyMap extends StatelessWidget {
  /// Creates the body map.
  const MuscleBodyMap({
    super.key,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.targetGroupIds,
    required this.supportingGroupIds,
  });

  /// Canonical taxonomy for labels and stable ordering.
  final TaxonomyCatalog catalog;

  /// Localized UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Groups with at least one 1.0 member region.
  final Set<String> targetGroupIds;

  /// Supporting groups (0.6/0.3 roll-up); targets take precedence.
  final Set<String> supportingGroupIds;

  @override
  Widget build(BuildContext context) {
    final targetIds = targetGroupIds;
    final supportingIds = supportingGroupIds.difference(targetGroupIds);
    final targetNames = _orderedNames(catalog, targetIds);
    final supportingNames = _orderedNames(catalog, supportingIds);
    final allIds = {...targetIds, ...supportingIds};
    final pendingNames = _orderedNames(catalog, {
      for (final id in allIds)
        if (muscleGroupVisual(id)?.hasBodyLayer != true) id,
    });
    final textTheme = Theme.of(context).textTheme;
    final semanticsParts = <String>[
      vocabulary.text('workout.detail.affected_muscles', locale),
      '${vocabulary.text('workout.detail.body_map_target', locale)}: '
          '${targetNames.isEmpty ? '—' : targetNames.join(', ')}',
      '${vocabulary.text('workout.detail.body_map_supporting', locale)}: '
          '${supportingNames.isEmpty ? '—' : supportingNames.join(', ')}',
    ];
    if (pendingNames.isNotEmpty) {
      semanticsParts.add(
        vocabulary
            .text('workout.detail.body_map_pending', locale)
            .replaceAll('{groups}', pendingNames.join(', ')),
      );
    }
    if (targetNames.isEmpty && supportingNames.isEmpty) {
      semanticsParts.add(
        vocabulary.text('workout.detail.body_map_no_groups', locale),
      );
    }
    final hasAnyGroup = targetNames.isNotEmpty || supportingNames.isNotEmpty;
    return Semantics(
      container: true,
      label: semanticsParts.join('. '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasAnyGroup)
              Text(
                vocabulary.text('workout.detail.body_map_no_groups', locale),
                style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
              )
            else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: _BodyMapView(
                      view: MuscleBodyView.front,
                      label: vocabulary.text(
                        'workout.detail.body_map_front',
                        locale,
                      ),
                      targetGroupIds: targetIds,
                      supportingGroupIds: supportingIds,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: _BodyMapView(
                      view: MuscleBodyView.back,
                      label: vocabulary.text(
                        'workout.detail.body_map_back',
                        locale,
                      ),
                      targetGroupIds: targetIds,
                      supportingGroupIds: supportingIds,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _LegendItem(
                    icon: Icons.adjust_rounded,
                    color: ZenColors.brand,
                    label: vocabulary.text(
                      'workout.detail.body_map_target',
                      locale,
                    ),
                  ),
                  _LegendItem(
                    icon: Icons.add_circle_outline,
                    color: ZenColors.clay,
                    label: vocabulary.text(
                      'workout.detail.body_map_supporting',
                      locale,
                    ),
                  ),
                ],
              ),
              if (pendingNames.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  vocabulary
                      .text('workout.detail.body_map_pending', locale)
                      .replaceAll('{groups}', pendingNames.join(', ')),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 6),
            Text(
              vocabulary.text('workout.detail.body_map_note', locale),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyMapView extends StatelessWidget {
  const _BodyMapView({
    required this.view,
    required this.label,
    required this.targetGroupIds,
    required this.supportingGroupIds,
  });

  final MuscleBodyView view;
  final String label;
  final Set<String> targetGroupIds;
  final Set<String> supportingGroupIds;

  @override
  Widget build(BuildContext context) {
    final supportingLayers = <MuscleGroupVisual>[];
    for (final groupId in supportingGroupIds) {
      final meta = muscleGroupVisual(groupId);
      if (meta != null && meta.hasBodyLayer && meta.view == view) {
        supportingLayers.add(meta);
      }
    }
    final targetLayers = <MuscleGroupVisual>[];
    for (final groupId in targetGroupIds) {
      final meta = muscleGroupVisual(groupId);
      if (meta != null && meta.hasBodyLayer && meta.view == view) {
        targetLayers.add(meta);
      }
    }
    return ZenReveal(
      beginOffset: Offset.zero,
      beginScale: 0.95,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 230),
            child: AspectRatio(
              aspectRatio: muscleBodyAspectRatio(view),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SvgPicture.asset(
                    muscleBodyBaseAsset(view),
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                  for (final meta in supportingLayers)
                    Positioned.fill(
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          ZenColors.clay.withValues(alpha: 0.58),
                          BlendMode.srcIn,
                        ),
                        child: SvgPicture.asset(
                          meta.layerAsset,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  for (final meta in targetLayers)
                    Positioned.fill(
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          ZenColors.brand,
                          BlendMode.srcIn,
                        ),
                        child: SvgPicture.asset(
                          meta.layerAsset,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: ZenColors.ink),
        ),
      ],
    );
  }
}

List<String> _orderedNames(TaxonomyCatalog catalog, Set<String> ids) {
  if (ids.isEmpty) return const [];
  final names = <String>[];
  final seen = <String>{};
  for (final group in catalog.muscleGroups) {
    if (ids.contains(group.id)) {
      names.add(group.displayName.text);
      seen.add(group.id);
    }
  }
  // Preserve unexpected IDs honestly rather than inventing a label for them.
  final remaining = ids.difference(seen).toList()..sort();
  names.addAll(remaining);
  return names;
}

String _matchModeLabel(
  WorkoutVocabulary vocabulary,
  String locale,
  MuscleGroupMatch match,
) {
  return vocabulary.text(
    match == MuscleGroupMatch.targetsOnly
        ? 'workout.library.muscle_search.match_targets'
        : 'workout.library.muscle_search.match_all',
    locale,
  );
}

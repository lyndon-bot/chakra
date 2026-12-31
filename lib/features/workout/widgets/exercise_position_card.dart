/// Position-comparison card for the exercise detail page.
///
/// The card loads approved target-region mappings for each variant so the user
/// can compare how angle, grip, stance, or body position changes the cataloged
/// emphasis. It makes no promise of muscle growth and is not medical advice.
library;

import 'package:flutter/material.dart';

import '../../../data/repositories/exercise_library_repository.dart';
import '../../../data/repositories/exercise_position_guide.dart';
import '../../../data/repositories/exercise_taxonomy_repository.dart';
import '../../../theme/zen_tokens.dart';
import 'workout_widgets.dart';

/// Position & emphasis comparison card.
class ExercisePositionCard extends StatefulWidget {
  /// Creates the positional comparison card.
  const ExercisePositionCard({
    super.key,
    required this.exerciseId,
    required this.library,
    required this.catalog,
    required this.locale,
  });

  /// Current approved exercise ID.
  final String exerciseId;

  /// Approved exercise library.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Requested locale.
  final String locale;

  @override
  State<ExercisePositionCard> createState() => _ExercisePositionCardState();
}

class _ExercisePositionCardState extends State<ExercisePositionCard> {
  late final Future<_PositionCardData?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_PositionCardData?> _load() async {
    final guide = await ExercisePositionGuide.load();
    final family = guide.familyFor(widget.exerciseId);
    if (family == null) return null;
    final entries = <_PositionEntry>[];
    for (final variant in family.variants) {
      final detail = await widget.library.readExercise(
        variant.exerciseId,
        locale: widget.locale,
      );
      if (detail == null) continue;
      final targetRegionIds = {
        for (final contribution in detail.muscleContributions)
          if (contribution.contribution >= 1.0) contribution.regionId,
      };
      final regions = [
        for (final region in widget.catalog.muscleRegions)
          if (targetRegionIds.contains(region.id)) region,
      ];
      final names = [for (final region in regions) region.canonicalName.text]
        ..sort();
      entries.add(
        _PositionEntry(
          variant: variant,
          exerciseName: detail.summary.name.text,
          targetRegions: names,
          isCurrent: variant.exerciseId == widget.exerciseId,
        ),
      );
    }
    return _PositionCardData(family: family, entries: entries);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_PositionCardData?>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();
        final textTheme = Theme.of(context).textTheme;
        return WorkoutCard(
          key: const ValueKey('workout.detail.positions'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: ZenColors.brand),
                  const SizedBox(width: 8),
                  Expanded(child: WorkoutSectionTitle(data.family.title)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Changing angle, grip, stance, or body position can shift '
                'leverage and which regions the approved catalog marks as '
                'targets. This is general setup information, not a promise of '
                'muscle growth or medical advice.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              for (final entry in data.entries) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: entry.isCurrent
                        ? ZenColors.surfaceWarm
                        : ZenColors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: entry.isCurrent ? ZenColors.brand : ZenColors.line,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.exerciseName,
                              style: textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (entry.isCurrent)
                            Text(
                              'You are here',
                              style: textTheme.labelSmall?.copyWith(
                                color: ZenColors.brandDeep,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.variant.position,
                        style: textTheme.labelSmall?.copyWith(
                          color: ZenColors.muted,
                        ),
                      ),
                      if (entry.targetRegions.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Catalog target regions: '
                          '${entry.targetRegions.join(', ')}',
                          style: textTheme.bodySmall?.copyWith(height: 1.3),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              Text(
                'The regions above come from the approved exercise catalog; '
                'individual anatomy and technique vary.',
                style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PositionEntry {
  const _PositionEntry({
    required this.variant,
    required this.exerciseName,
    required this.targetRegions,
    required this.isCurrent,
  });

  final ExercisePositionVariant variant;
  final String exerciseName;
  final List<String> targetRegions;
  final bool isCurrent;
}

class _PositionCardData {
  const _PositionCardData({required this.family, required this.entries});

  final ExercisePositionFamily family;
  final List<_PositionEntry> entries;
}

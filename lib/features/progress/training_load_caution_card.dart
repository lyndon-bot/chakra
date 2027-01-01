/// Small read-only card for the F-028 neutral training-load/pace caution.
///
/// The card renders only structured selector output and EN copy; it computes no
/// metrics, performs no writes, and renders nothing for `notTriggered`.
library;

import 'package:flutter/material.dart';

import '../../analytics/training_load_caution.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'training_load_caution_copy.dart';

/// Read-only caution/insufficient-data card for Progress → Workouts.
class TrainingLoadCautionCard extends StatelessWidget {
  /// Creates the card from an F-028 selector [result].
  const TrainingLoadCautionCard({
    super.key,
    required this.result,
    required this.onDismiss,
  });

  /// Selector output.
  final TrainingLoadCautionResult result;

  /// Called when the user dismisses the card for the current local week.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    if (result.state == TrainingLoadCautionState.notTriggered) {
      return const SizedBox.shrink();
    }
    final caution = result.state == TrainingLoadCautionState.caution;
    final textTheme = Theme.of(context).textTheme;
    final currentKg = result.currentKg;
    final baselineAverageKg = result.baselineAverageDisplayKg;
    final importLabel = switch (result.origin) {
      TrainingLoadHistoryOrigin.includesImported =>
        trainingLoadCautionImportedIncludes,
      TrainingLoadHistoryOrigin.basedOnImported =>
        trainingLoadCautionImportedBasedOn,
      TrainingLoadHistoryOrigin.none => null,
    };

    return ZenCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: ZenColors.surfaceWarm,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    size: 18,
                    color: ZenColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Semantics(
                    header: true,
                    child: Text(
                      trainingLoadCautionTitle,
                      key: const ValueKey('workout.training_load.title'),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('workout.training_load.dismiss'),
                tooltip: trainingLoadCautionDismissLabel,
                onPressed: onDismiss,
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caution
                      ? trainingLoadCautionBody
                      : trainingLoadCautionInsufficientBody,
                  key: const ValueKey('workout.training_load.body'),
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
                if (caution) ...[
                  const SizedBox(height: 10),
                  Text(
                    trainingLoadCautionDetail,
                    key: const ValueKey('workout.training_load.detail'),
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                  if (currentKg != null && baselineAverageKg != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      trainingLoadCautionValueLine(
                        currentKg: currentKg,
                        baselineAverageKg: baselineAverageKg,
                      ),
                      key: const ValueKey('workout.training_load.value'),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.brandDeep,
                      ),
                    ),
                  ],
                  if (importLabel != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      importLabel,
                      key: const ValueKey('workout.training_load.imported'),
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

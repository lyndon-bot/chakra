/// Copy, labels, and formatting for the F-023 muscle progress view.
///
/// All values come from the analytics-layer [MuscleProgressReport]; these
/// helpers never recompute metrics. Copy describes training volume by muscle
/// group and avoids muscle-size, recovery, medical, causal, or shaming claims.
library;

import '../../analytics/muscle_progress.dart';
import '../../data/repositories/local_day.dart';
import '../avatar/avatar_taxonomy_labels.dart';

/// Required header copy for the muscle progress view.
const String muscleProgressHeader =
    'Training volume by muscle group. Not a measure of muscle size or recovery.';

/// Section title.
const String muscleProgressTitle = 'Muscle progress';

const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

final Map<String, String> _groupLabels = {
  for (final info in avatarMuscleGroupInfos) info.id: info.label,
};

/// Display label for a canonical muscle group.
String muscleGroupLabel(String groupId) =>
    _groupLabels[groupId] ?? humanizeExerciseId(groupId);

/// Humanized fallback for an exercise ID.
///
/// The view accepts an optional resolver so Router can pass approved localized
/// exercise names from the workout library; this fallback only makes canonical
/// IDs readable and never invents taxonomy.
String humanizeExerciseId(String value) {
  final parts = value.split('_').where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return value;
  return parts
      .map(
        (part) => part.length == 1
            ? part.toUpperCase()
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

/// Short month label such as `Dec 2026`.
String muscleMonthLabel(LocalDate monthStart) {
  final index = monthStart.month - 1;
  final name = index >= 0 && index < _monthNames.length
      ? _monthNames[index]
      : '${monthStart.month}';
  return '${name.substring(0, 3)} ${monthStart.year}';
}

/// Long month label such as `December 2026`.
String muscleMonthLabelLong(LocalDate monthStart) {
  final index = monthStart.month - 1;
  final name = index >= 0 && index < _monthNames.length
      ? _monthNames[index]
      : '${monthStart.month}';
  return '$name ${monthStart.year}';
}

/// Range label.
String muscleRangeLabel(MuscleProgressRange range) => switch (range) {
  MuscleProgressRange.oneMonth => '1 month',
  MuscleProgressRange.threeMonths => '3 months',
  MuscleProgressRange.sixMonths => '6 months',
  MuscleProgressRange.twelveMonths => '12 months',
  MuscleProgressRange.all => 'All',
};

/// Range button semantics label.
String muscleRangeSemantics(MuscleProgressRange range) =>
    range == MuscleProgressRange.all
    ? 'All months'
    : 'Last ${muscleRangeLabel(range)}';

/// Whole-number grouping for display.
String groupDigits(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return negative ? '-${buffer.toString()}' : buffer.toString();
}

/// Whole-kilogram display (M-WRK-04 precision).
String formatKg(int kg) => '${groupDigits(kg)} kg';

/// Signed whole-kilogram delta.
String formatSignedKg(int delta) {
  if (delta > 0) return '+${formatKg(delta)}';
  if (delta < 0) return '-${formatKg(delta.abs())}';
  return '0 kg';
}

/// Percent display for a 0–1 ratio.
String formatPercent(double? ratio) {
  if (ratio == null) return '—';
  return '${(ratio * 100).round()}%';
}

/// Mapping coverage text for a period.
String mappingCoverageText(MuscleProgressPeriodStats stats) {
  if (stats.completedSetCount == 0) return 'No completed sets';
  final pct = formatPercent(stats.mappingCoverage.ratio);
  return '${stats.mappedSetCount} of ${stats.completedSetCount} completed sets '
      'mapped ($pct)';
}

/// Volume coverage text for a period.
String volumeCoverageText(MuscleProgressPeriodStats stats) {
  if (stats.loadBearingSetCount == 0) return 'No load-bearing sets';
  final pct = formatPercent(stats.volumeCoverage.ratio);
  return '${stats.observedVolumeSetCount} of '
      '${stats.loadBearingSetCount} load-bearing sets recorded ($pct)';
}

/// State card title.
String muscleStateTitle(MuscleProgressViewState state) => switch (state) {
  MuscleProgressViewState.empty => 'No completed strength sets',
  MuscleProgressViewState.noVolume => 'Volume not recorded',
  MuscleProgressViewState.insufficientMapping => 'Mapping coverage is too low',
  MuscleProgressViewState.insufficientVolume => 'Volume coverage is too low',
  MuscleProgressViewState.noBaseline => 'No baseline comparison',
  MuscleProgressViewState.sourceUnreadable => 'Muscle progress is unavailable',
  MuscleProgressViewState.ready => 'Training volume recorded',
};

/// State card message. Neutral observations only; no causal or medical claims.
String muscleStateMessage(MuscleProgressViewState state) => switch (state) {
  MuscleProgressViewState.empty =>
    'Complete a strength set to see training volume by muscle group. '
        'Nothing is recorded in this range yet.',
  MuscleProgressViewState.noVolume =>
    'Sets are recorded, but no external or added-bodyweight load with reps '
        'is recorded. Bodyweight, band, assisted, and unloaded sets do not '
        'produce training volume.',
  MuscleProgressViewState.insufficientMapping =>
    'Some completed sets do not map to a canonical muscle group. Group '
        'attribution stays unknown until mapping coverage is at least 80% '
        'with two valid sessions.',
  MuscleProgressViewState.insufficientVolume =>
    'Some load-bearing sets are missing a valid load or reps. Training '
        'volume stays unknown until coverage is at least 80% with two valid '
        'sessions.',
  MuscleProgressViewState.noBaseline =>
    'The previous month does not have enough coverage for a like-for-like '
        'comparison. This month stays visible without a direction.',
  MuscleProgressViewState.sourceUnreadable =>
    'The local workout history could not be read. Nothing was changed; '
        'retry the local read.',
  MuscleProgressViewState.ready =>
    'Completed external and added-bodyweight sets, weight times reps in kg.',
};

/// Semantics label for a group row.
String muscleGroupSemantics(
  MuscleProgressGroup group, {
  required bool volumeAvailable,
}) {
  final name = muscleGroupLabel(group.groupId);
  final parts = <String>[name];
  final slice = group.currentMonth;
  if (!slice.hasMappedSets) {
    parts.add('no mapped sets this month');
  } else if (!slice.hasRecordedVolume || !volumeAvailable) {
    parts.add('${slice.setCount} completed sets');
    parts.add('volume not recorded');
  } else {
    parts.add('${slice.setCount} completed sets');
    parts.add('${slice.roundedVolumeKg} kilograms this month');
  }
  if (slice.isSupportingOnly) parts.add('supporting sets only');
  final trend = group.trend;
  if (trend != null) {
    parts.add(
      '${trend.direction.name} ${formatSignedKg(trend.roundedDeltaKg)} '
      'from the previous month',
    );
  }
  return parts.join('. ');
}

/// Semantics summary for a monthly bar series.
String muscleChartSemantics({
  required String subject,
  required List<MuscleProgressMonth> months,
  required List<MuscleProgressSlice> slices,
}) {
  final parts = <String>['$subject monthly training volume'];
  for (var i = 0; i < months.length; i++) {
    final slice = i < slices.length ? slices[i] : MuscleProgressSlice.empty;
    final month = muscleMonthLabel(months[i].monthStart);
    final partial = months[i].partial ? ' partial month' : '';
    final value = _sliceValueForSemantics(slice);
    parts.add('$month$partial: $value');
  }
  return parts.join('. ');
}

String _sliceValueForSemantics(MuscleProgressSlice slice) {
  if (!slice.hasMappedSets) return 'no mapped sets';
  if (!slice.hasRecordedVolume) return 'volume not recorded';
  return '${slice.roundedVolumeKg} kilograms, ${slice.setCount} sets';
}

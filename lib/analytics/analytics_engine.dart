/// Deterministic, read-only local analytics engine (P2.10 / F-015).
///
/// The engine queries the P1.5 [AnalyticsSourceRepository] contract and
/// injected domain output ports, computes all 18 confirmed v1.0 metrics with
/// explicit windows/baselines/coverage gates, and returns structured insight
/// objects. It performs no writes, no network calls, no UI work, and no
/// duplicate domain formulas (D-06/D-07/D-08 outputs are consumed).
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../data/repositories/repositories.dart';
import 'analytics_domain.dart';
import 'analytics_types.dart';
import 'analytics_windows.dart';
import 'metric_registry.dart';
import 'muscle_progress.dart';

/// Local analytics engine over the P1.5 source and domain-output contracts.
class AnalyticsEngine {
  /// Creates an engine.
  ///
  /// [source] is the read-only analytics source repository;
  /// [localDayService] is the shared D-07 local-day/time source;
  /// [domainOutputs] supplies approved D-06/D-07/D-08/taxonomy outputs. The
  /// default adapter returns no domain outputs rather than inventing values.
  AnalyticsEngine({
    required this.source,
    required this.localDayService,
    this.domainOutputs = const AnalyticsDomainOutputs(),
  });

  /// Read-only source/provenance repository.
  final AnalyticsSourceRepository source;

  /// Shared D-07 local-day service and injectable time source.
  final LocalDayService localDayService;

  /// Approved domain output adapter boundary.
  final AnalyticsDomainOutputs domainOutputs;

  /// Registry of all v1.0 metric specs.
  List<AnalyticsMetricSpec> get metrics => AnalyticsMetricRegistry.metrics;

  /// Looks up one metric spec by exact ID.
  AnalyticsMetricSpec? metricSpec(String metricId) =>
      AnalyticsMetricRegistry.byId[metricId];

  LocalDate _resolveToday(LocalDate? override) =>
      override ?? localDayService.localDateAt(localDayService.nowUtc());

  /// Evaluates one metric over its default or requested window grain.
  ///
  /// For M-GOAL-01 the window is always the active goal period; [grain] is
  /// ignored for that metric. Unknown metric IDs or unsupported grains throw
  /// [ArgumentError]; missing/unreadable source data returns an
  /// `insufficient_data`/`empty` insight instead of throwing.
  Future<AnalyticsInsight> queryMetric({
    required String metricId,
    AnalyticsGrain? grain,
    LocalDate? today,
  }) async {
    final spec = AnalyticsMetricRegistry.requireMetric(metricId);
    if (grain == AnalyticsGrain.goalPeriod && spec.id != 'M-GOAL-01') {
      throw ArgumentError.value(
        grain,
        'grain',
        'goalPeriod is only valid for M-GOAL-01',
      );
    }
    final resolvedToday = _resolveToday(today);
    final session = _AnalyticsSession(this, resolvedToday);
    final evaluated = await _queryMetricInternal(
      spec,
      grain,
      session,
      includeProvenance: true,
    );
    return evaluated.insight;
  }

  /// Evaluates all 18 metrics for one anchor date in registry order.
  Future<Map<String, AnalyticsInsight>> queryAllMetrics({
    AnalyticsGrain? grain,
    LocalDate? today,
  }) async {
    if (grain == AnalyticsGrain.goalPeriod) {
      throw ArgumentError.value(
        grain,
        'grain',
        'goalPeriod is only valid for M-GOAL-01',
      );
    }
    final resolvedToday = _resolveToday(today);
    final session = _AnalyticsSession(this, resolvedToday);
    final results = <String, AnalyticsInsight>{};
    for (final spec in AnalyticsMetricRegistry.metrics) {
      final evaluated = await _queryMetricInternal(
        spec,
        grain,
        session,
        includeProvenance: true,
      );
      results[spec.id] = evaluated.insight;
    }
    return results;
  }

  /// Selects at most [maxInsights] ready insights for the weekly recap.
  ///
  /// Uses calendar-week grain and the fixed priority order in ANALYTICS.md
  /// §6.1; non-ready metrics are skipped and no magnitude/random ranking is
  /// applied. This is data selection only; P2.11 renders the cards.
  Future<List<AnalyticsInsight>> queryWeeklyRecap({
    LocalDate? today,
    int maxInsights = 3,
  }) async {
    if (maxInsights <= 0) {
      return const [];
    }
    final resolvedToday = _resolveToday(today);
    final session = _AnalyticsSession(this, resolvedToday);
    final selected = <AnalyticsInsight>[];
    for (final metricId in AnalyticsMetricRegistry.weeklyRecapPriority) {
      if (selected.length >= maxInsights) {
        break;
      }
      final spec = AnalyticsMetricRegistry.requireMetric(metricId);
      final evaluated = await _queryMetricInternal(
        spec,
        AnalyticsGrain.week,
        session,
        includeProvenance: true,
      );
      if (evaluated.insight.displayState == AnalyticsDisplayState.ready) {
        selected.add(evaluated.insight);
      }
    }
    return selected;
  }

  /// Evaluates the F-023 muscle-group training-volume decomposition.
  ///
  /// This is a decomposition inside the existing engine: it selects completed
  /// strength sets with the same rules as M-WRK-03/M-WRK-04, resolves canonical
  /// exercise mappings through the approved domain outputs, and uses the shared
  /// volume/coverage helpers. Imported rows count (D-53) and are labelled by the
  /// model. No schema, persistent cache, or competing metric engine is added.
  Future<MuscleProgressReport> queryMuscleProgress({
    MuscleProgressRange range = MuscleProgressRange.threeMonths,
    LocalDate? today,
  }) async {
    final resolvedToday = _resolveToday(today);
    final generatedAt = localDayService.nowUtc().toUtc();
    try {
      final session = _AnalyticsSession(this, resolvedToday);
      final currentMonthStart = firstDayOfLocalMonth(resolvedToday);
      final previousMonthStart = firstDayOfLocalMonthOffset(resolvedToday, -1);
      LocalDate? earliest;
      LocalDate visibleStart;
      if (range == MuscleProgressRange.all) {
        earliest = await source.readEarliestCompletedStrengthSetLocalDate();
        if (earliest == null || earliest.isAfter(resolvedToday)) {
          return buildMuscleProgressReport(
            sets: const [],
            today: resolvedToday,
            range: range,
            earliestCompletedStrengthSetDate: null,
            generatedAtUtc: generatedAt,
          );
        }
        visibleStart = firstDayOfLocalMonth(earliest);
      } else {
        visibleStart = firstDayOfLocalMonthOffset(
          currentMonthStart,
          -(range.monthCount! - 1),
        );
      }
      final readStart = visibleStart.isBefore(previousMonthStart)
          ? visibleStart
          : previousMonthStart;
      final readRange = LocalDateRange(
        start: readStart,
        end: resolvedToday,
      );
      final selected = await _completedStrengthSets(readRange, session);
      final mappings = <String, AnalyticsExerciseMapping?>{};
      for (final set in selected.sets) {
        if (set.exerciseId.isEmpty) continue;
        if (mappings.containsKey(set.exerciseId)) continue;
        try {
          mappings[set.exerciseId] = await session.exerciseMapping(
            set.exerciseId,
          );
        } catch (_) {
          // A missing/unreadable mapping stays unresolved, never zero-filled.
          mappings[set.exerciseId] = null;
        }
      }
      final sets = <MuscleProgressSet>[
        for (final set in selected.sets)
          MuscleProgressSet(
            id: set.id,
            workoutLogId: set.workoutLogId,
            localDate: set.localDate,
            exerciseId: set.exerciseId,
            reps: set.reps,
            load: set.load,
            targetGroupIds:
                mappings[set.exerciseId]?.targetGroupIds ?? const <String>{},
            supportingGroupIds:
                mappings[set.exerciseId]?.supportingGroupIds ??
                const <String>{},
            origin: set.origin,
            completedAtUtc: set.completedAtUtc,
            sessionKind:
                selected.sessionById[set.workoutLogId]?.kind ??
                WorkoutKind.strength,
          ),
      ];
      return buildMuscleProgressReport(
        sets: sets,
        today: resolvedToday,
        range: range,
        earliestCompletedStrengthSetDate: earliest,
        generatedAtUtc: generatedAt,
      );
    } catch (_) {
      return MuscleProgressReport.unreadable(
        today: resolvedToday,
        range: range,
        generatedAtUtc: generatedAt,
      );
    }
  }

  AnalyticsGrain _resolveNonGoalGrain(
    AnalyticsMetricSpec spec,
    AnalyticsGrain? grain,
  ) {
    final resolved = grain ?? spec.defaultGrain;
    if (resolved == AnalyticsGrain.goalPeriod ||
        !spec.supportedGrains.contains(resolved)) {
      throw ArgumentError.value(
        resolved,
        'grain',
        'Unsupported grain for ${spec.id}',
      );
    }
    return resolved;
  }

  Future<_Evaluated> _queryMetricInternal(
    AnalyticsMetricSpec spec,
    AnalyticsGrain? grain,
    _AnalyticsSession session, {
    required bool includeProvenance,
  }) async {
    if (spec.id == 'M-GOAL-01') {
      try {
        return await _computeGoalMetric(
          spec,
          session,
          includeProvenance: includeProvenance,
        );
      } catch (_) {
        final window = AnalyticsWindows.week(session.today).current;
        return _fallback(spec, window, session, 'source_unreadable');
      }
    }
    final effectiveGrain = _resolveNonGoalGrain(spec, grain);
    try {
      if (spec.id == 'M-COV-01') {
        return await _computeCoverageMeta(
          spec,
          effectiveGrain,
          session,
          includeProvenance: includeProvenance,
        );
      }
      if (spec.id == 'M-AV-01') {
        return await _computeAvatarMetric(
          spec,
          effectiveGrain,
          session,
          includeProvenance: includeProvenance,
        );
      }
      final windows = AnalyticsWindows.forGrain(effectiveGrain, session.today);
      return await _computeGatedMetric(
        spec,
        windows,
        session,
        includeProvenance: includeProvenance,
      );
    } catch (_) {
      final window = AnalyticsWindows.forGrain(
        effectiveGrain,
        session.today,
      ).current;
      return _fallback(spec, window, session, 'source_unreadable');
    }
  }

  Future<_Evaluated> _fallback(
    AnalyticsMetricSpec spec,
    AnalyticsWindow window,
    _AnalyticsSession session,
    String reasonCode,
  ) async {
    final insight = await _finalize(
      spec: spec,
      window: window,
      value: null,
      components: null,
      baseline: null,
      target: null,
      delta: null,
      deltaPercent: null,
      direction: null,
      coverage: _errorCoverage(spec),
      displayState: AnalyticsDisplayState.insufficientData,
      reasonCode: reasonCode,
      actionRefs: const [],
      importedCount: 0,
      session: session,
      includeProvenance: false,
    );
    return _Evaluated(insight, hasSourceData: false);
  }

  AnalyticsCoverage _errorCoverage(AnalyticsMetricSpec spec) {
    return AnalyticsCoverage(
      mode: spec.coverageMode,
      observed: null,
      expected: null,
      ratio: null,
      status: spec.coverageMode == AnalyticsCoverageMode.meta
          ? AnalyticsCoverageStatus.notApplicable
          : AnalyticsCoverageStatus.insufficient,
      minimumMet: false,
    );
  }

  Future<_Evaluated> _computeGatedMetric(
    AnalyticsMetricSpec spec,
    AnalyticsWindowPair windows,
    _AnalyticsSession session, {
    required bool includeProvenance,
  }) async {
    final profile = await session.profile();
    final target = await _targetForMetric(spec, session, profile);
    final current = await _computeWindow(
      spec,
      windows.current,
      session,
      profile,
      isBaseline: false,
    );
    _WindowMetric? baseline;
    if (spec.requiresBaseline) {
      baseline = await _computeWindow(
        spec,
        windows.baseline,
        session,
        profile,
        isBaseline: true,
      );
    }

    late final AnalyticsDisplayState displayState;
    late final String? reasonCode;
    num? value;
    AnalyticsBaseline? baselineObject;
    num? delta;
    double? deltaPercent;
    AnalyticsDirection? direction;

    if (current.specialReason != null) {
      displayState = AnalyticsDisplayState.insufficientData;
      reasonCode = current.specialReason;
    } else if (!current.hasSourceData) {
      displayState = AnalyticsDisplayState.empty;
      reasonCode = null;
    } else if (!current.reportable) {
      displayState = AnalyticsDisplayState.insufficientData;
      reasonCode = null;
    } else if (!spec.requiresBaseline) {
      displayState = AnalyticsDisplayState.ready;
      reasonCode = null;
      value = current.value;
    } else {
      final baselineMetric = baseline!;
      if (baselineMetric.reportable) {
        displayState = AnalyticsDisplayState.ready;
        reasonCode = null;
        value = current.value;
        baselineObject = AnalyticsBaseline(
          kind: 'previous_equal_length',
          value: baselineMetric.value!,
          window: windows.baseline,
          target: target,
        );
        final computedDelta = current.value! - baselineMetric.value!;
        delta = computedDelta;
        deltaPercent = baselineMetric.value! == 0
            ? null
            : (computedDelta / baselineMetric.value! * 100).toDouble();
        direction = _directionFor(computedDelta);
      } else {
        displayState = AnalyticsDisplayState.noBaseline;
        reasonCode = null;
        value = current.value;
      }
    }

    final insight = await _finalize(
      spec: spec,
      window: windows.current,
      value:
          displayState == AnalyticsDisplayState.insufficientData ||
              displayState == AnalyticsDisplayState.empty
          ? null
          : value,
      components: displayState == AnalyticsDisplayState.empty
          ? null
          : current.components,
      baseline: baselineObject,
      target: target,
      delta: delta,
      deltaPercent: deltaPercent,
      direction: direction,
      coverage: current.coverage,
      displayState: displayState,
      reasonCode: reasonCode,
      actionRefs: displayState == AnalyticsDisplayState.empty
          ? const []
          : current.actionRefs,
      importedCount: current.importedCount,
      session: session,
      includeProvenance: includeProvenance,
    );
    return _Evaluated(insight, hasSourceData: current.hasSourceData);
  }

  Future<AnalyticsTarget?> _targetForMetric(
    AnalyticsMetricSpec spec,
    _AnalyticsSession session,
    AnalyticsProfileSnapshot? profile,
  ) async {
    switch (spec.id) {
      case 'M-SLP-01':
        return _sleepTarget(profile);
      case 'M-SLP-02':
        // Recovery score has no invented personal recovery target; an explicit
        // active goal for the metric may still supply a user target.
        return _optionalGoalTarget(spec, session);
      case 'M-HYD-01':
        return _waterTarget(profile);
      case 'M-GOAL-01':
      case 'M-AV-01':
      case 'M-COV-01':
        return null;
      default:
        return _optionalGoalTarget(spec, session);
    }
  }

  AnalyticsTarget? _sleepTarget(AnalyticsProfileSnapshot? profile) {
    final range = _sleepTargetRange(profile);
    if (range == null) {
      return null;
    }
    return AnalyticsTarget.range(
      min: range.min,
      max: range.max,
      unit: 'minutes',
      source: 'profile',
      sourceId: profile?.id,
    );
  }

  AnalyticsTarget? _waterTarget(AnalyticsProfileSnapshot? profile) {
    final target = _waterTargetCups(profile);
    if (target == null) {
      return null;
    }
    return AnalyticsTarget.value(
      value: target,
      unit: 'cups',
      source: 'profile',
      sourceId: profile?.id,
    );
  }

  Future<AnalyticsTarget?> _optionalGoalTarget(
    AnalyticsMetricSpec spec,
    _AnalyticsSession session,
  ) async {
    try {
      final rows = await session.goalRows(activeOnly: true);
      final active = _activeGoalRows(rows);
      if (active.isEmpty) {
        return null;
      }
      final matches = active.where((row) => row.metricKey == spec.id).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (matches.isEmpty) {
        return null;
      }
      final row = matches.first;
      final targetValue = row.targetValue;
      if (targetValue == null) {
        return null;
      }
      final unit = row.unit;
      return AnalyticsTarget.value(
        value: targetValue,
        unit: unit == null || unit.isEmpty ? spec.unit : unit,
        source: 'goal',
        sourceId: row.id,
        metricId: row.metricKey,
      );
    } catch (_) {
      // Optional target metadata must not hide a valid metric value.
      return null;
    }
  }

  List<AnalyticsGoalRow> _activeGoalRows(List<AnalyticsGoalRow> rows) {
    final active =
        rows
            .where(
              (row) =>
                  row.active &&
                  row.status == GoalStatus.active &&
                  row.periodStart != null &&
                  row.periodEnd != null,
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    return active;
  }

  Future<_WindowMetric> _computeWindow(
    AnalyticsMetricSpec spec,
    AnalyticsWindow window,
    _AnalyticsSession session,
    AnalyticsProfileSnapshot? profile, {
    required bool isBaseline,
  }) async {
    final input = _MetricInput(
      spec: spec,
      window: window,
      session: session,
      profile: profile,
      isBaseline: isBaseline,
    );
    return switch (spec.id) {
      'M-WRK-01' => _wrk01(input),
      'M-WRK-02' => _wrk02(input),
      'M-WRK-03' => _wrk03(input),
      'M-WRK-04' => _wrk04(input),
      'M-SLP-01' => _slp01(input),
      'M-SLP-02' => _slp02(input),
      'M-NUT-01' => _nut01(input),
      'M-NUT-02' => _nut02(input),
      'M-NUT-03' => _nut03(input),
      'M-NUT-04a' => _nut04(
        input,
        valueOf: (meal) => switch (meal.fiberRichness) {
          MealQualityRating.low => 1,
          MealQualityRating.medium => 2,
          MealQualityRating.high => 3,
          null => null,
        },
        labels: const ['low', 'medium', 'high', 'unknown'],
      ),
      'M-NUT-04b' => _nut04(
        input,
        valueOf: (meal) => switch (meal.proteinSourceQuality) {
          ProteinSourceQuality.low => 1,
          ProteinSourceQuality.mixed => 2,
          ProteinSourceQuality.high => 3,
          null => null,
        },
        labels: const ['low', 'mixed', 'high', 'unknown'],
      ),
      'M-NUT-04c' => _nut04(
        input,
        valueOf: (meal) => switch (meal.waterContent) {
          MealQualityRating.low => 1,
          MealQualityRating.medium => 2,
          MealQualityRating.high => 3,
          null => null,
        },
        labels: const ['low', 'medium', 'high', 'unknown'],
      ),
      'M-HYD-01' => _hyd01(input),
      'M-ECO-01' => _eco01(input),
      'M-ECO-02' => _eco02(input),
      _ => throw StateError('No window evaluator for ${spec.id}'),
    };
  }

  LocalDateRange _range(AnalyticsWindow window) =>
      LocalDateRange(start: window.start, end: window.end);

  // -------------------------------------------------------------------------
  // Workout metrics
  // -------------------------------------------------------------------------

  Future<
    ({
      List<AnalyticsWorkoutSetRow> sets,
      Map<int, AnalyticsWorkoutSessionRow> sessionById,
    })
  >
  _completedStrengthSets(
    LocalDateRange range,
    _AnalyticsSession session,
  ) async {
    final sessions = await session.workoutSessions(range);
    final sessionById = {for (final row in sessions) row.id: row};
    final sets = await session.workoutSets(range);
    final completed = sets
        .where(
          (row) => range.contains(row.localDate) && row.completedAtUtc != null,
        )
        .toList();
    final strengthSets = completed
        .where(
          (row) => isCompletedStrengthSet(
            set: row,
            parent: sessionById[row.workoutLogId],
          ),
        )
        .toList();
    return (sets: strengthSets, sessionById: sessionById);
  }

  Future<_WindowMetric> _wrk01(_MetricInput input) async {
    final range = _range(input.window);
    final sessions = await input.session.workoutSessions(range);
    final strengthSessions = sessions
        .where(
          (row) =>
              range.contains(row.localDate) && row.kind == WorkoutKind.strength,
        )
        .toList();
    final strengthIds = strengthSessions.map((row) => row.id).toSet();
    final sets = await input.session.workoutSets(range);
    final completedSets = sets
        .where(
          (row) =>
              range.contains(row.localDate) &&
              row.completedAtUtc != null &&
              row.exerciseId.isNotEmpty &&
              strengthIds.contains(row.workoutLogId),
        )
        .toList();
    final validSessionIds = completedSets
        .map((row) => row.workoutLogId)
        .toSet();
    final expected = strengthSessions.length;
    final observed = strengthSessions
        .where((row) => validSessionIds.contains(row.id))
        .length;
    final coverage = _recordsCoverage(
      expected: expected,
      observed: observed,
      minimumEvidenceMet: observed >= 2,
    );
    return _WindowMetric(
      coverage: coverage,
      value: observed == 0 ? null : observed,
      components: null,
      actionRefs: strengthSessions
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: 0,
      hasSourceData: expected > 0,
      specialReason: null,
    );
  }

  Future<_WindowMetric> _wrk02(_MetricInput input) async {
    final range = _range(input.window);
    final sessions = await input.session.workoutSessions(range);
    final cardio = sessions
        .where(
          (row) =>
              range.contains(row.localDate) && row.kind == WorkoutKind.cardio,
        )
        .toList();
    final valid = cardio
        .where((row) => row.durationMin != null && row.durationMin! >= 0)
        .toList();
    final totalMinutes = valid.fold<int>(
      0,
      (sum, row) => sum + row.durationMin!,
    );
    final coverage = _recordsCoverage(
      expected: cardio.length,
      observed: valid.length,
      minimumEvidenceMet: valid.length >= 2,
    );
    return _WindowMetric(
      coverage: coverage,
      value: valid.isEmpty ? null : totalMinutes,
      components: cardio.isEmpty ? null : {'session_count': valid.length},
      actionRefs: cardio
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSession,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: 0,
      hasSourceData: cardio.isNotEmpty,
      specialReason: null,
    );
  }

  Future<_WindowMetric> _wrk03(_MetricInput input) async {
    final range = _range(input.window);
    final selected = await _completedStrengthSets(range, input.session);
    final strengthSets = selected.sets;

    final coveredGroups = <String>{};
    final targetGroups = <String>{};
    final supportingGroups = <String>{};
    var observedEntries = 0;
    final observedSessionIds = <int>{};
    for (final set in strengthSets) {
      if (set.exerciseId.isEmpty) {
        continue;
      }
      final mapping = await input.session.exerciseMapping(set.exerciseId);
      if (mapping == null) {
        continue;
      }
      final target = mapping.targetGroupIds
          .where(AnalyticsMetricRegistry.canonicalMuscleGroupIdSet.contains)
          .toSet();
      final supporting = mapping.supportingGroupIds
          .where(AnalyticsMetricRegistry.canonicalMuscleGroupIdSet.contains)
          .toSet();
      final groups = {...target, ...supporting};
      if (groups.isEmpty) {
        continue;
      }
      observedEntries++;
      observedSessionIds.add(set.workoutLogId);
      coveredGroups.addAll(groups);
      targetGroups.addAll(target);
      supportingGroups.addAll(supporting);
    }
    final supportingOnly = supportingGroups.difference(targetGroups);
    final validSessions = observedSessionIds.length;
    final expected = strengthSets.length;
    final coverage = _recordsCoverage(
      expected: expected,
      observed: observedEntries,
      minimumEvidenceMet: validSessions >= 2,
    );
    final coveredSorted = coveredGroups.toList()..sort();
    final targetSorted = targetGroups.toList()..sort();
    final supportingSorted = supportingOnly.toList()..sort();
    final components = expected == 0
        ? null
        : <String, Object?>{
            'group_ids': coveredSorted,
            'target_group_ids': targetSorted,
            'supporting_group_ids': supportingSorted,
            'target_count': targetSorted.length,
            'supporting_count': supportingSorted.length,
            'expected_entries': expected,
            'observed_entries': observedEntries,
            'unresolved_entries': expected - observedEntries,
            'valid_sessions': validSessions,
          };
    return _WindowMetric(
      coverage: coverage,
      value: expected == 0 ? null : coveredGroups.length,
      components: components,
      actionRefs: strengthSets
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSet,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: 0,
      hasSourceData: expected > 0,
      specialReason: null,
    );
  }

  Future<_WindowMetric> _wrk04(_MetricInput input) async {
    final range = _range(input.window);
    final selected = await _completedStrengthSets(range, input.session);
    final strengthSets = selected.sets;

    final loadBearing = <AnalyticsWorkoutSetRow>[];
    final observedLoadBearing = <AnalyticsWorkoutSetRow>[];
    var assistedCount = 0;
    var bodyweightCount = 0;
    var bandCount = 0;
    var noneCount = 0;
    for (final set in strengthSets) {
      switch (set.load.mode) {
        case LoadMode.external:
        case LoadMode.addedBodyweight:
          loadBearing.add(set);
          if (_isValidLoad(set.load) && set.reps != null && set.reps! >= 0) {
            observedLoadBearing.add(set);
          }
        case LoadMode.assisted:
          assistedCount++;
        case LoadMode.bodyweight:
          bodyweightCount++;
        case LoadMode.band:
          bandCount++;
        case LoadMode.none:
          noneCount++;
      }
    }
    var totalReps = 0;
    var totalLoadKg = 0.0;
    var volumeKg = 0.0;
    final validSessionIds = <int>{};
    for (final set in observedLoadBearing) {
      final reps = set.reps!;
      final loadKg = _effectiveLoadKg(set.load);
      totalReps += reps;
      totalLoadKg += loadKg;
      volumeKg += reps * loadKg;
      validSessionIds.add(set.workoutLogId);
    }
    final excludedCount =
        assistedCount + bodyweightCount + bandCount + noneCount;
    final validSessions = validSessionIds.length;
    final coverage = _recordsCoverage(
      expected: loadBearing.length,
      observed: observedLoadBearing.length,
      minimumEvidenceMet: validSessions >= 2 && observedLoadBearing.isNotEmpty,
    );
    final components = strengthSets.isEmpty
        ? null
        : <String, Object?>{
            'sets': observedLoadBearing.length,
            'reps': totalReps,
            'total_load_kg': totalLoadKg,
            'volume_kg': volumeKg,
            'excluded_sets': excludedCount,
            'assisted_sets': assistedCount,
            'bodyweight_sets': bodyweightCount,
            'band_sets': bandCount,
            'none_load_sets': noneCount,
            'invalid_load_bearing_sets':
                loadBearing.length - observedLoadBearing.length,
            'valid_sessions': validSessions,
          };
    final noLoadedSets = strengthSets.isNotEmpty && loadBearing.isEmpty;
    return _WindowMetric(
      coverage: coverage,
      value: observedLoadBearing.isEmpty ? null : _roundHalfUpInt(volumeKg),
      components: components,
      actionRefs: strengthSets
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.workoutSet,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: 0,
      hasSourceData: strengthSets.isNotEmpty,
      specialReason: noLoadedSets ? 'no_loaded_sets' : null,
    );
  }

  bool _isValidLoad(WorkoutLoad load) => isValidStrengthLoad(load);

  double _effectiveLoadKg(WorkoutLoad load) => effectiveStrengthLoadKg(load);

  // -------------------------------------------------------------------------
  // Sleep metrics
  // -------------------------------------------------------------------------

  Future<_WindowMetric> _slp01(_MetricInput input) async {
    final range = _range(input.window);
    final rows = await input.session.sleepNights(range);
    final manual = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.manual &&
              range.contains(row.localNightDate),
        )
        .toList();
    final importedCount = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.imported &&
              range.contains(row.localNightDate),
        )
        .length;
    final selection = _selectSleepNights(manual);
    final target = _sleepTargetRange(input.profile);
    final validNights = selection.selected
        .where(_hasValidSleepDuration)
        .toList();
    final inside = target == null
        ? null
        : validNights
              .where(
                (row) =>
                    row.durationMin! >= target.min &&
                    row.durationMin! <= target.max,
              )
              .length;
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: validNights.length,
    );
    final components = manual.isEmpty
        ? null
        : <String, Object?>{
            'nights_logged': validNights.length,
            'nights_inside_range': inside,
            'duplicate_nights': selection.duplicateNights,
          };
    return _WindowMetric(
      coverage: coverage,
      value: target == null || inside == null || validNights.isEmpty
          ? null
          : inside,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.sleep,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: manual.isNotEmpty,
      specialReason: target == null ? 'no_target' : null,
    );
  }

  Future<_WindowMetric> _slp02(_MetricInput input) async {
    final range = _range(input.window);
    final rows = await input.session.sleepNights(range);
    final manual = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.manual &&
              range.contains(row.localNightDate),
        )
        .toList();
    final importedCount = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.imported &&
              range.contains(row.localNightDate),
        )
        .length;
    final selection = _selectSleepNights(manual);
    final validSleepNights = selection.selected
        .where(_isValidSleepForRecovery)
        .toList();
    final scores = <double>[];
    for (final row in validSleepNights) {
      final score = input.session.recoveryScoreFor(row);
      if (score != null && score >= 0 && score <= 100) {
        scores.add(score);
      }
    }
    final qualities = validSleepNights
        .map((row) => row.qualityScore)
        .whereType<int>()
        .where((value) => value >= 1 && value <= 5)
        .toList();
    final qualityAverage = qualities.isEmpty
        ? null
        : _roundHalfUpDecimal(
            qualities.fold<int>(0, (sum, value) => sum + value) /
                qualities.length,
            1,
          );
    final targetValid = _sleepTargetRange(input.profile) != null;
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: scores.length,
    );
    final components = manual.isEmpty
        ? null
        : <String, Object?>{
            'nights_with_score': scores.length,
            'quality_average': qualityAverage,
            'nights_logged': validSleepNights.length,
            'duplicate_nights': selection.duplicateNights,
          };
    return _WindowMetric(
      coverage: coverage,
      value: targetValid && scores.isNotEmpty
          ? _roundHalfUpDecimal(
              scores.fold<double>(0, (sum, value) => sum + value) /
                  scores.length,
              1,
            )
          : null,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.sleep,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: manual.isNotEmpty,
      specialReason: targetValid ? null : 'no_target',
    );
  }

  ({List<AnalyticsSleepRow> selected, int duplicateNights}) _selectSleepNights(
    List<AnalyticsSleepRow> rows,
  ) {
    final byNight = <LocalDate, AnalyticsSleepRow>{};
    for (final row in rows) {
      final existing = byNight[row.localNightDate];
      if (existing == null || _isLaterSleepRow(row, existing)) {
        byNight[row.localNightDate] = row;
      }
    }
    final selected = byNight.values.toList()
      ..sort((a, b) => a.localNightDate.compareTo(b.localNightDate));
    return (selected: selected, duplicateNights: rows.length - selected.length);
  }

  bool _isLaterSleepRow(
    AnalyticsSleepRow candidate,
    AnalyticsSleepRow current,
  ) {
    final byUpdated = candidate.updatedAtUtc.compareTo(current.updatedAtUtc);
    if (byUpdated != 0) {
      return byUpdated > 0;
    }
    return candidate.id > current.id;
  }

  bool _hasValidSleepDuration(AnalyticsSleepRow row) {
    final duration = row.durationMin;
    return duration != null && duration > 0 && duration <= 1440;
  }

  bool _isValidSleepForRecovery(AnalyticsSleepRow row) {
    if (!row.sleepEndUtc.isAfter(row.sleepStartUtc)) {
      return false;
    }
    final duration = row.durationMin;
    if (duration == null) {
      return true;
    }
    return duration > 0 && duration <= 1440;
  }

  // -------------------------------------------------------------------------
  // Nutrition metrics
  // -------------------------------------------------------------------------

  Future<List<AnalyticsMealRow>> _manualMeals(_MetricInput input) async {
    final range = _range(input.window);
    final rows = await input.session.meals(range);
    return rows
        .where(
          (row) =>
              row.origin == RecordOrigin.manual &&
              range.contains(row.localDate),
        )
        .toList();
  }

  Future<int> _importedMealCount(_MetricInput input) async {
    final range = _range(input.window);
    final rows = await input.session.meals(range);
    return rows
        .where(
          (row) =>
              row.origin == RecordOrigin.imported &&
              range.contains(row.localDate),
        )
        .length;
  }

  int _distinctMealDays(List<AnalyticsMealRow> meals) =>
      meals.map((meal) => meal.localDate).toSet().length;

  Future<_WindowMetric> _nut01(_MetricInput input) async {
    final manual = await _manualMeals(input);
    final importedCount = await _importedMealCount(input);
    final logged = manual.length;
    final tagged = manual.where((meal) => meal.colors.isNotEmpty).toList();
    final taggedCount = tagged.length;
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: _distinctMealDays(manual),
    );
    final mean = taggedCount == 0
        ? null
        : _roundHalfUpDecimal(
            tagged.fold<int>(0, (sum, meal) => sum + meal.colors.length) /
                taggedCount,
            1,
          );
    final components = logged == 0
        ? null
        : <String, Object?>{
            'meals_logged': logged,
            'color_tagged_meals': taggedCount,
            'meals_without_color_tags': logged - taggedCount,
            'share_with_color_tags': logged == 0 ? null : taggedCount / logged,
            for (final color in MealColor.values)
              'share_${_mealColorToken(color)}': taggedCount == 0
                  ? null
                  : tagged.where((meal) => meal.colors.contains(color)).length /
                        taggedCount,
          };
    final noColorTags = logged > 0 && taggedCount == 0;
    return _WindowMetric(
      coverage: coverage,
      value: noColorTags ? null : mean,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.meal,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: logged > 0,
      specialReason: noColorTags ? 'no_color_tags' : null,
    );
  }

  Future<_WindowMetric> _nut02(_MetricInput input) async {
    final manual = await _manualMeals(input);
    final importedCount = await _importedMealCount(input);
    final logged = manual.length;
    final tagged = manual.where((meal) => meal.colors.isNotEmpty).toList();
    final taggedCount = tagged.length;
    final countThreePlus = tagged
        .where((meal) => meal.colors.length >= 3)
        .length;
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: _distinctMealDays(manual),
    );
    final components = logged == 0
        ? null
        : <String, Object?>{
            'meals_logged': logged,
            'color_tagged_meals': taggedCount,
            'meals_with_three_plus_colors': countThreePlus,
            'share_with_three_plus_colors': taggedCount == 0
                ? null
                : countThreePlus / taggedCount,
            'share_of_logged_meals': logged == 0
                ? null
                : countThreePlus / logged,
          };
    final noColorTags = logged > 0 && taggedCount == 0;
    return _WindowMetric(
      coverage: coverage,
      value: noColorTags ? null : countThreePlus,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.meal,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: logged > 0,
      specialReason: noColorTags ? 'no_color_tags' : null,
    );
  }

  Future<_WindowMetric> _nut03(_MetricInput input) async {
    final manual = await _manualMeals(input);
    final importedCount = await _importedMealCount(input);
    final logged = manual.length;
    var whole = 0;
    var minimally = 0;
    var ultra = 0;
    var unknown = 0;
    for (final meal in manual) {
      switch (meal.processingLevel) {
        case ProcessingLevel.whole:
          whole++;
        case ProcessingLevel.minimallyProcessed:
          minimally++;
        case ProcessingLevel.ultraProcessed:
          ultra++;
        case null:
          unknown++;
      }
    }
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: _distinctMealDays(manual),
    );
    double? share(int count) => logged == 0 ? null : count / logged;
    final components = logged == 0
        ? null
        : <String, Object?>{
            'whole': whole,
            'minimally_processed': minimally,
            'ultra_processed': ultra,
            'unknown': unknown,
            'whole_share': share(whole),
            'minimally_processed_share': share(minimally),
            'ultra_processed_share': share(ultra),
            'unknown_share': share(unknown),
            'meals_logged': logged,
          };
    return _WindowMetric(
      coverage: coverage,
      value: logged == 0 ? null : ultra / logged,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.meal,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: logged > 0,
      specialReason: null,
    );
  }

  Future<_WindowMetric> _nut04(
    _MetricInput input, {
    required int? Function(AnalyticsMealRow meal) valueOf,
    required List<String> labels,
  }) async {
    final manual = await _manualMeals(input);
    final importedCount = await _importedMealCount(input);
    final logged = manual.length;
    final values = <int>[];
    final ratedMeals = <AnalyticsMealRow>[];
    for (final meal in manual) {
      final value = valueOf(meal);
      if (value != null) {
        values.add(value);
        ratedMeals.add(meal);
      }
    }
    final counts = List<int>.filled(labels.length, 0);
    for (final meal in manual) {
      final value = valueOf(meal);
      if (value == null) {
        counts[labels.length - 1]++;
      } else if (value >= 1 && value <= labels.length - 1) {
        counts[value - 1]++;
      }
    }
    final ratedCount = values.length;
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: _distinctMealDays(ratedMeals),
    );
    final components = logged == 0
        ? null
        : <String, Object?>{
            for (var i = 0; i < labels.length; i++) labels[i]: counts[i],
            for (var i = 0; i < labels.length - 1; i++)
              '${labels[i]}_share': ratedCount == 0
                  ? null
                  : counts[i] / ratedCount,
            'unknown_share': logged == 0 ? null : counts.last / logged,
            'rated_meals': ratedCount,
            'meals_logged': logged,
          };
    final noRatings = logged > 0 && ratedCount == 0;
    return _WindowMetric(
      coverage: coverage,
      value: ratedCount == 0
          ? null
          : _roundHalfUpDecimal(
              values.fold<int>(0, (sum, value) => sum + value) / ratedCount,
              1,
            ),
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.meal,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: logged > 0,
      specialReason: noRatings ? 'no_ratings' : null,
    );
  }

  String _mealColorToken(MealColor color) => switch (color) {
    MealColor.red => 'red',
    MealColor.orangeYellow => 'orange_yellow',
    MealColor.green => 'green',
    MealColor.bluePurple => 'blue_purple',
    MealColor.whiteBrown => 'white_brown',
  };

  // -------------------------------------------------------------------------
  // Hydration metric
  // -------------------------------------------------------------------------

  Future<_WindowMetric> _hyd01(_MetricInput input) async {
    final range = _range(input.window);
    final rows = await input.session.waterLogs(range);
    final manual = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.manual &&
              range.contains(row.localDate),
        )
        .toList();
    final importedCount = rows
        .where(
          (row) =>
              row.origin == RecordOrigin.imported &&
              range.contains(row.localDate),
        )
        .length;
    final dayTotals = <LocalDate, int>{};
    for (final row in manual) {
      dayTotals[row.localDate] = (dayTotals[row.localDate] ?? 0) + row.cups;
    }
    final target = _waterTargetCups(input.profile);
    final hits = target == null
        ? null
        : dayTotals.values.where((cups) => cups >= target).length;
    final cupsTotal = dayTotals.values.fold<int>(0, (sum, cups) => sum + cups);
    final coverage = _calendarCoverage(
      expected: input.window.dayCount,
      observed: dayTotals.length,
    );
    final components = manual.isEmpty
        ? null
        : <String, Object?>{
            'cups_total': cupsTotal,
            'target_cups': target,
            'days_logged': dayTotals.length,
            'days_target_hit': hits,
          };
    return _WindowMetric(
      coverage: coverage,
      value: target == null || hits == null || dayTotals.isEmpty ? null : hits,
      components: components,
      actionRefs: manual
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.water,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: importedCount,
      hasSourceData: manual.isNotEmpty,
      specialReason: target == null ? 'no_target' : null,
    );
  }

  // -------------------------------------------------------------------------
  // Economy metrics (domain outputs consumed, never recomputed)
  // -------------------------------------------------------------------------

  Future<_WindowMetric> _eco01(_MetricInput input) async {
    if (input.isBaseline) {
      final balance = await input.session.readBalance(input.window.end);
      return _WindowMetric(
        coverage: balance == null
            ? _authoritativeCoverage(readable: false, minimumMet: false)
            : _authoritativeCoverage(readable: true, minimumMet: true),
        value: balance?.balance,
        components: null,
        actionRefs: const [],
        importedCount: 0,
        hasSourceData: balance != null,
        specialReason: balance == null ? 'source_unreadable' : null,
      );
    }
    final range = _range(input.window);
    final ledgerRows = await input.session.ledgerEntries(range);
    final entries = ledgerRows
        .where((row) => range.contains(row.localDate))
        .toList();
    final balance = await input.session.readBalance(input.window.end);
    var earned = 0;
    var spent = 0;
    for (final entry in entries) {
      if (entry.amount > 0) {
        earned += entry.amount;
      } else {
        spent -= entry.amount;
      }
    }
    final components = <String, Object?>{
      'earned_in_window': earned,
      'spent_in_window': spent,
      'net_in_window': earned - spent,
      'entry_count': entries.length,
    };
    if (balance == null) {
      return _WindowMetric(
        coverage: _authoritativeCoverage(readable: false, minimumMet: false),
        value: null,
        components: components,
        actionRefs: entries
            .map(
              (row) => AnalyticsSourceRef(
                type: AnalyticsRefType.zenTransaction,
                sourceId: row.id,
              ),
            )
            .toList(),
        importedCount: 0,
        hasSourceData: false,
        specialReason: 'source_unreadable',
      );
    }
    return _WindowMetric(
      coverage: _authoritativeCoverage(readable: true, minimumMet: true),
      value: balance.balance,
      components: components,
      actionRefs: entries
          .map(
            (row) => AnalyticsSourceRef(
              type: AnalyticsRefType.zenTransaction,
              sourceId: row.id,
            ),
          )
          .toList(),
      importedCount: 0,
      hasSourceData: true,
      specialReason: null,
    );
  }

  Future<_WindowMetric> _eco02(_MetricInput input) async {
    final scoreboard = await input.session.readScoreboard(input.window.end);
    if (scoreboard == null) {
      return const _WindowMetric(
        coverage: AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        value: null,
        components: null,
        actionRefs: [],
        importedCount: 0,
        hasSourceData: false,
        specialReason: 'source_unreadable',
      );
    }
    final hasWorkoutData =
        scoreboard.lastWorkoutLocalDate != null ||
        scoreboard.currentWorkoutStreak > 0;
    if (!hasWorkoutData) {
      return const _WindowMetric(
        coverage: AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.empty,
          minimumMet: false,
        ),
        value: null,
        components: null,
        actionRefs: [],
        importedCount: 0,
        hasSourceData: false,
        specialReason: null,
      );
    }
    return _WindowMetric(
      coverage: _authoritativeCoverage(readable: true, minimumMet: true),
      value: scoreboard.currentWorkoutStreak,
      components: <String, Object?>{
        'last_workout_local_date': scoreboard.lastWorkoutLocalDate?.iso8601,
      },
      actionRefs: const [],
      importedCount: 0,
      hasSourceData: true,
      specialReason: null,
    );
  }

  // -------------------------------------------------------------------------
  // Goal metric (D-08 domain output consumed)
  // -------------------------------------------------------------------------

  Future<_Evaluated> _computeGoalMetric(
    AnalyticsMetricSpec spec,
    _AnalyticsSession session, {
    required bool includeProvenance,
  }) async {
    final fallbackWindow = AnalyticsWindows.week(session.today).current;
    final rows = await session.goalRows(activeOnly: true);
    final active = _activeGoalRows(rows);
    if (active.isEmpty) {
      final insight = await _finalize(
        spec: spec,
        window: fallbackWindow,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'no_goal',
        actionRefs: const [],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: false);
    }
    if (active.length > 1) {
      final insight = await _finalize(
        spec: spec,
        window: fallbackWindow,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'invalid_goal',
        actionRefs: const [],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }
    final row = active.first;
    final goalRef = AnalyticsSourceRef(
      type: AnalyticsRefType.goal,
      sourceId: row.id,
    );
    AnalyticsGoalProgress? output;
    try {
      output = await session.readActiveGoal(session.today);
    } catch (_) {
      output = null;
    }
    if (output == null) {
      final window =
          _goalWindow(
            row.period,
            row.periodStart,
            row.periodEnd,
            session.today,
          ) ??
          fallbackWindow;
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'source_unreadable',
        actionRefs: [goalRef],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }
    if (output.status != GoalStatus.active) {
      final window =
          _goalWindow(
            output.period ?? row.period,
            output.periodStart ?? row.periodStart,
            output.periodEnd ?? row.periodEnd,
            session.today,
          ) ??
          fallbackWindow;
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'no_goal',
        actionRefs: const [],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: false);
    }
    if (output.goalId != row.id) {
      final window =
          _goalWindow(
            output.period ?? row.period,
            output.periodStart ?? row.periodStart,
            output.periodEnd ?? row.periodEnd,
            session.today,
          ) ??
          fallbackWindow;
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'invalid_goal',
        actionRefs: [goalRef],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }

    final period = output.period ?? row.period;
    final periodStart = output.periodStart ?? row.periodStart;
    final periodEnd = output.periodEnd ?? row.periodEnd;
    final targetValue = output.targetValue ?? row.targetValue;
    final currentValue = output.currentValue ?? row.currentValue;
    final metricKey = output.metricKey ?? row.metricKey;
    final unit = output.unit ?? row.unit;
    final grain = _goalPeriodGrain(period);
    final window = _goalWindow(period, periodStart, periodEnd, session.today);
    final validGoal =
        grain != null &&
        window != null &&
        targetValue != null &&
        targetValue > 0 &&
        metricKey != null &&
        metricKey.isNotEmpty;
    if (!validGoal) {
      final insight = await _finalize(
        spec: spec,
        window: window ?? fallbackWindow,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'invalid_goal',
        actionRefs: [goalRef],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }
    final target = AnalyticsTarget.value(
      value: targetValue,
      unit: unit == null || unit.isEmpty ? 'goal_units' : unit,
      source: 'goal',
      sourceId: row.id,
      metricId: metricKey,
    );
    if (output.progress == null) {
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: <String, Object?>{
          'goal_type': row.type.name,
          'current': currentValue,
          'target': targetValue,
          'period': period,
          'goal_id': row.id,
          'metric_key': metricKey,
        },
        baseline: null,
        target: target,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: output.reasonCode ?? 'goal_progress_unknown',
        actionRefs: [goalRef],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }
    final progress = output.progress!;
    if (progress < 0 || progress > 1) {
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: null,
        baseline: null,
        target: target,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.insufficient,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.insufficientData,
        reasonCode: 'invalid_goal',
        actionRefs: [goalRef],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: true);
    }
    final insight = await _finalize(
      spec: spec,
      window: window,
      value: progress,
      components: <String, Object?>{
        'goal_type': row.type.name,
        'current': currentValue,
        'target': targetValue,
        'period': period,
        'goal_id': row.id,
        'metric_key': metricKey,
      },
      baseline: null,
      target: target,
      delta: null,
      deltaPercent: null,
      direction: null,
      coverage: _authoritativeCoverage(readable: true, minimumMet: true),
      displayState: AnalyticsDisplayState.ready,
      reasonCode: null,
      actionRefs: [goalRef],
      importedCount: 0,
      session: session,
      includeProvenance: includeProvenance,
    );
    return _Evaluated(insight, hasSourceData: true);
  }

  AnalyticsGrain? _goalPeriodGrain(String? period) => switch (period) {
    'day' => AnalyticsGrain.day,
    'week' => AnalyticsGrain.week,
    'month' => AnalyticsGrain.month,
    _ => null,
  };

  AnalyticsWindow? _goalWindow(
    String? period,
    LocalDate? periodStart,
    LocalDate? periodEnd,
    LocalDate today,
  ) {
    final grain = _goalPeriodGrain(period);
    if (grain == null || periodStart == null || periodEnd == null) {
      return null;
    }
    if (periodStart.isAfter(periodEnd) || today.isBefore(periodStart)) {
      return null;
    }
    final end = today.isBefore(periodEnd) ? today : periodEnd;
    final partial = today.isBefore(periodEnd);
    return AnalyticsWindow(
      grain: grain,
      start: periodStart,
      end: end,
      partial: partial,
    );
  }

  // -------------------------------------------------------------------------
  // Avatar metric (D-06 domain output consumed)
  // -------------------------------------------------------------------------

  Future<_Evaluated> _computeAvatarMetric(
    AnalyticsMetricSpec spec,
    AnalyticsGrain grain,
    _AnalyticsSession session, {
    required bool includeProvenance,
  }) async {
    final window = AnalyticsWindows.forGrain(grain, session.today).current;
    final state = await session.readAvatarState(session.today);
    if (state == null) {
      final insight = await _finalize(
        spec: spec,
        window: window,
        value: null,
        components: null,
        baseline: null,
        target: null,
        delta: null,
        deltaPercent: null,
        direction: null,
        coverage: const AnalyticsCoverage(
          mode: AnalyticsCoverageMode.authoritative,
          observed: null,
          expected: null,
          ratio: null,
          status: AnalyticsCoverageStatus.empty,
          minimumMet: false,
        ),
        displayState: AnalyticsDisplayState.empty,
        reasonCode: 'no_avatar_state',
        actionRefs: const [],
        importedCount: 0,
        session: session,
        includeProvenance: includeProvenance,
      );
      return _Evaluated(insight, hasSourceData: false);
    }
    final stability = state.zenStability;
    final known =
        stability.isKnown && stability.score! >= 0 && stability.score! <= 100;
    final components = <String, Object?>{
      'stage': state.stage,
      'muscle_definition': state.muscleDefinition.toJson(),
      'posture_lightness': state.postureLightness.toJson(),
      'coat_luster': state.coatLuster.toJson(),
      'mental_vitality': state.mentalVitality.toJson(),
      'zen_aura': state.zenAura.toJson(),
      'four_dimension_balance': (state.fourDimensionBalance ?? state.zenAura)
          .toJson(),
      if (state.hydration != null) 'hydration': state.hydration!.toJson(),
      if (state.asOfLocalDate != null)
        'as_of_local_date': state.asOfLocalDate!.iso8601,
    };
    final insight = await _finalize(
      spec: spec,
      window: window,
      value: known ? stability.score : null,
      components: components,
      baseline: null,
      target: null,
      delta: null,
      deltaPercent: null,
      direction: null,
      coverage: known
          ? _authoritativeCoverage(readable: true, minimumMet: true)
          : const AnalyticsCoverage(
              mode: AnalyticsCoverageMode.authoritative,
              observed: null,
              expected: null,
              ratio: null,
              status: AnalyticsCoverageStatus.insufficient,
              minimumMet: false,
            ),
      displayState: known
          ? AnalyticsDisplayState.ready
          : AnalyticsDisplayState.insufficientData,
      reasonCode: known ? null : 'incomplete_dimensions',
      actionRefs: const [],
      importedCount: 0,
      session: session,
      includeProvenance: includeProvenance,
    );
    return _Evaluated(insight, hasSourceData: true);
  }

  // -------------------------------------------------------------------------
  // Coverage meta metric (M-COV-01)
  // -------------------------------------------------------------------------

  Future<_Evaluated> _computeCoverageMeta(
    AnalyticsMetricSpec spec,
    AnalyticsGrain grain,
    _AnalyticsSession session, {
    required bool includeProvenance,
  }) async {
    final window = AnalyticsWindows.forGrain(grain, session.today).current;
    final perMetric = <String, Object?>{};
    final activeMetrics = <String>[];
    final reportableMetrics = <String>[];
    final contributions = <String, double>{};
    final families = <String, List<String>>{};

    for (final subSpec in AnalyticsMetricRegistry.metrics) {
      if (subSpec.id == 'M-COV-01') {
        continue;
      }
      families.putIfAbsent(subSpec.family, () => []).add(subSpec.id);
      final evaluated = await _queryMetricInternal(
        subSpec,
        grain,
        session,
        includeProvenance: false,
      );
      final insight = evaluated.insight;
      final reason = insight.reasonCode;
      final active =
          evaluated.hasSourceData &&
          reason != 'no_goal' &&
          reason != 'source_unreadable';
      final contribution = active ? _coverageContribution(insight) : 0.0;
      if (active) {
        activeMetrics.add(subSpec.id);
        contributions[subSpec.id] = contribution;
      }
      if (insight.displayState == AnalyticsDisplayState.ready ||
          insight.displayState == AnalyticsDisplayState.noBaseline) {
        reportableMetrics.add(subSpec.id);
      }
      perMetric[subSpec.id] = <String, Object?>{
        'mode': insight.coverage.mode.token,
        'observed': insight.coverage.observed,
        'expected': insight.coverage.expected,
        'ratio': insight.coverage.ratio,
        'status': insight.coverage.status.token,
        'minimum_met': insight.coverage.minimumMet,
        'display_state': insight.displayState.token,
        'reason_code': reason,
        'active': active,
        'contribution': active ? contribution : null,
      };
    }

    final perDomain = <String, Object?>{};
    final activeDomainRatios = <double>[];
    for (final entry in families.entries) {
      final activeInFamily = entry.value
          .where(contributions.containsKey)
          .toList();
      final familyRatio = activeInFamily.isEmpty
          ? null
          : activeInFamily
                    .map((id) => contributions[id]!)
                    .fold<double>(0, (sum, value) => sum + value) /
                activeInFamily.length;
      if (familyRatio != null) {
        activeDomainRatios.add(familyRatio);
      }
      perDomain[entry.key] = <String, Object?>{
        'metrics': entry.value,
        'active_metrics': activeInFamily,
        'reportable_metrics': entry.value
            .where(reportableMetrics.contains)
            .toList(),
        'coverage_ratio': familyRatio,
      };
    }
    final activeDomainCount = activeDomainRatios.length;
    final value = activeDomainCount == 0
        ? null
        : activeDomainRatios.fold<double>(0, (sum, value) => sum + value) /
              activeDomainCount;
    final coverage = const AnalyticsCoverage(
      mode: AnalyticsCoverageMode.meta,
      observed: null,
      expected: null,
      ratio: null,
      status: AnalyticsCoverageStatus.notApplicable,
      minimumMet: false,
    );
    final components = <String, Object?>{
      'per_metric_coverage': perMetric,
      'per_domain_coverage': perDomain,
      'active_metrics': activeMetrics,
      'reportable_metrics': reportableMetrics,
      'active_domain_count': activeDomainCount,
      'active_metric_count': activeMetrics.length,
    };
    final insight = await _finalize(
      spec: spec,
      window: window,
      value: value,
      components: components,
      baseline: null,
      target: null,
      delta: null,
      deltaPercent: null,
      direction: null,
      coverage: coverage,
      displayState: activeDomainCount == 0
          ? AnalyticsDisplayState.empty
          : AnalyticsDisplayState.ready,
      reasonCode: null,
      actionRefs: const [],
      importedCount: 0,
      session: session,
      includeProvenance: includeProvenance,
    );
    return _Evaluated(insight, hasSourceData: activeDomainCount > 0);
  }

  double _coverageContribution(AnalyticsInsight insight) {
    final ratio = insight.coverage.ratio;
    if (ratio != null) {
      return ratio.clamp(0.0, 1.0).toDouble();
    }
    if (insight.coverage.minimumMet) {
      return 1.0;
    }
    if (insight.displayState == AnalyticsDisplayState.ready ||
        insight.displayState == AnalyticsDisplayState.noBaseline) {
      return 1.0;
    }
    return 0.0;
  }

  // -------------------------------------------------------------------------
  // Finalization and helpers
  // -------------------------------------------------------------------------

  Future<AnalyticsInsight> _finalize({
    required AnalyticsMetricSpec spec,
    required AnalyticsWindow window,
    required num? value,
    required Map<String, Object?>? components,
    required AnalyticsBaseline? baseline,
    required AnalyticsTarget? target,
    required num? delta,
    required double? deltaPercent,
    required AnalyticsDirection? direction,
    required AnalyticsCoverage coverage,
    required AnalyticsDisplayState displayState,
    required String? reasonCode,
    required List<AnalyticsSourceRef> actionRefs,
    required int importedCount,
    required _AnalyticsSession session,
    required bool includeProvenance,
  }) async {
    var contextRows = <AnalyticsUsageContextRow>[];
    var refs = <AnalyticsSourceRef>[];
    if (includeProvenance) {
      final unique = <AnalyticsSourceRef>[];
      final seen = <AnalyticsSourceRef>{};
      for (final ref in actionRefs) {
        if (seen.add(ref)) {
          unique.add(ref);
        }
      }
      refs = unique;
      try {
        final profile = await session.profile();
        if (profile?.usageEventsOptIn == true) {
          final range = LocalDateRange(start: window.start, end: window.end);
          final rows = await session.usageContext(range);
          final seenEvents = <int>{};
          for (final row in rows) {
            if (!range.contains(row.localDate)) {
              continue;
            }
            if (seenEvents.add(row.id)) {
              contextRows.add(row);
            }
          }
        }
      } catch (_) {
        contextRows = [];
      }
      if (refs.isNotEmpty || contextRows.isNotEmpty) {
        final contextRefs = contextRows
            .map(
              (row) => AnalyticsSourceRef(
                type: AnalyticsRefType.usageEvent,
                sourceId: row.id,
              ),
            )
            .toList();
        final allRefs = <AnalyticsSourceRef>[...refs, ...contextRefs];
        try {
          final batch = await session.resolveProvenance(allRefs);
          final missing = batch.missingRefs.toSet();
          refs = refs.where((ref) => !missing.contains(ref)).toList();
          contextRows = contextRows
              .where(
                (row) => !missing.contains(
                  AnalyticsSourceRef(
                    type: AnalyticsRefType.usageEvent,
                    sourceId: row.id,
                  ),
                ),
              )
              .toList();
        } catch (_) {
          // Best-effort verification: direct in-window source refs remain
          // valid, and context refs are already consent-gated.
        }
      }
    }
    refs.sort((a, b) {
      final byId = a.sourceId.compareTo(b.sourceId);
      if (byId != 0) {
        return byId;
      }
      return a.type.index.compareTo(b.type.index);
    });
    final actionRefCount = refs.length;
    final cappedActionRefs = refs.length > analyticsActionRefLimit
        ? refs.sublist(0, analyticsActionRefLimit)
        : refs;
    contextRows.sort((a, b) => a.id.compareTo(b.id));
    final contextRefs = contextRows
        .take(analyticsContextRefLimit)
        .map(
          (row) => AnalyticsContextRef(
            eventId: row.id,
            screenId: row.screenId,
            localDate: row.localDate,
          ),
        )
        .toList(growable: false);

    return AnalyticsInsight(
      schemaVersion: analyticsInsightSchemaVersion,
      insightId: _insightId(
        spec: spec,
        window: window,
        baseline: baseline,
        target: target,
      ),
      metricId: spec.id,
      window: window,
      value: value,
      unit: spec.unit,
      valueComponents: components,
      baseline: baseline,
      target: target,
      delta: delta,
      deltaPercent: deltaPercent,
      direction: direction,
      improvementSign: spec.improvementSign,
      coverage: coverage,
      actionRefs: cappedActionRefs,
      actionRefCount: actionRefCount,
      contextRefs: contextRefs,
      copyKey: _copyKey(spec.id, displayState, baseline),
      displayState: displayState,
      reasonCode: reasonCode,
      generatedAt: session.generatedAtUtc,
      primaryOrigin: analyticsPrimaryOrigin,
      importedSourceRowCount: importedCount,
    );
  }

  String _insightId({
    required AnalyticsMetricSpec spec,
    required AnalyticsWindow window,
    required AnalyticsBaseline? baseline,
    required AnalyticsTarget? target,
  }) {
    final baselineToken = baseline == null
        ? 'none'
        : '${baseline.kind}:${baseline.window.grain.token}:'
              '${baseline.window.start.iso8601}:${baseline.window.end.iso8601}:'
              '${baseline.window.partial}';
    final targetToken = target == null ? 'null' : jsonEncode(target.toJson());
    final canonical = [
      'schema=$analyticsInsightSchemaVersion',
      'metric=${spec.id}',
      'grain=${window.grain.token}',
      'start=${window.start.iso8601}',
      'end=${window.end.iso8601}',
      'partial=${window.partial}',
      'baseline=$baselineToken',
      'target=$targetToken',
    ].join('|');
    return 'sha1:${sha1.convert(utf8.encode(canonical))}';
  }

  String _copyKey(
    String metricId,
    AnalyticsDisplayState displayState,
    AnalyticsBaseline? baseline,
  ) {
    return switch (displayState) {
      AnalyticsDisplayState.ready =>
        baseline != null
            ? 'insight.$metricId.vs_previous'
            : 'insight.$metricId.current',
      AnalyticsDisplayState.insufficientData =>
        'insight.$metricId.insufficient_data',
      AnalyticsDisplayState.noBaseline => 'insight.$metricId.no_baseline',
      AnalyticsDisplayState.empty => 'insight.$metricId.empty',
    };
  }

  AnalyticsDirection _directionFor(num delta) {
    if (delta is int) {
      if (delta > 0) {
        return AnalyticsDirection.up;
      }
      if (delta < 0) {
        return AnalyticsDirection.down;
      }
      return AnalyticsDirection.stable;
    }
    final value = delta.toDouble();
    if (value.abs() < 1e-9) {
      return AnalyticsDirection.stable;
    }
    return value > 0 ? AnalyticsDirection.up : AnalyticsDirection.down;
  }

  AnalyticsCoverage _calendarCoverage({
    required int expected,
    required int observed,
  }) {
    final ratio = expected == 0 ? null : observed / expected;
    final gateMet =
        expected > 0 &&
        ratio != null &&
        ratio >= 0.5 &&
        observed >= (0.5 * expected).ceil();
    final status = expected == 0
        ? AnalyticsCoverageStatus.empty
        : ratio! >= 0.8
        ? AnalyticsCoverageStatus.complete
        : ratio >= 0.5
        ? AnalyticsCoverageStatus.partial
        : AnalyticsCoverageStatus.insufficient;
    return AnalyticsCoverage(
      mode: AnalyticsCoverageMode.calendar,
      observed: observed,
      expected: expected,
      ratio: ratio,
      status: status,
      minimumMet: gateMet,
    );
  }

  AnalyticsCoverage _recordsCoverage({
    required int expected,
    required int observed,
    required bool minimumEvidenceMet,
  }) => buildRecordsCoverage(
    expected: expected,
    observed: observed,
    minimumEvidenceMet: minimumEvidenceMet,
  );

  AnalyticsCoverage _authoritativeCoverage({
    required bool readable,
    required bool minimumMet,
  }) {
    return AnalyticsCoverage(
      mode: AnalyticsCoverageMode.authoritative,
      observed: null,
      expected: null,
      ratio: null,
      status: readable
          ? (minimumMet
                ? AnalyticsCoverageStatus.complete
                : AnalyticsCoverageStatus.insufficient)
          : AnalyticsCoverageStatus.insufficient,
      minimumMet: readable && minimumMet,
    );
  }

  ({int min, int max})? _sleepTargetRange(AnalyticsProfileSnapshot? profile) {
    final min = profile?.sleepTargetMin;
    final max = profile?.sleepTargetMax;
    if (min == null || max == null || min <= 0 || max < min) {
      return null;
    }
    return (min: min, max: max);
  }

  int? _waterTargetCups(AnalyticsProfileSnapshot? profile) {
    final target = profile?.waterTargetCups;
    if (target == null || target <= 0) {
      return null;
    }
    return target;
  }

  int _roundHalfUpInt(num value) => roundHalfUpInt(value);

  double _roundHalfUpDecimal(num value, int places) {
    var factor = 1;
    for (var i = 0; i < places; i++) {
      factor *= 10;
    }
    final scaled = value * factor;
    final rounded = scaled >= 0
        ? (scaled + 0.5).floor()
        : -((-scaled + 0.5).floor());
    return rounded / factor;
  }
}

final class _AnalyticsSession {
  _AnalyticsSession(this.engine, this.today)
    : generatedAtUtc = engine.localDayService.nowUtc().toUtc();

  final AnalyticsEngine engine;
  final LocalDate today;
  final DateTime generatedAtUtc;

  Future<AnalyticsProfileSnapshot?>? _profile;
  final Map<String, Future<List<AnalyticsWorkoutSessionRow>>> _workoutSessions =
      {};
  final Map<String, Future<List<AnalyticsWorkoutSetRow>>> _workoutSets = {};
  final Map<String, Future<List<AnalyticsMealRow>>> _meals = {};
  final Map<String, Future<List<AnalyticsSleepRow>>> _sleepNights = {};
  final Map<String, Future<List<AnalyticsWaterRow>>> _waterLogs = {};
  final Map<String, Future<List<AnalyticsLedgerRow>>> _ledgerEntries = {};
  final Map<String, Future<List<AnalyticsUsageContextRow>>> _usageContext = {};
  final Map<String, Future<List<AnalyticsGoalRow>>> _goalRows = {};
  final Map<String, Future<ZenLedgerBalance?>> _balances = {};
  final Map<String, Future<ZenScoreboard?>> _scoreboards = {};
  final Map<String, Future<AnalyticsAvatarState?>> _avatarStates = {};
  final Map<String, Future<AnalyticsGoalProgress?>> _activeGoals = {};
  final Map<String, Future<AnalyticsExerciseMapping?>> _exerciseMappings = {};

  Future<AnalyticsProfileSnapshot?> profile() =>
      _profile ??= engine.source.readProfileSnapshot();

  Future<List<AnalyticsWorkoutSessionRow>> workoutSessions(
    LocalDateRange range,
  ) => _workoutSessions.putIfAbsent(
    range.toString(),
    () => engine.source.readWorkoutSessions(range: range),
  );

  Future<List<AnalyticsWorkoutSetRow>> workoutSets(LocalDateRange range) =>
      _workoutSets.putIfAbsent(
        range.toString(),
        () => engine.source.readWorkoutSets(range: range),
      );

  Future<List<AnalyticsMealRow>> meals(LocalDateRange range) =>
      _meals.putIfAbsent(
        range.toString(),
        () => engine.source.readMeals(range: range),
      );

  Future<List<AnalyticsSleepRow>> sleepNights(LocalDateRange range) =>
      _sleepNights.putIfAbsent(
        range.toString(),
        () => engine.source.readSleepNights(range: range),
      );

  Future<List<AnalyticsWaterRow>> waterLogs(LocalDateRange range) =>
      _waterLogs.putIfAbsent(
        range.toString(),
        () => engine.source.readWaterLogs(range: range),
      );

  Future<List<AnalyticsLedgerRow>> ledgerEntries(LocalDateRange range) =>
      _ledgerEntries.putIfAbsent(
        range.toString(),
        () => engine.source.readLedgerEntries(range: range),
      );

  Future<List<AnalyticsGoalRow>> goalRows({bool? activeOnly}) {
    final key = activeOnly == true ? 'active' : 'all';
    return _goalRows.putIfAbsent(
      key,
      () => engine.source.readGoalRows(activeOnly: activeOnly),
    );
  }

  Future<List<AnalyticsUsageContextRow>> usageContext(LocalDateRange range) =>
      _usageContext.putIfAbsent(
        range.toString(),
        () => engine.source.readUsageContext(range: range),
      );

  Future<ZenLedgerBalance?> readBalance(LocalDate through) =>
      _balances.putIfAbsent(
        through.iso8601,
        () => engine.domainOutputs.readBalance(through: through),
      );

  Future<ZenScoreboard?> readScoreboard(LocalDate asOf) =>
      _scoreboards.putIfAbsent(
        asOf.iso8601,
        () => engine.domainOutputs.readScoreboard(today: asOf),
      );

  Future<AnalyticsAvatarState?> readAvatarState(LocalDate asOf) =>
      _avatarStates.putIfAbsent(
        asOf.iso8601,
        () => engine.domainOutputs.readAvatarState(asOf: asOf),
      );

  Future<AnalyticsGoalProgress?> readActiveGoal(LocalDate asOf) =>
      _activeGoals.putIfAbsent(
        asOf.iso8601,
        () => engine.domainOutputs.readActiveGoal(today: asOf),
      );

  double? recoveryScoreFor(AnalyticsSleepRow night) =>
      engine.domainOutputs.recoveryScoreFor(night);

  Future<AnalyticsExerciseMapping?> exerciseMapping(String exerciseId) =>
      _exerciseMappings.putIfAbsent(
        exerciseId,
        () => engine.domainOutputs.readExerciseMapping(exerciseId),
      );

  Future<AnalyticsProvenanceBatch> resolveProvenance(
    Iterable<AnalyticsSourceRef> refs,
  ) => engine.source.resolveProvenance(refs);
}

final class _MetricInput {
  const _MetricInput({
    required this.spec,
    required this.window,
    required this.session,
    required this.profile,
    required this.isBaseline,
  });

  final AnalyticsMetricSpec spec;
  final AnalyticsWindow window;
  final _AnalyticsSession session;
  final AnalyticsProfileSnapshot? profile;
  final bool isBaseline;
}

final class _WindowMetric {
  const _WindowMetric({
    required this.coverage,
    required this.value,
    required this.components,
    required this.actionRefs,
    required this.importedCount,
    required this.hasSourceData,
    required this.specialReason,
  });

  final AnalyticsCoverage coverage;
  final num? value;
  final Map<String, Object?>? components;
  final List<AnalyticsSourceRef> actionRefs;
  final int importedCount;
  final bool hasSourceData;
  final String? specialReason;

  bool get reportable =>
      specialReason == null &&
      hasSourceData &&
      coverage.minimumMet &&
      value != null;
}

final class _Evaluated {
  const _Evaluated(this.insight, {required this.hasSourceData});

  final AnalyticsInsight insight;
  final bool hasSourceData;
}

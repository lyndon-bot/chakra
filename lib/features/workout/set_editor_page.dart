/// Form for logging or editing one actual/planned workout set.
///
/// Actual values are entered by the user; targets are never copied into the
/// draft automatically. Incomplete sets are allowed (`completedAtUtc` null).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../domain/workout/set_timing.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'exercise_library_page.dart';
import 'widgets/manual_duration_stopwatch.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_previous_performance.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Logs a new set or edits an existing one.
class SetEditorPage extends StatefulWidget {
  /// Creates the set editor.
  const SetEditorPage({
    super.key,
    required this.sessionRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    required this.sessionId,
    required this.localDate,
    this.existingSet,
    this.fixedExerciseId,
    this.blockItemId,
    this.roundIndex,
    this.blockType,
    this.blockRounds,
    this.suggestedSetIndex = 0,
    this.setTimingClock,
  });

  /// Session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Exercise library repository for ad-hoc selection.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared D-07 local-day service for completion timestamps.
  final LocalDayService localDayService;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Owning session ID.
  final int sessionId;

  /// Captured local date for a new set.
  final LocalDate localDate;

  /// Existing set when editing.
  final WorkoutSet? existingSet;

  /// Fixed exercise for a planned block position.
  final String? fixedExerciseId;

  /// Planned block item ID for a plan-linked set.
  final int? blockItemId;

  /// Round index for a superset/circuit position.
  final int? roundIndex;

  /// Block structure when logging a planned position; null for ad-hoc sets.
  final WorkoutBlockType? blockType;

  /// Positive round count for a structured block; null for straight/ad-hoc.
  final int? blockRounds;

  /// Suggested zero-based set index for a new set.
  final int suggestedSetIndex;

  /// Optional monotonic clock for the explicit Start set / Mark rep timing.
  /// Defaults to a platform Stopwatch; tests inject a deterministic clock.
  final SetTimingClock? setTimingClock;

  @override
  State<SetEditorPage> createState() => _SetEditorPageState();
}

class _SetEditorPageState extends State<SetEditorPage>
    with WidgetsBindingObserver {
  late final TextEditingController _setIndexController;
  late final TextEditingController _repsController;
  late final TextEditingController _durationController;
  late final TextEditingController _loadValueController;
  late final TextEditingController _rpeController;

  String? _exerciseId;
  ExerciseSummary? _selectedExercise;
  int? _blockItemId;
  int? _roundIndex;
  LoadMode _loadMode = LoadMode.none;
  WeightUnit _unit = WeightUnit.kg;
  late bool _completed;
  DateTime? _existingCompletedAt;
  RecordOrigin _origin = RecordOrigin.manual;
  bool _saving = false;
  String? _errorText;
  final ManualDurationStopwatchHandle _manualStopwatch =
      ManualDurationStopwatchHandle();

  /// Explicit per-set timing (F-027). It is independent of the manual duration
  /// stopwatch: the stopwatch only fills the logged duration field, while this
  /// helper records active time and optional rep marks only after Start set.
  late final SetTiming _setTiming;

  int _lookupGeneration = 0;
  WorkoutSet? _previousSet;
  bool _loadModeTouched = false;
  bool _unitTouched = false;

  int _suggestionGeneration = 0;
  List<_RecentExerciseSuggestion> _suggestions = const [];

  bool get _canChooseExercise =>
      widget.existingSet?.blockItemId == null &&
      widget.fixedExerciseId == null &&
      widget.blockItemId == null;

  bool get _structuredPosition {
    final rounds = widget.blockRounds;
    return widget.blockType != null &&
        widget.blockType != WorkoutBlockType.straight &&
        rounds != null &&
        rounds > 0;
  }

  int? _initialRound() {
    if (!_structuredPosition) {
      return widget.existingSet?.roundIndex ?? widget.roundIndex;
    }
    final rounds = widget.blockRounds!;
    final candidate = widget.existingSet?.roundIndex ?? widget.roundIndex ?? 0;
    if (candidate >= 0 && candidate < rounds) return candidate;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSet;
    _setIndexController = TextEditingController(
      text: '${existing?.setIndex ?? widget.suggestedSetIndex}',
    );
    _repsController = TextEditingController(
      text: existing?.reps?.toString() ?? '',
    );
    _durationController = TextEditingController(
      text: existing?.durationSeconds?.toString() ?? '',
    );
    _loadMode = existing?.load.mode ?? LoadMode.none;
    _unit = existing?.load.unit ?? WeightUnit.kg;
    _loadValueController = TextEditingController(
      text: existing?.load.value == null
          ? ''
          : formatWorkoutNumber(existing!.load.value!),
    );
    _rpeController = TextEditingController(
      text: existing?.rpe == null ? '' : formatWorkoutNumber(existing!.rpe!),
    );
    _completed = existing?.isCompleted ?? true;
    _existingCompletedAt = existing?.completedAtUtc;
    _origin = existing?.origin ?? RecordOrigin.manual;
    _exerciseId = existing?.exerciseId ?? widget.fixedExerciseId;
    _blockItemId = existing?.blockItemId ?? widget.blockItemId;
    _roundIndex = _initialRound();
    _setTiming = SetTiming(clock: widget.setTimingClock);
    WidgetsBinding.instance.addObserver(this);
    if (widget.existingSet == null) {
      final exerciseId = _exerciseId;
      if (exerciseId != null) {
        _startPreviousLookup(exerciseId);
      } else if (_canChooseExercise) {
        _startSuggestionsLookup();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_setTiming.hasStarted || _setTiming.isStopped) return;
    if (state == AppLifecycleState.resumed) {
      _setTiming.resume();
    } else {
      _setTiming.pause();
    }
  }

  void _startSetTiming() {
    if (!_setTiming.start()) return;
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null && lifecycleState != AppLifecycleState.resumed) {
      _setTiming.pause();
    }
    setState(() {});
  }

  void _markRep() {
    if (!_setTiming.markRep()) return;
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant SetEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.existingSet != null) return;
    if (oldWidget.sessionId != widget.sessionId) {
      _suggestionGeneration++;
      _suggestions = const [];
      final exerciseId = _exerciseId;
      if (exerciseId != null) {
        _startPreviousLookup(exerciseId);
      } else if (_canChooseExercise) {
        _startSuggestionsLookup();
      } else {
        _lookupGeneration++;
        _previousSet = null;
      }
      return;
    }
    if (oldWidget.fixedExerciseId != widget.fixedExerciseId) {
      final newFixed = widget.fixedExerciseId;
      if (newFixed != null &&
          (_exerciseId == oldWidget.fixedExerciseId || _exerciseId == null)) {
        _exerciseId = newFixed;
        _selectedExercise = null;
        _suggestionGeneration++;
        _suggestions = const [];
        _startPreviousLookup(newFixed);
      } else if (newFixed == null &&
          oldWidget.fixedExerciseId != null &&
          _exerciseId == oldWidget.fixedExerciseId) {
        _exerciseId = null;
        _selectedExercise = null;
        _lookupGeneration++;
        _previousSet = null;
        _suggestionGeneration++;
        _suggestions = const [];
        if (_canChooseExercise) _startSuggestionsLookup();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Back/cancel discards unsaved timing; only a save copies it into a draft.
    _setTiming.reset();
    _setIndexController.dispose();
    _repsController.dispose();
    _durationController.dispose();
    _loadValueController.dispose();
    _rpeController.dispose();
    super.dispose();
  }

  Future<void> _chooseExercise() async {
    final summary = await Navigator.of(context).push<ExerciseSummary>(
      MaterialPageRoute<ExerciseSummary>(
        builder: (_) => ExercisePickerPage(
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
    if (summary == null || !mounted) return;
    setState(() {
      _selectedExercise = summary;
      _exerciseId = summary.id;
      _errorText = null;
      if (widget.existingSet == null) {
        _suggestions = const [];
        _suggestionGeneration++;
        _startPreviousLookup(summary.id);
      }
    });
  }

  LoadMode? _preferredLoadMode() {
    final mode = _loadMode;
    if (mode == LoadMode.none && !_loadModeTouched) return null;
    return mode;
  }

  void _startPreviousLookup(String exerciseId) {
    final generation = ++_lookupGeneration;
    _previousSet = null;
    unawaited(_fetchPreviousSet(exerciseId, generation, _preferredLoadMode()));
  }

  Future<void> _fetchPreviousSet(
    String exerciseId,
    int generation,
    LoadMode? preferredLoadMode,
  ) async {
    WorkoutSet? previous;
    try {
      previous = await widget.sessionRepository.latestCompletedSetForExercise(
        exerciseId: exerciseId,
        preferredLoadMode: preferredLoadMode,
        excludeSessionId: widget.sessionId,
      );
    } catch (_) {
      previous = null;
    }
    if (!mounted ||
        generation != _lookupGeneration ||
        _exerciseId != exerciseId) {
      return;
    }
    if (previous != null) _autoFillFrom(previous);
    setState(() {
      _previousSet = previous;
    });
  }

  void _startSuggestionsLookup() {
    final generation = ++_suggestionGeneration;
    unawaited(_fetchSuggestions(generation));
  }

  Future<void> _fetchSuggestions(int generation) async {
    List<RecentCompletedExercise> recent;
    try {
      recent = await widget.sessionRepository.recentCompletedExercises(
        limit: 3,
        excludeSessionId: widget.sessionId,
      );
    } catch (_) {
      recent = const [];
    }
    if (!mounted ||
        generation != _suggestionGeneration ||
        _exerciseId != null) {
      return;
    }
    final suggestions = <_RecentExerciseSuggestion>[];
    for (final item in recent) {
      try {
        final detail = await widget.library.readExercise(
          item.exerciseId,
          locale: widget.locale,
        );
        final summary = detail?.summary;
        if (summary == null) continue;
        suggestions.add(_RecentExerciseSuggestion(summary: summary));
      } catch (_) {
        // Unresolvable local exercises are not suggested.
      }
      if (!mounted || generation != _suggestionGeneration) return;
      if (suggestions.length >= 3) break;
    }
    if (!mounted ||
        generation != _suggestionGeneration ||
        _exerciseId != null) {
      return;
    }
    setState(() {
      _suggestions = List.unmodifiable(suggestions);
    });
  }

  void _selectSuggestion(_RecentExerciseSuggestion suggestion) {
    if (widget.existingSet != null) return;
    setState(() {
      _selectedExercise = suggestion.summary;
      _exerciseId = suggestion.summary.id;
      _errorText = null;
      _suggestions = const [];
      _suggestionGeneration++;
      _startPreviousLookup(suggestion.summary.id);
    });
  }

  void _autoFillFrom(WorkoutSet previous) {
    if (_repsController.text.trim().isEmpty && previous.reps != null) {
      _repsController.text = '${previous.reps}';
    }
    if (_durationController.text.trim().isEmpty &&
        previous.durationSeconds != null) {
      _durationController.text = '${previous.durationSeconds}';
    }
    final load = previous.load;
    if (!_loadModeTouched &&
        _loadMode == LoadMode.none &&
        load.mode != LoadMode.none) {
      _loadMode = load.mode;
    }
    if (load.isNumeric) {
      if (_loadValueController.text.trim().isEmpty && load.value != null) {
        _loadValueController.text = formatWorkoutNumber(load.value!);
      }
      if (!_unitTouched && _unit == WeightUnit.kg && load.unit != null) {
        _unit = load.unit!;
      }
    }
    if (_rpeController.text.trim().isEmpty && previous.rpe != null) {
      _rpeController.text = formatWorkoutNumber(previous.rpe!);
    }
  }

  void _applyLastValues() {
    final previous = _previousSet;
    if (previous == null) return;
    setState(() {
      _repsController.text = previous.reps?.toString() ?? '';
      _durationController.text = previous.durationSeconds?.toString() ?? '';
      _loadMode = previous.load.mode;
      _loadModeTouched = true;
      if (previous.load.isNumeric) {
        _loadValueController.text = formatWorkoutNumber(previous.load.value!);
        final unit = previous.load.unit;
        if (unit != null) _unit = unit;
      } else {
        _loadValueController.text = '';
      }
      _unitTouched = true;
      _rpeController.text = previous.rpe == null
          ? ''
          : formatWorkoutNumber(previous.rpe!);
    });
  }

  WorkoutLoad _buildLoad() {
    final mode = _loadMode;
    switch (mode) {
      case LoadMode.external:
        return WorkoutLoad.external(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.addedBodyweight:
        return WorkoutLoad.addedBodyweight(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.assisted:
        return WorkoutLoad.assisted(
          value: _requiredDouble(_loadValueController),
          unit: _unit,
        );
      case LoadMode.bodyweight:
        return const WorkoutLoad.bodyweight();
      case LoadMode.band:
        return const WorkoutLoad.band();
      case LoadMode.none:
        return const WorkoutLoad.none();
    }
  }

  /// Timing to persist with the current save (F-027).
  ///
  /// New sets capture explicit Start set timing and, only when the saved reps
  /// match the number of Mark rep taps, those rep intervals. Existing sets
  /// carry forward their stored timing only while still completed; completion
  /// of a previously incomplete set never creates timing. Incomplete saves
  /// clear both values.
  ({int? timingActiveMs, List<WorkoutRepTimingDraft> repTimings})
  _timingForSave({
    required WorkoutSet? existing,
    required bool completed,
    required int? reps,
  }) {
    if (!completed) {
      return (timingActiveMs: null, repTimings: const []);
    }
    if (existing != null) {
      if (!existing.isCompleted || existing.timingActiveMs == null) {
        return (timingActiveMs: null, repTimings: const []);
      }
      return (
        timingActiveMs: existing.timingActiveMs,
        repTimings: [
          for (final rep in existing.repTimings)
            WorkoutRepTimingDraft(
              repIndex: rep.repIndex,
              activeMs: rep.activeMs,
            ),
        ],
      );
    }
    final timingActiveMs = _setTiming.timingActiveMs;
    if (timingActiveMs == null) {
      return (timingActiveMs: null, repTimings: const []);
    }
    final marks = _setTiming.repMarks;
    final repTimings = reps != null && reps > 0 && marks.length == reps
        ? [
            for (final mark in marks)
              WorkoutRepTimingDraft(
                repIndex: mark.repIndex,
                activeMs: mark.activeMs,
              ),
          ]
        : const <WorkoutRepTimingDraft>[];
    return (timingActiveMs: timingActiveMs, repTimings: repTimings);
  }

  Future<void> _save() async {
    if (_saving) return;
    final activity = ZenActivityScope.maybeRead(context);
    final exerciseId = _exerciseId;
    if (exerciseId == null) {
      setState(() {
        _errorText = widget.vocabulary.text(
          'workout.session.no_exercise',
          widget.locale,
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final index = int.tryParse(_setIndexController.text.trim());
      if (index == null) throw const _SetFormException('number');
      final reps = _optionalInt(_repsController);
      final duration =
          _optionalInt(_durationController) ??
          _manualStopwatch.runningDurationSeconds;
      final rpe = _optionalDouble(_rpeController);
      final load = _buildLoad();
      final existing = widget.existingSet;
      final completedAtUtc = _completed
          ? (_existingCompletedAt ?? widget.localDayService.nowUtc().toUtc())
          : null;
      if (existing == null) _setTiming.stop();
      final timing = _timingForSave(
        existing: existing,
        completed: _completed,
        reps: reps,
      );
      final draft = WorkoutSetDraft(
        workoutLogId: widget.sessionId,
        blockItemId: _blockItemId,
        roundIndex: _roundIndex,
        exerciseId: exerciseId,
        setIndex: index,
        localDate: existing?.localDate ?? widget.localDate,
        reps: reps,
        durationSeconds: duration,
        load: load,
        rpe: rpe,
        completedAtUtc: completedAtUtc,
        origin: _origin,
        timingActiveMs: timing.timingActiveMs,
        repTimings: timing.repTimings,
      );
      Future<void> persist() async {
        if (existing == null) {
          await widget.sessionRepository.logSet(draft);
        } else {
          await widget.sessionRepository.updateSet(existing.id, draft);
        }
      }

      final economy = activity?.economy;
      if (economy == null) {
        await persist();
        activity?.feedback.confirmLogged();
      } else {
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.workout,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            await persist();
            try {
              final detail = await widget.sessionRepository.readSession(
                widget.sessionId,
              );
              if (detail != null) await economy.processWorkoutSession(detail);
            } catch (_) {
              // The set was saved; reward processing is best-effort.
            }
          },
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on _SetFormException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.text(
          error.code == 'required'
              ? 'workout.error.form_required'
              : 'workout.error.form_number',
          widget.locale,
        );
      });
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.errorFor(error.code, widget.locale);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = widget.vocabulary.text(
          'workout.error.generic',
          widget.locale,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final numericLoad =
        _loadMode == LoadMode.external ||
        _loadMode == LoadMode.addedBodyweight ||
        _loadMode == LoadMode.assisted;
    final selectedName = _selectedExercise?.name.text;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          vocab.text(
            widget.existingSet == null
                ? 'workout.set.new_title'
                : 'workout.set.edit_title',
            locale,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorText != null) ...[
              Container(
                key: const ValueKey('workout.set.error'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ZenColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ZenColors.error),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: ZenColors.error),
                ),
              ),
              const SizedBox(height: 12),
            ],
            WorkoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocab.text('workout.session.exercise', locale),
                  ),
                  const SizedBox(height: 8),
                  if (selectedName != null)
                    Text(
                      selectedName,
                      style: Theme.of(context).textTheme.titleMedium,
                    )
                  else if (_exerciseId != null)
                    WorkoutExerciseName(
                      library: widget.library,
                      exerciseId: _exerciseId!,
                      locale: locale,
                      style: Theme.of(context).textTheme.titleMedium,
                    )
                  else
                    Text(
                      vocab.text('workout.session.no_exercise', locale),
                      style: const TextStyle(color: ZenColors.muted),
                    ),
                  if (_canChooseExercise) ...[
                    const SizedBox(height: 8),
                    ZenOutlinedButton.icon(
                      key: const ValueKey('workout.set.choose_exercise'),
                      onPressed: _chooseExercise,
                      icon: const Icon(Icons.search),
                      label: Text(
                        vocab.text('workout.session.choose_exercise', locale),
                      ),
                    ),
                  ],
                  if (_suggestions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(
                        vocab.text('workout.set.recent_title', locale),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ZenColors.brandDeep,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final suggestion in _suggestions)
                          ActionChip(
                            key: ValueKey(
                              'workout.set.suggestion.'
                              '${suggestion.summary.id}',
                            ),
                            label: Text(suggestion.summary.name.text),
                            onPressed: () => _selectSuggestion(suggestion),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (widget.existingSet == null && _previousSet != null) ...[
              const SizedBox(height: 12),
              PreviousPerformanceCard(
                previousSet: _previousSet!,
                vocabulary: vocab,
                locale: locale,
                onApply: _applyLastValues,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 150,
                  child: TextField(
                    key: const ValueKey('workout.set.index'),
                    controller: _setIndexController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text(
                        'workout.session.set_index',
                        locale,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (_structuredPosition)
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<int>(
                      key: const ValueKey('workout.set.round'),
                      initialValue: _roundIndex ?? 0,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.set.round', locale),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (
                          var round = 0;
                          round < widget.blockRounds!;
                          round++
                        )
                          DropdownMenuItem(
                            value: round,
                            child: Text(
                              '${vocab.text('term.round', locale)} ${round + 1}',
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _roundIndex = value);
                      },
                    ),
                  ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    key: const ValueKey('workout.set.reps'),
                    controller: _repsController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text('workout.session.reps', locale),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: TextField(
                    key: const ValueKey('workout.set.duration'),
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: vocab.text(
                        'workout.session.duration_seconds',
                        locale,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    key: const ValueKey('workout.set.rpe'),
                    controller: _rpeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: vocab.text('workout.session.set_rpe', locale),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ManualDurationStopwatch(
              key: const ValueKey('workout.set.stopwatch'),
              clock: () => widget.localDayService.nowUtc(),
              handle: _manualStopwatch,
              labels: ManualDurationStopwatchLabels(
                title: vocab.text('workout.stopwatch.title', locale),
                start: vocab.text('workout.stopwatch.start', locale),
                pause: vocab.text('workout.stopwatch.pause', locale),
                resume: vocab.text('workout.stopwatch.resume', locale),
                stop: vocab.text('workout.stopwatch.stop', locale),
                reset: vocab.text('workout.stopwatch.reset', locale),
                ready: vocab.text('workout.stopwatch.ready', locale),
                running: vocab.text('workout.stopwatch.running', locale),
                paused: vocab.text('workout.stopwatch.paused', locale),
                stopped: vocab.text('workout.stopwatch.stopped', locale),
                elapsedLabel: vocab.text('workout.stopwatch.elapsed', locale),
                hint: vocab.text('workout.stopwatch.hint', locale),
              ),
              onStopped: (seconds) => _durationController.text = '$seconds',
              onReset: _durationController.clear,
            ),
            if (widget.existingSet == null) ...[
              const SizedBox(height: 8),
              Text(
                vocab.text('workout.set.timing.helper', locale),
                key: const ValueKey('workout.set.timing.helper'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ZenFilledButton.icon(
                    key: const ValueKey('workout.set.timing.start'),
                    onPressed: _setTiming.hasStarted ? null : _startSetTiming,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(vocab.text('workout.set.timing.start', locale)),
                  ),
                  ZenOutlinedButton.icon(
                    key: const ValueKey('workout.set.timing.mark_rep'),
                    onPressed: _setTiming.hasStarted && !_setTiming.isStopped
                        ? _markRep
                        : null,
                    icon: const Icon(Icons.flag_outlined),
                    label: Text(
                      vocab.text('workout.set.timing.mark_rep', locale),
                    ),
                  ),
                ],
              ),
              if (_setTiming.hasStarted) ...[
                const SizedBox(height: 6),
                Text(
                  '${vocab.text('workout.set.timing.marks', locale)}: '
                  '${_setTiming.markedReps}',
                  key: const ValueKey('workout.set.timing.marks'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
            ],
            if (_structuredPosition) ...[
              const SizedBox(height: 8),
              Text(
                vocab.text('workout.set.round_hint', locale),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ],
            const SizedBox(height: 12),
            KeyedSubtree(
              key: ValueKey('workout.set.load_mode.wrapper.$_loadMode'),
              child: DropdownButtonFormField<LoadMode>(
                key: const ValueKey('workout.set.load_mode'),
                initialValue: _loadMode,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: vocab.text('workout.session.load_mode', locale),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final mode in LoadMode.values)
                    DropdownMenuItem(
                      value: mode,
                      child: Text(vocab.loadModeLabel(mode, locale)),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _loadMode = value;
                    _loadModeTouched = true;
                  });
                },
              ),
            ),
            if (numericLoad) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 140,
                    child: TextField(
                      key: const ValueKey('workout.set.load_value'),
                      controller: _loadValueController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: vocab.text(
                          'workout.session.load_value',
                          locale,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: KeyedSubtree(
                      key: ValueKey('workout.set.load_unit.wrapper.$_unit'),
                      child: DropdownButtonFormField<WeightUnit>(
                        key: const ValueKey('workout.set.load_unit'),
                        initialValue: _unit,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: vocab.text(
                            'workout.session.load_unit',
                            locale,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: WeightUnit.kg,
                            child: Text('kg'),
                          ),
                          DropdownMenuItem(
                            value: WeightUnit.lb,
                            child: Text('lb'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _unit = value;
                            _unitTouched = true;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ],
            SwitchListTile(
              key: const ValueKey('workout.set.completed'),
              contentPadding: EdgeInsets.zero,
              title: Text(vocab.text('workout.session.mark_completed', locale)),
              value: _completed,
              onChanged: (value) => setState(() => _completed = value),
            ),
            const SizedBox(height: 8),
            ZenFilledButton(
              key: const ValueKey('workout.set.save'),
              onPressed: _saving ? null : _save,
              child: Text(vocab.text('workout.session.save_set', locale)),
            ),
          ],
        ),
      ),
    );
  }
}

final class _RecentExerciseSuggestion {
  const _RecentExerciseSuggestion({required this.summary});

  final ExerciseSummary summary;
}

class _SetFormException implements Exception {
  const _SetFormException(this.code);

  final String code;
}

int? _optionalInt(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = int.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

double? _optionalDouble(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

double _requiredDouble(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) throw const _SetFormException('required');
  final value = double.tryParse(text);
  if (value == null) throw const _SetFormException('number');
  return value;
}

import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../domain/recovery/recovery_score.dart';
import '../../domain/recovery/sleep_recovery_service.dart';
import '../../domain/sleep_water/local_time.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'sleep_water_format.dart';
import 'sleep_water_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Full-screen sleep-night editor opened from the sleep/water module.
///
/// The editor collects local sleep start/wake times, wake date, optional
/// quality and recovery feeling ratings (1–5), and notes. Duration is derived
/// from the UTC instants and stored in minutes; the recovery score comes from
/// the D-08 domain service. It never computes the recovery formula itself.
class SleepNightEditorPage extends StatefulWidget {
  const SleepNightEditorPage({
    super.key,
    required this.recoveryService,
    required this.localDayService,
    required this.profile,
    required this.today,
    this.initialLog,
    this.sleepRepository,
  });

  /// D-08 recovery domain service (owns score calculation/persistence).
  final SleepRecoveryService recoveryService;

  /// Shared D-07 local-day service (owns the captured wake date).
  final LocalDayService localDayService;

  /// Current local profile snapshot for sleep targets and timezone.
  final UserProfile? profile;

  /// Today's local date used as the default wake date.
  final LocalDate today;

  /// Existing night when editing; `null` when logging a new night.
  final SleepLog? initialLog;

  /// Optional sleep repository used to read back the saved night for the
  /// explicit D-07 reward check (F-021). The recovery service still owns the
  /// persisted write.
  final SleepRepository? sleepRepository;

  @override
  State<SleepNightEditorPage> createState() => _SleepNightEditorPageState();
}

class _SleepNightEditorPageState extends State<SleepNightEditorPage> {
  late final LocalWallClock _wallClock;
  late final TextEditingController _startTimeController;
  late final TextEditingController _wakeTimeController;
  late final TextEditingController _notesController;
  late LocalDate _wakeDate;
  int? _qualityScore;
  int? _recoveryFeeling;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _wallClock = LocalWallClock(widget.profile?.timeZone ?? 'local');
    final initial = widget.initialLog;
    final startTime = initial == null
        ? LocalClockTime(23, 0)
        : _wallClock.clockTimeAt(initial.sleepStartUtc);
    final wakeTime = initial == null
        ? LocalClockTime(7, 0)
        : _wallClock.clockTimeAt(initial.sleepEndUtc);
    _wakeDate = initial?.localNightDate ?? widget.today;
    _qualityScore = initial?.qualityScore;
    _recoveryFeeling = initial?.recoveryFeeling;
    _startTimeController = TextEditingController(text: startTime.label)
      ..addListener(_onTimeChanged);
    _wakeTimeController = TextEditingController(text: wakeTime.label)
      ..addListener(_onTimeChanged);
    _notesController = TextEditingController(text: initial?.notes ?? '');
  }

  @override
  void dispose() {
    _startTimeController
      ..removeListener(_onTimeChanged)
      ..dispose();
    _wakeTimeController
      ..removeListener(_onTimeChanged)
      ..dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTimeChanged() {
    if (!mounted) return;
    setState(() {});
  }

  _NightTimes? _resolveTimes() {
    final startClock = LocalClockTime.tryParse(_startTimeController.text);
    final wakeClock = LocalClockTime.tryParse(_wakeTimeController.text);
    if (startClock == null || wakeClock == null) return null;
    final startDate = startClock.isAfter(wakeClock)
        ? localDateAddDays(_wakeDate, -1)
        : _wakeDate;
    final startUtc = _wallClock.utcAt(startDate, startClock);
    final endUtc = _wallClock.utcAt(_wakeDate, wakeClock);
    if (!endUtc.isAfter(startUtc)) return null;
    final durationMin = deriveSleepDurationMinutes(startUtc, endUtc);
    if (durationMin == null ||
        durationMin <= 0 ||
        durationMin > maxSleepDurationMinutes) {
      return null;
    }
    return _NightTimes(
      startUtc: startUtc,
      endUtc: endUtc,
      localNightDate: widget.localDayService.localDateAt(endUtc),
      durationMin: durationMin,
    );
  }

  SleepLogDraft? _buildDraft() {
    final times = _resolveTimes();
    if (times == null) return null;
    final notes = _notesController.text.trim();
    final initial = widget.initialLog;
    return SleepLogDraft(
      sleepStartUtc: times.startUtc,
      sleepEndUtc: times.endUtc,
      localNightDate: times.localNightDate,
      durationMin: times.durationMin,
      qualityScore: _qualityScore,
      recoveryFeeling: _recoveryFeeling,
      recoveryScore: null,
      notes: notes.isEmpty ? null : notes,
      occurredAtUtc: initial?.occurredAtUtc ?? widget.localDayService.nowUtc(),
      origin: initial?.origin ?? RecordOrigin.manual,
    );
  }

  String _durationPreview() {
    final times = _resolveTimes();
    if (times == null) {
      return 'Enter valid start and wake times (HH:MM).';
    }
    return 'Duration: ${formatSleepDurationMinutes(times.durationMin)} '
        '(${times.durationMin} min)';
  }

  String _recoveryPreview() {
    final draft = _buildDraft();
    if (draft == null) {
      return 'Recovery score: not available yet. Add valid times first.';
    }
    final evaluation = widget.recoveryService.evaluateDraft(
      draft,
      widget.profile,
    );
    if (evaluation.isKnown) {
      return 'Recovery score: ${formatRecoveryScore(evaluation.score!)} / 100';
    }
    return 'Recovery score: not available. '
        '${recoveryUnknownCopy(evaluation.unknownReason!)}';
  }

  Future<void> _pickWakeDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_wakeDate.year, _wakeDate.month, _wakeDate.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _wakeDate = LocalDate(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final activity = ZenActivityScope.maybeRead(context);
    final draft = _buildDraft();
    if (draft == null) {
      setState(() {
        _error =
            'Enter valid sleep start and wake times (24-hour HH:MM). Wake time '
            'must be after sleep start.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    Future<int> persist() async {
      final initial = widget.initialLog;
      if (initial == null) {
        return widget.recoveryService.logNight(draft, profile: widget.profile);
      }
      await widget.recoveryService.updateNight(
        initial.id,
        draft,
        profile: widget.profile,
      );
      return initial.id;
    }

    try {
      final economy = activity?.economy;
      if (economy == null) {
        await persist();
        activity?.feedback.confirmLogged();
      } else {
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.sleepTarget,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            final savedId = await persist();
            try {
              final sleepRepository = widget.sleepRepository;
              final log = sleepRepository == null
                  ? null
                  : await sleepRepository.readSleepLog(savedId);
              if (log != null) {
                await economy.processSleepNight(log, profile: widget.profile);
              }
            } catch (_) {
              // The save already succeeded; reward processing is best-effort.
            }
          },
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save this night. Check the times and try again.';
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _confirmDelete() async {
    final initial = widget.initialLog;
    if (initial == null || _saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ZenColors.surface,
          title: const Text('Delete this night?'),
          content: const Text(
            'This removes the sleep entry from this device. It cannot be '
            'undone.',
          ),
          actions: [
            ZenTextButton(
              key: const Key('sleep-delete-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ZenFilledButton(
              key: const Key('sleep-delete-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: ZenColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete night'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.recoveryService.deleteNight(initial.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not delete this night. Please try again.';
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final target = widget.recoveryService.targetFor(widget.profile);
    final editing = widget.initialLog != null;
    final startText = _startTimeController.text;
    final wakeText = _wakeTimeController.text;

    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit night' : 'Log a night')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SleepWaterInfoCard(
                icon: Icons.bedtime_outlined,
                title: 'One night, one wake date',
                message:
                    'Times use your ${_wallClock.label}. A night that crosses '
                    'midnight stays one night and belongs to the local wake '
                    'date.',
              ),
              const SizedBox(height: 16),
              SleepWaterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SleepWaterSectionTitle('Night times'),
                    const SizedBox(height: 12),
                    Text(
                      'Wake date',
                      style: textTheme.labelLarge?.copyWith(
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ZenOutlinedButton.icon(
                        key: const Key('sleep-wake-date'),
                        onPressed: _saving ? null : _pickWakeDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_wakeDate.iso8601),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('sleep-start-time'),
                            controller: _startTimeController,
                            enabled: !_saving,
                            keyboardType: TextInputType.datetime,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Sleep start',
                              hintText: '23:00',
                              helperText: '24-hour HH:MM',
                              errorText:
                                  startText.trim().isNotEmpty &&
                                      LocalClockTime.tryParse(startText) == null
                                  ? 'Use HH:MM, like 23:00.'
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            key: const Key('sleep-wake-time'),
                            controller: _wakeTimeController,
                            enabled: !_saving,
                            keyboardType: TextInputType.datetime,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Wake time',
                              hintText: '07:00',
                              helperText: '24-hour HH:MM',
                              errorText:
                                  wakeText.trim().isNotEmpty &&
                                      LocalClockTime.tryParse(wakeText) == null
                                  ? 'Use HH:MM, like 07:00.'
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _durationPreview(),
                        key: const Key('sleep-duration-preview'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SleepWaterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SleepWaterSectionTitle('Quality & recovery feeling'),
                    const SizedBox(height: 4),
                    Text(
                      'Both ratings are optional. A recovery score needs both '
                      'a quality and a recovery feeling rating (1–5).',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _RatingSelector(
                      label: 'Sleep quality',
                      helper: '1 is low, 5 is high.',
                      keyPrefix: 'sleep-quality',
                      value: _qualityScore,
                      onChanged: (value) {
                        setState(() => _qualityScore = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    _RatingSelector(
                      label: 'Recovery feeling',
                      helper: 'How rested you feel: 1 is low, 5 is high.',
                      keyPrefix: 'sleep-feeling',
                      value: _recoveryFeeling,
                      onChanged: (value) {
                        setState(() => _recoveryFeeling = value);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SleepWaterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SleepWaterSectionTitle('Recovery preview'),
                    const SizedBox(height: 12),
                    SleepWaterDetailRow(
                      label: 'Personal sleep target',
                      value: formatSleepTarget(target),
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _recoveryPreview(),
                        key: const Key('sleep-recovery-preview'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.ink,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (target == null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Add both sleep target bounds in Profile to score '
                        'future nights.',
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
              SleepWaterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Notes (optional)',
                      style: textTheme.labelLarge?.copyWith(
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('sleep-notes'),
                      controller: _notesController,
                      enabled: !_saving,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText:
                            'Anything you want to remember about this '
                            'night.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('sleep-entry-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ZenFilledButton(
                key: const Key('sleep-save'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  _saving
                      ? 'Saving…'
                      : editing
                      ? 'Save changes'
                      : 'Save night',
                ),
              ),
              if (editing) ...[
                const SizedBox(height: 12),
                ZenOutlinedButton.icon(
                  key: const Key('sleep-delete'),
                  onPressed: _saving ? null : _confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ZenColors.error,
                    side: const BorderSide(color: ZenColors.error),
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete night'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingSelector extends StatelessWidget {
  const _RatingSelector({
    required this.label,
    required this.helper,
    required this.keyPrefix,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String helper;
  final String keyPrefix;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelLarge?.copyWith(color: ZenColors.ink),
        ),
        const SizedBox(height: 4),
        Text(
          helper,
          style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var rating = 1; rating <= 5; rating++)
              Semantics(
                button: true,
                selected: value == rating,
                label: '$label $rating of 5',
                onTap: () => onChanged(value == rating ? null : rating),
                child: ExcludeSemantics(
                  child: ChoiceChip(
                    key: Key('$keyPrefix-$rating'),
                    label: Text('$rating'),
                    selected: value == rating,
                    onSelected: (selected) {
                      onChanged(selected ? rating : null);
                    },
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

final class _NightTimes {
  const _NightTimes({
    required this.startUtc,
    required this.endUtc,
    required this.localNightDate,
    required this.durationMin,
  });

  final DateTime startUtc;
  final DateTime endUtc;
  final LocalDate localNightDate;
  final int durationMin;
}

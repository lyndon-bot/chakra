/// Create/edit form for a local D-08 goal definition.
///
/// The editor collects type, metric, target, unit, period, and recurrence and
/// delegates validation/evaluation to [GoalService]. Widgets never compute
/// progress, rollover, or target-hit decisions. Completed or archived goals
/// are not reopened; create a new active goal instead.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../domain/goals/goal_metric.dart';
import '../../domain/goals/goal_periods.dart';
import '../../domain/goals/goal_service.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'goal_format.dart';
import '../../theme/zen_buttons.dart';

/// Standalone create/edit page for a goal.
class GoalEditorPage extends StatefulWidget {
  /// Creates the goal editor.
  const GoalEditorPage({super.key, required this.goalService, this.existing});

  /// Goals domain service (create/update and validation).
  final GoalService goalService;

  /// Existing active goal to edit, or `null` to create a new goal.
  final Goal? existing;

  @override
  State<GoalEditorPage> createState() => _GoalEditorPageState();
}

class _GoalEditorPageState extends State<GoalEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;

  late GoalType _type;
  late String _metricKey;
  late GoalPeriodType _period;
  late GoalRecurrence _recurrence;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? GoalType.habit;
    final allowed = GoalMetricCatalog.allowedMetricKeys(_type);
    final existingKey = existing?.metricKey;
    _metricKey = existingKey != null && allowed.contains(existingKey)
        ? existingKey
        : allowed.first;
    _period =
        GoalPeriodTypeToken.tryParse(existing?.period) ?? GoalPeriodType.week;
    _recurrence = existing?.recurrence ?? GoalRecurrence.once;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _targetController = TextEditingController(
      text: existing?.targetValue == null
          ? ''
          : GoalFormat.formatValue(existing!.targetValue),
    );
    _unitController = TextEditingController(
      text:
          existing?.unit ?? GoalMetricCatalog.defaultUnitFor(_metricKey) ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _selectType(GoalType type) {
    if (type == _type) return;
    final previousDefault = GoalMetricCatalog.defaultUnitFor(_metricKey);
    final allowed = GoalMetricCatalog.allowedMetricKeys(type);
    final nextKey = allowed.contains(_metricKey) ? _metricKey : allowed.first;
    final nextDefault = GoalMetricCatalog.defaultUnitFor(nextKey);
    setState(() {
      _type = type;
      _metricKey = nextKey;
      if (_unitController.text.trim().isEmpty ||
          _unitController.text.trim() == previousDefault) {
        _unitController.text = nextDefault ?? '';
      }
      _error = null;
    });
  }

  void _selectMetric(String? key) {
    if (key == null || key == _metricKey) return;
    final previousDefault = GoalMetricCatalog.defaultUnitFor(_metricKey);
    final nextDefault = GoalMetricCatalog.defaultUnitFor(key);
    setState(() {
      _metricKey = key;
      if (_unitController.text.trim().isEmpty ||
          _unitController.text.trim() == previousDefault) {
        _unitController.text = nextDefault ?? '';
      }
      _error = null;
    });
  }

  double? _parsedTarget() {
    final raw = _targetController.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  Future<void> _save() async {
    if (_saving) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    final target = _parsedTarget();
    if (target == null) return;
    final unit = _unitController.text.trim();
    final definition = GoalDefinition(
      type: _type,
      title: _titleController.text.trim(),
      metricKey: _metricKey,
      targetValue: target,
      unit: unit.isEmpty ? null : unit,
      period: _period,
      recurrence: _recurrence,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.existing;
      if (existing == null) {
        await widget.goalService.createGoal(definition);
      } else {
        await widget.goalService.updateGoal(existing.id, definition);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on RepositoryInvariantException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = GoalFormat.validationMessage(error.code);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save this goal. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final existing = widget.existing;
    final metricOptions = GoalMetricCatalog.allowedMetricKeys(_type);
    return Scaffold(
      backgroundColor: ZenColors.paper,
      appBar: AppBar(title: Text(existing == null ? 'New goal' : 'Edit goal')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ZenPageHeading(
                  title: 'Goal definition',
                  subtitle:
                      'Goals track manual local logs. They stay on this device '
                      'and do not add Zen Coins, streaks, or milestones.',
                ),
                const SizedBox(height: 16),
                const ZenSectionTitle('Goal type'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in GoalType.values)
                      ChoiceChip(
                        key: ValueKey('goal-type-${type.name}'),
                        label: Text(GoalFormat.typeLabel(type)),
                        selected: _type == type,
                        onSelected: (_) => _selectType(type),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  GoalFormat.typeDescription(_type),
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('goal-title-field'),
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'For example: Hydration days this week',
                    helperText: 'A short neutral label for this goal.',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Add a short title for this goal.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('goal-metric-field-${_type.name}'),
                  initialValue: _metricKey,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Metric'),
                  items: [
                    for (final key in metricOptions)
                      DropdownMenuItem(
                        value: key,
                        child: Text(
                          GoalFormat.metricLabel(key),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _selectMetric,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        key: const Key('goal-target-field'),
                        controller: _targetController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Target value',
                          helperText: 'At-least target for the period.',
                        ),
                        validator: (value) {
                          final raw = (value ?? '').trim().replaceAll(',', '.');
                          final parsed = double.tryParse(raw);
                          if (parsed == null ||
                              !parsed.isFinite ||
                              parsed <= 0) {
                            return 'Enter a number greater than zero.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        key: const Key('goal-unit-field'),
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          helperText: 'Optional label.',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const ZenSectionTitle('Period'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final period in GoalPeriodType.values)
                      ChoiceChip(
                        key: ValueKey('goal-period-${period.token}'),
                        label: Text(GoalFormat.periodLabel(period)),
                        selected: _period == period,
                        onSelected: (_) {
                          setState(() {
                            _period = period;
                            _error = null;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Days use the local date. Weeks run Monday–Sunday. Months '
                  'are calendar months. A goal created mid-period counts '
                  'qualifying manual logs already present in that period.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                const ZenSectionTitle('Recurrence'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final recurrence in GoalRecurrence.values)
                      ChoiceChip(
                        key: ValueKey('goal-recurrence-${recurrence.name}'),
                        label: Text(GoalFormat.recurrenceLabel(recurrence)),
                        selected: _recurrence == recurrence,
                        onSelected: (_) {
                          setState(() {
                            _recurrence = recurrence;
                            _error = null;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Once goals complete when the target is met, or archive when '
                  'the period ends without meeting it. Each-period goals roll '
                  'into the current period without storing past-period '
                  'history.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                const ZenInfoCard(
                  icon: Icons.lock_outline,
                  title: 'Local, neutral targets',
                  message:
                      'At-least targets only. Imported or starter history is '
                      'never counted, and no medical or body-weight goal is '
                      'created here.',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      key: const Key('goal-editor-error'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.error,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ZenFilledButton.icon(
                  key: const Key('goal-save-button'),
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.check),
                  label: Text(
                    _saving
                        ? 'Saving…'
                        : existing == null
                        ? 'Create goal'
                        : 'Save changes',
                  ),
                ),
                const SizedBox(height: 8),
                ZenOutlinedButton(
                  key: const Key('goal-cancel-button'),
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

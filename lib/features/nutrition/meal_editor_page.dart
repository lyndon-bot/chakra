import 'package:flutter/material.dart';

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../theme/zen_tokens.dart';
import '../feedback/zen_activity_scope.dart';
import 'meal_plate_scan_sheet.dart';
import 'nutrition_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Add/edit form for one meal color log (F-003 / P2.2).
///
/// New meals are manual and use the injected D-07 local-day service for their
/// captured local date and UTC timestamp. Edits preserve the original
/// occurrence time, local date, origin, and the optional whole-food ratio
/// (which has no dedicated control in this feature). Unknown processing and
/// quality values remain null rather than being defaulted.
class MealEditorPage extends StatefulWidget {
  /// Creates the editor for a new meal or an [existing] row.
  const MealEditorPage({
    super.key,
    required this.mealRepository,
    required this.localDayService,
    this.existing,
  });

  /// Meal repository.
  final MealRepository mealRepository;

  /// Shared D-07 local-day/time source.
  final LocalDayService localDayService;

  /// Existing meal to edit, or `null` to log a new meal.
  final MealLog? existing;

  @override
  State<MealEditorPage> createState() => _MealEditorPageState();
}

class _MealEditorPageState extends State<MealEditorPage> {
  late final TextEditingController _mealTypeController;
  late final TextEditingController _notesController;
  late final Set<MealColor> _colors;
  ProcessingLevel? _processingLevel;
  MealQualityRating? _fiberRichness;
  ProteinSourceQuality? _proteinSourceQuality;
  MealQualityRating? _waterContent;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _mealTypeController = TextEditingController(text: existing?.mealType ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _colors = existing == null ? <MealColor>{} : {...existing.colors};
    _processingLevel = existing?.processingLevel;
    _fiberRichness = existing?.fiberRichness;
    _proteinSourceQuality = existing?.proteinSourceQuality;
    _waterContent = existing?.waterContent;
  }

  @override
  void dispose() {
    _mealTypeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _textOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _scanColors() async {
    if (_busy) return;
    final scanned = await showMealPlateScanSheet(context);
    if (!mounted || scanned == null) return;
    setState(() {
      _colors
        ..clear()
        ..addAll(scanned);
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final activity = ZenActivityScope.maybeRead(context);
    final existing = widget.existing;
    final nowUtc = widget.localDayService.nowUtc().toUtc();
    final draft = MealLogDraft(
      mealType: _textOrNull(_mealTypeController.text),
      colors: Set<MealColor>.unmodifiable(_colors),
      processingLevel: _processingLevel,
      wholeFoodRatio: existing?.wholeFoodRatio,
      fiberRichness: _fiberRichness,
      proteinSourceQuality: _proteinSourceQuality,
      waterContent: _waterContent,
      notes: _textOrNull(_notesController.text),
      localDate:
          existing?.localDate ?? widget.localDayService.localDateAt(nowUtc),
      occurredAtUtc: existing?.occurredAtUtc ?? nowUtc,
      origin: existing?.origin ?? RecordOrigin.manual,
    );

    setState(() {
      _busy = true;
      _error = null;
    });

    Future<int> persist() async {
      if (existing == null) {
        return widget.mealRepository.logMeal(draft);
      }
      await widget.mealRepository.updateMeal(existing.id, draft);
      return existing.id;
    }

    try {
      final economy = activity?.economy;
      if (economy == null) {
        await persist();
        activity?.feedback.confirmLogged();
      } else {
        await economy.withExplicitActivity(
          kind: ZenTransactionKind.mealColors,
          onSaved: activity!.feedback.confirmLogged,
          action: () async {
            final mealId = await persist();
            try {
              final meal = await widget.mealRepository.readMeal(mealId);
              if (meal != null) await economy.processMeal(meal);
            } catch (_) {
              // The save already succeeded; reward processing is best-effort.
            }
          },
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save this meal. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final existing = widget.existing;
    final localDate =
        existing?.localDate ??
        widget.localDayService.localDateAt(widget.localDayService.nowUtc());

    return Scaffold(
      backgroundColor: ZenColors.paper,
      appBar: AppBar(title: Text(existing == null ? 'Add meal' : 'Edit meal')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: ZenColors.muted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Local day: ${formatLocalDate(localDate)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              if (existing?.origin == RecordOrigin.imported) ...[
                const SizedBox(height: 12),
                NutritionCard(
                  color: ZenColors.surfaceWarm,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.download_outlined,
                        size: 20,
                        color: ZenColors.brandDeep,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This entry is marked imported. It stays imported '
                          'and is excluded from the daily summary.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: ZenColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const NutritionSectionTitle('Colors'),
              const SizedBox(height: 6),
              Text(
                'Select all that apply. Each color is paired with a label and '
                'shape. Leave all unselected if you did not note colors — '
                'unknown stays unknown.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in MealColor.values)
                    FilterChip(
                      key: Key('color-chip-${color.name}'),
                      selected: _colors.contains(color),
                      onSelected: _busy
                          ? null
                          : (selected) {
                              setState(() {
                                if (selected) {
                                  _colors.add(color);
                                } else {
                                  _colors.remove(color);
                                }
                              });
                            },
                      label: Text(color.displayLabel),
                      avatar: MealColorSwatch(color: color, size: 15),
                      showCheckmark: false,
                      selectedColor: ZenColors.surfaceWarm,
                      side: BorderSide(
                        color: _colors.contains(color)
                            ? ZenColors.brand
                            : ZenColors.line,
                        width: _colors.contains(color) ? 1.5 : 1,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: ZenOutlinedButton.icon(
                  key: const Key('meal-editor-scan-colors'),
                  onPressed: _busy ? null : _scanColors,
                  icon: const Icon(Icons.palette_outlined, size: 18),
                  label: const Text('Scan colors from photo'),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Local plate-color scan on this device. The photo is not saved '
                'or uploaded; check the suggested colors before saving.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 24),
              const NutritionSectionTitle('Processing'),
              const SizedBox(height: 6),
              Text(
                'Optional. Unknown stays separate from the three levels.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              _OptionChipGroup<ProcessingLevel>(
                keyPrefix: 'processing-chip',
                selected: _processingLevel,
                enabled: !_busy,
                options: const <_Option<ProcessingLevel>>[
                  _Option(value: null, label: 'Not set', keySuffix: 'not-set'),
                  _Option(
                    value: ProcessingLevel.whole,
                    label: 'Whole',
                    keySuffix: 'whole',
                  ),
                  _Option(
                    value: ProcessingLevel.minimallyProcessed,
                    label: 'Minimally processed',
                    keySuffix: 'minimally-processed',
                  ),
                  _Option(
                    value: ProcessingLevel.ultraProcessed,
                    label: 'Ultra-processed',
                    keySuffix: 'ultra-processed',
                  ),
                ],
                onSelected: (value) => setState(() => _processingLevel = value),
              ),
              const SizedBox(height: 24),
              const NutritionSectionTitle('Optional quality ratings'),
              const SizedBox(height: 6),
              Text(
                'Each rating is optional. Unknown stays not set. These are '
                'composition labels, not measurements.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Fiber richness',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              _OptionChipGroup<MealQualityRating>(
                keyPrefix: 'fiber-chip',
                selected: _fiberRichness,
                enabled: !_busy,
                options: const <_Option<MealQualityRating>>[
                  _Option(value: null, label: 'Not set', keySuffix: 'not-set'),
                  _Option(
                    value: MealQualityRating.low,
                    label: 'Low',
                    keySuffix: 'low',
                  ),
                  _Option(
                    value: MealQualityRating.medium,
                    label: 'Medium',
                    keySuffix: 'medium',
                  ),
                  _Option(
                    value: MealQualityRating.high,
                    label: 'High',
                    keySuffix: 'high',
                  ),
                ],
                onSelected: (value) => setState(() => _fiberRichness = value),
              ),
              const SizedBox(height: 14),
              Text(
                'Protein-source quality',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              _OptionChipGroup<ProteinSourceQuality>(
                keyPrefix: 'protein-chip',
                selected: _proteinSourceQuality,
                enabled: !_busy,
                options: const <_Option<ProteinSourceQuality>>[
                  _Option(value: null, label: 'Not set', keySuffix: 'not-set'),
                  _Option(
                    value: ProteinSourceQuality.low,
                    label: 'Low',
                    keySuffix: 'low',
                  ),
                  _Option(
                    value: ProteinSourceQuality.mixed,
                    label: 'Mixed',
                    keySuffix: 'mixed',
                  ),
                  _Option(
                    value: ProteinSourceQuality.high,
                    label: 'High',
                    keySuffix: 'high',
                  ),
                ],
                onSelected: (value) =>
                    setState(() => _proteinSourceQuality = value),
              ),
              const SizedBox(height: 14),
              Text(
                'Water content',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              _OptionChipGroup<MealQualityRating>(
                keyPrefix: 'water-chip',
                selected: _waterContent,
                enabled: !_busy,
                options: const <_Option<MealQualityRating>>[
                  _Option(value: null, label: 'Not set', keySuffix: 'not-set'),
                  _Option(
                    value: MealQualityRating.low,
                    label: 'Low',
                    keySuffix: 'low',
                  ),
                  _Option(
                    value: MealQualityRating.medium,
                    label: 'Medium',
                    keySuffix: 'medium',
                  ),
                  _Option(
                    value: MealQualityRating.high,
                    label: 'High',
                    keySuffix: 'high',
                  ),
                ],
                onSelected: (value) => setState(() => _waterContent = value),
              ),
              const SizedBox(height: 24),
              const NutritionSectionTitle('Meal details'),
              const SizedBox(height: 12),
              TextField(
                key: const Key('meal-type-field'),
                controller: _mealTypeController,
                enabled: !_busy,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Meal label (optional)',
                  hintText: 'Breakfast, lunch, dinner…',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('meal-notes-field'),
                controller: _notesController,
                enabled: !_busy,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('meal-editor-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ZenFilledButton(
                key: const Key('save-meal-button'),
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  _busy
                      ? 'Saving…'
                      : existing == null
                      ? 'Save meal'
                      : 'Save changes',
                ),
              ),
              const SizedBox(height: 8),
              ZenOutlinedButton(
                key: const Key('cancel-meal-button'),
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option<T> {
  const _Option({
    required this.value,
    required this.label,
    required this.keySuffix,
  });

  final T? value;
  final String label;
  final String keySuffix;
}

class _OptionChipGroup<T> extends StatelessWidget {
  const _OptionChipGroup({
    required this.keyPrefix,
    required this.selected,
    required this.enabled,
    required this.options,
    required this.onSelected,
  });

  final String keyPrefix;
  final T? selected;
  final bool enabled;
  final List<_Option<T>> options;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            key: Key('$keyPrefix-${option.keySuffix}'),
            label: Text(option.label),
            selected: selected == option.value,
            onSelected: enabled ? (_) => onSelected(option.value) : null,
          ),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../theme/zen_tokens.dart';
import 'meal_editor_page.dart';
import 'nutrition_domain.dart';
import 'nutrition_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Production nutrition feature entrypoint for F-003 (P2.2).
///
/// Embed this page in the shell's Nutrition tab after constructing
/// `DriftMealRepository(database, localDayService)` with the P2.0 local-day
/// service. The page is self-contained: it reads meals only through
/// [MealRepository], captures new local dates only through [localDayService],
/// and performs no network calls, rewards, or analytics-engine work.
class NutritionModulePage extends StatefulWidget {
  /// Creates the nutrition module page.
  const NutritionModulePage({
    super.key,
    required this.mealRepository,
    required this.localDayService,
  });

  /// Meal repository.
  final MealRepository mealRepository;

  /// Shared D-07 local-day/time source.
  final LocalDayService localDayService;

  @override
  State<NutritionModulePage> createState() => _NutritionModulePageState();
}

class _NutritionModulePageState extends State<NutritionModulePage> {
  late LocalDate _selectedDate;
  late Stream<List<MealLog>> _mealsStream;

  @override
  void initState() {
    super.initState();
    _selectedDate = _today();
    _mealsStream = _watchDay(_selectedDate);
  }

  LocalDate _today() {
    final now = widget.localDayService.nowUtc();
    return widget.localDayService.localDateAt(now);
  }

  Stream<List<MealLog>> _watchDay(LocalDate day) {
    return widget.mealRepository.watchMeals(
      range: LocalDateRange(start: day, end: day),
    );
  }

  void _selectDate(LocalDate date) {
    if (date == _selectedDate) return;
    setState(() {
      _selectedDate = date;
      _mealsStream = _watchDay(date);
    });
  }

  void _retry() {
    setState(() => _mealsStream = _watchDay(_selectedDate));
  }

  Future<void> _openEditor({MealLog? meal}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MealEditorPage(
          mealRepository: widget.mealRepository,
          localDayService: widget.localDayService,
          existing: meal,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    if (meal == null) {
      // New logs use the injected "today"; jump there so the new row is shown.
      _selectDate(_today());
    }
  }

  Future<void> _confirmDelete(MealLog meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ZenColors.surface,
          title: const Text('Delete this meal?'),
          content: const Text(
            'This removes the meal log from this device. This cannot be undone.',
          ),
          actions: [
            ZenTextButton(
              key: const Key('cancel-delete-button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ZenFilledButton(
              key: const Key('confirm-delete-button'),
              style: FilledButton.styleFrom(
                backgroundColor: ZenColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.mealRepository.deleteMeal(meal.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this meal.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final today = _today();
    final previous = shiftLocalDate(_selectedDate, -1);
    final next = shiftLocalDate(_selectedDate, 1);

    return SingleChildScrollView(
      key: const Key('nutrition-module-scroll'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Meal colors',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Log the colors on your plate and optional processing or quality '
            'notes. Food colors describe composition, not judgment, and '
            'nothing here leaves this device.',
            style: textTheme.bodyLarge?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          _DayNavigator(
            selectedDate: _selectedDate,
            today: today,
            onPrevious: () => _selectDate(previous),
            onNext: _selectedDate.isBefore(today)
                ? () => _selectDate(next)
                : null,
            onToday: _selectedDate == today ? null : () => _selectDate(today),
          ),
          const SizedBox(height: 16),
          ZenFilledButton.icon(
            key: const Key('add-meal-button'),
            onPressed: () => _openEditor(),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add meal'),
          ),
          const SizedBox(height: 20),
          StreamBuilder<List<MealLog>>(
            key: ValueKey<LocalDate>(_selectedDate),
            stream: _mealsStream,
            builder: (context, snapshot) {
              final meals = snapshot.data ?? const <MealLog>[];
              final loading =
                  snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData;
              final summary = MealDaySummary.fromMeals(
                localDate: _selectedDate,
                meals: meals,
              );

              if (loading) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Semantics(
                      label: 'Loading meals',
                      child: const CircularProgressIndicator(),
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _LoadErrorCard(onRetry: _retry);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DailySummaryCard(summary: summary),
                  const SizedBox(height: 20),
                  const NutritionSectionTitle('Meals'),
                  const SizedBox(height: 12),
                  if (meals.isEmpty)
                    const _EmptyMealsCard()
                  else
                    for (final meal in meals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _MealCard(
                          meal: meal,
                          onEdit: () => _openEditor(meal: meal),
                          onDelete: () => _confirmDelete(meal),
                        ),
                      ),
                  const SizedBox(height: 8),
                  Text(
                    'Local-only: meals are stored on this device and are never '
                    'sent anywhere.',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayNavigator extends StatelessWidget {
  const _DayNavigator({
    required this.selectedDate,
    required this.today,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final LocalDate selectedDate;
  final LocalDate today;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isToday = selectedDate == today;
    return NutritionCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            key: const Key('previous-day-button'),
            tooltip: 'Previous day',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  formatLocalDate(selectedDate),
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                if (isToday)
                  Text(
                    'Today',
                    style: textTheme.labelMedium?.copyWith(
                      color: ZenColors.brand,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  ZenTextButton(
                    key: const Key('today-button'),
                    onPressed: onToday,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Back to today'),
                  ),
              ],
            ),
          ),
          IconButton(
            key: const Key('next-day-button'),
            tooltip: 'Next day',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _DailySummaryCard extends StatelessWidget {
  const _DailySummaryCard({required this.summary});

  final MealDaySummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mix = summary.processingMix;
    return NutritionCard(
      key: const Key('daily-summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.palette_outlined, color: ZenColors.brand),
              const SizedBox(width: 8),
              const Expanded(child: NutritionSectionTitle('Daily summary')),
            ],
          ),
          const SizedBox(height: 10),
          if (!summary.hasManualMeals) ...[
            Text(
              'Nothing logged yet',
              key: const Key('daily-summary-empty'),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              summary.hasImportedMeals
                  ? 'No manual meals are logged for this day. Imported entries '
                        'are kept separate and excluded from the summary.'
                  : 'Add a meal to record its colors. Missing data stays '
                        'neutral — nothing here is a failure.',
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
          ] else ...[
            if (!summary.hasColorData) ...[
              Text(
                'Not enough color data',
                key: const Key('color-data-unknown'),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                summary.mealsWithoutColorTags == 1
                    ? '1 logged meal has no color tags. Unknown colors are not '
                          'counted as zero.'
                    : '${summary.mealsWithoutColorTags} logged meals have no '
                          'color tags. Unknown colors are not counted as zero.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ] else ...[
              _SummaryRow(
                label: 'Color diversity',
                value: _meanColorsText(summary.meanColorsPerTaggedMeal),
                valueKey: const Key('diversity-value'),
              ),
              Text(
                'Mean distinct colors per color-tagged meal · target '
                '$mealColorTargetPerMeal',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'Meals with 3+ colors',
                value: _threeColorText(summary),
                valueKey: const Key('three-color-value'),
              ),
              Text(
                'Counted among color-tagged meals',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            if (summary.mealsWithoutColorTags > 0 && summary.hasColorData) ...[
              const SizedBox(height: 10),
              Text(
                summary.mealsWithoutColorTags == 1
                    ? '1 additional meal has no color tags and stays unknown.'
                    : '${summary.mealsWithoutColorTags} additional meals have '
                          'no color tags and stay unknown.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Divider(height: 1, color: ZenColors.line),
            const SizedBox(height: 14),
            Text(
              'Processing mix',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ProcessingPill(
                  key: const Key('processing-count-whole'),
                  label: 'Whole',
                  count: mix.whole,
                ),
                _ProcessingPill(
                  key: const Key('processing-count-minimally-processed'),
                  label: 'Minimally processed',
                  count: mix.minimallyProcessed,
                ),
                _ProcessingPill(
                  key: const Key('processing-count-ultra-processed'),
                  label: 'Ultra-processed',
                  count: mix.ultraProcessed,
                ),
                _ProcessingPill(
                  key: const Key('processing-count-not-set'),
                  label: 'Not set',
                  count: mix.unknown,
                ),
              ],
            ),
            if (mix.unknown > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Not set means processing is unknown; it is never treated as '
                'whole or minimally processed.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ],
          if (summary.hasImportedMeals) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.download_outlined,
                  size: 16,
                  color: ZenColors.brandDeep,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    summary.importedMealCount == 1
                        ? '1 imported entry is excluded from this summary.'
                        : '${summary.importedMealCount} imported entries are '
                              'excluded from this summary.',
                    key: const Key('imported-excluded-note'),
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _meanColorsText(double? value) {
    if (value == null) return 'Not enough color data';
    return '${value.toStringAsFixed(1)} colors / meal';
  }

  String _threeColorText(MealDaySummary summary) {
    if (!summary.hasColorData) return 'Not enough color data';
    return '${summary.mealsWithThreePlusColors} of '
        '${summary.colorTaggedMealCount}';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            key: valueKey,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProcessingPill extends StatelessWidget {
  const _ProcessingPill({super.key, required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Text(
        '$label · $count',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: ZenColors.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.meal,
    required this.onEdit,
    required this.onDelete,
  });

  final MealLog meal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reading = MealColorReading.fromMeal(meal);
    final mealType = meal.mealType?.trim();
    final title = mealType == null || mealType.isEmpty ? 'Meal' : mealType;
    final notes = meal.notes?.trim();
    final orderedColors = [
      for (final color in MealColor.values)
        if (meal.colors.contains(color)) color,
    ];

    return NutritionCard(
      key: Key('meal-card-${meal.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
              if (meal.origin == RecordOrigin.imported) const _ImportedBadge(),
            ],
          ),
          const SizedBox(height: 10),
          if (reading.hasColorData)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final color in orderedColors)
                  MealColorTag(
                    key: Key('meal-${meal.id}-color-${color.name}'),
                    color: color,
                  ),
              ],
            )
          else
            Text(
              'Colors not logged',
              key: Key('meal-${meal.id}-colors-unknown'),
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          const SizedBox(height: 10),
          _DetailLine(
            label: 'Processing',
            value: processingLevelLabel(meal.processingLevel),
            valueKey: Key('meal-${meal.id}-processing'),
          ),
          if (meal.fiberRichness != null)
            _DetailLine(
              label: 'Fiber richness',
              value: mealQualityRatingLabel(meal.fiberRichness),
            ),
          if (meal.proteinSourceQuality != null)
            _DetailLine(
              label: 'Protein-source quality',
              value: proteinSourceQualityLabel(meal.proteinSourceQuality),
            ),
          if (meal.waterContent != null)
            _DetailLine(
              label: 'Water content',
              value: mealQualityRatingLabel(meal.waterContent),
            ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              notes,
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.ink,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ZenTextButton.icon(
                key: Key('edit-meal-${meal.id}'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              const SizedBox(width: 4),
              ZenTextButton.icon(
                key: Key('delete-meal-${meal.id}'),
                onPressed: onDelete,
                style: TextButton.styleFrom(foregroundColor: ZenColors.error),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              key: valueKey,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportedBadge extends StatelessWidget {
  const _ImportedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.download_outlined,
            size: 14,
            color: ZenColors.brandDeep,
          ),
          const SizedBox(width: 4),
          Text(
            'Imported',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMealsCard extends StatelessWidget {
  const _EmptyMealsCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return NutritionCard(
      key: const Key('empty-meals-card'),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: ZenColors.surfaceWarm,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.restaurant_outlined,
                color: ZenColors.brand,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Nothing logged yet',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Meals you add will appear here with their colors, processing, '
            'and optional ratings.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadErrorCard extends StatelessWidget {
  const _LoadErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return NutritionCard(
      key: const Key('meals-load-error'),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: ZenColors.error),
          const SizedBox(height: 8),
          Text(
            'Meals could not be loaded from this device.',
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          ZenTextButton(
            key: const Key('retry-meals-button'),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

/// Exercise library browser, detail page, and picker for the workout module.
///
/// Reads only approved local content through [ExerciseLibraryRepository] and
/// the canonical [ExerciseTaxonomyRepository]. It shows classification,
/// equipment, body-area, and canonical muscle mapping; citations/claims/hotlinks
/// remain P2.12 wiki work.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/exercise_types.dart';
import '../../data/repositories/exercise_wiki_repository.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../wiki/wiki_claims.dart';
import '../wiki/wiki_copy.dart';
import '../wiki/wiki_linked_text.dart';
import '../wiki/wiki_views.dart';
import 'muscle_group_visuals.dart';
import 'widgets/exercise_position_card.dart';
import 'widgets/exercise_video_card.dart';
import 'widgets/muscle_visuals.dart';
import 'widgets/workout_widgets.dart';
import 'workout_vocabulary.dart';

/// Interactive browse/search/filter list of approved exercises.
class ExerciseBrowser extends StatefulWidget {
  /// Creates the browser.
  const ExerciseBrowser({
    super.key,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.onSelect,
    this.wikiRepository,
  });

  /// Exercise library read repository.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog for labels and filters.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Called when a result is tapped.
  final ValueChanged<ExerciseSummary> onSelect;

  /// Optional exercise wiki repository for entry sheets/hotlinks (P2.12).
  final ExerciseWikiRepository? wikiRepository;

  @override
  State<ExerciseBrowser> createState() => _ExerciseBrowserState();
}

class _ExerciseBrowserState extends State<ExerciseBrowser> {
  late final TextEditingController _searchController;
  Stream<List<ExerciseSummary>>? _results;
  String _searchText = '';
  final Set<ExerciseClass> _classes = {};
  final Set<TrainingCategory> _categories = {};
  final Set<String> _bodyAreas = {};
  final Set<String> _families = {};
  String? _muscleGroupId;
  MuscleGroupMatch _muscleGroupMatch = MuscleGroupMatch.targetsOnly;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _results = widget.library.watchExercises(_query()).handleError((
      Object error,
    ) {
      if (mounted) {
        setState(() {
          _errorText = widget.vocabulary.text(
            'workout.library.error',
            widget.locale,
          );
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant ExerciseBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.library != widget.library ||
        oldWidget.locale != widget.locale) {
      _reload();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ExerciseLibraryQuery _query() {
    return ExerciseLibraryQuery(
      locale: widget.locale,
      searchText: _searchText.trim().isEmpty ? null : _searchText,
      classes: {..._classes},
      trainingCategories: {..._categories},
      bodyAreaIds: {..._bodyAreas},
      equipmentFamilyIds: {..._families},
      muscleGroupIds: _muscleGroupId == null
          ? const <String>{}
          : {_muscleGroupId!},
      muscleGroupMatch: _muscleGroupMatch,
    );
  }

  void _reload() {
    setState(() {
      _errorText = null;
      _results = widget.library.watchExercises(_query()).handleError((
        Object error,
      ) {
        if (mounted) {
          setState(() {
            _errorText = widget.vocabulary.text(
              'workout.library.error',
              widget.locale,
            );
          });
        }
      });
    });
  }

  bool get _hasFilters =>
      _searchText.trim().isNotEmpty ||
      _classes.isNotEmpty ||
      _categories.isNotEmpty ||
      _bodyAreas.isNotEmpty ||
      _families.isNotEmpty ||
      _muscleGroupId != null;

  String? get _selectedMuscleGroupName {
    final id = _muscleGroupId;
    if (id == null) return null;
    for (final group in widget.catalog.muscleGroups) {
      if (group.id == id) return group.displayName.text;
    }
    return id;
  }

  String _muscleMatchLabel(MuscleGroupMatch match) {
    return widget.vocabulary.text(
      match == MuscleGroupMatch.targetsOnly
          ? 'workout.library.muscle_search.match_targets'
          : 'workout.library.muscle_search.match_all',
      widget.locale,
    );
  }

  void _applyMuscleGroup(String? groupId) {
    if (_muscleGroupId == groupId) return;
    setState(() {
      _muscleGroupId = groupId;
    });
    _reload();
  }

  void _setMuscleGroupMatch(MuscleGroupMatch match) {
    if (_muscleGroupMatch == match) return;
    setState(() {
      _muscleGroupMatch = match;
    });
    if (_muscleGroupId != null) _reload();
  }

  void _clearMuscleFilter() {
    if (_muscleGroupId == null &&
        _muscleGroupMatch == MuscleGroupMatch.targetsOnly) {
      return;
    }
    setState(() {
      _muscleGroupId = null;
      _muscleGroupMatch = MuscleGroupMatch.targetsOnly;
    });
    _reload();
  }

  void _clearFilters() {
    _searchController.clear();
    _searchText = '';
    _classes.clear();
    _categories.clear();
    _bodyAreas.clear();
    _families.clear();
    _muscleGroupId = null;
    _muscleGroupMatch = MuscleGroupMatch.targetsOnly;
    _reload();
  }

  Future<void> _openMuscleSearch() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.9,
        child: MuscleSearchSheet(
          key: const ValueKey('workout.muscle_search.sheet'),
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          initialGroupId: _muscleGroupId,
          initialMatch: _muscleGroupMatch,
          onGroupSelected: _applyMuscleGroup,
          onMatchChanged: _setMuscleGroupMatch,
          onClear: _clearMuscleFilter,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final wikiRepository = widget.wikiRepository;
    final wikiCopy = WikiCopy(locale);
    return StreamBuilder<List<ExerciseSummary>>(
      stream: _results,
      builder: (context, snapshot) {
        final count = snapshot.data?.length;
        return CustomScrollView(
          key: const ValueKey('workout.library.scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      key: const ValueKey('workout.library.search'),
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText: vocab.text('workout.library.search', locale),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchText.isEmpty
                            ? null
                            : IconButton(
                                tooltip: vocab.text(
                                  'workout.library.clear_filters',
                                  locale,
                                ),
                                icon: const Icon(Icons.clear),
                                onPressed: _clearFilters,
                              ),
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        _searchText = value;
                        _reload();
                      },
                    ),
                  ),
                  if (wikiRepository != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: WorkoutCard(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            WikiLinkedText(
                              key: const ValueKey('workout.library.wiki_intro'),
                              text: wikiCopy.text('wiki.library.intro'),
                              locale: locale,
                              repository: wikiRepository,
                              onOpenAlias: (alias) => openWikiAlias(
                                context,
                                alias: alias,
                                repository: wikiRepository,
                                locale: locale,
                              ),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: ZenColors.muted,
                                    height: 1.45,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            TextButton.icon(
                              key: const ValueKey('workout.library.glossary'),
                              onPressed: () => showWikiGlossarySheet(
                                context,
                                repository: wikiRepository,
                                locale: locale,
                              ),
                              icon: const Icon(
                                Icons.menu_book_outlined,
                                size: 18,
                              ),
                              label: Text(wikiCopy.text('wiki.glossary.open')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          vocab.text('workout.library.filter_class', locale),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: ZenColors.muted,
                              ),
                        ),
                        if (count != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              vocab
                                  .text(
                                    'workout.library.result_count_short',
                                    locale,
                                  )
                                  .replaceAll('{count}', '$count'),
                              key: const ValueKey(
                                'workout.library.result_count',
                              ),
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: ZenColors.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        Tooltip(
                          message: vocab.text(
                            'workout.library.muscle_search.open_tooltip',
                            locale,
                          ),
                          child: FilledButton.tonalIcon(
                            key: const ValueKey(
                              'workout.library.muscle_search.open',
                            ),
                            onPressed: _openMuscleSearch,
                            icon: ZenReveal(
                              beginOffset: Offset.zero,
                              beginScale: 0.9,
                              child: SizedBox(
                                width: 18,
                                height: 28,
                                child: SvgPicture.asset(
                                  muscleBodyBaseAsset(MuscleBodyView.front),
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                            label: Text(
                              vocab.text(
                                'workout.library.muscle_search.open',
                                locale,
                              ),
                            ),
                          ),
                        ),
                        if (_muscleGroupId != null &&
                            _selectedMuscleGroupName != null)
                          Chip(
                            key: const ValueKey(
                              'workout.library.muscle_filter_chip',
                            ),
                            label: Text(
                              vocab
                                  .text(
                                    'workout.library.muscle_search.filtering',
                                    locale,
                                  )
                                  .replaceAll(
                                    '{group}',
                                    _selectedMuscleGroupName!,
                                  )
                                  .replaceAll(
                                    '{mode}',
                                    _muscleMatchLabel(_muscleGroupMatch),
                                  ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            deleteIcon: const Icon(
                              Icons.close,
                              size: 18,
                              key: ValueKey(
                                'workout.library.clear_muscle_filter',
                              ),
                            ),
                            deleteButtonTooltipMessage: vocab.text(
                              'workout.library.muscle_search.clear',
                              locale,
                            ),
                            onDeleted: _clearMuscleFilter,
                            backgroundColor: ZenColors.surfaceWarm,
                            side: const BorderSide(color: ZenColors.line),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (_hasFilters)
                          TextButton(
                            key: const ValueKey(
                              'workout.library.clear_filters',
                            ),
                            onPressed: _clearFilters,
                            child: Text(
                              vocab.text(
                                'workout.library.clear_filters',
                                locale,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _FilterRow(
                    title: vocab.text('workout.library.filter_class', locale),
                    children: [
                      for (final value in ExerciseClass.values)
                        _FilterChip(
                          key: ValueKey('workout.filter.class.${value.name}'),
                          label: vocab.exerciseClassLabel(value, locale),
                          icon: exerciseClassIcon(value),
                          selected: _classes.contains(value),
                          onSelected: (selected) {
                            setState(() {
                              selected
                                  ? _classes.add(value)
                                  : _classes.remove(value);
                            });
                            _reload();
                          },
                        ),
                    ],
                  ),
                  _FilterRow(
                    title: vocab.text(
                      'workout.library.filter_category',
                      locale,
                    ),
                    children: [
                      for (final value in TrainingCategory.values)
                        _FilterChip(
                          key: ValueKey(
                            'workout.filter.category.${value.name}',
                          ),
                          label: vocab.trainingCategoryLabel(value, locale),
                          icon: Icons.category_outlined,
                          selected: _categories.contains(value),
                          onSelected: (selected) {
                            setState(() {
                              selected
                                  ? _categories.add(value)
                                  : _categories.remove(value);
                            });
                            _reload();
                          },
                        ),
                    ],
                  ),
                  _FilterRow(
                    title: vocab.text(
                      'workout.library.filter_body_area',
                      locale,
                    ),
                    children: [
                      for (final area in widget.catalog.bodyAreas)
                        _FilterChip(
                          key: ValueKey('workout.filter.body_area.${area.id}'),
                          label: area.displayName.text,
                          icon: bodyAreaIcon(area.id),
                          selected: _bodyAreas.contains(area.id),
                          onSelected: (selected) {
                            setState(() {
                              selected
                                  ? _bodyAreas.add(area.id)
                                  : _bodyAreas.remove(area.id);
                            });
                            _reload();
                          },
                        ),
                    ],
                  ),
                  _FilterRow(
                    title: vocab.text(
                      'workout.library.filter_equipment',
                      locale,
                    ),
                    children: [
                      for (final family in widget.catalog.equipmentFamilies)
                        _FilterChip(
                          key: ValueKey(
                            'workout.filter.equipment.${family.id}',
                          ),
                          label: family.displayName.text,
                          icon: equipmentFamilyVisual(family.id).icon,
                          selectedColor: equipmentFamilyVisual(family.id).soft,
                          selected: _families.contains(family.id),
                          onSelected: (selected) {
                            setState(() {
                              selected
                                  ? _families.add(family.id)
                                  : _families.remove(family.id);
                            });
                            _reload();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
            _buildResultsSliver(context, snapshot),
          ],
        );
      },
    );
  }

  Widget _buildResultsSliver(
    BuildContext context,
    AsyncSnapshot<List<ExerciseSummary>> snapshot,
  ) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    if (_errorText != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorText!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _reload,
                  child: Text(vocab.text('workout.retry', locale)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (snapshot.hasError) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              vocab.text('workout.library.error', locale),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final exercises = snapshot.data!;
    if (exercises.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildEmptyState(context),
      );
    }
    final wikiRepository = widget.wikiRepository;
    // Both header/filter rows and results live in one CustomScrollView so the
    // header never traps the viewport on short phone screens.
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (index.isOdd) return const SizedBox(height: 10);
          final exercise = exercises[index ~/ 2];
          return _ExerciseCard(
            key: ValueKey('workout.exercise.${exercise.id}'),
            exercise: exercise,
            vocabulary: vocab,
            locale: locale,
            onOpenWiki: wikiRepository == null
                ? null
                : () => showExerciseWikiSheet(
                    context,
                    repository: wikiRepository,
                    catalog: widget.catalog,
                    vocabulary: vocab,
                    exerciseId: exercise.id,
                    locale: locale,
                  ),
            onTap: () => widget.onSelect(exercise),
          );
        }, childCount: exercises.length * 2 - 1),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final selectedName = _selectedMuscleGroupName;
    final message = selectedName == null
        ? vocab.text('workout.library.empty', locale)
        : vocab
              .text(
                _muscleGroupMatch == MuscleGroupMatch.targetsOnly
                    ? 'workout.library.muscle_empty_targets'
                    : 'workout.library.muscle_empty_any',
                locale,
              )
              .replaceAll('{group}', selectedName);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 32, color: ZenColors.muted),
            const SizedBox(height: 8),
            Text(
              message,
              key: const ValueKey('workout.library.empty'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: ZenColors.muted),
            ),
            if (_hasFilters) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                key: const ValueKey('workout.library.empty_clear'),
                onPressed: _clearFilters,
                child: Text(
                  vocab.text('workout.library.clear_filters', locale),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: title,
      container: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        child: Row(children: children),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.selectedColor = ZenColors.surfaceWarm,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        avatar: icon == null
            ? null
            : ExcludeSemantics(
                child: Icon(icon, size: 16, color: ZenColors.brandDeep),
              ),
        selected: selected,
        onSelected: onSelected,
        selectedColor: selectedColor,
        checkmarkColor: ZenColors.brandDeep,
      ),
    );
  }
}

/// Muscle-group filter chip with the approved tappable group illustration.
class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    super.key,
    required this.exercise,
    required this.vocabulary,
    required this.locale,
    required this.onTap,
    this.onOpenWiki,
  });

  final ExerciseSummary exercise;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onTap;
  final VoidCallback? onOpenWiki;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return WorkoutCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exercise.name.text,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (exercise.name.usedFallback)
                    WorkoutFallbackChip(vocabulary: vocabulary, locale: locale),
                  if (onOpenWiki != null)
                    IconButton(
                      key: ValueKey('workout.exercise.wiki.${exercise.id}'),
                      tooltip: WikiCopy(
                        locale,
                      ).text('wiki.library.open_entry_tooltip'),
                      icon: const Icon(Icons.menu_book_outlined, size: 20),
                      onPressed: onOpenWiki,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ExerciseClassBadge(
                    exerciseClass: exercise.exerciseClass,
                    vocabulary: vocabulary,
                    locale: locale,
                  ),
                  EquipmentFamilyChip(
                    familyId: exercise.primaryEquipmentFamilyId,
                    vocabulary: vocabulary,
                    locale: locale,
                  ),
                  for (final areaId in exercise.bodyAreaIds)
                    BodyAreaChip(
                      bodyAreaId: areaId,
                      vocabulary: vocabulary,
                      locale: locale,
                    ),
                ],
              ),
              if (exercise.summary != null &&
                  exercise.summary!.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        exercise.summary!.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (exercise.summary!.usedFallback) ...[
                      const SizedBox(width: 8),
                      WorkoutFallbackChip(
                        vocabulary: vocabulary,
                        locale: locale,
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Standalone exercise library page with detail navigation.
class ExerciseLibraryPage extends StatelessWidget {
  /// Creates the library page.
  const ExerciseLibraryPage({
    super.key,
    required this.library,
    required this.taxonomy,
    required this.vocabulary,
    required this.locale,
    this.wikiRepository,
  });

  /// Exercise library repository.
  final ExerciseLibraryRepository library;

  /// Taxonomy repository.
  final ExerciseTaxonomyRepository taxonomy;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional exercise wiki repository for entry sheets/hotlinks (P2.12).
  final ExerciseWikiRepository? wikiRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(vocabulary.text('workout.library.title', locale)),
      ),
      body: FutureBuilder<TaxonomyCatalog>(
        future: taxonomy.readCatalog(locale: locale),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                vocabulary.text('workout.content_unavailable', locale),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ExerciseBrowser(
            library: library,
            catalog: snapshot.data!,
            vocabulary: vocabulary,
            locale: locale,
            wikiRepository: wikiRepository,
            onSelect: (summary) {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ExerciseDetailPage.load(
                    library: library,
                    catalog: snapshot.data!,
                    vocabulary: vocabulary,
                    locale: locale,
                    wikiRepository: wikiRepository,
                    exerciseId: summary.id,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Exercise detail with canonical muscle mapping and optional wiki evidence.
class ExerciseDetailPage extends StatelessWidget {
  /// Creates a detail page from loaded [detail].
  const ExerciseDetailPage({
    super.key,
    required ExerciseDetail detail,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    this.wikiRepository,
    ExerciseLibraryRepository? library,
  }) : _detail = detail,
       _library = library,
       _exerciseId = null;

  /// Creates a detail page that loads [exerciseId] first.
  const ExerciseDetailPage.load({
    super.key,
    required ExerciseLibraryRepository library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    this.wikiRepository,
    required String exerciseId,
  }) : _detail = null,
       _library = library,
       _exerciseId = exerciseId;

  /// Loaded detail, or null when [_exerciseId] must be loaded.
  final ExerciseDetail? _detail;

  /// Loaded detail, when constructed with [ExerciseDetailPage].
  ExerciseDetail? get detail => _detail;

  final ExerciseLibraryRepository? _library;
  final String? _exerciseId;

  /// Optional exercise wiki repository for evidence/citations/hotlinks.
  final ExerciseWikiRepository? wikiRepository;

  /// Canonical taxonomy.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final loaded = _detail;
    if (loaded != null) return _buildPage(context, loaded);
    return Scaffold(
      appBar: AppBar(
        title: Text(vocabulary.text('workout.detail.title', locale)),
      ),
      body: FutureBuilder<ExerciseDetail?>(
        future: _library!.readExercise(_exerciseId!, locale: locale),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(vocabulary.text('workout.library.error', locale)),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final detail = snapshot.data;
          if (detail == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  vocabulary.text('workout.detail.not_found', locale),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return _buildPage(context, detail);
        },
      ),
    );
  }

  Widget _buildPage(BuildContext context, ExerciseDetail loaded) {
    final summary = loaded.summary;
    final wiki = wikiRepository;
    final textTheme = Theme.of(context).textTheme;
    final groupsById = {for (final g in catalog.muscleGroups) g.id: g};
    final regionsById = {for (final r in catalog.muscleRegions) r.id: r};
    return Scaffold(
      appBar: AppBar(
        title: Text(vocabulary.text('workout.detail.title', locale)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              summary.name.text,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (summary.name.usedFallback) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: WorkoutFallbackChip(
                  vocabulary: vocabulary,
                  locale: locale,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              '${vocabulary.text('workout.detail.canonical_id', locale)}: '
              '${summary.id}',
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
            if (summary.lastReviewed != null) ...[
              const SizedBox(height: 4),
              Text(
                '${vocabulary.text('workout.detail.reviewed', locale)}: '
                '${summary.lastReviewed!.iso8601}',
                style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ExerciseClassBadge(
                  exerciseClass: summary.exerciseClass,
                  vocabulary: vocabulary,
                  locale: locale,
                ),
                WorkoutChip(
                  label: vocabulary.trainingCategoryLabel(
                    summary.trainingCategory,
                    locale,
                  ),
                ),
                WorkoutChip(
                  label:
                      '${vocabulary.text('workout.detail.movement_pattern', locale)}: '
                      '${vocabulary.movementPatternLabel(summary.movementPattern, locale)}',
                ),
                EquipmentFamilyChip(
                  familyId: summary.primaryEquipmentFamilyId,
                  vocabulary: vocabulary,
                  locale: locale,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ExerciseVideoCard(
              exerciseId: summary.id,
              exerciseName: summary.name.text,
              vocabulary: vocabulary,
              locale: locale,
            ),
            const SizedBox(height: 12),
            if (_library != null) ...[
              ExercisePositionCard(
                key: ValueKey('positions-${summary.id}'),
                exerciseId: summary.id,
                library: _library,
                catalog: catalog,
                locale: locale,
              ),
              const SizedBox(height: 12),
            ],
            if (summary.summary != null && summary.summary!.text.isNotEmpty)
              WorkoutCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: WorkoutSectionTitle(
                            vocabulary.text('workout.detail.summary', locale),
                          ),
                        ),
                        if (summary.summary!.usedFallback)
                          WorkoutFallbackChip(
                            vocabulary: vocabulary,
                            locale: locale,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(summary.summary!.text, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            if (summary.summary != null && summary.summary!.text.isNotEmpty)
              const SizedBox(height: 12),
            WorkoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocabulary.text('workout.detail.equipment', locale),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final variant in loaded.equipmentVariants)
                        WorkoutChip(
                          label:
                              '${vocabulary.equipmentSubtypeLabel(variant.equipmentSubtypeId, locale)}'
                              '${variant.isPrimary ? ' · ${vocabulary.text('workout.detail.equipment_primary', locale)}' : ''}',
                          icon: variant.isPrimary
                              ? Icons.check_circle_outline
                              : Icons.circle_outlined,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            WorkoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocabulary.text('workout.detail.body_areas', locale),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final bodyAreaId in summary.bodyAreaIds)
                        BodyAreaChip(
                          bodyAreaId: bodyAreaId,
                          vocabulary: vocabulary,
                          locale: locale,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            WorkoutCard(
              key: const ValueKey('workout.detail.body_map'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocabulary.text('workout.detail.affected_muscles', locale),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    vocabulary.text(
                      'workout.detail.body_map_description',
                      locale,
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  MuscleBodyMap(
                    catalog: catalog,
                    vocabulary: vocabulary,
                    locale: locale,
                    targetGroupIds: summary.targetMuscleGroupIds,
                    supportingGroupIds: summary.supportingMuscleGroupIds,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            WorkoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkoutSectionTitle(
                    vocabulary.text('workout.detail.muscle_mapping', locale),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vocabulary.text('workout.detail.target_groups', locale),
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final groupId in summary.targetMuscleGroupIds)
                        if (wiki == null)
                          WorkoutChip(
                            label:
                                groupsById[groupId]?.displayName.text ??
                                groupId,
                            icon: Icons.adjust_rounded,
                          )
                        else
                          Semantics(
                            button: true,
                            child: InkWell(
                              key: ValueKey('workout.detail.group.$groupId'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => showMuscleGroupWikiSheet(
                                context,
                                repository: wiki,
                                groupId: groupId,
                                locale: locale,
                              ),
                              child: WorkoutChip(
                                label:
                                    groupsById[groupId]?.displayName.text ??
                                    groupId,
                                icon: Icons.adjust_rounded,
                              ),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    vocabulary.text('workout.detail.supporting_groups', locale),
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final groupId in summary.supportingMuscleGroupIds)
                        if (wiki == null)
                          WorkoutChip(
                            label:
                                groupsById[groupId]?.displayName.text ??
                                groupId,
                            icon: Icons.add_circle_outline,
                          )
                        else
                          Semantics(
                            button: true,
                            child: InkWell(
                              key: ValueKey('workout.detail.group.$groupId'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => showMuscleGroupWikiSheet(
                                context,
                                repository: wiki,
                                groupId: groupId,
                                locale: locale,
                              ),
                              child: WorkoutChip(
                                label:
                                    groupsById[groupId]?.displayName.text ??
                                    groupId,
                                icon: Icons.add_circle_outline,
                              ),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    vocabulary.text(
                      'workout.detail.region_contributions',
                      locale,
                    ),
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final contribution in loaded.muscleContributions)
                    if (wiki == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${regionsById[contribution.regionId]?.shortName.text ?? contribution.regionId}'
                          ' — ${(contribution.contribution * 100).round()}%',
                          style: textTheme.bodyMedium,
                        ),
                      )
                    else
                      Semantics(
                        button: true,
                        child: InkWell(
                          key: ValueKey(
                            'workout.detail.region.${contribution.regionId}',
                          ),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => showMuscleRegionWikiSheet(
                            context,
                            repository: wiki,
                            regionId: contribution.regionId,
                            locale: locale,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${regionsById[contribution.regionId]?.shortName.text ?? contribution.regionId}'
                                    ' — ${(contribution.contribution * 100).round()}%',
                                    style: textTheme.bodyMedium,
                                  ),
                                ),
                                const ExcludeSemantics(
                                  child: Icon(
                                    Icons.link_rounded,
                                    size: 16,
                                    color: ZenColors.brandDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            WorkoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: WorkoutSectionTitle(
                          vocabulary.text('workout.detail.technique', locale),
                        ),
                      ),
                      if (loaded.techniqueSummary.usedFallback)
                        WorkoutFallbackChip(
                          vocabulary: vocabulary,
                          locale: locale,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    loaded.techniqueSummary.text.isEmpty
                        ? vocabulary.text('workout.detail.no_technique', locale)
                        : loaded.techniqueSummary.text,
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (wiki != null) ...[
              const SizedBox(height: 12),
              ExerciseWikiEvidenceSection(
                repository: wiki,
                exerciseId: summary.id,
                locale: locale,
                onOpenEntry: () => showExerciseWikiSheet(
                  context,
                  repository: wiki,
                  catalog: catalog,
                  vocabulary: vocabulary,
                  exerciseId: summary.id,
                  locale: locale,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Page that lets a caller pick one approved exercise.
class ExercisePickerPage extends StatelessWidget {
  /// Creates the picker page.
  const ExercisePickerPage({
    super.key,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    this.wikiRepository,
  });

  /// Exercise library repository.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional exercise wiki repository for entry sheets/hotlinks (P2.12).
  final ExerciseWikiRepository? wikiRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(vocabulary.text('workout.library.pick_title', locale)),
      ),
      body: ExerciseBrowser(
        library: library,
        catalog: catalog,
        vocabulary: vocabulary,
        locale: locale,
        wikiRepository: wikiRepository,
        onSelect: (summary) => Navigator.of(context).pop(summary),
      ),
    );
  }
}

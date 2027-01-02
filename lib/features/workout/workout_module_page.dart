/// Self-contained P2.1 workout feature entry point.
///
/// `WorkoutModulePage` can be embedded in the P2.0 shell’s Training tab: it
/// takes the local repositories and local-day service, loads only approved
/// local content, and exposes Plans / Library / Log sections. It owns no
/// network, economy, analytics, or shell state.
library;

import 'package:flutter/material.dart';

import '../../app/zen_tab_stack.dart';
import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/exercise_wiki_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../domain/avatar/avatar_domain_service.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../theme/zen_segmented_tabs.dart';
import '../../theme/zen_timeline.dart';
import '../../theme/zen_tokens.dart';
import '../animations/zen_card_shimmer.dart';
import 'exercise_library_page.dart';
import 'owner_import_mapping_page.dart';
import 'plan_editor_page.dart';
import 'quick_workout.dart';
import 'quick_workout_copy.dart';
import 'quick_workout_sheet.dart';
import '../shared_workout/shared_workout_page.dart';
import 'widgets/workout_widgets.dart';
import 'workout_session_page.dart';
import 'workout_share.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Sections of the workout module.
enum WorkoutSection { plans, library, log }

/// Main embeddable workout module page.
class WorkoutModulePage extends StatefulWidget {
  /// Creates the workout module.
  const WorkoutModulePage({
    super.key,
    required this.exerciseLibrary,
    required this.exerciseTaxonomy,
    required this.planRepository,
    required this.sessionRepository,
    required this.localDayService,
    this.locale = kDefaultLocale,
    this.vocabulary,
    this.catalog,
    this.wikiRepository,
    this.ownerImporter,
    this.avatarService,
    this.initialSection = WorkoutSection.plans,
  });

  /// Approved exercise library read repository.
  final ExerciseLibraryRepository exerciseLibrary;

  /// Canonical taxonomy read repository.
  final ExerciseTaxonomyRepository exerciseTaxonomy;

  /// Workout plan repository.
  final WorkoutPlanRepository planRepository;

  /// Workout session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Requested UI locale.
  final String locale;

  /// Optional preloaded vocabulary for tests/embedding.
  final WorkoutVocabulary? vocabulary;

  /// Optional preloaded taxonomy catalog for tests/embedding.
  final TaxonomyCatalog? catalog;

  /// Optional exercise wiki repository for entry sheets/evidence/hotlinks
  /// (P2.12). When null the P2.1 library/detail behavior is unchanged.
  final ExerciseWikiRepository? wikiRepository;

  /// Optional owner-import service for source muscle groups and remapping.
  final OwnerJournalImporter? ownerImporter;

  /// Optional avatar service for the shared workout room.
  final AvatarDomainService? avatarService;

  /// Initial selected section.
  final WorkoutSection initialSection;

  @override
  State<WorkoutModulePage> createState() => _WorkoutModulePageState();
}

class _WorkoutModulePageState extends State<WorkoutModulePage> {
  WorkoutVocabulary? _vocabulary;
  TaxonomyCatalog? _catalog;
  bool _loading = true;
  String? _errorText;
  late WorkoutSection _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    final providedVocabulary = widget.vocabulary;
    final providedCatalog = widget.catalog;
    if (providedVocabulary != null && providedCatalog != null) {
      _vocabulary = providedVocabulary;
      _catalog = providedCatalog;
      _loading = false;
    } else {
      _load(initial: true);
    }
  }

  Future<void> _load({bool initial = false}) async {
    if (!initial) {
      setState(() {
        _loading = true;
        _errorText = null;
      });
    }
    try {
      final results = await Future.wait<Object?>([
        widget.vocabulary == null
            ? WorkoutVocabulary.load()
            : Future<WorkoutVocabulary?>.value(widget.vocabulary),
        widget.catalog == null
            ? widget.exerciseTaxonomy.readCatalog(locale: widget.locale)
            : Future<TaxonomyCatalog?>.value(widget.catalog),
      ]);
      if (!mounted) return;
      setState(() {
        _vocabulary = results[0] as WorkoutVocabulary;
        _catalog = results[1] as TaxonomyCatalog;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = 'workout.content_unavailable';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    if (_loading) {
      return const Center(
        child: ZenCardShimmer(label: 'Loading training content'),
      );
    }
    final vocabulary = _vocabulary;
    final catalog = _catalog;
    if (vocabulary == null || catalog == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                vocabulary?.text(
                      _errorText ?? 'workout.content_unavailable',
                      locale,
                    ) ??
                    'Local content could not be loaded.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ZenOutlinedButton(
                onPressed: _load,
                child: Text(
                  vocabulary?.text('workout.retry', locale) ?? 'Retry',
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: WorkoutPageHeading(
            title: vocabulary.text('workout.module.title', locale),
            subtitle: vocabulary.text('workout.module.subtitle', locale),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ZenSegmentedTabs<WorkoutSection>(
            options: [
              ZenSegmentOption(
                value: WorkoutSection.plans,
                icon: Icons.checklist_outlined,
                label: vocabulary.text('workout.section.plans', locale),
              ),
              ZenSegmentOption(
                value: WorkoutSection.library,
                icon: Icons.menu_book_outlined,
                label: vocabulary.text('workout.section.library', locale),
              ),
              ZenSegmentOption(
                value: WorkoutSection.log,
                icon: Icons.history,
                label: vocabulary.text('workout.section.log', locale),
              ),
            ],
            selected: _section,
            onChanged: (section) => setState(() => _section = section),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ZenTabStack(
            index: _section.index,
            showTabWipe: false,
            transitionDuration: const Duration(milliseconds: 220),
            builders: [
              (context) => WorkoutPlansTab(
                planRepository: widget.planRepository,
                sessionRepository: widget.sessionRepository,
                library: widget.exerciseLibrary,
                catalog: catalog,
                localDayService: widget.localDayService,
                vocabulary: vocabulary,
                locale: locale,
                ownerImporter: widget.ownerImporter,
              ),
              (context) => _WorkoutLibraryTab(
                library: widget.exerciseLibrary,
                catalog: catalog,
                vocabulary: vocabulary,
                locale: locale,
                wikiRepository: widget.wikiRepository,
              ),
              (context) => WorkoutLogTab(
                sessionRepository: widget.sessionRepository,
                planRepository: widget.planRepository,
                library: widget.exerciseLibrary,
                catalog: catalog,
                localDayService: widget.localDayService,
                vocabulary: vocabulary,
                locale: locale,
                ownerImporter: widget.ownerImporter,
                avatarService: widget.avatarService,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkoutLibraryTab extends StatelessWidget {
  const _WorkoutLibraryTab({
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.wikiRepository,
  });

  final ExerciseLibraryRepository library;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final ExerciseWikiRepository? wikiRepository;

  @override
  Widget build(BuildContext context) {
    return ExerciseBrowser(
      library: library,
      catalog: catalog,
      vocabulary: vocabulary,
      locale: locale,
      wikiRepository: wikiRepository,
      onSelect: (summary) {
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ExerciseDetailPage.load(
              library: library,
              catalog: catalog,
              vocabulary: vocabulary,
              locale: locale,
              wikiRepository: wikiRepository,
              exerciseId: summary.id,
            ),
          ),
        );
      },
    );
  }
}

/// Plans list tab with create/edit/delete and start-session actions.
class WorkoutPlansTab extends StatelessWidget {
  /// Creates the plans tab.
  const WorkoutPlansTab({
    super.key,
    required this.planRepository,
    required this.sessionRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    this.ownerImporter,
  });

  /// Plan repository.
  final WorkoutPlanRepository planRepository;

  /// Session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Exercise library repository.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared local-day service.
  final LocalDayService localDayService;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional owner-import service for session remapping.
  final OwnerJournalImporter? ownerImporter;

  Future<void> _openEditor(BuildContext context, {int? planId}) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => PlanEditorPage(
          planRepository: planRepository,
          library: library,
          catalog: catalog,
          vocabulary: vocabulary,
          locale: locale,
          planId: planId,
        ),
      ),
    );
  }

  Future<void> _startSession(
    BuildContext context, {
    int? planId,
    List<QuickExerciseTarget>? quickPlan,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WorkoutSessionPage(
          sessionRepository: sessionRepository,
          planRepository: planRepository,
          library: library,
          catalog: catalog,
          localDayService: localDayService,
          vocabulary: vocabulary,
          locale: locale,
          planId: planId,
          ownerImporter: ownerImporter,
          focusMode: true,
          quickPlan: quickPlan,
        ),
      ),
    );
  }

  Future<void> _openQuickWorkout(BuildContext context) async {
    final targets = await showQuickWorkoutSheet(
      context,
      library: library,
      catalog: catalog,
      vocabulary: vocabulary,
      locale: locale,
    );
    if (targets == null || !context.mounted) return;
    await _startSession(context, quickPlan: targets.isEmpty ? null : targets);
  }

  Future<void> _deletePlan(
    BuildContext context,
    WorkoutPlanSummary plan,
  ) async {
    final confirmed = await showWorkoutConfirmDialog(
      context,
      title: vocabulary.text('workout.plans.delete_title', locale),
      body: vocabulary.text('workout.plans.delete_body', locale),
      cancelLabel: vocabulary.text('workout.cancel', locale),
      confirmLabel: vocabulary.text('workout.delete', locale),
    );
    if (!confirmed) return;
    try {
      await planRepository.deletePlan(plan.id);
    } on RepositoryInvariantException catch (error) {
      if (!context.mounted) return;
      final message = vocabulary.errorFor(error.code, locale);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupsById = {
      for (final group in catalog.muscleGroups) group.id: group,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Container(
            key: const ValueKey('workout.plans.quick_start_card'),
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2D4A3C), Color(0xFF1C3329)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2213241D),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  vocabulary.text('workout.mode.quick', locale),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  quickWorkoutText('quick.card.hint', locale),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                ZenFilledButton.icon(
                  key: const ValueKey('workout.plans.quick_start'),
                  onPressed: () => _openQuickWorkout(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: ZenColors.focusAccent,
                    foregroundColor: ZenColors.focusCanvas,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(
                    quickWorkoutText('quick.card.action', locale),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  vocabulary.text('workout.plans.title', locale),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ZenColors.brandDeep,
                  ),
                ),
              ),
              ZenFilledButton.icon(
                key: const ValueKey('workout.plans.new'),
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
                label: Text(vocabulary.text('workout.plans.new', locale)),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<WorkoutPlanSummary>>(
            stream: planRepository.watchPlans(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    vocabulary.text('workout.content_unavailable', locale),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: ZenCardShimmer(label: 'Loading workout plans'),
                );
              }
              final plans = snapshot.data!;
              if (plans.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      vocabulary.text('workout.plans.empty', locale),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: ZenColors.muted),
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: plans.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  return WorkoutCard(
                    key: ValueKey('workout.plan.card.${plan.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                plan.name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            WorkoutChip(
                              label: vocabulary.text(
                                plan.active
                                    ? 'workout.plans.active'
                                    : 'workout.plans.inactive',
                                locale,
                              ),
                              icon: plan.active
                                  ? Icons.check_circle_outline
                                  : Icons.pause_circle_outline,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (plan.dayOfWeek != null)
                              WorkoutChip(
                                label: vocabulary.dayOfWeekLabel(
                                  plan.dayOfWeek!,
                                  locale,
                                ),
                                icon: Icons.calendar_today_outlined,
                              ),
                            if (plan.targetFrequencyPerWeek != null)
                              WorkoutChip(
                                label:
                                    '${plan.targetFrequencyPerWeek} '
                                    '${vocabulary.text('workout.plans.frequency', locale)}',
                                icon: Icons.repeat,
                              ),
                            for (final groupId in plan.targetMuscleGroupIds)
                              WorkoutChip(
                                label:
                                    groupsById[groupId]?.displayName.text ??
                                    groupId,
                                icon: Icons.adjust_rounded,
                              ),
                          ],
                        ),
                        if (plan.notes != null && plan.notes!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            plan.notes!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: ZenColors.muted),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ZenFilledButton.icon(
                              key: ValueKey('workout.plan.start.${plan.id}'),
                              onPressed: () =>
                                  _startSession(context, planId: plan.id),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                vocabulary.text('workout.plans.start', locale),
                              ),
                            ),
                            ZenOutlinedButton.icon(
                              key: ValueKey('workout.plan.edit.${plan.id}'),
                              onPressed: () =>
                                  _openEditor(context, planId: plan.id),
                              icon: const Icon(Icons.edit_outlined),
                              label: Text(
                                vocabulary.text('workout.plans.edit', locale),
                              ),
                            ),
                            ZenTextButton.icon(
                              key: ValueKey('workout.plan.delete.${plan.id}'),
                              onPressed: () => _deletePlan(context, plan),
                              icon: const Icon(Icons.delete_outline),
                              label: Text(
                                vocabulary.text('workout.plans.delete', locale),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

IconData _sessionKindIcon(WorkoutKind kind) => switch (kind) {
  WorkoutKind.strength => Icons.fitness_center_rounded,
  WorkoutKind.cardio => Icons.directions_run_rounded,
  WorkoutKind.mobility => Icons.self_improvement_rounded,
  WorkoutKind.other => Icons.sports_rounded,
};

Color _sessionKindAccent(WorkoutKind kind) => switch (kind) {
  WorkoutKind.strength => ZenColors.brand,
  WorkoutKind.cardio => ZenColors.clay,
  WorkoutKind.mobility => ZenColors.vitality,
  WorkoutKind.other => ZenColors.muted,
};

/// Session history tab with range filter and start-workout entry.
class WorkoutLogTab extends StatefulWidget {
  /// Creates the log tab.
  const WorkoutLogTab({
    super.key,
    required this.sessionRepository,
    required this.planRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    this.ownerImporter,
    this.avatarService,
  });

  /// Session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Plan repository.
  final WorkoutPlanRepository planRepository;

  /// Exercise library repository.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared local-day service.
  final LocalDayService localDayService;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional owner-import service for source muscle groups and remapping.
  final OwnerJournalImporter? ownerImporter;

  /// Optional avatar service for the shared workout room.
  final AvatarDomainService? avatarService;

  @override
  State<WorkoutLogTab> createState() => _WorkoutLogTabState();
}

class _WorkoutLogTabState extends State<WorkoutLogTab> {
  int _rangeDays = 30;
  Stream<List<WorkoutSession>>? _stream;
  int? _sharingSessionId;
  bool _showAllSessions = false;

  @override
  void initState() {
    super.initState();
    _stream = _streamForRange();
  }

  @override
  void didUpdateWidget(covariant WorkoutLogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionRepository != widget.sessionRepository ||
        oldWidget.localDayService != widget.localDayService) {
      _reload();
    }
  }

  LocalDate _today() {
    final now = widget.localDayService.nowUtc();
    return widget.localDayService.localDateAt(now);
  }

  /// Civil-date subtraction for the display window only; local dates are
  /// calendar dates, so UTC arithmetic avoids DST length effects.
  LocalDate _daysBefore(LocalDate date, int days) {
    final shifted = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: days));
    return LocalDate(shifted.year, shifted.month, shifted.day);
  }

  Stream<List<WorkoutSession>> _streamForRange() {
    final end = _today();
    final start = _daysBefore(end, _rangeDays - 1);
    return widget.sessionRepository.watchSessions(
      dateRange: LocalDateRange(start: start, end: end),
    );
  }

  void _reload() {
    setState(() {
      _showAllSessions = false;
      _stream = _streamForRange();
    });
  }

  Future<void> _openMappings() async {
    final importer = widget.ownerImporter;
    if (importer == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OwnerImportMappingPage(
          importer: importer,
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
  }

  Future<void> _openSharedWorkout() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SharedWorkoutPage(
          sessionRepository: widget.sessionRepository,
          planRepository: widget.planRepository,
          library: widget.library,
          catalog: widget.catalog,
          localDayService: widget.localDayService,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          avatarService: widget.avatarService,
          ownerImporter: widget.ownerImporter,
        ),
      ),
    );
  }

  Future<void> _openSession(int sessionId) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WorkoutSessionPage(
          sessionRepository: widget.sessionRepository,
          planRepository: widget.planRepository,
          library: widget.library,
          catalog: widget.catalog,
          localDayService: widget.localDayService,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          sessionId: sessionId,
          ownerImporter: widget.ownerImporter,
        ),
      ),
    );
  }

  Future<void> _startSession() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WorkoutSessionPage(
          sessionRepository: widget.sessionRepository,
          planRepository: widget.planRepository,
          library: widget.library,
          catalog: widget.catalog,
          localDayService: widget.localDayService,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          ownerImporter: widget.ownerImporter,
          focusMode: true,
        ),
      ),
    );
  }

  Future<void> _shareSession(WorkoutSession session) async {
    if (_sharingSessionId != null) return;
    setState(() => _sharingSessionId = session.id);
    try {
      final detail = await widget.sessionRepository.readSession(session.id);
      if (detail == null) {
        throw StateError('The workout is no longer available.');
      }
      var stageNumber = 1;
      final avatar = widget.avatarService;
      if (avatar != null) {
        final state = await avatar.readState();
        stageNumber = state?.displayStageNumber ?? 1;
      }
      final summary = await buildWorkoutShareSummary(
        detail: detail,
        library: widget.library,
        catalog: widget.catalog,
        vocabulary: widget.vocabulary,
        locale: widget.locale,
        stageNumber: stageNumber,
      );
      if (!mounted) return;
      await showWorkoutShareSheet(context, summary: summary);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.locale == 'es'
                ? 'No se pudo preparar el entrenamiento para compartir.'
                : 'Could not prepare this workout for sharing.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharingSessionId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  vocab.text('workout.log.title', locale),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.brandDeep,
                  ),
                ),
              ),
              ZenFilledButton.icon(
                key: const ValueKey('workout.log.start'),
                onPressed: _startSession,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(vocab.text('workout.log.start', locale)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final days in const [7, 30, 90])
                ChoiceChip(
                  key: ValueKey('workout.log.range.$days'),
                  label: Text(
                    vocab.text(
                      days == 7
                          ? 'workout.log.last_7'
                          : days == 30
                          ? 'workout.log.last_30'
                          : 'workout.log.last_90',
                      locale,
                    ),
                  ),
                  selected: _rangeDays == days,
                  selectedColor: ZenColors.surfaceWarm,
                  onSelected: (_) {
                    setState(() {
                      _rangeDays = days;
                      _showAllSessions = false;
                    });
                    _reload();
                  },
                ),
              if (widget.ownerImporter != null)
                ZenTextButton.icon(
                  key: const ValueKey('workout.log.mappings'),
                  onPressed: _openMappings,
                  icon: const Icon(Icons.link, size: 18),
                  label: Text(vocab.text('workout.log.mappings', locale)),
                ),
              ZenTextButton.icon(
                key: const ValueKey('workout.log.shared'),
                onPressed: _openSharedWorkout,
                icon: const Icon(Icons.people_alt_outlined, size: 18),
                label: Text(vocab.text('workout.log.shared', locale)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<WorkoutSession>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    vocab.text('workout.content_unavailable', locale),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: ZenCardShimmer(label: 'Loading workout history'),
                );
              }
              final sessions = snapshot.data!;
              if (sessions.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      vocab.text('workout.log.empty', locale),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: ZenColors.muted),
                    ),
                  ),
                );
              }
              final ordered = sessions.reversed.toList(growable: false);
              final visible = _showAllSessions
                  ? ordered
                  : ordered.take(5).toList(growable: false);
              return ListView(
                key: const ValueKey('workout.log.timeline'),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  ZenTimeline(
                    bottomPadding: 14,
                    entries: [
                      for (final session in visible)
                        ZenTimelineEntry(
                          key: ValueKey('workout.log.entry.${session.id}'),
                          icon: _sessionKindIcon(session.kind),
                          accent: _sessionKindAccent(session.kind),
                          child: WorkoutCard(
                            key: ValueKey('workout.session.card.${session.id}'),
                            padding: EdgeInsets.zero,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => _openSession(session.id),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${vocab.sessionKindLabel(session.kind, locale)} · '
                                                '${session.localDate.iso8601}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              if (session.durationMin == null &&
                                                  session.effortTier == null &&
                                                  session.rpe == null &&
                                                  session.origin !=
                                                      RecordOrigin.imported)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 2,
                                                      ),
                                                  child: Text(
                                                    vocab.text(
                                                      'workout.log.open',
                                                      locale,
                                                    ),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color:
                                                              ZenColors.muted,
                                                        ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          key: ValueKey(
                                            'workout.share.${session.id}',
                                          ),
                                          tooltip: widget.locale == 'es'
                                              ? 'Compartir entrenamiento'
                                              : 'Share workout',
                                          onPressed: _sharingSessionId == null
                                              ? () => _shareSession(session)
                                              : null,
                                          icon: _sharingSessionId == session.id
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : const Icon(
                                                  Icons.share_outlined,
                                                ),
                                        ),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (session.durationMin != null)
                                          WorkoutChip(
                                            label:
                                                '${session.durationMin} '
                                                '${vocab.text('workout.log.duration_min', locale)}',
                                            icon: Icons.timer_outlined,
                                          ),
                                        if (session.effortTier != null)
                                          WorkoutChip(
                                            label: vocab.effortLabel(
                                              session.effortTier!,
                                              locale,
                                            ),
                                            icon: Icons.bolt_outlined,
                                          ),
                                        if (session.rpe != null)
                                          WorkoutChip(
                                            label: 'RPE ${session.rpe}',
                                            icon: Icons.speed_outlined,
                                          ),
                                        if (session.origin ==
                                            RecordOrigin.imported)
                                          WorkoutChip(
                                            label: vocab.originLabel(
                                              session.origin,
                                              locale,
                                            ),
                                            icon: Icons.input_rounded,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (ordered.length > 5)
                    Center(
                      child: ZenTextButton.icon(
                        key: const ValueKey('workout.log.show_all'),
                        onPressed: () => setState(
                          () => _showAllSessions = !_showAllSessions,
                        ),
                        icon: Icon(
                          _showAllSessions
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _showAllSessions
                              ? (locale == 'es'
                                    ? 'Mostrar las últimas 5'
                                    : 'Show last 5')
                              : (locale == 'es'
                                    ? 'Ver las ${ordered.length} sesiones'
                                    : 'Show all ${ordered.length} sessions'),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

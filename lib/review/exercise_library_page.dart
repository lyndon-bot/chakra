import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../features/visuals/visual_pass_assets.dart';
import '../theme/zen_tokens.dart';
import 'exercise_library_data.dart';
import 'exercise_saves.dart';
import 'muscle_progress.dart';
import 'profile_store.dart';
import 'stage_data.dart';
import 'taxonomy_data.dart';
import 'zen_economy.dart';
import '../theme/zen_buttons.dart';

const _serif = 'serif';
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _dayMonth(DateTime? value) {
  if (value == null) return 'date unknown';
  return '${_months[value.month - 1]} ${value.day}';
}

class _FamilyVisual {
  const _FamilyVisual({
    required this.icon,
    required this.base,
    required this.soft,
  });

  final IconData icon;
  final Color base;
  final Color soft;
}

const _familyVisuals = <String, _FamilyVisual>{
  'machine': _FamilyVisual(
    icon: Icons.precision_manufacturing_outlined,
    base: ZenColors.equipmentMachine,
    soft: ZenColors.equipmentMachineSoft,
  ),
  'free_weights': _FamilyVisual(
    icon: Icons.fitness_center,
    base: ZenColors.equipmentFreeWeights,
    soft: ZenColors.equipmentFreeWeightsSoft,
  ),
  'weighted_calisthenics': _FamilyVisual(
    icon: Icons.sports_gymnastics_outlined,
    base: ZenColors.equipmentWeightedCalisthenics,
    soft: ZenColors.equipmentWeightedCalisthenicsSoft,
  ),
  'bodyweight_calisthenics': _FamilyVisual(
    icon: Icons.accessibility_new_rounded,
    base: ZenColors.equipmentBodyweightCalisthenics,
    soft: ZenColors.equipmentBodyweightCalisthenicsSoft,
  ),
  'bands_suspension': _FamilyVisual(
    icon: Icons.waves,
    base: ZenColors.equipmentBandsSuspension,
    soft: ZenColors.equipmentBandsSuspensionSoft,
  ),
  'cardio_equipment': _FamilyVisual(
    icon: Icons.directions_run,
    base: ZenColors.equipmentCardioEquipment,
    soft: ZenColors.equipmentCardioEquipmentSoft,
  ),
  'conditioning_functional': _FamilyVisual(
    icon: Icons.flash_on,
    base: ZenColors.equipmentConditioningFunctional,
    soft: ZenColors.equipmentConditioningFunctionalSoft,
  ),
};

const _unknownFamily = _FamilyVisual(
  icon: Icons.help_outline_rounded,
  base: ZenColors.muted,
  soft: ZenColors.surfaceWarm,
);

_FamilyVisual _familyVisual(String family) =>
    _familyVisuals[family] ?? _unknownFamily;

class _IntensityVisual {
  const _IntensityVisual({
    required this.icon,
    required this.accent,
    required this.description,
  });

  final IconData icon;
  final Color accent;
  final String description;
}

const _intensityVisuals = <ExerciseIntensity, _IntensityVisual>{
  ExerciseIntensity.light: _IntensityVisual(
    icon: Icons.spa_outlined,
    accent: ZenColors.brand,
    description: 'Gentle pace',
  ),
  ExerciseIntensity.steady: _IntensityVisual(
    icon: Icons.self_improvement_rounded,
    accent: ZenColors.gold,
    description: 'Balanced effort',
  ),
  ExerciseIntensity.hard: _IntensityVisual(
    icon: Icons.bolt_rounded,
    accent: ZenColors.clay,
    description: 'Push day',
  ),
};

class ExerciseLibraryPage extends StatefulWidget {
  const ExerciseLibraryPage({
    super.key,
    this.profile,
    this.profileLabel,
    this.saveStore,
    this.ledgerStore,
  });

  final ReviewProfileData? profile;
  final String? profileLabel;
  final ExerciseSaveStore? saveStore;
  final ZenLedgerStore? ledgerStore;

  @override
  State<ExerciseLibraryPage> createState() => _ExerciseLibraryPageState();
}

class _ExerciseLibraryPageState extends State<ExerciseLibraryPage> {
  final _searchController = TextEditingController();
  late final ExerciseSaveStore _saveStore;
  late final ZenLedgerStore _ledgerStore;
  late final ValueNotifier<ZenWallet> _wallet;
  late final ValueNotifier<int> _monkeyStage;
  ExerciseMuscleLibrary? _library;
  ReviewProfileData? _profile;
  List<SavedExercise> _saves = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  ExerciseIntensity? _tierFilter;

  @override
  void initState() {
    super.initState();
    _saveStore = widget.saveStore ?? ExerciseSaveStore();
    _ledgerStore = widget.ledgerStore ?? ZenLedgerStore();
    _wallet = ValueNotifier(const ZenWallet([]));
    _monkeyStage = ValueNotifier(2);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _wallet.dispose();
    _monkeyStage.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final library = await ExerciseMuscleLibrary.load();
      final profile =
          widget.profile ?? await ReviewLocalStore().loadStarterProfile();
      final saves = await _saveStore.load();
      final wallet = await _ledgerStore.loadWallet();
      if (!mounted) return;
      setState(() {
        _library = library;
        _profile = profile;
        _saves = saves;
        _loading = false;
      });
      _wallet.value = wallet;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _reloadSaves() async {
    final saves = await _saveStore.load();
    if (!mounted) return;
    setState(() => _saves = saves);
  }

  String get _profileLabel =>
      widget.profileLabel ??
      (widget.profile == null
          ? 'Approved starter journal'
          : 'Your local journal');

  Future<void> _openExercise(ExerciseMuscle exercise) async {
    final library = _library;
    if (library == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExerciseDetailPage(
          exercise: exercise,
          library: library,
          profile: _profile,
          profileLabel: _profileLabel,
          saveStore: _saveStore,
          initialSaves: _saves,
          ledgerStore: _ledgerStore,
          wallet: _wallet,
          monkeyStage: _monkeyStage,
        ),
      ),
    );
    if (mounted) await _reloadSaves();
  }

  Future<void> _quickSwap(SavedExercise saved, ExerciseMuscle exercise) async {
    final library = _library;
    if (library == null) return;
    final replacement = await pickHotSwap(
      context,
      library: library,
      exercise: exercise,
    );
    if (replacement == null) return;
    await _saveStore.replace(saved.exerciseId, replacement.id);
    if (!mounted) return;
    await _reloadSaves();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Hot-swapped to ${replacement.name}. Kept your ${saved.intensity.label} tier.',
          ),
        ),
      );
  }

  List<ExerciseMuscle> get _filteredExercises {
    return _library?.search(_query) ?? const [];
  }

  List<SavedExercise> get _filteredSaves {
    return _saves
        .where((saved) => _tierFilter == null || saved.intensity == _tierFilter)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exercise library')),
      backgroundColor: ZenColors.paper,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: ZenColors.brand),
            )
          : _error != null
          ? _LibraryError(message: _error!)
          : _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final library = _library!;
    final exercises = _filteredExercises;
    final saved = _filteredSaves;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.spa_outlined, size: 17, color: ZenColors.brand),
                    SizedBox(width: 6),
                    Text('ZEN MONKEY · MOVEMENT GARDEN', style: _eyebrow),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Find your next movement', style: _display),
                const SizedBox(height: 8),
                const Text(
                  'Each map shows targeted and supporting muscle groups by relative contribution. Growth is training-load progress from your journal, not a measurement of muscle size.',
                  style: _body,
                ),
                const SizedBox(height: 14),
                _InfoCard(
                  icon: Icons.spa_outlined,
                  text:
                      'Growth source: $_profileLabel. Training progress compares the latest and previous comparable exposures using sets × reps × load parsed from the journal.',
                ),
                const SizedBox(height: 14),
                _GardenHud(
                  wallet: _wallet,
                  stageIndex: _monkeyStage,
                  onOpenStages: () =>
                      showMonkeyStagePicker(context, _monkeyStage),
                  onOpenLedger: () => showZenLedgerSheet(context, _wallet),
                ),
                const SizedBox(height: 14),
                _InfoCard(
                  icon: Icons.menu_book_outlined,
                  text: kUse3dVisualPasses
                      ? 'Every exercise has a how-to card; ${library.howTos.values.where((h) => h.steps.isNotEmpty).length} include a written step flow and ${library.howTos.values.where((h) => h.diagram != null).length} include a 3D-rendered technique illustration (F-036). Steps are English reference text; ${library.howTos.values.where((h) => h.hasReviewAuthoredSteps).length} source gaps are review-authored. P1.12 localization and citations remain pending.'
                      : 'Every exercise has a how-to card; ${library.howTos.values.where((h) => h.steps.isNotEmpty).length} include a written step flow and ${library.howTos.values.where((h) => h.diagram != null).length} include a licensed RepDB illustration. Steps are English reference text; ${library.howTos.values.where((h) => h.hasReviewAuthoredSteps).length} source gaps are review-authored. P1.12 localization and citations remain pending.',
                ),
                if (kUse3dVisualPasses) ...[
                  const SizedBox(height: 14),
                  const _InfoCard(
                    icon: Icons.layers_outlined,
                    text:
                        'F-036: 3D-rendered avatar and technique illustrations are shown; the shared muscle body map uses the accepted 2D SVG baseline. Accepted SVG/photo baseline files remain packaged for A/B builds.',
                  ),
                ],
                const SizedBox(height: 14),
                _SearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                ),
                if (_saves.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _SectionTitle('Saved practice'),
                  const SizedBox(height: 6),
                  const Text(
                    'Filter by the effort you have energy for. Light, Steady, and Hard are your tags.',
                    style: _bodySmall,
                  ),
                  const SizedBox(height: 9),
                  _TierFilter(
                    selected: _tierFilter,
                    onChanged: (value) => setState(() => _tierFilter = value),
                  ),
                  const SizedBox(height: 10),
                  if (saved.isEmpty)
                    const _InfoCard(
                      icon: Icons.bookmark_border_rounded,
                      text: 'Nothing is saved in this effort tier yet.',
                    )
                  else
                    for (final item in saved) ...[
                      _SavedExerciseCard(
                        saved: item,
                        library: library,
                        onOpen: () {
                          final current = library.byId(item.exerciseId);
                          if (current != null) _openExercise(current);
                        },
                        onSwap: () {
                          final current = library.byId(item.exerciseId);
                          if (current != null) _quickSwap(item, current);
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
                const SizedBox(height: 16),
                _SectionTitle(
                  _query.trim().isEmpty ? 'All exercises' : 'Search results',
                ),
                const SizedBox(height: 4),
                Text(
                  'Showing ${exercises.length} of ${library.exercises.length} exercises',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          sliver: exercises.isEmpty
              ? SliverToBoxAdapter(
                  child: _InfoCard(
                    icon: Icons.search_off_rounded,
                    text: 'No exercise matches “${_query.trim()}”.',
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final exercise = exercises[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _ExerciseCard(
                        exercise: exercise,
                        library: library,
                        onTap: () => _openExercise(exercise),
                      ),
                    );
                  }, childCount: exercises.length),
                ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: _AttributionNote(),
          ),
        ),
      ],
    );
  }
}

class ExerciseDetailPage extends StatefulWidget {
  const ExerciseDetailPage({
    super.key,
    required this.exercise,
    required this.library,
    required this.profile,
    required this.profileLabel,
    required this.saveStore,
    required this.initialSaves,
    required this.ledgerStore,
    required this.wallet,
    required this.monkeyStage,
  });

  final ExerciseMuscle exercise;
  final ExerciseMuscleLibrary library;
  final ReviewProfileData? profile;
  final String profileLabel;
  final ExerciseSaveStore saveStore;
  final List<SavedExercise> initialSaves;
  final ZenLedgerStore ledgerStore;
  final ValueNotifier<ZenWallet> wallet;
  final ValueNotifier<int> monkeyStage;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage> {
  late ExerciseMuscle _exercise;
  late Map<String, GroupTrainingProgress> _progress;
  ExerciseIntensity? _savedIntensity;
  ExerciseIntensity? _pendingIntensity;
  bool _completed = false;
  int? _completedReward;

  @override
  void initState() {
    super.initState();
    _exercise = widget.exercise;
    _progress = widget.profile == null
        ? const {}
        : buildGroupTrainingProgress(widget.profile!);
    _savedIntensity = _savedFor(_exercise.id);
    _pendingIntensity = _savedIntensity;
  }

  ExerciseIntensity? _savedFor(String exerciseId) {
    for (final saved in widget.initialSaves) {
      if (saved.exerciseId == exerciseId) return saved.intensity;
    }
    return null;
  }

  Future<void> _save() async {
    final tier = _pendingIntensity;
    if (tier == null) return;
    await widget.saveStore.save(_exercise.id, tier);
    if (!mounted) return;
    setState(() => _savedIntensity = tier);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved ${_exercise.name} for ${tier.label} days.'),
        ),
      );
  }

  Future<void> _remove() async {
    await widget.saveStore.remove(_exercise.id);
    if (!mounted) return;
    setState(() {
      _savedIntensity = null;
      _pendingIntensity = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Removed from saved practice.')),
      );
  }

  Future<void> _completePractice() async {
    final tier = _pendingIntensity;
    if (tier == null || _completed) return;
    try {
      final wallet = await widget.ledgerStore.recordWorkout(
        exerciseId: _exercise.id,
        exerciseName: _exercise.name,
        intensity: tier,
      );
      if (!mounted) return;
      widget.wallet.value = wallet;
      setState(() {
        _completed = true;
        _completedReward = ZenCoinRules.workoutReward(tier);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Practice complete · +${ZenCoinRules.workoutReward(tier)} Zen Coins.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not record the practice: $error')),
        );
    }
  }

  Future<void> _hotSwap() async {
    final replacement = await pickHotSwap(
      context,
      library: widget.library,
      exercise: _exercise,
    );
    if (replacement == null || !mounted) return;
    final wasSaved = _savedIntensity != null;
    if (wasSaved) {
      await widget.saveStore.replace(_exercise.id, replacement.id);
      if (!mounted) return;
    }
    ExerciseIntensity? savedIntensity;
    if (wasSaved) {
      final savedItems = await widget.saveStore.load();
      for (final item in savedItems) {
        if (item.exerciseId == replacement.id) {
          savedIntensity = item.intensity;
          break;
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _exercise = replacement;
      _savedIntensity = savedIntensity;
      _pendingIntensity = savedIntensity ?? _pendingIntensity;
      _completed = false;
      _completedReward = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Hot-swapped to ${replacement.name}${_savedIntensity == null ? '' : ' · ${_savedIntensity!.label} tier'}.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_exercise.name)),
      backgroundColor: ZenColors.paper,
      body: _buildDetail(context),
    );
  }

  Widget _buildDetail(BuildContext context) {
    final family = _familyVisual(_exercise.equipmentFamily);
    final groupMeta = widget.library.groupMeta;
    final groups = _exercise.groups;
    final pendingLayers = groups
        .where((group) => groupMeta[group.id]?.hasLayer != true)
        .map((group) => widget.library.groupName(group.id))
        .toList(growable: false);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _ExerciseHero(
          exercise: _exercise,
          family: family,
          profileLabel: widget.profileLabel,
        ),
        const SizedBox(height: 12),
        _GardenHud(
          wallet: widget.wallet,
          stageIndex: widget.monkeyStage,
          compact: true,
          onOpenStages: () =>
              showMonkeyStagePicker(context, widget.monkeyStage),
          onOpenLedger: () => showZenLedgerSheet(context, widget.wallet),
        ),
        const SizedBox(height: 16),
        _BodyMapCard(
          exercise: _exercise,
          library: widget.library,
          family: family,
          pendingLayers: pendingLayers,
        ),
        const SizedBox(height: 18),
        _HowToCard(
          exercise: _exercise,
          howTo: widget.library.howToFor(_exercise.id),
        ),
        const SizedBox(height: 18),
        _MuscleGroupSection(
          title: 'Targeted muscles',
          subtitle: '100% relative contribution',
          groups: _exercise.targets,
          regions: _exercise.regions,
          library: widget.library,
          progress: _progress,
          progressAvailable: widget.profile != null,
        ),
        const SizedBox(height: 16),
        if (_exercise.supporting.isNotEmpty) ...[
          _MuscleGroupSection(
            title: 'Supporting muscles',
            subtitle: '60% and 30% relative contribution',
            groups: _exercise.supporting,
            regions: _exercise.regions,
            library: widget.library,
            progress: _progress,
            progressAvailable: widget.profile != null,
          ),
          const SizedBox(height: 16),
        ],
        _SeedNote(
          profileLabel: widget.profileLabel,
          hasProfile: widget.profile != null,
        ),
        const SizedBox(height: 18),
        _SaveCard(
          exercise: _exercise,
          savedIntensity: _savedIntensity,
          pendingIntensity: _pendingIntensity,
          onSelect: (intensity) =>
              setState(() => _pendingIntensity = intensity),
          onSave: _save,
          onRemove: _remove,
        ),
        const SizedBox(height: 16),
        _PracticeCard(
          exercise: _exercise,
          pendingIntensity: _pendingIntensity,
          completed: _completed,
          completedReward: _completedReward,
          onComplete: _completePractice,
        ),
        const SizedBox(height: 16),
        _HotSwapCard(
          exercise: _exercise,
          library: widget.library,
          onSwap: _hotSwap,
        ),
        const SizedBox(height: 18),
        const _InfoCard(
          icon: Icons.info_outline_rounded,
          text:
              'The body map uses reference contribution levels (100/60/30), not measured activation or muscle-fiber percentages. Training growth is estimated from parsed journal lines; skipped lines with missing sets, reps, or load do not contribute.',
        ),
        const SizedBox(height: 12),
        const _AttributionNote(),
        const SizedBox(height: 12),
        const Center(child: _BuildLine()),
      ],
    );
  }
}

Future<ExerciseMuscle?> pickHotSwap(
  BuildContext context, {
  required ExerciseMuscleLibrary library,
  required ExerciseMuscle exercise,
}) async {
  final candidates = library.hotSwapCandidates(exercise);
  return showModalBottomSheet<ExerciseMuscle>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ZenColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.swap_horiz_rounded, color: ZenColors.brand),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Hot swap ${exercise.name}', style: _cardTitle),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Same-target alternatives rank first. Choose one to keep the same focus with a different movement.',
                style: _bodySmall,
              ),
              const SizedBox(height: 10),
              if (candidates.isEmpty)
                const _InfoCard(
                  icon: Icons.info_outline_rounded,
                  text: 'No close swap is available for this target set yet.',
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.55,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final candidate = candidates[index];
                      return _SwapOptionCard(
                        current: exercise,
                        candidate: candidate,
                        library: library,
                        onTap: () => Navigator.of(sheetContext).pop(candidate),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _SwapOptionCard extends StatelessWidget {
  const _SwapOptionCard({
    required this.current,
    required this.candidate,
    required this.library,
    required this.onTap,
  });

  final ExerciseMuscle current;
  final ExerciseMuscle candidate;
  final ExerciseMuscleLibrary library;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final family = _familyVisual(candidate.equipmentFamily);
    final targets = current.targetGroupIds;
    final candidateTargets = candidate.targetGroupIds;
    final exact =
        targets.length == candidateTargets.length &&
        targets.containsAll(candidateTargets);
    final keepsAll = candidateTargets.containsAll(targets);
    final match = exact
        ? 'Same target set'
        : keepsAll
        ? 'Keeps all targets'
        : 'Shares targets';
    return Material(
      color: ZenColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZenColors.line),
          ),
          child: Row(
            children: [
              _FamilyIcon(family: family),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      candidate.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${candidate.equipmentLabel} · $match',
                      style: _bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ZenColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseHero extends StatelessWidget {
  const _ExerciseHero({
    required this.exercise,
    required this.family,
    required this.profileLabel,
  });

  final ExerciseMuscle exercise;
  final _FamilyVisual family;
  final String profileLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FamilyIcon(family: family, large: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ZEN MONKEY · EXERCISE MAP', style: _eyebrow),
                    const SizedBox(height: 4),
                    Text(exercise.name, style: _cardTitle),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 7,
            children: [
              _Tag(
                icon: family.icon,
                label: exercise.equipmentLabel,
                color: family.base,
                background: family.soft,
              ),
              _Tag(
                icon: Icons.category_outlined,
                label: _titleCase(exercise.category),
              ),
              const _Tag(icon: Icons.spa_outlined, label: 'Garden map'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Reference muscle map for all 897 exercises. Growth source: $profileLabel.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BodyMapCard extends StatelessWidget {
  const _BodyMapCard({
    required this.exercise,
    required this.library,
    required this.family,
    required this.pendingLayers,
  });

  final ExerciseMuscle exercise;
  final ExerciseMuscleLibrary library;
  final _FamilyVisual family;
  final List<String> pendingLayers;

  @override
  Widget build(BuildContext context) {
    final groupMeta = library.groupMeta;
    final front = <ExerciseMuscleGroup>[];
    final back = <ExerciseMuscleGroup>[];
    for (final group in exercise.groups) {
      final meta = groupMeta[group.id];
      if (meta == null || !meta.hasLayer) continue;
      if (meta.view == 'front') {
        front.add(group);
      } else if (meta.view == 'back') {
        back.add(group);
      }
    }
    front.sort((a, b) => a.percent.compareTo(b.percent));
    back.sort((a, b) => a.percent.compareTo(b.percent));
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Affected areas', style: _sectionHeading),
              ),
              Text('${exercise.highestPercent}% peak', style: _bodySmall),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Target and supporting groups tinted by relative contribution.',
            style: _bodySmall,
          ),
          const SizedBox(height: 8),
          Semantics(
            label: _mapSemantics(exercise, library),
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _BodyMapView(
                      baseAsset: bodyFrontDisplayAsset(),
                      label: 'Front',
                      layers: front,
                      color: family.base,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _BodyMapView(
                      baseAsset: bodyBackDisplayAsset(),
                      label: 'Back',
                      layers: back,
                      color: family.base,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _MapLegend(label: '100% target', alpha: 1.0, color: family.base),
              _MapLegend(
                label: '60% supporting',
                alpha: 0.72,
                color: family.base,
              ),
              _MapLegend(label: '30% light', alpha: 0.44, color: family.base),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Percentages are source contribution levels, not measured muscle activation.',
            style: _bodySmall,
          ),
          if (pendingLayers.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'No direct body layer yet: ${pendingLayers.join(', ')}.',
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: ZenColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BodyMapView extends StatelessWidget {
  const _BodyMapView({
    required this.baseAsset,
    required this.label,
    required this.layers,
    required this.color,
  });

  final String baseAsset;
  final String label;
  final List<ExerciseMuscleGroup> layers;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 587 / 1137,
          child: Stack(
            fit: StackFit.expand,
            children: [
              VisualAsset(baseAsset, fit: BoxFit.contain),
              for (final group in layers)
                Positioned.fill(
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      color.withValues(alpha: _alphaForPercent(group.percent)),
                      BlendMode.srcIn,
                    ),
                    child: VisualAsset(
                      bodyLayerDisplayAssetForId(group.id),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: _bodySmall),
      ],
    );
  }
}

double _alphaForPercent(int percent) {
  if (percent >= 100) return 1.0;
  if (percent >= 60) return 0.72;
  return 0.44;
}

String _mapSemantics(ExerciseMuscle exercise, ExerciseMuscleLibrary library) {
  final targets = exercise.targets
      .map((group) => '${library.groupName(group.id)} ${group.percent}%')
      .join(', ');
  final supporting = exercise.supporting
      .map((group) => '${library.groupName(group.id)} ${group.percent}%')
      .join(', ');
  return 'Body map. Target: $targets. Supporting: $supporting.';
}

class _MapLegend extends StatelessWidget {
  const _MapLegend({
    required this.label,
    required this.alpha,
    required this.color,
  });

  final String label;
  final double alpha;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withValues(alpha: alpha),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: _bodySmall),
      ],
    );
  }
}

class _MuscleGroupSection extends StatelessWidget {
  const _MuscleGroupSection({
    required this.title,
    required this.subtitle,
    required this.groups,
    required this.regions,
    required this.library,
    required this.progress,
    required this.progressAvailable,
  });

  final String title;
  final String subtitle;
  final List<ExerciseMuscleGroup> groups;
  final List<ExerciseMuscleRegion> regions;
  final ExerciseMuscleLibrary library;
  final Map<String, GroupTrainingProgress> progress;
  final bool progressAvailable;

  @override
  Widget build(BuildContext context) {
    final regionById = {for (final region in reviewRegions) region.id: region};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title),
        const SizedBox(height: 3),
        Text(subtitle, style: _bodySmall),
        const SizedBox(height: 8),
        for (final group in groups) ...[
          _MuscleGroupRow(
            group: group,
            contributions: _regionsForGroup(group.id, regionById),
            library: library,
            progress: progress[group.id],
            progressAvailable: progressAvailable,
          ),
          const SizedBox(height: 9),
        ],
      ],
    );
  }

  List<_RegionContribution> _regionsForGroup(
    String groupId,
    Map<String, ReviewRegion> regionById,
  ) {
    final result = <_RegionContribution>[];
    for (final contribution in regions) {
      final region = regionById[contribution.id];
      if (region == null || !region.groups.contains(groupId)) continue;
      result.add(
        _RegionContribution(region: region, percent: contribution.percent),
      );
    }
    result.sort((a, b) => b.percent.compareTo(a.percent));
    return result;
  }
}

class _RegionContribution {
  const _RegionContribution({required this.region, required this.percent});

  final ReviewRegion region;
  final int percent;
}

class _MuscleGroupRow extends StatelessWidget {
  const _MuscleGroupRow({
    required this.group,
    required this.contributions,
    required this.library,
    required this.progress,
    required this.progressAvailable,
  });

  final ExerciseMuscleGroup group;
  final List<_RegionContribution> contributions;
  final ExerciseMuscleLibrary library;
  final GroupTrainingProgress? progress;
  final bool progressAvailable;

  @override
  Widget build(BuildContext context) {
    final regionsText = contributions.isEmpty
        ? 'No mapped sub-regions in this prototype.'
        : contributions
              .map((item) => '${item.region.shortName} ${item.percent}%')
              .join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${library.groupName(group.id)} · ${group.percent}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
              _GrowthChip(
                progress: progress,
                progressAvailable: progressAvailable,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            regionsText,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: ZenColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _GrowthChip extends StatelessWidget {
  const _GrowthChip({required this.progress, required this.progressAvailable});

  final GroupTrainingProgress? progress;
  final bool progressAvailable;

  @override
  Widget build(BuildContext context) {
    if (!progressAvailable) {
      return const _MiniStatus(
        icon: Icons.lock_outline_rounded,
        label: 'Sign in for growth',
      );
    }
    final progress = this.progress;
    if (progress == null || progress.state == GroupProgressState.noExposure) {
      return const _MiniStatus(
        icon: Icons.spa_outlined,
        label: 'No logged exposure',
      );
    }
    if (progress.state == GroupProgressState.exposedNoLoad) {
      return const _MiniStatus(
        icon: Icons.water_drop_outlined,
        label: 'No comparable load',
      );
    }
    if (progress.state == GroupProgressState.firstComparable) {
      return _MiniStatus(
        icon: Icons.eco_outlined,
        label: 'First · ${_dayMonth(progress.lastComparable)}',
      );
    }
    final delta = progress.deltaPercent ?? 0;
    final positive = delta >= 0;
    return _MiniStatus(
      icon: positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
      label:
          '${positive ? '+' : '−'}${delta.abs().round()}% load vs ${_dayMonth(progress.previousComparable)}',
      color: positive ? ZenColors.brand : ZenColors.clay,
    );
  }
}

class _MiniStatus extends StatelessWidget {
  const _MiniStatus({
    required this.icon,
    required this.label,
    this.color = ZenColors.muted,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeedNote extends StatelessWidget {
  const _SeedNote({required this.profileLabel, required this.hasProfile});

  final String profileLabel;
  final bool hasProfile;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      icon: Icons.spa_outlined,
      text: hasProfile
          ? 'Growth is drawn from $profileLabel. The newest and previous comparable group exposures are compared by parsed training load. The body map percentages are separate from growth.'
          : 'Sign in and load your local review journal to see group training growth. The exercise maps and source percentages still work offline.',
    );
  }
}

class _SaveCard extends StatelessWidget {
  const _SaveCard({
    required this.exercise,
    required this.savedIntensity,
    required this.pendingIntensity,
    required this.onSelect,
    required this.onSave,
    required this.onRemove,
  });

  final ExerciseMuscle exercise;
  final ExerciseIntensity? savedIntensity;
  final ExerciseIntensity? pendingIntensity;
  final ValueChanged<ExerciseIntensity> onSelect;
  final VoidCallback onSave;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final saved = savedIntensity;
    final pending = pendingIntensity;
    final canSave = pending != null && pending != saved;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bookmark_outline_rounded,
                color: ZenColors.brand,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Save for your kind of day',
                  style: _sectionHeading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Light, Steady, or Hard is your effort preference. You can change it or remove the save later.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final intensity in ExerciseIntensity.values)
                _IntensityChoice(
                  intensity: intensity,
                  selected: pending == intensity,
                  saved: saved == intensity,
                  onTap: () => onSelect(intensity),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ZenFilledButton.icon(
                onPressed: canSave ? onSave : null,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(
                  pending == null
                      ? 'Choose a tier'
                      : saved == pending
                      ? 'Saved for ${pending.label}'
                      : saved == null
                      ? 'Save for ${pending.label}'
                      : 'Update to ${pending.label}',
                ),
              ),
              const SizedBox(width: 8),
              if (saved != null)
                ZenTextButton(onPressed: onRemove, child: const Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}

class _IntensityChoice extends StatelessWidget {
  const _IntensityChoice({
    required this.intensity,
    required this.selected,
    required this.saved,
    required this.onTap,
  });

  final ExerciseIntensity intensity;
  final bool selected;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = _intensityVisuals[intensity]!;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? ZenColors.surfaceWarm : ZenColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? visual.accent : ZenColors.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(visual.icon, size: 15, color: visual.accent),
            const SizedBox(width: 5),
            Text(
              intensity.label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
            if (saved) ...[
              const SizedBox(width: 5),
              const Icon(Icons.check_rounded, size: 14, color: ZenColors.brand),
            ],
          ],
        ),
      ),
    );
  }
}

class _HotSwapCard extends StatelessWidget {
  const _HotSwapCard({
    required this.exercise,
    required this.library,
    required this.onSwap,
  });

  final ExerciseMuscle exercise;
  final ExerciseMuscleLibrary library;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final candidates = library.hotSwapCandidates(exercise, limit: 600);
    final keepsTargets = library.hasSameTargetSwap(exercise);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz_rounded, color: ZenColors.brand),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Can't do this movement today?",
                  style: _sectionHeading,
                ),
                const SizedBox(height: 3),
                Text(
                  candidates.isEmpty
                      ? 'No close swap is available for this exercise yet.'
                      : keepsTargets
                      ? '${candidates.length} hot-swap alternatives keep all current targets. Your saved tier is kept.'
                      : '${candidates.length} closest alternatives share part of the target focus. Your saved tier is kept.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ZenOutlinedButton(
            onPressed: candidates.isEmpty ? null : onSwap,
            child: const Text('Swap'),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.exercise,
    required this.library,
    required this.onTap,
  });

  final ExerciseMuscle exercise;
  final ExerciseMuscleLibrary library;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final family = _familyVisual(exercise.equipmentFamily);
    final targets = exercise.targets
        .map((group) => library.groupName(group.id))
        .take(3)
        .join(', ');
    final supportCount = exercise.supporting.length;
    return Material(
      color: ZenColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZenColors.line),
          ),
          child: Row(
            children: [
              _FamilyIcon(family: family),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_titleCase(exercise.category)} · ${exercise.equipmentLabel}',
                      style: _bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      supportCount == 0
                          ? 'Targets: $targets'
                          : 'Targets: $targets · $supportCount supporting',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ZenColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedExerciseCard extends StatelessWidget {
  const _SavedExerciseCard({
    required this.saved,
    required this.library,
    required this.onOpen,
    required this.onSwap,
  });

  final SavedExercise saved;
  final ExerciseMuscleLibrary library;
  final VoidCallback onOpen;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final exercise = library.byId(saved.exerciseId);
    if (exercise == null) {
      return const _InfoCard(
        icon: Icons.info_outline_rounded,
        text: 'This saved exercise is no longer in the reference library.',
      );
    }
    final visual = _intensityVisuals[saved.intensity]!;
    return Material(
      color: ZenColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZenColors.line),
          ),
          child: Row(
            children: [
              _IntensityIcon(intensity: saved.intensity),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${saved.intensity.label} · ${exercise.equipmentLabel}',
                      style: _bodySmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      visual.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hot swap',
                onPressed: onSwap,
                icon: const Icon(
                  Icons.swap_horiz_rounded,
                  color: ZenColors.brand,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ZenColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _FamilyIcon extends StatelessWidget {
  const _FamilyIcon({required this.family, this.large = false});

  final _FamilyVisual family;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 52.0 : 42.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: family.soft,
        borderRadius: BorderRadius.circular(large ? 17 : 14),
        border: Border.all(color: family.base.withValues(alpha: 0.35)),
      ),
      child: Icon(family.icon, color: family.base, size: large ? 27 : 22),
    );
  }
}

class _IntensityIcon extends StatelessWidget {
  const _IntensityIcon({required this.intensity});

  final ExerciseIntensity intensity;

  @override
  Widget build(BuildContext context) {
    final visual = _intensityVisuals[intensity]!;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: visual.accent.withValues(alpha: 0.35)),
      ),
      child: Icon(visual.icon, color: visual.accent, size: 21),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.icon,
    required this.label,
    this.color = ZenColors.ink,
    this.background = ZenColors.surfaceWarm,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _TierFilter extends StatelessWidget {
  const _TierFilter({required this.selected, required this.onChanged});

  final ExerciseIntensity? selected;
  final ValueChanged<ExerciseIntensity?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        _TierFilterChip(
          label: 'All',
          selected: selected == null,
          onTap: () => onChanged(null),
        ),
        for (final intensity in ExerciseIntensity.values)
          _TierFilterChip(
            label: intensity.label,
            selected: selected == intensity,
            onTap: () => onChanged(intensity),
          ),
      ],
    );
  }
}

class _TierFilterChip extends StatelessWidget {
  const _TierFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ZenColors.brand : ZenColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? ZenColors.brand : ZenColors.line,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : ZenColors.ink,
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search exercise, equipment, or muscle',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: ZenColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: ZenColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: ZenColors.brand, width: 1.5),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: ZenColors.brand),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: ZenColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryError extends StatelessWidget {
  const _LibraryError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: ZenColors.clay),
            const SizedBox(height: 10),
            const Text(
              'The exercise library could not be loaded.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: _bodySmall),
          ],
        ),
      ),
    );
  }
}

AvatarStage _stageAt(int index) {
  if (index < 0) return avatarStages.first;
  if (index >= avatarStages.length) return avatarStages.last;
  return avatarStages[index];
}

class _GardenHud extends StatelessWidget {
  const _GardenHud({
    required this.wallet,
    required this.stageIndex,
    required this.onOpenStages,
    required this.onOpenLedger,
    this.compact = false,
  });

  final ValueListenable<ZenWallet> wallet;
  final ValueListenable<int> stageIndex;
  final VoidCallback onOpenStages;
  final VoidCallback onOpenLedger;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ValueListenableBuilder<int>(
                valueListenable: stageIndex,
                builder: (context, index, _) {
                  final stage = _stageAt(index);
                  return Semantics(
                    button: true,
                    label:
                        'Preview monkey stage ${stage.number}, ${stage.name}. Open all stages.',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: onOpenStages,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: SizedBox(
                          width: compact ? 52 : 68,
                          height: compact ? 52 : 68,
                          child: AvatarStageArt(stageNumber: stage.number),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ValueListenableBuilder<int>(
                  valueListenable: stageIndex,
                  builder: (context, index, _) {
                    final stage = _stageAt(index);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('GARDEN PREVIEW', style: _eyebrow),
                        const SizedBox(height: 2),
                        Text(
                          stage.name,
                          style: const TextStyle(
                            fontFamily: _serif,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: ZenColors.ink,
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(height: 2),
                          Text(stage.tagline, style: _bodySmall),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<ZenWallet>(
                valueListenable: wallet,
                builder: (context, current, _) =>
                    _CoinPill(balance: current.balance, onTap: onOpenLedger),
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                ZenTextButton.icon(
                  onPressed: onOpenStages,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                  label: const Text('Preview all five'),
                ),
                const Spacer(),
                ZenTextButton.icon(
                  onPressed: onOpenLedger,
                  icon: const Icon(Icons.receipt_long_outlined, size: 16),
                  label: const Text('Zen ledger'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  const _CoinPill({required this.balance, required this.onTap});

  final int balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Zen Coins: $balance. Open ledger.',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: ZenColors.surfaceWarm,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ZenColors.gold.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.monetization_on_outlined,
                size: 20,
                color: ZenColors.gold,
              ),
              const SizedBox(width: 5),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$balance',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ZenColors.ink,
                    ),
                  ),
                  const Text(
                    'Zen Coins',
                    style: TextStyle(fontSize: 9.5, color: ZenColors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showMonkeyStagePicker(
  BuildContext context,
  ValueNotifier<int> stageIndex,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ZenColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.78,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      color: ZenColors.brand,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Fivefold Garden preview', style: _cardTitle),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Preview all five stages. This is not derived from your history; the D-06 avatar rule is confirmed (see docs/SCORING.md).',
                  style: _bodySmall,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ValueListenableBuilder<int>(
                    valueListenable: stageIndex,
                    builder: (context, selected, _) {
                      return ListView.separated(
                        itemCount: avatarStages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final stage = avatarStages[index];
                          final isSelected = selected == index;
                          return _MonkeyStageTile(
                            stage: stage,
                            selected: isSelected,
                            onTap: () {
                              stageIndex.value = index;
                              Navigator.of(sheetContext).pop();
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _MonkeyStageTile extends StatelessWidget {
  const _MonkeyStageTile({
    required this.stage,
    required this.selected,
    required this.onTap,
  });

  final AvatarStage stage;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Stage ${stage.number}, ${stage.name}. ${stage.tagline}',
      child: Material(
        color: selected ? ZenColors.surfaceWarm : ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? ZenColors.brand : ZenColors.line,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: AvatarStageArt(stageNumber: stage.number),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STAGE ${stage.number}',
                        style: _eyebrow.copyWith(
                          fontSize: 9.5,
                          color: ZenColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stage.name,
                        style: const TextStyle(
                          fontFamily: _serif,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: ZenColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(stage.tagline, style: _bodySmall),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle_rounded, color: ZenColors.brand)
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: ZenColors.muted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showZenLedgerSheet(
  BuildContext context,
  ValueListenable<ZenWallet> wallet,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ZenColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.85,
        child: SafeArea(child: _ZenLedgerSheet(wallet: wallet)),
      );
    },
  );
}

class _ZenLedgerSheet extends StatelessWidget {
  const _ZenLedgerSheet({required this.wallet});

  final ValueListenable<ZenWallet> wallet;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ZenWallet>(
      valueListenable: wallet,
      builder: (context, current, _) {
        final entries = current.recentEntries;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: ZenColors.brand,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Zen Coin ledger', style: _cardTitle),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                decoration: BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ZenColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.monetization_on_outlined,
                      size: 38,
                      color: ZenColors.gold,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ZEN COINS', style: _eyebrow),
                          Text(
                            '${current.balance}',
                            style: const TextStyle(
                              fontFamily: _serif,
                              fontSize: 34,
                              height: 1.05,
                              fontWeight: FontWeight.w600,
                              color: ZenColors.ink,
                            ),
                          ),
                          const Text(
                            'Balance is the sum of the local ledger.',
                            style: _bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _LedgerStat(
                      label: 'Lifetime earned',
                      value: '${current.totalEarned}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LedgerStat(
                      label: 'Practices',
                      value: '${current.completedPracticeCount}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LedgerStat(
                      label: 'Day streak',
                      value: '${current.currentWorkoutStreak()}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: _SectionTitle('Recent entries'),
              ),
              const SizedBox(height: 8),
              Flexible(
                fit: FlexFit.loose,
                child: entries.isEmpty
                    ? const _InfoCard(
                        icon: Icons.lock_clock_outlined,
                        text:
                            'No Zen Coins yet. Imported history never earns retroactive coins. Complete a practice in the exercise detail to add the first local entry.',
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          return _LedgerEntryTile(entry: entries[index]);
                        },
                      ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Exercise/workout completion is the only live trigger in this build. Meal, sleep, hydration, weekly, and blind-spot rules are recorded in D-07; imported history earns no retroactive coins, and spending is not enabled yet.',
                style: _bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LedgerStat extends StatelessWidget {
  const _LedgerStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

class _LedgerEntryTile extends StatelessWidget {
  const _LedgerEntryTile({required this.entry});

  final ZenCoinEntry entry;

  @override
  Widget build(BuildContext context) {
    final isWorkout = entry.kind == 'workout';
    final effort = entry.effort == null
        ? null
        : ExerciseIntensity.fromId(entry.effort);
    final title = isWorkout && entry.exerciseName != null
        ? entry.exerciseName!
        : zenKindLabel(entry.kind);
    final detail = [
      if (isWorkout && effort != null) effort.label,
      entry.localDate,
    ].join(' · ');
    final positive = entry.amount >= 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        children: [
          Icon(
            isWorkout ? Icons.fitness_center : Icons.paid_outlined,
            size: 20,
            color: positive ? ZenColors.brand : ZenColors.clay,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail.isEmpty ? zenKindLabel(entry.kind) : detail,
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${positive ? '+' : '−'}${entry.amount.abs()}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: positive ? ZenColors.success : ZenColors.clay,
            ),
          ),
        ],
      ),
    );
  }
}

class _HowToCard extends StatelessWidget {
  const _HowToCard({required this.exercise, required this.howTo});

  final ExerciseMuscle exercise;
  final ExerciseHowTo? howTo;

  @override
  Widget build(BuildContext context) {
    final steps = howTo?.steps ?? const <String>[];
    final diagram = howTo?.diagram;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_outlined, color: ZenColors.brand),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('How to complete', style: _sectionHeading),
              ),
              _Tag(
                icon: diagram == null
                    ? Icons.format_list_numbered_rounded
                    : Icons.photo_library_outlined,
                label: diagram == null
                    ? 'Step flow'
                    : diagram.isBaseMovement
                    ? 'Base movement'
                    : 'Technique',
                color: diagram == null
                    ? ZenColors.brand
                    : diagram.isBaseMovement
                    ? ZenColors.warning
                    : ZenColors.brand,
                background: diagram == null
                    ? ZenColors.surfaceWarm
                    : diagram.isBaseMovement
                    ? ZenColors.surfaceWarm
                    : ZenColors.surface,
              ),
            ],
          ),
          if (diagram != null) ...[
            const SizedBox(height: 10),
            _DiagramRow(diagram: diagram),
            const SizedBox(height: 8),
            Text(
              diagram.isBaseMovement
                  ? 'Base movement illustration: ${diagram.name}. Follow the steps below for this exact exercise, ${exercise.name}.'
                  : 'Technique illustration: ${diagram.name}.',
              style: _bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              kUse3dVisualPasses
                  ? 'Illustration: 3D-rendered technique pass (project-generated, F-036); accepted RepDB baseline retained.'
                  : 'Illustration: Exercise data by RepDB (repdb.co).',
              style: const TextStyle(fontSize: 10.5, color: ZenColors.muted),
            ),
          ],
          const SizedBox(height: 12),
          if (steps.isEmpty)
            const _InfoCard(
              icon: Icons.info_outline_rounded,
              text:
                  'The reference source has no written steps for this exercise. Use the muscle map and the illustration where one exists.',
            )
          else ...[
            const Text('STEP FLOW', style: _eyebrow),
            const SizedBox(height: 8),
            _StepFlow(steps: steps),
            const SizedBox(height: 8),
            Text(
              'Technique steps: ${howTo?.hasReviewAuthoredSteps == true ? 'review-authored for this source gap' : 'free-exercise-db (Unlicense)'}, English review text. Step-flow layout is a review aid; P1.12 localization, evidence review, and citations remain pending. Technique reference only, not medical advice; stop if you feel pain.',
              style: _bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _DiagramRow extends StatelessWidget {
  const _DiagramRow({required this.diagram});

  final ExerciseDiagram diagram;

  @override
  Widget build(BuildContext context) {
    final images = diagram.images;
    if (images.length == 1) {
      return Center(
        child: SizedBox(width: 190, child: _DiagramFrame(image: images.single)),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < images.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _DiagramFrame(image: images[i])),
        ],
      ],
    );
  }
}

class _DiagramFrame extends StatelessWidget {
  const _DiagramFrame({required this.image});

  final ExerciseDiagramImage image;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: '${image.label} position technique illustration',
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              color: ZenColors.surfaceWarm,
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.asset(
                  exerciseDiagramDisplayAsset(image.asset),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            image.label.toUpperCase(),
            style: _eyebrow.copyWith(fontSize: 9.5, color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StepFlow extends StatelessWidget {
  const _StepFlow({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 30,
                  child: Column(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: ZenColors.brand,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            color: ZenColors.line,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i == steps.length - 1 ? 0 : 14,
                    ),
                    child: Text(steps[i], style: _body),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({
    required this.exercise,
    required this.pendingIntensity,
    required this.completed,
    required this.completedReward,
    required this.onComplete,
  });

  final ExerciseMuscle exercise;
  final ExerciseIntensity? pendingIntensity;
  final bool completed;
  final int? completedReward;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final tier = pendingIntensity;
    final reward = tier == null ? null : ZenCoinRules.workoutReward(tier);
    final canComplete = tier != null && !completed;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.monetization_on_outlined, color: ZenColors.gold),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Complete practice', style: _sectionHeading),
              ),
              if (completed)
                const Icon(
                  Icons.check_circle_rounded,
                  color: ZenColors.success,
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Records a new local workout and adds Zen Coins. Imported history never earns retroactive coins.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          if (tier == null)
            const Text(
              'Choose Light, Steady, or Hard above to set the effort and reward.',
              style: _bodySmall,
            )
          else
            Text(
              '${exercise.name} as ${tier.label} → +$reward Zen Coins.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ZenColors.ink,
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              ZenFilledButton.icon(
                onPressed: canComplete ? onComplete : null,
                icon: Icon(
                  completed
                      ? Icons.check_rounded
                      : Icons.monetization_on_outlined,
                ),
                label: Text(
                  completed
                      ? 'Practice complete'
                      : tier == null
                      ? 'Choose a tier'
                      : 'Complete · +$reward Zen Coins',
                ),
              ),
              if (completed && completedReward != null) ...[
                const SizedBox(width: 10),
                Text(
                  '+$completedReward',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ZenColors.success,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AttributionNote extends StatelessWidget {
  const _AttributionNote();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        kUse3dVisualPasses
            ? 'F-036: 3D-rendered avatar and technique illustrations are project-generated; the shared muscle body map uses the accepted 2D SVG baseline; accepted baseline assets remain packaged. Baseline muscle artwork: Ryan Graves, CC BY 4.0, via flutter_body_atlas · baseline technique illustrations: Exercise data by RepDB (repdb.co) · Steps: free-exercise-db (Unlicense) · Reference mapping: founden-bot/muscle-map 1.2.2'
            : 'Muscle artwork: Ryan Graves, CC BY 4.0, via flutter_body_atlas · Technique illustrations: Exercise data by RepDB (repdb.co) · Steps: free-exercise-db (Unlicense) · Reference mapping: founden-bot/muscle-map 1.2.2',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 10,
          height: 1.35,
          color: ZenColors.muted,
        ),
      ),
    );
  }
}

class _BuildLine extends StatelessWidget {
  const _BuildLine();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Review build · exercise maps use reference source mappings; P1.12 content is not included.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);

const _display = TextStyle(
  fontSize: 29,
  height: 1.08,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.4,
  color: ZenColors.ink,
);

const _cardTitle = TextStyle(
  fontFamily: _serif,
  fontSize: 22,
  fontWeight: FontWeight.w600,
  color: ZenColors.ink,
);

const _sectionHeading = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: ZenColors.ink,
);

const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);

const _bodySmall = TextStyle(fontSize: 12, height: 1.4, color: ZenColors.muted);

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: _eyebrow.copyWith(color: ZenColors.ink, letterSpacing: 1.3),
    );
  }
}

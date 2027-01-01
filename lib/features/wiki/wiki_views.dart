/// Exercise, muscle, term, and glossary wiki sheets/pages (P2.12).
///
/// All views read only approved local content through
/// [ExerciseWikiRepository] and the approved taxonomy catalog. Sheets stack
/// locally with a back button, so linked terms and muscles preserve a back
/// path without any network or tracking.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/exercise_types.dart';
import '../../data/repositories/exercise_wiki_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../workout/widgets/workout_widgets.dart';
import '../workout/workout_vocabulary.dart';
import 'wiki_badges.dart';
import 'wiki_claims.dart';
import 'wiki_copy.dart';
import '../../theme/zen_buttons.dart';

// -----------------------------------------------------------------------------
// Sheet navigation
// -----------------------------------------------------------------------------

/// Opens a local wiki sheet with a back/close path.
Future<void> showWikiSheet(
  BuildContext context, {
  required String title,
  required WikiCopy copy,
  required Widget child,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZenColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return FractionallySizedBox(
        heightFactor: 0.92,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: ZenColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    key: ValueKey('wiki.sheet.back.$title'),
                    tooltip: copy.text('wiki.back'),
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(sheetContext).maybePop(),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(sheetContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: ZenColors.line),
            Expanded(child: child),
          ],
        ),
      );
    },
  );
}

/// Opens the exercise wiki sheet.
Future<void> showExerciseWikiSheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required TaxonomyCatalog catalog,
  required WorkoutVocabulary vocabulary,
  required String exerciseId,
  required String locale,
}) {
  final copy = WikiCopy(locale);
  return showWikiSheet(
    context,
    title: copy.text('wiki.sheet.exercise_title'),
    copy: copy,
    child: ExerciseWikiView(
      repository: repository,
      catalog: catalog,
      vocabulary: vocabulary,
      exerciseId: exerciseId,
      locale: locale,
    ),
  );
}

/// Opens a canonical muscle-group wiki sheet.
Future<void> showMuscleGroupWikiSheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required String groupId,
  required String locale,
}) {
  final copy = WikiCopy(locale);
  return showWikiSheet(
    context,
    title: copy.text('wiki.sheet.muscle_group_title'),
    copy: copy,
    child: MuscleGroupWikiView(
      repository: repository,
      groupId: groupId,
      locale: locale,
    ),
  );
}

/// Opens a canonical muscle/tendon region wiki sheet.
Future<void> showMuscleRegionWikiSheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required String regionId,
  required String locale,
}) {
  final copy = WikiCopy(locale);
  return showWikiSheet(
    context,
    title: copy.text('wiki.sheet.muscle_region_title'),
    copy: copy,
    child: MuscleRegionWikiView(
      repository: repository,
      regionId: regionId,
      locale: locale,
    ),
  );
}

/// Opens a glossary/term wiki sheet.
Future<void> showWikiTermSheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required String termId,
  required String locale,
}) {
  final copy = WikiCopy(locale);
  return showWikiSheet(
    context,
    title: copy.text('wiki.sheet.term_title'),
    copy: copy,
    child: WikiTermView(repository: repository, termId: termId, locale: locale),
  );
}

/// Opens the local glossary/term search sheet.
Future<void> showWikiGlossarySheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required String locale,
}) {
  final copy = WikiCopy(locale);
  return showWikiSheet(
    context,
    title: copy.text('wiki.sheet.glossary_title'),
    copy: copy,
    child: WikiGlossaryView(repository: repository, locale: locale),
  );
}

/// Opens the local target for a curated hotlink alias.
Future<void> openWikiAlias(
  BuildContext context, {
  required HotlinkAlias alias,
  required ExerciseWikiRepository repository,
  required String locale,
}) {
  return switch (alias.targetKind) {
    HotlinkTargetKind.wikiTerm => showWikiTermSheet(
      context,
      repository: repository,
      termId: alias.targetId,
      locale: locale,
    ),
    HotlinkTargetKind.muscleGroup => showMuscleGroupWikiSheet(
      context,
      repository: repository,
      groupId: alias.targetId,
      locale: locale,
    ),
    HotlinkTargetKind.muscleRegion => showMuscleRegionWikiSheet(
      context,
      repository: repository,
      regionId: alias.targetId,
      locale: locale,
    ),
  };
}

// -----------------------------------------------------------------------------
// Shared layout widgets
// -----------------------------------------------------------------------------

class WikiSheetContent extends StatelessWidget {
  const WikiSheetContent({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _WikiCard extends StatelessWidget {
  const _WikiCard({required this.child, this.accent});

  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ZenColors.surface,
          border: Border.all(color: ZenColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (accent != null) Container(height: 4, color: accent),
            Padding(padding: const EdgeInsets.all(16), child: child),
          ],
        ),
      ),
    );
  }
}

class _WikiLinkChip extends StatelessWidget {
  const _WikiLinkChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: WorkoutChip(label: label, icon: icon),
      ),
    );
  }
}

class _WikiLinkRow extends StatelessWidget {
  const _WikiLinkRow({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.trailing,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Row(
            children: [
              if (icon != null) ...[
                ExcludeSemantics(
                  child: Icon(icon, size: 18, color: ZenColors.brandDeep),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              const SizedBox(width: 4),
              const ExcludeSemantics(
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: ZenColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewMetaChips extends StatelessWidget {
  const _ReviewMetaChips({
    required this.copy,
    required this.canonicalId,
    required this.reviewState,
    required this.lastReviewed,
    this.locale,
  });

  final WikiCopy copy;
  final String canonicalId;
  final String? reviewState;
  final String? lastReviewed;
  final String? locale;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        WikiMetaChip(
          label: '${copy.text('wiki.label.canonical_id')}: $canonicalId',
          icon: Icons.tag,
        ),
        WikiMetaChip(
          label:
              '${copy.text('wiki.label.review_state')}: '
              '${copy.reviewStateLabel(reviewState)}',
          icon: Icons.verified_outlined,
        ),
        if (lastReviewed != null)
          WikiMetaChip(
            label: '${copy.text('wiki.label.last_reviewed')}: $lastReviewed',
            icon: Icons.event_available_outlined,
          ),
        if (locale != null)
          WikiMetaChip(
            label: '${copy.text('wiki.label.locale')}: $locale',
            icon: Icons.translate_rounded,
          ),
      ],
    );
  }
}

class _MissingOrText extends StatelessWidget {
  const _MissingOrText({
    required this.text,
    required this.missingMessage,
    this.usedFallback = false,
    required this.copy,
  });

  final String text;
  final String missingMessage;
  final bool usedFallback;
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return WikiEmptyNote(message: missingMessage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
        ),
        if (usedFallback) ...[
          const SizedBox(height: 6),
          WikiFallbackChip(copy: copy),
        ],
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Exercise wiki view
// -----------------------------------------------------------------------------

/// Exercise wiki detail with claims, citations, review, and attribution.
class ExerciseWikiView extends StatefulWidget {
  /// Creates an exercise wiki view.
  const ExerciseWikiView({
    super.key,
    required this.repository,
    required this.catalog,
    required this.vocabulary,
    required this.exerciseId,
    required this.locale,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Canonical taxonomy catalog for labels/navigation.
  final TaxonomyCatalog catalog;

  /// Workout label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Canonical exercise ID.
  final String exerciseId;

  /// Requested locale.
  final String locale;

  @override
  State<ExerciseWikiView> createState() => _ExerciseWikiViewState();
}

class _ExerciseWikiViewState extends State<ExerciseWikiView> {
  late Future<ExerciseWikiEntry?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ExerciseWikiView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.exerciseId != widget.exerciseId ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<ExerciseWikiEntry?> _load() => widget.repository.readExerciseWiki(
    widget.exerciseId,
    locale: widget.locale,
  );

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return FutureBuilder<ExerciseWikiEntry?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ErrorState(copy: copy, onRetry: _retry);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingState();
        }
        final entry = snapshot.data;
        if (entry == null) {
          return WikiSheetContent(
            children: [WikiEmptyNote(message: copy.text('wiki.not_found'))],
          );
        }
        return WikiSheetContent(
          children: [_buildContent(context, entry, copy)],
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    ExerciseWikiEntry entry,
    WikiCopy copy,
  ) {
    final summary = entry.exercise.summary;
    final textTheme = Theme.of(context).textTheme;
    final regionsById = {
      for (final region in widget.catalog.muscleRegions) region.id: region,
    };
    final subtypesById = {
      for (final subtype in widget.catalog.equipmentSubtypes)
        subtype.id: subtype,
    };
    final visual = equipmentFamilyVisual(summary.primaryEquipmentFamilyId);
    final primaryFamilyLabel = widget.vocabulary.equipmentFamilyLabel(
      summary.primaryEquipmentFamilyId,
      widget.locale,
    );
    final targeted = [
      for (final group in widget.catalog.muscleGroups)
        if (summary.targetMuscleGroupIds.contains(group.id)) group,
    ];
    final supporting = [
      for (final group in widget.catalog.muscleGroups)
        if (summary.supportingMuscleGroupIds.contains(group.id)) group,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WikiCard(
          accent: visual.base,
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
                  child: WikiFallbackChip(copy: copy),
                ),
              ],
              if (entry.sourceName != null &&
                  entry.sourceName!.isNotEmpty &&
                  entry.sourceName != summary.name.text) ...[
                const SizedBox(height: 4),
                Text(
                  '${copy.text('wiki.label.source_name')}: '
                  '${entry.sourceName}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              const SizedBox(height: 10),
              _ReviewMetaChips(
                copy: copy,
                canonicalId: summary.id,
                reviewState: entry.reviewState,
                lastReviewed: summary.lastReviewed?.iso8601,
                locale: widget.locale,
              ),
              if (entry.sourceRef != null &&
                  entry.sourceRef!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${copy.text('wiki.label.source_record')}: '
                  '${entry.sourceRef}',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  WikiClassBadge(
                    exerciseClass: summary.exerciseClass,
                    label: widget.vocabulary.exerciseClassLabel(
                      summary.exerciseClass,
                      widget.locale,
                    ),
                  ),
                  WikiMetaChip(
                    label:
                        '${copy.text('wiki.label.training_category')}: '
                        '${widget.vocabulary.trainingCategoryLabel(summary.trainingCategory, widget.locale)}',
                    icon: Icons.category_outlined,
                  ),
                  WikiMetaChip(
                    label:
                        '${copy.text('wiki.label.movement_pattern')}: '
                        '${widget.vocabulary.movementPatternLabel(summary.movementPattern, widget.locale)}',
                    icon: Icons.moving_outlined,
                  ),
                  if (summary.jointAction != null)
                    WikiMetaChip(
                      label:
                          '${copy.text('wiki.label.joint_action')}: '
                          '${widget.vocabulary.jointActionLabel(summary.jointAction!, widget.locale)}',
                      icon: Icons.rotate_right,
                    ),
                  WikiEquipmentFamilyBadge(
                    familyId: summary.primaryEquipmentFamilyId,
                    label: primaryFamilyLabel,
                  ),
                  for (final areaId in summary.bodyAreaIds)
                    WikiBodyAreaChip(bodyAreaId: areaId, copy: copy),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (entry.exercise.equipmentVariants.isNotEmpty) ...[
          _SectionCard(
            title: copy.text('wiki.section.equipment'),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final variant in entry.exercise.equipmentVariants)
                  WikiEquipmentVariantChip(
                    familyId:
                        subtypesById[variant.equipmentSubtypeId]?.familyId ??
                        summary.primaryEquipmentFamilyId,
                    label: widget.vocabulary.equipmentSubtypeLabel(
                      variant.equipmentSubtypeId,
                      widget.locale,
                    ),
                    isPrimary: variant.isPrimary,
                    copy: copy,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        _SectionCard(
          title: copy.text('wiki.section.summary'),
          child: _MissingOrText(
            text: summary.summary?.text ?? '',
            missingMessage: copy.text('wiki.no_summary'),
            usedFallback: summary.summary?.usedFallback ?? false,
            copy: copy,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.technique'),
          child: _MissingOrText(
            text: entry.exercise.techniqueSummary.text,
            missingMessage: copy.text('wiki.no_technique'),
            usedFallback: entry.exercise.techniqueSummary.usedFallback,
            copy: copy,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.muscle_mapping'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                copy.text('wiki.section.target_groups'),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.brandDeep,
                ),
              ),
              const SizedBox(height: 6),
              if (targeted.isEmpty)
                WikiEmptyNote(message: copy.text('wiki.no_members'))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final group in targeted)
                      _WikiLinkChip(
                        key: ValueKey('wiki.link.group.${group.id}'),
                        label: group.displayName.text,
                        icon: Icons.adjust_rounded,
                        onTap: () => showMuscleGroupWikiSheet(
                          context,
                          repository: widget.repository,
                          groupId: group.id,
                          locale: widget.locale,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              Text(
                copy.text('wiki.section.supporting_groups'),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.brandDeep,
                ),
              ),
              const SizedBox(height: 6),
              if (supporting.isEmpty)
                WikiEmptyNote(message: copy.text('wiki.no_members'))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final group in supporting)
                      _WikiLinkChip(
                        key: ValueKey('wiki.link.group.${group.id}'),
                        label: group.displayName.text,
                        icon: Icons.add_circle_outline,
                        onTap: () => showMuscleGroupWikiSheet(
                          context,
                          repository: widget.repository,
                          groupId: group.id,
                          locale: widget.locale,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              Text(
                copy.text('wiki.section.region_contributions'),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.brandDeep,
                ),
              ),
              const SizedBox(height: 2),
              for (final contribution in entry.exercise.muscleContributions)
                _WikiLinkRow(
                  key: ValueKey('wiki.link.region.${contribution.regionId}'),
                  label:
                      regionsById[contribution.regionId]?.shortName.text ??
                      contribution.regionId,
                  icon: contribution.contribution >= 1.0
                      ? Icons.track_changes
                      : Icons.add_circle_outline,
                  trailing: WikiMetaChip(
                    label: copy.contributionLabel(contribution.contribution),
                  ),
                  onTap: () => showMuscleRegionWikiSheet(
                    context,
                    repository: widget.repository,
                    regionId: contribution.regionId,
                    locale: widget.locale,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        WikiClaimsSection(claims: entry.claims, copy: copy),
        const SizedBox(height: 16),
        WikiAttributionFooter(copy: copy),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _WikiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [ZenSectionTitle(title), const SizedBox(height: 8), child],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.copy, required this.onRetry});

  final WikiCopy copy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return WikiSheetContent(
      children: [
        WikiEmptyNote(message: copy.text('wiki.error')),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ZenOutlinedButton(
            onPressed: onRetry,
            child: Text(copy.text('wiki.retry')),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Muscle group wiki view
// -----------------------------------------------------------------------------

/// Canonical muscle-group wiki view with member regions and claims.
class MuscleGroupWikiView extends StatefulWidget {
  /// Creates a muscle-group wiki view.
  const MuscleGroupWikiView({
    super.key,
    required this.repository,
    required this.groupId,
    required this.locale,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Canonical group ID.
  final String groupId;

  /// Requested locale.
  final String locale;

  @override
  State<MuscleGroupWikiView> createState() => _MuscleGroupWikiViewState();
}

class _MuscleGroupWikiViewState extends State<MuscleGroupWikiView> {
  late Future<MuscleGroupWikiEntry?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant MuscleGroupWikiView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.groupId != widget.groupId ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<MuscleGroupWikiEntry?> _load() =>
      widget.repository.readMuscleGroup(widget.groupId, locale: widget.locale);

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return FutureBuilder<MuscleGroupWikiEntry?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _ErrorState(copy: copy, onRetry: _retry);
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingState();
        }
        final group = snapshot.data;
        if (group == null) {
          return WikiSheetContent(
            children: [WikiEmptyNote(message: copy.text('wiki.not_found'))],
          );
        }
        return WikiSheetContent(
          children: [_buildContent(context, group, copy)],
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    MuscleGroupWikiEntry group,
    WikiCopy copy,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WikiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                group.name.text,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (group.name.usedFallback) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: WikiFallbackChip(copy: copy),
                ),
              ],
              if (group.anatomicalName != null &&
                  group.anatomicalName!.text.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${copy.text('wiki.label.anatomical_name')}: '
                  '${group.anatomicalName!.text}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
                if (group.anatomicalName!.usedFallback) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: WikiFallbackChip(copy: copy),
                  ),
                ],
              ],
              if (group.commonNames.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${copy.text('wiki.label.common_names')}: '
                  '${group.commonNames.join(' · ')}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              const SizedBox(height: 10),
              _ReviewMetaChips(
                copy: copy,
                canonicalId: group.id,
                reviewState: group.reviewState,
                lastReviewed: group.lastReviewed?.iso8601,
                locale: widget.locale,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final areaId in group.bodyAreaIds)
                    WikiBodyAreaChip(bodyAreaId: areaId, copy: copy),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.summary'),
          child: _MissingOrText(
            text: group.summary?.text ?? '',
            missingMessage: copy.text('wiki.no_summary'),
            usedFallback: group.summary?.usedFallback ?? false,
            copy: copy,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.members'),
          child: group.members.isEmpty
              ? WikiEmptyNote(message: copy.text('wiki.no_members'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final member in group.members)
                      _WikiLinkRow(
                        key: ValueKey('wiki.link.region.${member.id}'),
                        label: member.name.text,
                        icon: member.tissueType == MuscleTissueType.tendon
                            ? Icons.linear_scale
                            : Icons.fitness_center,
                        onTap: () => showMuscleRegionWikiSheet(
                          context,
                          repository: widget.repository,
                          regionId: member.id,
                          locale: widget.locale,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        WikiClaimsSection(
          claims: group.claims,
          copy: copy,
          titleKey: 'wiki.section.anatomy_claims',
        ),
        const SizedBox(height: 16),
        WikiAttributionFooter(copy: copy),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Muscle region wiki view
// -----------------------------------------------------------------------------

/// Canonical muscle/tendon region wiki view.
class MuscleRegionWikiView extends StatefulWidget {
  /// Creates a muscle-region wiki view.
  const MuscleRegionWikiView({
    super.key,
    required this.repository,
    required this.regionId,
    required this.locale,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Canonical region ID.
  final String regionId;

  /// Requested locale.
  final String locale;

  @override
  State<MuscleRegionWikiView> createState() => _MuscleRegionWikiViewState();
}

class _MuscleRegionWikiViewState extends State<MuscleRegionWikiView> {
  late Future<MuscleRegionWikiEntry?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant MuscleRegionWikiView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.regionId != widget.regionId ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<MuscleRegionWikiEntry?> _load() => widget.repository.readMuscleRegion(
    widget.regionId,
    locale: widget.locale,
  );

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return FutureBuilder<MuscleRegionWikiEntry?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _ErrorState(copy: copy, onRetry: _retry);
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingState();
        }
        final region = snapshot.data;
        if (region == null) {
          return WikiSheetContent(
            children: [WikiEmptyNote(message: copy.text('wiki.not_found'))],
          );
        }
        return WikiSheetContent(
          children: [_buildContent(context, region, copy)],
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    MuscleRegionWikiEntry region,
    WikiCopy copy,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WikiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                region.canonicalName.text,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (region.canonicalName.usedFallback) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: WikiFallbackChip(copy: copy),
                ),
              ],
              if (region.shortName.text != region.canonicalName.text &&
                  region.shortName.text.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  region.shortName.text,
                  style: textTheme.titleSmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              if (region.anatomicalName != null &&
                  region.anatomicalName!.text.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${copy.text('wiki.label.anatomical_name')}: '
                  '${region.anatomicalName!.text}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              if (region.commonNames.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${copy.text('wiki.label.common_names')}: '
                  '${region.commonNames.join(' · ')}',
                  style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  WikiTissueChip(tissueType: region.tissueType, copy: copy),
                  for (final areaId in region.bodyAreaIds)
                    WikiBodyAreaChip(bodyAreaId: areaId, copy: copy),
                ],
              ),
              const SizedBox(height: 10),
              _ReviewMetaChips(
                copy: copy,
                canonicalId: region.id,
                reviewState: region.reviewState,
                lastReviewed: region.lastReviewed?.iso8601,
                locale: widget.locale,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.summary'),
          child: _MissingOrText(
            text: region.summary?.text ?? '',
            missingMessage: copy.text('wiki.no_summary'),
            usedFallback: region.summary?.usedFallback ?? false,
            copy: copy,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.groups'),
          child: region.groups.isEmpty
              ? WikiEmptyNote(message: copy.text('wiki.no_members'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final group in region.groups)
                      _WikiLinkRow(
                        key: ValueKey('wiki.link.group.${group.id}'),
                        label: group.name.text,
                        icon: Icons.adjust_rounded,
                        onTap: () => showMuscleGroupWikiSheet(
                          context,
                          repository: widget.repository,
                          groupId: group.id,
                          locale: widget.locale,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        WikiClaimsSection(
          claims: region.claims,
          copy: copy,
          titleKey: 'wiki.section.anatomy_claims',
        ),
        const SizedBox(height: 16),
        WikiAttributionFooter(copy: copy),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Term / glossary view
// -----------------------------------------------------------------------------

/// Localized glossary or equipment term wiki view.
class WikiTermView extends StatefulWidget {
  /// Creates a term view.
  const WikiTermView({
    super.key,
    required this.repository,
    required this.termId,
    required this.locale,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Stable `term.*` ID.
  final String termId;

  /// Requested locale.
  final String locale;

  @override
  State<WikiTermView> createState() => _WikiTermViewState();
}

class _TermViewData {
  const _TermViewData({required this.term, required this.related});

  final WikiTerm? term;
  final List<WikiTerm> related;
}

class _WikiTermViewState extends State<WikiTermView> {
  late Future<_TermViewData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant WikiTermView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.termId != widget.termId ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<_TermViewData> _load() async {
    final term = await widget.repository.readTerm(
      widget.termId,
      locale: widget.locale,
    );
    if (term == null) return const _TermViewData(term: null, related: []);
    if (term.relatedTermIds.isEmpty) {
      return _TermViewData(term: term, related: const []);
    }
    final all = await widget.repository.readTerms(locale: widget.locale);
    final byId = {for (final item in all) item.id: item};
    return _TermViewData(
      term: term,
      related: [
        for (final id in term.relatedTermIds)
          if (byId[id] != null) byId[id]!,
      ],
    );
  }

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return FutureBuilder<_TermViewData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _ErrorState(copy: copy, onRetry: _retry);
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingState();
        }
        final data = snapshot.data;
        final term = data?.term;
        if (term == null) {
          return WikiSheetContent(
            children: [WikiEmptyNote(message: copy.text('wiki.not_found'))],
          );
        }
        return WikiSheetContent(
          children: [_buildContent(context, term, data!.related, copy)],
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    WikiTerm term,
    List<WikiTerm> related,
    WikiCopy copy,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final badges = <Widget>[
      WikiMetaChip(
        label: copy.termTypeLabel(term.termType),
        icon: Icons.menu_book_outlined,
      ),
      if (term.equipmentFamilyId != null)
        WikiEquipmentFamilyBadge(
          familyId: term.equipmentFamilyId!,
          label: term.label.text,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WikiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                term.label.text,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (term.label.usedFallback) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: WikiFallbackChip(copy: copy),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: badges,
              ),
              const SizedBox(height: 10),
              _ReviewMetaChips(
                copy: copy,
                canonicalId: term.id,
                reviewState: term.reviewState,
                lastReviewed: term.lastReviewed?.iso8601,
                locale: widget.locale,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.summary'),
          child: _MissingOrText(
            text: term.summary.text,
            missingMessage: copy.text('wiki.no_summary'),
            usedFallback: term.summary.usedFallback,
            copy: copy,
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: copy.text('wiki.section.aliases'),
          child: term.aliases.isEmpty
              ? WikiEmptyNote(message: copy.text('wiki.no_aliases'))
              : Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final alias in term.aliases)
                      WikiMetaChip(label: alias.alias),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        WikiClaimsSection(claims: term.claims, copy: copy),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionCard(
            title: copy.text('wiki.section.related_terms'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in related)
                  _WikiLinkRow(
                    key: ValueKey('wiki.link.term.${item.id}'),
                    label: item.label.text,
                    icon: Icons.link_rounded,
                    onTap: () => showWikiTermSheet(
                      context,
                      repository: widget.repository,
                      termId: item.id,
                      locale: widget.locale,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        WikiAttributionFooter(copy: copy),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Glossary search view
// -----------------------------------------------------------------------------

/// Local glossary/term search by English/Spanish aliases (accent-insensitive).
class WikiGlossaryView extends StatefulWidget {
  /// Creates a glossary view.
  const WikiGlossaryView({
    super.key,
    required this.repository,
    required this.locale,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Requested locale.
  final String locale;

  @override
  State<WikiGlossaryView> createState() => _WikiGlossaryViewState();
}

class _WikiGlossaryViewState extends State<WikiGlossaryView> {
  late final TextEditingController _controller;
  late Future<List<WikiSearchResult>> _future;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _future = _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<WikiSearchResult>> _search(String text) {
    return widget.repository.search(
      WikiSearchQuery(
        locale: widget.locale,
        searchText: text,
        types: const {
          WikiSearchResultType.muscleGroup,
          WikiSearchResultType.muscleRegion,
          WikiSearchResultType.equipmentFamily,
          WikiSearchResultType.equipmentSubtype,
          WikiSearchResultType.term,
        },
      ),
    );
  }

  void _onChanged(String value) {
    setState(() {
      _future = _search(value);
    });
  }

  Future<void> _openResult(BuildContext context, WikiSearchResult result) {
    switch (result.type) {
      case WikiSearchResultType.muscleGroup:
        return showMuscleGroupWikiSheet(
          context,
          repository: widget.repository,
          groupId: result.id,
          locale: widget.locale,
        );
      case WikiSearchResultType.muscleRegion:
        return showMuscleRegionWikiSheet(
          context,
          repository: widget.repository,
          regionId: result.id,
          locale: widget.locale,
        );
      case WikiSearchResultType.equipmentFamily:
      case WikiSearchResultType.equipmentSubtype:
        return showWikiTermSheet(
          context,
          repository: widget.repository,
          termId: 'term.equipment.${result.id}',
          locale: widget.locale,
        );
      case WikiSearchResultType.term:
        return showWikiTermSheet(
          context,
          repository: widget.repository,
          termId: result.id,
          locale: widget.locale,
        );
      case WikiSearchResultType.exercise:
        return Future<void>.value();
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            key: const ValueKey('wiki.glossary.search'),
            controller: _controller,
            decoration: InputDecoration(
              labelText: copy.text('wiki.search.hint'),
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: _onChanged,
          ),
        ),
        Expanded(
          child: FutureBuilder<List<WikiSearchResult>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: WikiEmptyNote(message: copy.text('wiki.search.error')),
                );
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const _LoadingState();
              }
              final results = snapshot.data ?? const <WikiSearchResult>[];
              if (results.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: WikiEmptyNote(message: copy.text('wiki.search.empty')),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                itemCount: results.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: ZenColors.line),
                itemBuilder: (context, index) {
                  final result = results[index];
                  return _GlossaryResultTile(
                    key: ValueKey(
                      'wiki.search.result.${result.type.name}.${result.id}',
                    ),
                    result: result,
                    copy: copy,
                    onTap: () => _openResult(context, result),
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

class _GlossaryResultTile extends StatelessWidget {
  const _GlossaryResultTile({
    super.key,
    required this.result,
    required this.copy,
    required this.onTap,
  });

  final WikiSearchResult result;
  final WikiCopy copy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WikiMetaChip(
                    label: copy.resultTypeLabel(result.type),
                    icon: Icons.label_outline_rounded,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      result.label.text,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (result.label.usedFallback) WikiFallbackChip(copy: copy),
                ],
              ),
              if (result.shortDescription != null &&
                  result.shortDescription!.text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  result.shortDescription!.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
              if (result.matchedAlias != null) ...[
                const SizedBox(height: 4),
                Text(
                  copy.matchedAlias(result.matchedAlias!),
                  style: textTheme.labelSmall?.copyWith(
                    color: ZenColors.brandDeep,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Static helper for opening a term sheet from a canonical equipment ID.
Future<void> showEquipmentTermWikiSheet(
  BuildContext context, {
  required ExerciseWikiRepository repository,
  required String canonicalEquipmentId,
  required String locale,
}) {
  return showWikiTermSheet(
    context,
    repository: repository,
    termId: 'term.equipment.$canonicalEquipmentId',
    locale: locale,
  );
}

/// Plural/exercise helper: class label lookup used by wiki exercise views.
extension ExerciseClassWikiLabel on ExerciseClass {
  /// Localized class label via the approved term vocabulary.
  String wikiLabel(WorkoutVocabulary vocabulary, String locale) =>
      vocabulary.exerciseClassLabel(this, locale);
}

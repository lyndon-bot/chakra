/// In-app manager for source exercise labels stored by the owner journal import.
///
/// Each row represents one source label across all imported sessions. The
/// owner can inspect its source muscle groups, see the current canonical
/// exercise, open its affected-body part map, or remap it globally.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../domain/owner_import/owner_journal_mapper.dart';
import '../../domain/owner_import/owner_journal_stored_entry.dart';
import '../../theme/zen_tokens.dart';
import 'exercise_library_page.dart';
import 'widgets/workout_block_widgets.dart';
import 'widgets/workout_widgets.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Lists unique imported source exercises and lets the owner remap them.
class OwnerImportMappingPage extends StatefulWidget {
  /// Creates the mapping manager page.
  const OwnerImportMappingPage({
    super.key,
    required this.importer,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
  });

  /// Owner-import service over the local database.
  final OwnerJournalImporter importer;

  /// Approved exercise library.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Localized UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  State<OwnerImportMappingPage> createState() => _OwnerImportMappingPageState();
}

class _OwnerImportMappingPageState extends State<OwnerImportMappingPage> {
  final _searchController = TextEditingController();
  Stream<List<OwnerJournalMappingSummary>>? _stream;
  String _query = '';
  bool _remapping = false;

  @override
  void initState() {
    super.initState();
    _stream = widget.importer.watchMappingSummaries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _remap(OwnerJournalMappingSummary summary) async {
    if (_remapping) return;
    final choice = await Navigator.of(context).push<ExerciseSummary>(
      MaterialPageRoute<ExerciseSummary>(
        builder: (_) => ExercisePickerPage(
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _remapping = true);
    try {
      await widget.importer.remapSourceName(
        nameKey: summary.nameKey,
        canonicalExerciseId: choice.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.vocabulary.text(
              'workout.session.remap_saved',
              widget.locale,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.vocabulary.text(
              'workout.session.remap_failed',
              widget.locale,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _remapping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vocabulary = widget.vocabulary;
    final locale = widget.locale;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(vocabulary.text('workout.mapping.title', locale)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              key: const ValueKey('workout.mapping.search'),
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: vocabulary.text('workout.mapping.search', locale),
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Text(
              vocabulary.text('workout.mapping.hint', locale),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.35,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OwnerJournalMappingSummary>>(
              stream: _stream,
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
                final query = _query.trim().toLowerCase();
                final summaries = snapshot.data!
                    .where((summary) {
                      if (query.isEmpty) return true;
                      return summary.sourceName.toLowerCase().contains(query) ||
                          (summary.canonicalExerciseId ?? '')
                              .toLowerCase()
                              .contains(query);
                    })
                    .toList(growable: false);
                if (summaries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        vocabulary.text('workout.mapping.empty', locale),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: ZenColors.muted),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: summaries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _MappingSummaryCard(
                    summary: summaries[index],
                    library: widget.library,
                    catalog: widget.catalog,
                    vocabulary: vocabulary,
                    locale: locale,
                    remapping: _remapping,
                    onRemap: _remap,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MappingSummaryCard extends StatelessWidget {
  const _MappingSummaryCard({
    required this.summary,
    required this.library,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    required this.remapping,
    required this.onRemap,
  });

  final OwnerJournalMappingSummary summary;
  final ExerciseLibraryRepository library;
  final TaxonomyCatalog catalog;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final bool remapping;
  final ValueChanged<OwnerJournalMappingSummary> onRemap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labels = <String>[];
    for (final groupId in summary.sourceGroups) {
      final group = catalog.muscleGroups.where((item) => item.id == groupId);
      labels.add(group.isEmpty ? groupId : group.first.displayName.text);
    }
    final exerciseId = summary.canonicalExerciseId;
    final methodLabel = switch (summary.mappingMethod) {
      OwnerJournalMappingMethod.similarity => vocabulary.text(
        'workout.session.auto_matched',
        locale,
      ),
      OwnerJournalMappingMethod.manual => vocabulary.text(
        'workout.session.remapped',
        locale,
      ),
      OwnerJournalMappingMethod.canonicalId => vocabulary.text(
        'workout.mapping.source_id',
        locale,
      ),
      OwnerJournalMappingMethod.normalizedName => vocabulary.text(
        'workout.mapping.name_match',
        locale,
      ),
      OwnerJournalMappingMethod.unresolved => vocabulary.text(
        'workout.session.unmapped_exercise',
        locale,
      ),
    };
    return WorkoutCard(
      key: ValueKey('workout.mapping.entry.${summary.nameKey}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.sourceName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.entryCount} '
                      '${vocabulary.text('workout.mapping.entries', locale)} · '
                      '${summary.sessionCount} '
                      '${vocabulary.text('workout.mapping.sessions', locale)}',
                      style: textTheme.labelSmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      methodLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: summary.needsReview
                            ? ZenColors.brandDeep
                            : ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              ZenTextButton.icon(
                key: ValueKey('workout.mapping.remap.${summary.nameKey}'),
                onPressed: remapping ? null : () => onRemap(summary),
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: Text(vocabulary.text('workout.session.remap', locale)),
              ),
            ],
          ),
          if (labels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              vocabulary.text('workout.session.source_muscle_groups', locale),
              style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in labels)
                  WorkoutChip(
                    label: label,
                    icon: Icons.fiber_manual_record_outlined,
                  ),
              ],
            ),
          ],
          if (exerciseId != null) ...[
            const SizedBox(height: 8),
            FutureBuilder<ExerciseDetail?>(
              future: library.readExercise(exerciseId, locale: locale),
              builder: (context, snapshot) {
                final detail = snapshot.data;
                if (detail == null) {
                  return Text(
                    exerciseId,
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  );
                }
                final exerciseSummary = detail.summary;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vocabulary.text('workout.session.mapped_to', locale)} ${exerciseSummary.name.text}',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    WorkoutMuscleGroupChips(
                      summary: exerciseSummary,
                      catalog: catalog,
                      vocabulary: vocabulary,
                      locale: locale,
                    ),
                    const SizedBox(height: 4),
                    ZenOutlinedButton.icon(
                      key: ValueKey('workout.mapping.body.${summary.nameKey}'),
                      onPressed: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => ExerciseDetailPage.load(
                              library: library,
                              catalog: catalog,
                              vocabulary: vocabulary,
                              locale: locale,
                              exerciseId: exerciseSummary.id,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.accessibility_new),
                      label: Text(
                        vocabulary.text(
                          'workout.session.view_body_map',
                          locale,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              vocabulary.text('workout.session.unmapped_exercise', locale),
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

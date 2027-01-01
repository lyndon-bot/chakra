import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../data/repositories/workout_types.dart';
import '../../domain/owner_import/owner_journal_document.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../domain/owner_import/owner_journal_parser.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../../theme/zen_buttons.dart';

/// A locally selected owner-journal file and its display name.
final class OwnerJournalPickedFile {
  /// Creates a picked-file result.
  const OwnerJournalPickedFile({required this.name, required this.bytes});

  /// File name shown in the preview (never uploaded).
  final String name;

  /// File bytes read locally.
  final List<int> bytes;
}

/// Injectable file-pick callback for tests and embedding.
typedef OwnerJournalFilePicker = Future<OwnerJournalPickedFile?> Function();

const String _ownerJournalTooLarge =
    'Owner journal file is too large (maximum 15 MiB). Choose the owner '
    'journal JSON, not the APK or another large file.';

/// Validates a selected file's name and reported size before reading bytes.
///
/// The picker still shows files from the system Downloads root even when a
/// MIME filter is supplied on some Android versions, so the app must reject a
/// wrongly selected APK/PDF itself. This guard runs before streaming bytes.
void validateOwnerJournalPickMetadata({
  required String name,
  required int? size,
}) {
  if (!name.toLowerCase().endsWith('.json')) {
    throw const FormatException(
      'Choose the owner journal JSON file (ending in .json), not the APK or '
      'another file.',
    );
  }
  if (size != null && size > OwnerJournalParser.maxBytes) {
    throw const FormatException(_ownerJournalTooLarge);
  }
}

/// Default local picker using the compatible `file_picker` plugin.
Future<OwnerJournalPickedFile?> pickOwnerJournalFile() async {
  final selection = await FilePicker.pickFile(
    dialogTitle: 'Choose owner journal JSON',
    type: FileType.custom,
    allowedExtensions: const <String>['json'],
  );
  if (selection == null) return null;
  return readOwnerJournalSelection(selection);
}

/// Reads a selected journal file after enforcing the parser's size limit.
///
/// `file_picker` exposes the native file without forcing all bytes over the
/// platform channel. Size is checked first when reported, and unknown-size
/// providers are streamed with a hard cap so a wrong large file cannot exhaust
/// the app's memory.
Future<OwnerJournalPickedFile> readOwnerJournalSelection(
  PlatformFile selection, {
  int maxBytes = OwnerJournalParser.maxBytes,
}) async {
  final knownSize = selection.lengthSync() ?? await selection.length();
  validateOwnerJournalPickMetadata(name: selection.name, size: knownSize);
  if (knownSize != null) {
    final bytes = await selection.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const FormatException(_ownerJournalTooLarge);
    }
    return OwnerJournalPickedFile(name: selection.name, bytes: bytes);
  }
  final builder = BytesBuilder(copy: false);
  await for (final chunk in selection.readAsByteStream()) {
    if (builder.length + chunk.length > maxBytes) {
      throw const FormatException(_ownerJournalTooLarge);
    }
    builder.add(chunk);
  }
  return OwnerJournalPickedFile(
    name: selection.name,
    bytes: builder.takeBytes(),
  );
}

/// Owner-authorized local journal import flow (F-014 reactivation, D-50).
///
/// The owner chooses a local JSON file, sees a validated preview with counts,
/// warnings, and an effort-tier choice, and only then confirms the import.
/// Data stays on-device; no file is copied into assets or uploaded.
class OwnerJournalImportPage extends StatefulWidget {
  /// Creates the owner import page.
  const OwnerJournalImportPage({
    super.key,
    required this.importer,
    this.filePicker,
  });

  /// Production importer over the local database/repositories.
  final OwnerJournalImporter importer;

  /// Optional picker override (tests/embedding). Defaults to file_picker.
  final OwnerJournalFilePicker? filePicker;

  @override
  State<OwnerJournalImportPage> createState() => _OwnerJournalImportPageState();
}

class _OwnerJournalImportPageState extends State<OwnerJournalImportPage> {
  String? _fileName;
  OwnerJournalDocument? _document;
  OwnerJournalImportPreview? _preview;
  OwnerJournalImportReport? _report;
  EffortTier _effort = EffortTier.steady;
  String? _error;
  bool _busy = false;
  bool _imported = false;

  Future<void> _chooseFile() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picker = widget.filePicker ?? pickOwnerJournalFile;
      final picked = await picker();
      if (!mounted) return;
      if (picked == null) {
        setState(() => _busy = false);
        return;
      }
      setState(() {
        _fileName = picked.name;
        _document = null;
        _preview = null;
        _report = null;
        _imported = false;
      });
      final document = OwnerJournalParser.parseBytes(picked.bytes);
      final preview = await widget.importer.preview(document);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fileName = picked.name;
        _document = document;
        _preview = preview;
        _report = null;
        _imported = false;
        _error = null;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message.isEmpty
            ? 'That file is not an owner-journal preview JSON.'
            : error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'The selected file could not be read or previewed.';
      });
    }
  }

  Future<void> _confirmImport() async {
    final document = _document;
    if (_busy || _imported || document == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _report = null;
    });
    try {
      final report = await widget.importer.importDocument(
        document: document,
        effort: _effort,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _report = report;
        _imported = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'The import did not complete. Sessions already imported are kept; '
            'choose the file again to retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final preview = _preview;
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Owner journal import')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenPageHeading(
                title: 'Owner-authorized history import',
                subtitle:
                    'F-014 owner import (D-50). This is an explicit, narrow '
                    'exception to the default imported-history exclusion.',
              ),
              const SizedBox(height: 16),
              const ZenInfoCard(
                icon: Icons.history,
                title: 'Rewards and streaks under this import path',
                message:
                    'After you confirm, each imported dated session is '
                    'recorded as imported history and earns the D-07 workout '
                    'reward at the effort tier you choose. The ledger and '
                    'scoreboard include these entries, so the workout streak '
                    'includes them. Ordinary imported or starter history '
                    'remains excluded from rewards, streaks, and milestones.',
              ),
              const SizedBox(height: 12),
              const ZenInfoCard(
                icon: Icons.lock_outline,
                title: 'Stays on this device',
                message:
                    'The JSON file is read locally through the system file '
                    'picker. It is not copied into app assets, not uploaded, '
                    'and no network call is made. Missing dates are never '
                    'fabricated.',
              ),
              const SizedBox(height: 20),
              ZenOutlinedButton.icon(
                key: const Key('owner-import-choose-file'),
                onPressed: _busy ? null : _chooseFile,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.file_open_outlined),
                label: Text(
                  _busy && preview == null
                      ? 'Reading journal file…'
                      : 'Choose journal JSON file',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('owner-import-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
              ],
              if (preview != null) ...[
                const SizedBox(height: 20),
                _PreviewSection(
                  fileName: _fileName ?? 'Selected file',
                  preview: preview,
                ),
                const SizedBox(height: 16),
                ZenCard(
                  key: const Key('owner-import-effort-card'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const ZenSectionTitle(
                        'Effort tier for imported sessions',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'The source journal has no effort tags. Choose one '
                        'Light / Steady / Hard tier for all imported sessions; '
                        'Steady is the default.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: ZenColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<EffortTier>(
                        key: const Key('owner-import-effort-tier'),
                        segments: const [
                          ButtonSegment(
                            value: EffortTier.light,
                            label: Text(
                              'Light',
                              key: Key('owner-import-effort-light'),
                            ),
                          ),
                          ButtonSegment(
                            value: EffortTier.steady,
                            label: Text(
                              'Steady',
                              key: Key('owner-import-effort-steady'),
                            ),
                          ),
                          ButtonSegment(
                            value: EffortTier.hard,
                            label: Text(
                              'Hard',
                              key: Key('owner-import-effort-hard'),
                            ),
                          ),
                        ],
                        selected: {_effort},
                        onSelectionChanged: _busy
                            ? null
                            : (selection) {
                                setState(() => _effort = selection.first);
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ZenFilledButton.icon(
                  key: const Key('owner-import-confirm'),
                  onPressed:
                      _busy || _imported || preview.importableSessionCount == 0
                      ? null
                      : _confirmImport,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.download_done_outlined),
                  label: Text(
                    _busy
                        ? 'Importing…'
                        : _imported
                        ? 'Import complete'
                        : 'Confirm owner import',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Confirming creates imported workout sessions/sets, stores '
                  'per-exercise muscle groups for later remapping, and '
                  'appends one workout reward per imported dated session.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (report != null) ...[
                const SizedBox(height: 20),
                _ReportSection(report: report),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewSection extends StatelessWidget {
  const _PreviewSection({required this.fileName, required this.preview});

  final String fileName;
  final OwnerJournalImportPreview preview;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const Key('owner-import-preview'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Preview'),
          const SizedBox(height: 4),
          Text(
            'Local file: $fileName',
            style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
          ),
          const SizedBox(height: 12),
          _CountRow(
            label: 'Recorded-date sessions',
            value: preview.recordedDateSessionCount,
          ),
          _CountRow(
            label: 'Inferred-date sessions (low confidence)',
            value: preview.inferredDateSessionCount,
          ),
          _CountRow(
            label: 'Sessions skipped (no valid date)',
            value: preview.skippedUndatedSessionCount,
          ),
          _CountRow(
            label: 'Duplicate sessions skipped',
            value: preview.skippedDuplicateSessionCount,
          ),
          _CountRow(
            label: 'Undated entries skipped',
            value: preview.undatedEntryCount,
          ),
          _CountRow(
            label: 'All entries in dated sessions',
            value: preview.entryCount,
          ),
          _CountRow(
            label: 'Exercise entries',
            value: preview.exerciseEntryCount,
          ),
          _CountRow(
            label: 'Resolved exercise mappings',
            value: preview.resolvedExerciseEntryCount,
          ),
          _CountRow(
            label: '  via source canonical_id',
            value: preview.resolvedByCanonicalIdCount,
            indented: true,
          ),
          _CountRow(
            label: '  via normalized name/alias',
            value: preview.resolvedByNameCount,
            indented: true,
          ),
          _CountRow(
            label: '  via name + muscle-group similarity',
            value: preview.resolvedBySimilarityCount,
            indented: true,
          ),
          _CountRow(
            label: '  via your saved remap',
            value: preview.resolvedByManualCount,
            indented: true,
          ),
          _CountRow(
            label: 'Unresolved exercise mappings',
            value: preview.unresolvedExerciseEntryCount,
          ),
          _CountRow(
            label: 'Workout sets to create',
            value: preview.setsToCreateCount,
          ),
          _CountRow(
            label: 'Sessions with resolved sets',
            value: preview.sessionsWithSetsCount,
          ),
          _CountRow(
            label: 'Sessions without resolved sets',
            value: preview.sessionsWithoutSetsCount,
          ),
          if (preview.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: ZenColors.line),
            const SizedBox(height: 12),
            Text(
              'Warnings',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ZenColors.brandDeep,
              ),
            ),
            const SizedBox(height: 6),
            for (final warning in preview.warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• $warning',
                  key: const Key('owner-import-warning'),
                  style: textTheme.bodySmall?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({required this.report});

  final OwnerJournalImportReport report;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final effortLabel = switch (report.effort) {
      EffortTier.light => 'Light',
      EffortTier.steady => 'Steady',
      EffortTier.hard => 'Hard',
    };
    return ZenCard(
      key: const Key('owner-import-report'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('Import complete'),
          const SizedBox(height: 4),
          Text(
            'Effort tier applied: $effortLabel',
            style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
          ),
          const SizedBox(height: 12),
          _CountRow(label: 'Sessions created', value: report.sessionsCreated),
          _CountRow(
            label: 'Sessions already imported',
            value: report.sessionsAlreadyPresent,
          ),
          _CountRow(label: 'Sets created', value: report.setsCreated),
          _CountRow(
            label: 'Workout rewards awarded',
            value: report.rewardsAwarded,
          ),
          _CountRow(
            label: 'Rewards already recorded',
            value: report.rewardsAlreadyPresent,
          ),
          _CountRow(
            label: 'Rewards not recorded',
            value: report.rewardsNotRecorded,
          ),
          _CountRow(
            label: 'Undated sessions skipped',
            value: report.undatedSessionsSkipped,
          ),
          _CountRow(
            label: 'Duplicate sessions skipped',
            value: report.duplicateSessionsSkipped,
          ),
          _CountRow(
            label: 'Undated entries skipped',
            value: report.undatedEntriesSkipped,
          ),
          const SizedBox(height: 8),
          Text(
            'Imported rewards are part of the append-only Zen Coin ledger and '
            'the existing workout streak calculation. Re-importing the same '
            'file does not duplicate sessions or ledger entries.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.label,
    required this.value,
    this.indented = false,
  });

  final String label;
  final int value;
  final bool indented;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: 5, bottom: 5, left: indented ? 12 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                fontSize: indented ? 12 : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$value',
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

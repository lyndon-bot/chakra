/// Local meal plate-color scan sheet (F-029).
///
/// The sheet lets the user choose a local meal photo, shows an in-memory
/// preview, displays the suggested [MealColor]s for review, and returns the
/// user's confirmed selection to the caller. It never logs a meal, saves a
/// photo, requests a permission, or uses the network. Integration into
/// `MealEditorPage` is intentionally left to the Router.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/meal_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_sound_scope.dart';
import 'meal_plate_scan_analyzer.dart';
import 'meal_plate_scan_service.dart';
import 'nutrition_widgets.dart';
import '../../theme/zen_buttons.dart';

/// Opens the local plate-color scan sheet and returns the confirmed colors.
///
/// Returns a non-empty, unmodifiable [Set] of colors when the user confirms,
/// or `null` when the sheet is dismissed/canceled. The caller is responsible
/// for deciding what to do with the selection; this flow never persists it.
///
/// [picker] and [scanner] are optional injection seams for tests/embedding.
/// Production uses the local `file_picker` image chooser and the on-device
/// decoder/analyzer.
Future<Set<MealColor>?> showMealPlateScanSheet(
  BuildContext context, {
  MealPlatePhotoPicker? picker,
  MealPlatePhotoScanner? scanner,
}) {
  ZenSoundScope.play(context, ZenSoundEvent.cardExpand);
  return showModalBottomSheet<Set<MealColor>>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ZenColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: MealPlateScanSheet(picker: picker, scanner: scanner),
    ),
  );
}

/// Modal sheet content for the local meal-photo plate-color scan (F-029).
///
/// The widget returns its confirmed selection through `Navigator.pop`, so it
/// is intended to be shown through [showMealPlateScanSheet] or another route.
/// No custom animation or timer is used; the busy state is a static label.
class MealPlateScanSheet extends StatefulWidget {
  /// Creates the scan sheet.
  const MealPlateScanSheet({super.key, this.picker, this.scanner});

  /// Optional local photo picker override (tests/embedding).
  final MealPlatePhotoPicker? picker;

  /// Optional local photo scanner override (tests/embedding).
  final MealPlatePhotoScanner? scanner;

  @override
  State<MealPlateScanSheet> createState() => _MealPlateScanSheetState();
}

class _MealPlateScanSheetState extends State<MealPlateScanSheet> {
  MealPlatePickedPhoto? _photo;
  MealPlateColorScanResult? _scan;
  Set<MealColor> _selected = <MealColor>{};
  String? _error;
  bool _busy = false;

  Future<void> _choosePhoto() async {
    if (_busy) return;
    final picker = widget.picker ?? const DeviceMealPlatePhotoPicker();
    final scanner = widget.scanner ?? const DeviceMealPlatePhotoScanner();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picked = await picker.pickPhoto();
      if (!mounted) return;
      if (picked == null) {
        setState(() => _busy = false);
        return;
      }
      setState(() {
        _photo = picked;
        _scan = null;
        _selected = <MealColor>{};
      });
      final outcome = await scanner.scan(picked);
      if (!mounted) return;
      if (outcome.isSuccess) {
        final result = outcome.result!;
        setState(() {
          _busy = false;
          _scan = result;
          _selected = result.suggestedColors.toSet();
          _error = null;
        });
      } else {
        setState(() {
          _busy = false;
          _photo = null;
          _scan = null;
          _selected = <MealColor>{};
          _error = _messageForFailure(outcome.failure!);
        });
      }
    } on MealPlatePhotoTooLargeException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _photo = null;
        _scan = null;
        _selected = <MealColor>{};
        _error = 'That photo is too large. Choose a smaller photo.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _photo = null;
        _scan = null;
        _selected = <MealColor>{};
        _error = 'The photo could not be opened. Choose another photo.';
      });
    }
  }

  String _messageForFailure(MealPlateScanFailure failure) => switch (failure) {
    MealPlateScanFailure.unreadableImage =>
      'That file could not be read as an image. Choose another photo.',
    MealPlateScanFailure.imageTooLarge =>
      'That photo is too large. Choose a smaller photo.',
  };

  void _confirm() {
    if (_busy || _selected.isEmpty) return;
    Navigator.of(context).pop(Set<MealColor>.unmodifiable(_selected));
  }

  void _cancel() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      top: false,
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
            padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
            child: Row(
              children: [
                const Icon(Icons.palette_outlined, color: ZenColors.brandDeep),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Scan meal colors',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ZenColors.brandDeep,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _cancel,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Choose a meal photo. Colors are suggested from its '
                    'dominant areas; the photo is read on this device and is '
                    'not saved.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_busy)
                    _buildBusy(context)
                  else if (_scan != null)
                    _buildResult(context, _scan!)
                  else ...[
                    if (_error != null) ...[
                      _buildError(context, _error!),
                      const SizedBox(height: 12),
                    ],
                    _buildChooseButton(primary: true),
                  ],
                  const SizedBox(height: 14),
                  _buildActions(showConfirm: _scan != null && !_busy),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChooseButton({required bool primary}) {
    final onPressed = _busy ? null : _choosePhoto;
    final icon = const Icon(Icons.add_photo_alternate_outlined);
    if (primary) {
      return ZenFilledButton.icon(
        key: const ValueKey('meal-plate-scan-choose'),
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        icon: icon,
        label: const Text('Choose photo'),
      );
    }
    return ZenOutlinedButton.icon(
      key: const ValueKey('meal-plate-scan-choose'),
      onPressed: onPressed,
      icon: icon,
      label: const Text('Change photo'),
    );
  }

  Widget _buildBusy(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('meal-plate-scan-busy'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.image_search_outlined,
            size: 32,
            color: ZenColors.brand,
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              'Reading photo colors…',
              textAlign: TextAlign.center,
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

  Widget _buildError(BuildContext context, String message) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: ZenColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                key: const ValueKey('meal-plate-scan-error'),
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.ink,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(BuildContext context, MealPlateColorScanResult scan) {
    final textTheme = Theme.of(context).textTheme;
    final photo = _photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photo != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 150,
              color: ZenColors.surfaceWarm,
              child: Image.memory(
                photo.bytes,
                key: const ValueKey('meal-plate-scan-preview'),
                fit: BoxFit.cover,
                cacheWidth: 480,
                semanticLabel: 'Selected meal photo preview. Not saved.',
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    'Preview unavailable for this file.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Semantics(
          liveRegion: true,
          child: Text(
            scan.hasSuggestion
                ? "Suggested from the photo's dominant colors — check before "
                      'saving.'
                : 'No clear plate colors were found in this photo. Check the '
                      'colors yourself or choose another photo.',
            key: ValueKey(
              scan.hasSuggestion
                  ? 'meal-plate-scan-hint'
                  : 'meal-plate-scan-empty',
            ),
            style: textTheme.bodyMedium?.copyWith(
              color: ZenColors.ink,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Neutral plate and background areas are ignored. Suggested colors '
          'are selected below; toggle any color before confirming.',
          style: textTheme.bodySmall?.copyWith(
            color: ZenColors.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: ZenColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ZenColors.line),
          ),
          child: Column(
            children: [
              for (final color in MealColor.values)
                CheckboxListTile(
                  key: ValueKey('meal-plate-scan-color-${color.name}'),
                  value: _selected.contains(color),
                  onChanged: _busy
                      ? null
                      : (selected) {
                          setState(() {
                            if (selected ?? false) {
                              _selected.add(color);
                            } else {
                              _selected.remove(color);
                            }
                          });
                        },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Row(
                    children: [
                      MealColorSwatch(color: color, size: 15),
                      const SizedBox(width: 8),
                      Expanded(child: Text(color.displayLabel)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildChooseButton(primary: false),
      ],
    );
  }

  Widget _buildActions({required bool showConfirm}) {
    return OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: 8,
      overflowSpacing: 8,
      children: [
        ZenOutlinedButton(
          key: const ValueKey('meal-plate-scan-cancel'),
          onPressed: _cancel,
          child: const Text('Cancel'),
        ),
        if (showConfirm)
          ZenFilledButton(
            key: const ValueKey('meal-plate-scan-confirm'),
            onPressed: _busy || _selected.isEmpty ? null : _confirm,
            child: const Text('Use these colors'),
          ),
      ],
    );
  }
}

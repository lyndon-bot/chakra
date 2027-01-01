/// Offline workout sharing: a locally rendered image card plus caption,
/// handed to Android's share sheet (where WhatsApp appears as a target).
///
/// No network, upload, link-preview embed, or account is involved. The image
/// contains only the selected workout summary and canonical muscle groups; it
/// never includes private notes, profile name, raw owner journal, or file data.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../theme/zen_tokens.dart';
import '../avatar/avatar_stage_info.dart';
import '../avatar/muscle_coverage_image.dart';
import 'workout_vocabulary.dart';

/// Result of handing the generated image to the system share sheet.
enum WorkoutShareLaunchResult {
  /// The user picked a share target.
  shared,

  /// The user dismissed the share sheet.
  dismissed,

  /// Android could not report the target choice.
  unavailable,

  /// The share sheet could not be opened.
  failed,
}

/// Injectable share bridge used by tests to avoid the native share sheet.
typedef WorkoutShareLauncher =
    Future<WorkoutShareLaunchResult> Function({
      required Uint8List imageBytes,
      required String fileName,
      required String caption,
    });

/// Local workout summary prepared for the share image and caption.
final class WorkoutShareSummary {
  /// Creates a share summary.
  const WorkoutShareSummary({
    required this.sessionId,
    required this.locale,
    required this.dateLabel,
    required this.kindLabel,
    required this.stageNumber,
    required this.stageName,
    required this.durationMin,
    required this.completedSets,
    required this.exerciseCount,
    required this.exerciseNames,
    required this.targetGroupIds,
    required this.targetGroupNames,
    required this.supportingGroupNames,
    required this.effortLabel,
  });

  /// Local session id (used for deterministic file naming/decor only).
  final int sessionId;

  /// UI language for generated copy.
  final String locale;

  /// Local display date.
  final String dateLabel;

  /// Localized workout kind.
  final String kindLabel;

  /// Approved Fivefold Garden stage number.
  final int stageNumber;

  /// Approved stage name.
  final String stageName;

  /// Optional recorded duration in minutes.
  final int? durationMin;

  /// Number of sets marked completed.
  final int completedSets;

  /// Number of distinct exercises.
  final int exerciseCount;

  /// Distinct exercise display names.
  final List<String> exerciseNames;

  /// Canonical target group ids from the logged exercises.
  final Set<String> targetGroupIds;

  /// Canonical target group display names.
  final List<String> targetGroupNames;

  /// Canonical supporting group display names.
  final List<String> supportingGroupNames;

  /// Optional effort label.
  final String? effortLabel;

  bool get _spanish => locale == 'es';

  /// Caption passed to the share target.
  String get caption {
    final parts = <String>[
      _spanish
          ? 'Entrenamiento completado con Zen Monkey'
          : 'Just finished a workout with Zen Monkey',
      if (durationMin != null)
        _spanish ? '$durationMin min' : '$durationMin min',
      completedSets == 1
          ? (_spanish ? '1 serie' : '1 set')
          : (_spanish ? '$completedSets series' : '$completedSets sets'),
      exerciseCount == 1
          ? (_spanish ? '1 ejercicio' : '1 exercise')
          : (_spanish
                ? '$exerciseCount ejercicios'
                : '$exerciseCount exercises'),
    ];
    if (targetGroupNames.isNotEmpty) {
      parts.add(
        _spanish
            ? 'Grupos: ${targetGroupNames.join(', ')}'
            : 'Muscle groups: ${targetGroupNames.join(', ')}',
      );
    }
    return '${parts.join(' · ')}. ${_spanish ? 'Compartido desde Zen Monkey.' : 'Shared from Zen Monkey.'}';
  }

  /// Stable file name for the generated png.
  String get fileName => 'zen_monkey_workout_$sessionId.png';
}

/// Builds a local summary from a persisted session detail.
///
/// Missing exercise metadata is represented honestly; no group is invented.
Future<WorkoutShareSummary> buildWorkoutShareSummary({
  required WorkoutSessionDetail detail,
  required ExerciseLibraryRepository library,
  required TaxonomyCatalog catalog,
  required WorkoutVocabulary vocabulary,
  required String locale,
  required int stageNumber,
}) async {
  final session = detail.session;
  final names = <String>[];
  final seen = <String>{};
  final targets = <String>{};
  final supporting = <String>{};
  for (final set in detail.sets) {
    if (!seen.add(set.exerciseId)) continue;
    final exercise = await library.readExercise(set.exerciseId, locale: locale);
    names.add(exercise?.summary.name.text ?? set.exerciseId);
    targets.addAll(exercise?.summary.targetMuscleGroupIds ?? const {});
    supporting.addAll(exercise?.summary.supportingMuscleGroupIds ?? const {});
  }
  supporting.removeAll(targets);
  final groupNames = {
    for (final group in catalog.muscleGroups) group.id: group.displayName.text,
  };
  String nameFor(String id) => groupNames[id] ?? id;
  final sortedTargets = targets.toList()
    ..sort((a, b) {
      final byName = nameFor(
        a,
      ).toLowerCase().compareTo(nameFor(b).toLowerCase());
      return byName != 0 ? byName : a.compareTo(b);
    });
  final sortedSupporting = supporting.toList()
    ..sort((a, b) => nameFor(a).compareTo(nameFor(b)));
  final stage = avatarStageInfoFor(stageNumber);
  return WorkoutShareSummary(
    sessionId: session.id,
    locale: locale,
    dateLabel: _shareDateLabel(session.localDate, locale),
    kindLabel: vocabulary.sessionKindLabel(session.kind, locale),
    stageNumber: stage.number,
    stageName: stage.name,
    durationMin: session.durationMin,
    completedSets: detail.sets.where((set) => set.isCompleted).length,
    exerciseCount: seen.length,
    exerciseNames: List.unmodifiable(names),
    targetGroupIds: Set.unmodifiable(sortedTargets.toSet()),
    targetGroupNames: List.unmodifiable(sortedTargets.map(nameFor)),
    supportingGroupNames: List.unmodifiable(sortedSupporting.map(nameFor)),
    effortLabel: session.effortTier == null
        ? null
        : vocabulary.effortLabel(session.effortTier!, locale),
  );
}

String _shareDateLabel(LocalDate date, String locale) {
  const monthsEn = [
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
  const monthsEs = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final months = locale == 'es' ? monthsEs : monthsEn;
  final month = date.month >= 1 && date.month <= 12
      ? months[date.month - 1]
      : '${date.month}';
  return '${date.day} $month ${date.year}';
}

/// A fixed-size, private-data-free share card suitable for RepaintBoundary.
class WorkoutShareCard extends StatelessWidget {
  /// Creates the card.
  const WorkoutShareCard({super.key, required this.summary});

  /// Summary to render.
  final WorkoutShareSummary summary;

  /// Logical card size used by the preview and image capture.
  static const double cardWidth = 360;
  static const double cardHeight = 640;

  @override
  Widget build(BuildContext context) {
    final stage = avatarStageInfoFor(summary.stageNumber);
    final coverage = <String, double>{
      for (final id in summary.targetGroupIds) id: 1.0,
    };
    final groupLine = summary.targetGroupNames.isEmpty
        ? null
        : summary.targetGroupNames.take(5).join(' · ');
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: cardWidth,
        height: cardHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: ColoredBox(
            color: const Color(0xFF1E2B28),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ShareBackdropPainter(seed: summary.sessionId),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.spa_outlined,
                            size: 20,
                            color: Color(0xFFE8D5A4),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'ZEN MONKEY',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: const Color(0xFFF5EBDD),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                          ),
                          const Spacer(),
                          Text(
                            summary.dateLabel,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: const Color(0xFFD6C8AD)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Container(
                          width: 166,
                          height: 202,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: const Color(
                                0xFFE8D5A4,
                              ).withValues(alpha: 0.55),
                            ),
                            color: const Color(0xFF2A3A34),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SvgPicture.asset(
                            stage.asset,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        summary._spanish
                            ? '¡Entrenamiento completado!'
                            : 'Workout complete!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: const Color(0xFFFFF7EA),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          summary.kindLabel,
                          if (summary.effortLabel != null) summary.effortLabel!,
                          summary.stageName,
                        ].join(' · '),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFD6C8AD),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _ShareStat(
                              label: summary._spanish ? 'Minutos' : 'Minutes',
                              value: summary.durationMin?.toString() ?? '—',
                              color: const Color(0xFFE8D5A4),
                            ),
                          ),
                          Expanded(
                            child: _ShareStat(
                              label: summary._spanish ? 'Series' : 'Sets',
                              value: '${summary.completedSets}',
                              color: const Color(0xFFB9D8B4),
                            ),
                          ),
                          Expanded(
                            child: _ShareStat(
                              label: summary._spanish
                                  ? 'Ejercicios'
                                  : 'Exercises',
                              value: '${summary.exerciseCount}',
                              color: const Color(0xFFF1C38B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        summary._spanish
                            ? 'Grupos musculares'
                            : 'Muscle groups trained',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: const Color(0xFFF5EBDD),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        height: 98,
                        child: Center(
                          child: MuscleCoverageBodyMap(
                            coverage: coverage,
                            maxHeight: 74,
                            animate: false,
                          ),
                        ),
                      ),
                      if (groupLine != null)
                        Text(
                          groupLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: const Color(0xFFD6C8AD)),
                        ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              summary._spanish
                                  ? 'Compartido desde Zen Monkey'
                                  : 'Shared from Zen Monkey',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: const Color(0xFFD6C8AD)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            summary._spanish
                                ? 'Local · sin cuenta'
                                : 'Local · no account',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: const Color(0xFFAFC2B7)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareStat extends StatelessWidget {
  const _ShareStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: textTheme.headlineMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: const Color(0xFFD6C8AD)),
        ),
      ],
    );
  }
}

class _ShareBackdropPainter extends CustomPainter {
  const _ShareBackdropPainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1E2B28), Color(0xFF35463F)],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final random = math.Random(seed);
    final glow = Paint()
      ..shader =
          const RadialGradient(
            colors: [Color(0x99C8B27A), Color(0x00C8B27A)],
          ).createShader(
            Rect.fromCircle(center: const Offset(300, 210), radius: 240),
          );
    canvas.drawCircle(const Offset(300, 210), 240, glow);

    const colors = [
      Color(0xAAE8D5A4),
      Color(0x66B9D8B4),
      Color(0x66F1C38B),
      Color(0x55FFF7EA),
    ];
    for (var i = 0; i < 26; i++) {
      final point = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final radius = 1.5 + random.nextDouble() * 4.2;
      canvas.drawCircle(
        point,
        radius,
        Paint()..color = colors[i % colors.length],
      );
    }
    final leaf = Paint()
      ..color = const Color(0x33E8D5A4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(36, 580), width: 90, height: 160),
      -0.8,
      1.6,
      false,
      leaf,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(334, 430), width: 80, height: 150),
      2.0,
      1.4,
      false,
      leaf,
    );
  }

  @override
  bool shouldRepaint(covariant _ShareBackdropPainter oldDelegate) =>
      oldDelegate.seed != seed;
}

/// Modal share preview and native share-sheet hand-off.
class WorkoutShareSheet extends StatefulWidget {
  /// Creates the share preview sheet.
  const WorkoutShareSheet({super.key, required this.summary, this.launcher});

  /// Summary to render and share.
  final WorkoutShareSummary summary;

  /// Optional test/injection bridge; defaults to share_plus.
  final WorkoutShareLauncher? launcher;

  @override
  State<WorkoutShareSheet> createState() => _WorkoutShareSheetState();
}

class _WorkoutShareSheetState extends State<WorkoutShareSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _sharing = false;
  String? _status;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _status = null;
    });
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) {
        throw StateError('Share card is not ready.');
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw StateError('Could not encode the share image.');
      final bytes = data.buffer.asUint8List();
      final launcher = widget.launcher ?? _launchSystemShare;
      final result = await launcher(
        imageBytes: bytes,
        fileName: widget.summary.fileName,
        caption: widget.summary.caption,
      );
      if (!mounted) return;
      if (result == WorkoutShareLaunchResult.shared ||
          result == WorkoutShareLaunchResult.unavailable) {
        Navigator.of(context).pop();
      } else if (result == WorkoutShareLaunchResult.failed) {
        setState(
          () => _status = _copy(
            'Could not open the share sheet.',
            'No se pudo abrir el menú de compartir.',
          ),
        );
      } else {
        setState(
          () => _status = _copy('Share cancelled.', 'Se canceló el compartir.'),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _status = _copy(
          'Could not create the share image. Please try again.',
          'No se pudo crear la imagen para compartir. Inténtalo de nuevo.',
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  String _copy(String en, String es) => widget.summary._spanish ? es : en;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const Key('workout-share-sheet'),
      decoration: BoxDecoration(
        color: ZenColors.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _copy('Share this workout', 'Comparte este entrenamiento'),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ZenColors.brandDeep,
                  ),
                ),
              ),
              IconButton(
                key: const Key('workout-share-close'),
                tooltip: _copy('Close', 'Cerrar'),
                onPressed: _sharing ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Text(
            _copy(
              'The fun image and caption are created on this device. '
                  'Choose WhatsApp in the share sheet to post it inline.',
              'La imagen divertida y la leyenda se crean en este dispositivo. '
                  'Elige WhatsApp en el menú para publicarla.',
            ),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: WorkoutShareCard(
                      key: const Key('workout-share-card'),
                      summary: widget.summary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 6),
            Text(
              _status!,
              key: const Key('workout-share-status'),
              style: textTheme.bodySmall?.copyWith(color: ZenColors.error),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('workout-share-button'),
            onPressed: _sharing ? null : _share,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: _sharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_outlined),
            label: Text(
              _sharing
                  ? _copy('Preparing image…', 'Preparando imagen…')
                  : _copy(
                      'Share image to WhatsApp',
                      'Compartir imagen por WhatsApp',
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _copy(
              'No link preview, upload, or account is created.',
              'No se crea vista previa de enlace, subida ni cuenta.',
            ),
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(color: ZenColors.muted),
          ),
        ],
      ),
    );
  }
}

Future<WorkoutShareLaunchResult> _launchSystemShare({
  required Uint8List imageBytes,
  required String fileName,
  required String caption,
}) async {
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(imageBytes, mimeType: 'image/png', name: fileName),
      ],
      fileNameOverrides: [fileName],
      text: caption,
      title: 'Zen Monkey workout',
    ),
  );
  return switch (result.status) {
    ShareResultStatus.success => WorkoutShareLaunchResult.shared,
    ShareResultStatus.dismissed => WorkoutShareLaunchResult.dismissed,
    ShareResultStatus.unavailable => WorkoutShareLaunchResult.unavailable,
  };
}

/// Opens the share preview sheet with the current summary.
Future<void> showWorkoutShareSheet(
  BuildContext context, {
  required WorkoutShareSummary summary,
  WorkoutShareLauncher? launcher,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: WorkoutShareSheet(summary: summary, launcher: launcher),
    ),
  );
}

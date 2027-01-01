/// Standalone host for the embeddable F-023 muscle progress view.
///
/// This wrapper exists for isolated previews/tests only. The production
/// ProgressPage embeds the same view in its fourth tab; this wrapper is not
/// separately wired into AppShell.
library;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import 'muscle_progress_view.dart';

/// Standalone page hosting [MuscleProgressView].
class MuscleProgressPage extends StatelessWidget {
  /// Creates the standalone page.
  const MuscleProgressPage({
    super.key,
    required this.engine,
    this.initialRange = MuscleProgressRange.threeMonths,
    this.exerciseNameFor,
  });

  /// Analytics engine exposing `queryMuscleProgress`.
  final AnalyticsEngine engine;

  /// Initial visible month range.
  final MuscleProgressRange initialRange;

  /// Optional approved exercise-name resolver.
  final String Function(String exerciseId)? exerciseNameFor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: SafeArea(
        child: MuscleProgressView(
          engine: engine,
          initialRange: initialRange,
          exerciseNameFor: exerciseNameFor,
        ),
      ),
    );
  }
}

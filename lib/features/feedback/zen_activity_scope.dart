/// Root dependency scope for F-020/F-021 activity feedback.
///
/// The production app provides one [FeedbackService] and the shared
/// [ZenEconomyService] above `MaterialApp`, so common save paths can confirm a
/// logged action and run the approved reward processor without threading
/// services through every widget constructor. Tests may wrap a page in this
/// scope with an in-memory feedback service and a test economy service.
library;

import 'package:flutter/widgets.dart';

import '../../domain/economy/zen_economy_service.dart';
import 'feedback_service.dart';

/// Inherited access to the shared feedback and economy services.
class ZenActivityScope extends InheritedWidget {
  /// Creates the activity scope.
  const ZenActivityScope({
    super.key,
    required this.feedback,
    this.economy,
    required super.child,
  });

  /// Shared haptic/sound/logged-cue service.
  final FeedbackService feedback;

  /// Optional economy service for explicit action reward processing.
  final ZenEconomyService? economy;

  /// Reads the scope without registering a rebuild dependency.
  static ZenActivityScope? maybeRead(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ZenActivityScope>();
  }

  @override
  bool updateShouldNotify(covariant ZenActivityScope oldWidget) {
    return oldWidget.feedback != feedback || oldWidget.economy != economy;
  }
}

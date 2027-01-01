/// Root dependency scope for F-020/F-021 activity feedback and F-022 reminders.
///
/// The production app provides one [FeedbackService], the shared
/// [ZenEconomyService], and the optional daily-wisdom reminder service above
/// `MaterialApp`, so common save paths/settings can use them without threading
/// services through every widget constructor. Tests may wrap a page in this
/// scope with an in-memory feedback service and a test economy service; when
/// no reminder service is supplied the settings reminder section stays hidden.
library;

import 'package:flutter/widgets.dart';

import '../../domain/economy/zen_economy_service.dart';
import '../notifications/daily_wisdom_notification_service.dart';
import 'feedback_service.dart';

/// Inherited access to the shared feedback, economy, and reminder services.
class ZenActivityScope extends InheritedWidget {
  /// Creates the activity scope.
  const ZenActivityScope({
    super.key,
    required this.feedback,
    this.economy,
    this.notifications,
    required super.child,
  });

  /// Shared haptic/sound/logged-cue service.
  final FeedbackService feedback;

  /// Optional economy service for explicit action reward processing.
  final ZenEconomyService? economy;

  /// Optional F-022 opt-in local daily-wisdom notification service.
  ///
  /// Production supplies it above the app shell. When null (tests/embedding)
  /// the settings page hides the reminder section.
  final DailyWisdomNotificationService? notifications;

  /// Reads the scope without registering a rebuild dependency.
  static ZenActivityScope? maybeRead(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ZenActivityScope>();
  }

  @override
  bool updateShouldNotify(covariant ZenActivityScope oldWidget) {
    return oldWidget.feedback != feedback ||
        oldWidget.economy != economy ||
        oldWidget.notifications != notifications;
  }
}

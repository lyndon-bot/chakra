/// Local encouragement messages grounded in the user's own recent logs.
///
/// These messages are supportive reflections, not medical advice, diagnoses,
/// or guarantees. No network, notification, or hidden tracking is involved.
library;

/// Small icon key resolved by the presentation layer.
enum EncouragementIcon {
  breath,
  strength,
  movement,
  consistency,
  balance,
  spark,
}

/// Recent aggregates used to tailor encouragement.
///
/// Null means the corresponding metric was unavailable or not reportable.
final class EncouragementContext {
  /// Creates a context snapshot.
  const EncouragementContext({
    this.strengthSessions,
    this.cardioMinutes,
    this.workoutStreakDays,
    this.muscleGroups,
  });

  /// Strength sessions in the last 7 days.
  final int? strengthSessions;

  /// Cardio minutes in the last 7 days.
  final int? cardioMinutes;

  /// Current workout streak in days.
  final int? workoutStreakDays;

  /// Distinct muscle groups covered in the last 7 days.
  final int? muscleGroups;

  /// An empty context used before the first local metrics load completes.
  static const empty = EncouragementContext();
}

/// One encouragement card message.
final class EncouragementMessage {
  /// Creates a message.
  const EncouragementMessage({
    required this.title,
    required this.body,
    required this.icon,
  });

  /// Short heading.
  final String title;

  /// Supportive body copy.
  final String body;

  /// Icon key for the presentation layer.
  final EncouragementIcon icon;
}

/// Deterministic, local message selection.
final class EncouragementService {
  const EncouragementService._();

  /// Builds an ordered list of messages for [context].
  ///
  /// Data-aware reflections come first and generic breathing/kindness messages
  /// remain available for when there is little or no data.
  static List<EncouragementMessage> messagesFor(EncouragementContext context) {
    final messages = <EncouragementMessage>[];
    final strength = context.strengthSessions;
    if (strength != null && strength > 0) {
      messages.add(
        strength >= 3
            ? EncouragementMessage(
                title: 'Steady strength',
                body:
                    '$strength strength sessions in the last 7 days. '
                    'Consistency is taking root.',
                icon: EncouragementIcon.strength,
              )
            : EncouragementMessage(
                title: 'You showed up',
                body:
                    '$strength strength session${strength == 1 ? '' : 's'} in '
                    'the last 7 days. That is a beginning.',
                icon: EncouragementIcon.strength,
              ),
      );
    }
    final cardio = context.cardioMinutes;
    if (cardio != null && cardio > 0) {
      messages.add(
        EncouragementMessage(
          title: 'Room to breathe',
          body:
              '$cardio cardio minutes in the last 7 days. Your future self '
              'gets a little more room.',
          icon: EncouragementIcon.movement,
        ),
      );
    }
    final streak = context.workoutStreakDays;
    if (streak != null && streak >= 3) {
      messages.add(
        EncouragementMessage(
          title: 'A living streak',
          body: '$streak days in a row. Keep the next step small.',
          icon: EncouragementIcon.consistency,
        ),
      );
    }
    final groups = context.muscleGroups;
    if (groups != null && groups >= 5) {
      messages.add(
        EncouragementMessage(
          title: 'Exploring strength',
          body:
              'You have touched $groups muscle groups recently. Breadth is '
              'building too.',
          icon: EncouragementIcon.balance,
        ),
      );
    }
    messages.addAll(const [
      EncouragementMessage(
        title: 'A quiet check-in',
        body: 'Nothing to prove today. One honest log is enough.',
        icon: EncouragementIcon.breath,
      ),
      EncouragementMessage(
        title: 'Begin anywhere',
        body:
            'There is no perfect first entry. Log what you did, or simply '
            'take one slow breath.',
        icon: EncouragementIcon.breath,
      ),
      EncouragementMessage(
        title: 'Small is steady',
        body: 'Small choices repeated are how a practice grows.',
        icon: EncouragementIcon.spark,
      ),
      EncouragementMessage(
        title: 'Rest counts',
        body:
            'Recovery is part of the work. A calmer day is still a step '
            'forward.',
        icon: EncouragementIcon.balance,
      ),
    ]);
    return List.unmodifiable(messages);
  }
}

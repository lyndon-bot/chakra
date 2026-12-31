import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/encouragement/encouragement.dart';

void main() {
  test('shows data-aware messages and generic fallbacks', () {
    final messages = EncouragementService.messagesFor(
      const EncouragementContext(
        strengthSessions: 4,
        cardioMinutes: 30,
        workoutStreakDays: 6,
        muscleGroups: 9,
      ),
    );
    final titles = messages.map((message) => message.title).toList();
    expect(titles, contains('Steady strength'));
    expect(titles, contains('Room to breathe'));
    expect(titles, contains('A living streak'));
    expect(titles, contains('Exploring strength'));
    expect(titles, contains('A quiet check-in'));
    expect(messages.length, greaterThanOrEqualTo(7));
    for (final message in messages) {
      expect(message.body, isNotEmpty);
      expect(message.body.toLowerCase(), isNot(contains('medical')));
    }
  });

  test('empty context still provides gentle encouragement', () {
    final messages = EncouragementService.messagesFor(
      EncouragementContext.empty,
    );
    expect(messages, hasLength(4));
    expect(
      messages.map((message) => message.title),
      contains('A quiet check-in'),
    );
  });

  test('single session is phrased in the singular', () {
    final messages = EncouragementService.messagesFor(
      const EncouragementContext(strengthSessions: 1),
    );
    expect(
      messages.firstWhere((message) => message.title == 'You showed up').body,
      contains('1 strength session in'),
    );
  });
}

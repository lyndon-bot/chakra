import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/avatar/avatar_types.dart';
import 'package:zen_monkey/domain/avatar/monkey_appearance.dart';

UserProfile _profile({DateTime? created}) => UserProfile(
  id: 7,
  name: 'Tester',
  weightUnit: WeightUnit.kg,
  heightCm: null,
  sleepTargetMin: null,
  sleepTargetMax: null,
  waterTargetCups: null,
  cupMl: 240,
  timeZone: 'local',
  usageEventsOptIn: false,
  createdAtUtc: created ?? DateTime.utc(2026, 12, 31, 9, 30),
  updatedAtUtc: DateTime.utc(2026, 12, 31, 9, 30),
);

void main() {
  group('monkey appearance seed', () {
    test('is stable for the same profile and varies by creation moment', () {
      final first = monkeyAppearanceSeedForProfile(_profile());
      final again = monkeyAppearanceSeedForProfile(_profile());
      final later = monkeyAppearanceSeedForProfile(
        _profile(created: DateTime.utc(2026, 12, 31, 9, 31)),
      );
      expect(first, again);
      expect(first, isNot(later));
      expect(first, greaterThanOrEqualTo(0));
    });
  });

  group('monkey appearance derivation', () {
    const empty = MonkeyActivitySnapshot.empty;

    test('is deterministic for the same seed, levels, and activity', () {
      const levels = AvatarVisualLevels(
        muscleDefinition: 3,
        postureLightness: 2,
        coatLuster: 4,
        mentalVitality: 3,
        zenAura: 2,
      );
      const activity = MonkeyActivitySnapshot(
        workoutStreak: 4,
        completedPracticeCount: 11,
        strengthSessions: 3,
        cardioSessions: 1,
      );
      final a = MonkeyAppearance.derive(
        seed: 1234567,
        levels: levels,
        stageNumber: 3,
        activity: activity,
      );
      final b = MonkeyAppearance.derive(
        seed: 1234567,
        levels: levels,
        stageNumber: 3,
        activity: activity,
      );
      expect(a.form, b.form);
      expect(a.heightScale, b.heightScale);
      expect(a.widthScale, b.widthScale);
      expect(a.hueRotationDegrees, b.hueRotationDegrees);
      expect(
        a.clothing.map((item) => item.id),
        b.clothing.map((item) => item.id),
      );
      expect(a.outfitLabel, b.outfitLabel);
    });

    test('seed changes the initial visual identity', () {
      final appearances = [
        for (var seed = 1; seed <= 30; seed++)
          MonkeyAppearance.derive(
            seed: seed,
            levels: const AvatarVisualLevels(),
            stageNumber: 1,
          ),
      ];
      expect(
        appearances.map((item) => item.form).toSet().length,
        greaterThan(1),
      );
      expect(
        appearances
            .map((item) => item.hueRotationDegrees.round())
            .toSet()
            .length,
        greaterThan(1),
      );
      expect(
        appearances.map((item) => item.outfitLabel).toSet().length,
        greaterThan(1),
      );
      for (final appearance in appearances) {
        expect(appearance.clothing, isNotEmpty);
        expect(appearance.heightScale, inInclusiveRange(0.86, 1.04));
        expect(appearance.widthScale, inInclusiveRange(0.9, 1.08));
        expect(appearance.paletteHue, inInclusiveRange(0, 360));
        expect(appearance.hueRotationDegrees, inInclusiveRange(-125, 125));
      }
    });

    test('stage progression grows the figure and adds unlocked clothing', () {
      const seed = 424242;
      final early = MonkeyAppearance.derive(
        seed: seed,
        levels: const AvatarVisualLevels(),
        stageNumber: 1,
        activity: empty,
      );
      final late = MonkeyAppearance.derive(
        seed: seed,
        levels: const AvatarVisualLevels(),
        stageNumber: 5,
        activity: empty,
      );
      expect(early.clothing, hasLength(1));
      expect(late.clothing.length, greaterThan(early.clothing.length));
      expect(late.heightScale, greaterThan(early.heightScale));
      expect(late.hueRotationDegrees, isNot(early.hueRotationDegrees));
      expect(
        late.unlockedClothing,
        containsAll([
          MonkeyClothingKind.headband,
          MonkeyClothingKind.glasses,
          MonkeyClothingKind.blossomCrown,
          MonkeyClothingKind.sash,
          MonkeyClothingKind.wristbands,
        ]),
      );
      expect(early.unlockedClothing, {
        MonkeyClothingKind.scarf,
        MonkeyClothingKind.beads,
      });
    });

    test(
      'strength, cardio, mobility, and streak unlock data-driven outfits',
      () {
        const seed = 99;
        const levels = AvatarVisualLevels();
        final strength = MonkeyAppearance.derive(
          seed: seed,
          levels: levels,
          stageNumber: 1,
          activity: const MonkeyActivitySnapshot(strengthSessions: 2),
        );
        expect(strength.unlockedClothing, contains(MonkeyClothingKind.sash));
        expect(
          strength.unlockedClothing,
          contains(MonkeyClothingKind.wristbands),
        );
        expect(
          strength.clothing.map((item) => item.kind),
          contains(MonkeyClothingKind.sash),
        );

        final cardio = MonkeyAppearance.derive(
          seed: seed,
          levels: levels,
          stageNumber: 1,
          activity: const MonkeyActivitySnapshot(cardioSessions: 1),
        );
        expect(cardio.unlockedClothing, contains(MonkeyClothingKind.headband));

        final mobility = MonkeyAppearance.derive(
          seed: seed,
          levels: levels,
          stageNumber: 1,
          activity: const MonkeyActivitySnapshot(mobilitySessions: 2),
        );
        expect(mobility.unlockedClothing, contains(MonkeyClothingKind.glasses));

        final streak = MonkeyAppearance.derive(
          seed: seed,
          levels: levels,
          stageNumber: 1,
          activity: const MonkeyActivitySnapshot(workoutStreak: 7),
        );
        expect(
          streak.unlockedClothing,
          contains(MonkeyClothingKind.blossomCrown),
        );
        expect(streak.streak, 7);
      },
    );

    test('practice times also nudge colour, height, and basic unlocks', () {
      const seed = 314159;
      final low = MonkeyAppearance.derive(
        seed: seed,
        levels: const AvatarVisualLevels(),
        stageNumber: 1,
      );
      final practiced = MonkeyAppearance.derive(
        seed: seed,
        levels: const AvatarVisualLevels(),
        stageNumber: 1,
        activity: const MonkeyActivitySnapshot(completedPracticeCount: 15),
      );
      expect(practiced.hueRotationDegrees, greaterThan(low.hueRotationDegrees));
      expect(practiced.heightScale, greaterThan(low.heightScale));
      expect(practiced.widthScale, greaterThan(low.widthScale));
      expect(
        practiced.unlockedClothing,
        containsAll([
          MonkeyClothingKind.headband,
          MonkeyClothingKind.glasses,
          MonkeyClothingKind.sash,
        ]),
      );
    });

    test('activity mix can push the body form away from its seeded start', () {
      var changed = false;
      for (var seed = 1; seed <= 200 && !changed; seed++) {
        final base = MonkeyAppearance.derive(
          seed: seed,
          levels: const AvatarVisualLevels(),
          stageNumber: 1,
        );
        if (base.form == MonkeyBodyForm.sturdy) continue;
        final strong = MonkeyAppearance.derive(
          seed: seed,
          levels: const AvatarVisualLevels(),
          stageNumber: 1,
          activity: const MonkeyActivitySnapshot(strengthSessions: 8),
        );
        if (strong.form == MonkeyBodyForm.sturdy) changed = true;
      }
      expect(changed, isTrue);
    });

    test('clamps stage and level inputs without throwing', () {
      final appearance = MonkeyAppearance.derive(
        seed: -5,
        levels: const AvatarVisualLevels(muscleDefinition: 99, zenAura: -2),
        stageNumber: 99,
      );
      expect(appearance.stageNumber, 5);
      expect(appearance.progressLevel, inInclusiveRange(1, 5));
      expect(appearance.heightScale, inInclusiveRange(0.86, 1.04));
    });
  });
}

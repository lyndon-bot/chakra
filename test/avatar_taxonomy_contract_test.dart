import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/metric_registry.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';
import 'package:zen_monkey/features/avatar/avatar_stage_info.dart';
import 'package:zen_monkey/features/avatar/avatar_taxonomy_labels.dart';

void main() {
  test(
    'avatar domain canonical IDs match MUSCLE_TAXONOMY/analytics registry',
    () {
      expect(AvatarMuscleGroups.canonicalIds.length, 24);
      expect(
        AvatarMuscleGroups.canonicalIds,
        AnalyticsMetricRegistry.canonicalMuscleGroupIds,
      );
    },
  );

  test('UI labels cover every canonical group with a valid body-area ID', () {
    expect(avatarMuscleGroupInfos.length, 24);
    expect(
      avatarMuscleGroupInfos.map((group) => group.id).toList(),
      AvatarMuscleGroups.canonicalIds,
    );
    final areaIds = avatarBodyAreaInfos.map((area) => area.id).toSet();
    for (final group in avatarMuscleGroupInfos) {
      expect(areaIds.contains(group.bodyAreaId), isTrue);
      expect(group.bodyAreaLabel.trim(), isNotEmpty);
      expect(group.label.trim(), isNotEmpty);
    }
    expect(areaIds, {'upper_body', 'lower_body', 'core'});
  });

  test('stage metadata uses the approved five local assets', () {
    expect(avatarStageInfos.length, 5);
    for (var i = 0; i < avatarStageInfos.length; i++) {
      final stage = avatarStageInfos[i];
      expect(stage.number, i + 1);
      expect(stage.asset, 'assets/avatars/stage_${i + 1}.svg');
      expect(stage.name.trim(), isNotEmpty);
    }
    expect(avatarStageInfoFor(null).number, 1);
    expect(avatarStageInfoFor(0).number, 1);
    expect(avatarStageInfoFor(6).number, 1);
    expect(avatarStageInfoFor(3).name, 'Rooted Balance');
  });
}

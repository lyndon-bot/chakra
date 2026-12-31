import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/body_region_visual_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'proposed 63-region map covers canonical taxonomy without invented IDs',
    () async {
      final data = await AssetExerciseDataSource().load();
      final frontSvg = await rootBundle.loadString(
        'assets/taxonomy/body_front.svg',
      );
      final backSvg = await rootBundle.loadString(
        'assets/taxonomy/body_back.svg',
      );
      final frontIds = RegExp(
        r'id="([^"]+)"',
      ).allMatches(frontSvg).map((match) => match.group(1)!).toSet();
      final backIds = RegExp(
        r'id="([^"]+)"',
      ).allMatches(backSvg).map((match) => match.group(1)!).toSet();

      final map = await BodyRegionVisualMap.load();
      expect(map.status, 'proposed_mapping');
      expect(map.reviewState, 'design_review_pending');
      expect(map.regions, hasLength(63));
      expect(map.mappedCount, 28);
      expect(map.unresolvedCount, 35);
      expect(map.regions.map((region) => region.regionId).toSet(), {
        for (final region in data.taxonomy.regions) region.id,
      });

      for (final region in data.taxonomy.regions) {
        final entry = map.regionFor(region.id);
        expect(
          entry,
          isNotNull,
          reason: 'missing canonical region ${region.id}',
        );
        expect(entry!.groupId, region.primaryGroupId);
        if (entry.isMapped) {
          expect(entry.note, isNotEmpty);
          for (final id in entry.frontVisualIds) {
            expect(
              frontIds,
              contains(id),
              reason: 'front id $id for ${region.id}',
            );
          }
          for (final id in entry.backVisualIds) {
            expect(
              backIds,
              contains(id),
              reason: 'back id $id for ${region.id}',
            );
          }
          if (entry.frontVisualIds.isNotEmpty) {
            expect(
              entry.frontVisualIds.any((id) => id.endsWith('_l')),
              isTrue,
              reason: 'front mapping lacks left side for ${region.id}',
            );
            expect(
              entry.frontVisualIds.any((id) => id.endsWith('_r')),
              isTrue,
              reason: 'front mapping lacks right side for ${region.id}',
            );
          }
          if (entry.backVisualIds.isNotEmpty) {
            expect(
              entry.backVisualIds.any((id) => id.endsWith('_l')),
              isTrue,
              reason: 'back mapping lacks left side for ${region.id}',
            );
            expect(
              entry.backVisualIds.any((id) => id.endsWith('_r')),
              isTrue,
              reason: 'back mapping lacks right side for ${region.id}',
            );
          }
        } else {
          expect(entry.frontVisualIds, isEmpty);
          expect(entry.backVisualIds, isEmpty);
          expect(entry.note, isNotEmpty);
        }
      }

      // Problematic canonical splits stay explicitly unresolved rather than
      // borrowing a non-exact atlas ID.
      expect(map.regionFor('upper-abs')!.isMapped, isFalse);
      expect(map.regionFor('lower-abs')!.isMapped, isFalse);
      expect(map.regionFor('upper-chest')!.isMapped, isFalse);
      expect(map.regionFor('calf-medial-head')!.isMapped, isFalse);
      expect(map.regionFor('transversus-abdominis')!.isMapped, isFalse);

      // Explicit, unambiguous mappings keep the existing stable visual IDs.
      expect(map.regionFor('front-deltoid')!.frontVisualIds, {
        'anterior_deltoid_l',
        'anterior_deltoid_r',
      });
      expect(map.regionFor('gracilis')!.frontVisualIds, {
        'gracilis_l',
        'gracilis_r',
      });
      expect(map.regionFor('gracilis')!.backVisualIds, isEmpty);
      expect(map.regionFor('iliotibial-band')!.allVisualIds, {
        'iliotibial_tract_l',
        'iliotibial_tract_r',
      });
    },
  );
}

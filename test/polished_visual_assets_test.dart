import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('body atlas masters remain archived and are not packaged', () {
    for (final name in ['body_front.png', 'body_back.png']) {
      expect(
        File('art/renders/atlas/$name').existsSync(),
        isTrue,
        reason: name,
      );
    }
    final masks = Directory('art/renders/atlas/masks')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.png'))
        .toList();
    expect(masks, hasLength(21));
    expect(Directory('assets/taxonomy/3d').existsSync(), isFalse);
  });

  test('all 411 exercise renders match the polished mannequin masters', () {
    final artDir = Directory('art/renders/exercises');
    final assetDir = Directory('assets/exercises/repdb_3d');
    final artWebps = artDir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.webp'))
        .toList();
    final assetWebps = assetDir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.webp'))
        .toList();
    expect(artWebps, hasLength(411));
    expect(assetWebps, hasLength(411));
    final artNames = artWebps.map((file) => file.uri.pathSegments.last).toSet();
    final assetNames = assetWebps
        .map((file) => file.uri.pathSegments.last)
        .toSet();
    expect(assetNames, artNames);
    for (final name in assetNames) {
      expect(
        File('${assetDir.path}/$name').readAsBytesSync(),
        File('${artDir.path}/$name').readAsBytesSync(),
        reason: '$name should match the polished exercise render',
      );
    }
    expect(File('${assetDir.path}/family_map.json').existsSync(), isFalse);
  });
}

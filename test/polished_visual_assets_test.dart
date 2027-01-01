import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('polished body atlas and muscle masks are synchronized', () {
    for (final name in ['body_front.png', 'body_back.png']) {
      expect(
        File('assets/taxonomy/3d/$name').readAsBytesSync(),
        File('art/renders/atlas/$name').readAsBytesSync(),
        reason: '$name should match the polished atlas master',
      );
    }
    final masks = Directory('art/renders/atlas/masks')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.png'))
        .toList();
    expect(masks, hasLength(21));
    for (final mask in masks) {
      final name = mask.uri.pathSegments.last;
      final asset = File('assets/taxonomy/3d/layer_$name');
      expect(asset.existsSync(), isTrue, reason: asset.path);
      expect(
        asset.readAsBytesSync(),
        mask.readAsBytesSync(),
        reason: '$name should match the polished atlas mask',
      );
    }
    final appFiles = Directory(
      'assets/taxonomy/3d',
    ).listSync().whereType<File>().map((file) => file.path).toList();
    expect(appFiles, hasLength(23));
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

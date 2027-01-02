import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/animations/zen_animation_package.dart';

const List<ZenAnimationPackage> _packages = [
  zenLoadingAnimation,
  zenLoadingAnimationV2,
  zenGestureTapAnimation,
  zenGestureSwipeAnimation,
  zenDataAddBurstAnimation,
  zenChakraIgniteAnimation,
  zenChakraIdleGlowAnimation,
  zenLaunchAnimation,
  zenAmbientFarAnimation,
  zenAmbientMidAnimation,
  zenAmbientNearAnimation,
  zenCardShimmerAnimation,
  zenTabWipeAnimation,
];

({int width, int height}) _pngSize(String path) {
  final bytes = File(path).readAsBytesSync();
  expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10], reason: path);
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  return (
    width: data.getUint32(16, Endian.big),
    height: data.getUint32(20, Endian.big),
  );
}

void main() {
  test(
    'all thirteen packaged animation variants match their manifests and frames',
    () {
      expect(_packages, hasLength(13));
      final names = <String>{};
      var totalFrames = 0;
      for (final package in _packages) {
        final manifestFile = File('${package.assetDirectory}/manifest.json');
        expect(manifestFile.existsSync(), isTrue, reason: manifestFile.path);
        final manifest =
            jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
        expect(package.name, manifest['name']);
        expect(package.frameCount, manifest['frames']);
        expect(package.framesPerSecond, manifest['suggested_fps']);
        expect(package.loop, manifest['loop']);
        names.add(package.name);
        totalFrames += package.frameCount;
        final size = manifest['size'] as List;
        expect(
          package.aspectRatio,
          closeTo((size[0] as num) / (size[1] as num), 0.000001),
          reason: '${package.name} aspect ratio',
        );
        for (var i = 0; i < package.frameCount; i++) {
          final frame = File(package.frameAsset(i));
          expect(frame.existsSync(), isTrue, reason: frame.path);
          expect(_pngSize(frame.path), (width: size[0], height: size[1]));
        }
        // No missing frame between the manifest count and the packaged sequence.
        final frames = Directory(package.assetDirectory)
            .listSync()
            .whereType<File>()
            .where((file) => RegExp(r'/f\d{4}\.png$').hasMatch(file.path))
            .toList();
        expect(frames, hasLength(package.frameCount), reason: package.name);
      }
      expect(names, hasLength(13));
      expect(totalFrames, 442);
    },
  );

  test(
    'package metadata identifies one-shot, loop, and reduced-motion modes',
    () {
      expect(zenLoadingAnimation.loop, isTrue);
      expect(zenLoadingAnimation.reducedMotionFrame, 0);
      expect(zenLoadingAnimationV2.loop, isTrue);
      expect(zenLoadingAnimationV2.reducedMotionFrame, 0);
      expect(zenGestureTapAnimation.loop, isTrue);
      expect(zenGestureSwipeAnimation.loop, isTrue);
      expect(zenDataAddBurstAnimation.loop, isFalse);
      expect(zenDataAddBurstAnimation.reducedMotionFrame, isNull);
      expect(zenDataAddBurstAnimation.posterFrame, 4);
      expect(zenChakraIgniteAnimation.loop, isFalse);
      expect(zenChakraIgniteAnimation.reducedMotionFrame, 19);
      expect(zenChakraIdleGlowAnimation.loop, isTrue);
      expect(zenChakraIdleGlowAnimation.reducedMotionFrame, 0);
    },
  );

  test('active loading loop follows the loading v2 A/B switch', () {
    expect(
      zenActiveLoadingAnimation,
      kUseLoadingLoopV2 ? zenLoadingAnimationV2 : zenLoadingAnimation,
    );
    expect(zenLoadingAnimationV2.name, 'loading_loop_v2');
  });

  test('loading v2 proposal frames and manifests match the render masters', () {
    const package = zenLoadingAnimationV2;
    const artDirectory = 'art/renders/anim/loading_v2';
    expect(
      File('${package.assetDirectory}/manifest.json').readAsBytesSync(),
      File('$artDirectory/manifest.json').readAsBytesSync(),
    );
    for (var i = 0; i < package.frameCount; i++) {
      final asset = File(package.frameAsset(i));
      final master = File('$artDirectory/f${i.toString().padLeft(4, '0')}.png');
      expect(asset.existsSync(), isTrue, reason: asset.path);
      expect(master.existsSync(), isTrue, reason: master.path);
      expect(
        asset.readAsBytesSync(),
        master.readAsBytesSync(),
        reason: 'loading_loop_v2 frame $i parity',
      );
    }
  });

  test('T6 packaged frames and manifests match the render masters', () {
    const t6Packages = [
      zenLaunchAnimation,
      zenAmbientFarAnimation,
      zenAmbientMidAnimation,
      zenAmbientNearAnimation,
      zenCardShimmerAnimation,
      zenTabWipeAnimation,
    ];
    for (final package in t6Packages) {
      final artDirectory = package.assetDirectory.replaceFirst(
        'assets/',
        'art/renders/',
      );
      expect(
        File('${package.assetDirectory}/manifest.json').readAsBytesSync(),
        File('$artDirectory/manifest.json').readAsBytesSync(),
        reason: '${package.name} manifest parity',
      );
      for (var i = 0; i < package.frameCount; i++) {
        final asset = File(package.frameAsset(i));
        final master = File(
          '$artDirectory/f${i.toString().padLeft(4, '0')}.png',
        );
        expect(master.existsSync(), isTrue, reason: master.path);
        expect(
          asset.readAsBytesSync(),
          master.readAsBytesSync(),
          reason: '${package.name} frame $i parity',
        );
      }
    }
  });

  test('frameAsset rejects out-of-range frame indexes', () {
    expect(zenLoadingAnimation.frameAsset(0), 'assets/anim/loading/f0000.png');
    expect(
      zenLoadingAnimationV2.frameAsset(0),
      'assets/anim/loading_v2/f0000.png',
    );
    expect(zenLoadingAnimation.frameAsset(47), endsWith('f0047.png'));
    expect(() => zenLoadingAnimation.frameAsset(-1), throwsRangeError);
    expect(() => zenLoadingAnimation.frameAsset(48), throwsRangeError);
  });
}

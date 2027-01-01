import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/visuals/visual_pass_assets.dart';
import 'package:zen_monkey/features/workout/muscle_group_visuals.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'F-036 staged avatar passes, idle frames, and fallback assets exist',
    () {
      for (var stage = 1; stage <= 5; stage++) {
        for (final pass in ['scene', 'figure', 'front']) {
          final staged = File('assets/avatars/3d/stage_${stage}_$pass.webp');
          expect(staged.existsSync(), isTrue, reason: staged.path);
          expect(staged.lengthSync(), greaterThan(0), reason: staged.path);
          final baseline = File('assets/avatars/stage_${stage}_$pass.svg');
          expect(baseline.existsSync(), isTrue, reason: baseline.path);
        }
        for (var frame = 0; frame < kAvatarIdleFrameCount; frame++) {
          final file = File(avatarIdleFrameAsset(stage, frame));
          expect(file.existsSync(), isTrue, reason: file.path);
          final bytes = file.readAsBytesSync();
          expect(bytes.length, greaterThan(0), reason: file.path);
          // Compact WebP pack of the 600×760 RGBA renderer frames.
          expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
          expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
          expect(String.fromCharCodes(bytes.sublist(12, 16)), 'VP8X');
          expect(1 + _u24(bytes, 24), 600, reason: file.path);
          expect(1 + _u24(bytes, 27), 760, reason: file.path);
        }
        final manifest =
            jsonDecode(
                  File(
                    'assets/avatars/idle/stage_$stage/manifest.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>;
        expect(manifest['frames'], kAvatarIdleFrameCount);
        expect(manifest['suggested_fps'], 12);
        expect(manifest['respects_reduced_motion'], contains('f0000'));
      }
      // Width/height wrapping stays stable for the loop.
      expect(avatarIdleFrameAsset(1, 0), endsWith('/f0000.webp'));
      expect(
        avatarIdleFrameAsset(1, kAvatarIdleFrameCount),
        endsWith('/f0000.webp'),
      );
    },
  );

  test('F-036 body atlas masks match canonical layer availability', () {
    final expected = muscleGroupVisuals.values
        .where((visual) => visual.hasBodyLayer)
        .map((visual) => visual.id)
        .toSet();
    final layers = Directory('assets/taxonomy/3d')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.png'))
        .map((file) => file.uri.pathSegments.last)
        .where((name) => name.startsWith('layer_'))
        .toSet();
    expect(layers, hasLength(21));
    expect(layers, containsAll(expected.map((id) => 'layer_$id.png')));
    for (final id in ['lower-back', 'ribs', 'serratus']) {
      expect(layers.contains('layer_$id.png'), isFalse, reason: id);
    }
    for (final id in expected) {
      final file = File(bodyLayerDisplayAssetForId(id));
      expect(file.existsSync(), isTrue, reason: file.path);
    }
    final front = File('assets/taxonomy/3d/body_front.png').readAsBytesSync();
    final back = File('assets/taxonomy/3d/body_back.png').readAsBytesSync();
    expect(_pngSize(front), (587, 1137));
    expect(_pngSize(back), (596, 1133));
    // The accepted SVG baseline stays present for the toggle/A-B build.
    expect(File('assets/taxonomy/body_front.svg').existsSync(), isTrue);
    expect(File('assets/taxonomy/body_back.svg').existsSync(), isTrue);
  });

  test('F-036 exercise renders preserve all 411 names and paths', () {
    final legacy = Directory('assets/exercises/repdb')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.webp'))
        .map((file) => file.uri.pathSegments.last)
        .toSet();
    final staged = Directory('assets/exercises/repdb_3d')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.webp'))
        .map((file) => file.uri.pathSegments.last)
        .toSet();
    expect(legacy, hasLength(411));
    expect(staged, legacy);

    final howToText = File(
      'assets/data/exercise_howto.json',
    ).readAsStringSync();
    final references = RegExp(
      r'assets/exercises/repdb/[\w.-]+\.webp',
    ).allMatches(howToText).map((match) => match.group(0)!).toSet();
    expect(references, isNotEmpty);
    for (final reference in references) {
      final mapped = exerciseDiagramDisplayAsset(reference);
      expect(File(mapped).existsSync(), isTrue, reason: mapped);
      if (kUse3dVisualPasses) {
        expect(
          mapped,
          startsWith('assets/exercises/repdb_3d/'),
          reason: reference,
        );
      } else {
        expect(mapped, reference);
      }
    }
  });

  test('F-036 selection follows the compile-time toggle', () {
    expect(
      avatarSceneAsset(1),
      kUse3dVisualPasses
          ? 'assets/avatars/3d/stage_1_scene.webp'
          : 'assets/avatars/stage_1_scene.svg',
    );
    expect(
      avatarFigureAsset(1),
      kUse3dVisualPasses
          ? 'assets/avatars/3d/stage_1_figure.webp'
          : 'assets/avatars/stage_1_figure.svg',
    );
    expect(
      avatarFrontAsset(1),
      kUse3dVisualPasses
          ? 'assets/avatars/3d/stage_1_front.webp'
          : 'assets/avatars/stage_1_front.svg',
    );
    expect(
      bodyBaseDisplayAsset(MuscleBodyView.front),
      kUse3dVisualPasses
          ? 'assets/taxonomy/3d/body_front.png'
          : 'assets/taxonomy/body_front.svg',
    );
    expect(
      bodyBaseDisplayAsset(MuscleBodyView.back),
      kUse3dVisualPasses
          ? 'assets/taxonomy/3d/body_back.png'
          : 'assets/taxonomy/body_back.svg',
    );
    expect(
      bodyLayerDisplayAssetForId('abs'),
      kUse3dVisualPasses
          ? 'assets/taxonomy/3d/layer_abs.png'
          : 'assets/taxonomy/layer_abs.svg',
    );
  });
}

(int, int) _pngSize(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

int _u24(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16);

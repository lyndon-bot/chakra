import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/features/nutrition/meal_plate_scan_analyzer.dart';
import 'package:zen_monkey/features/nutrition/meal_plate_scan_service.dart';
import 'package:zen_monkey/features/nutrition/meal_plate_scan_sheet.dart';
import 'package:zen_monkey/features/nutrition/nutrition_widgets.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

/// Synthetic 10x10 PNG with five 2-pixel vertical stripes:
/// red, orange/yellow, green, blue/purple, white/brown.
const String _fiveColorPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAJ0lEQVR42mO4o6HxH4Q/'
    'LJADY6MFbmDs5nYCjKdluoExw6hC+ioEAHh+5nk/I9htAAAAAElFTkSuQmCC';

const List<int> _red = [220, 40, 40];
const List<int> _orange = [240, 160, 30];
const List<int> _green = [50, 160, 70];
const List<int> _bluePurple = [70, 70, 200];
const List<int> _brown = [150, 105, 70];

Uint8List _fiveColorPng() => base64Decode(_fiveColorPngBase64);

Uint8List _solidRgba(
  List<int> rgb, {
  int width = 4,
  int height = 4,
  int alpha = 255,
}) {
  final bytes = Uint8List(width * height * 4);
  for (var i = 0; i < width * height; i++) {
    bytes[i * 4] = rgb[0];
    bytes[i * 4 + 1] = rgb[1];
    bytes[i * 4 + 2] = rgb[2];
    bytes[i * 4 + 3] = alpha;
  }
  return bytes;
}

Uint8List _rowRgba(List<List<int>> pixels, {int alpha = 255}) {
  final bytes = Uint8List(pixels.length * 4);
  for (var i = 0; i < pixels.length; i++) {
    bytes[i * 4] = pixels[i][0];
    bytes[i * 4 + 1] = pixels[i][1];
    bytes[i * 4 + 2] = pixels[i][2];
    bytes[i * 4 + 3] = alpha;
  }
  return bytes;
}

MealPlateScanOutcome _successOutcome(Set<MealColor> suggested) {
  final shares = <MealColor, double>{
    for (final color in MealColor.values)
      color: suggested.contains(color) ? 1 / suggested.length : 0.0,
  };
  return MealPlateScanOutcome.success(
    MealPlateColorScanResult(
      suggestedColors: suggested,
      shares: shares,
      sampledPixels: 100,
      usablePixels: suggested.isEmpty ? 0 : 100,
      ignoredPixels: suggested.isEmpty ? 100 : 0,
    ),
  );
}

MealPlateScanOutcome _failureOutcome(MealPlateScanFailure failure) =>
    MealPlateScanOutcome.failure(failure);

final class _FakePicker implements MealPlatePhotoPicker {
  _FakePicker(this.responses);

  final List<Object?> responses;
  int calls = 0;

  @override
  Future<MealPlatePickedPhoto?> pickPhoto() async {
    final response = responses[calls++];
    if (response is Exception) throw response;
    return response as MealPlatePickedPhoto?;
  }
}

final class _FakeScanner implements MealPlatePhotoScanner {
  _FakeScanner(this._handler);

  final Future<MealPlateScanOutcome> Function(MealPlatePickedPhoto photo)
  _handler;
  int calls = 0;

  @override
  Future<MealPlateScanOutcome> scan(MealPlatePickedPhoto photo) {
    calls++;
    return _handler(photo);
  }
}

final class _SheetSession {
  _SheetSession(this.result);

  final Future<Set<MealColor>?> result;
}

MealPlatePickedPhoto _photo() =>
    MealPlatePickedPhoto(name: 'synthetic-meal.png', bytes: _fiveColorPng());

Future<_SheetSession> _openSheet(
  WidgetTester tester, {
  required MealPlatePhotoPicker picker,
  required MealPlatePhotoScanner scanner,
  Size size = const Size(420, 900),
  double textScale = 1.0,
  bool disableAnimations = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  late BuildContext hostContext;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildZenTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) {
          hostContext = context;
          return const Scaffold(body: SizedBox.expand());
        },
      ),
    ),
  );
  final result = showMealPlateScanSheet(
    hostContext,
    picker: picker,
    scanner: scanner,
  );
  await tester.pumpAndSettle();
  return _SheetSession(result);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _expectNoForbiddenCopy(WidgetTester tester) {
  final forbidden = RegExp(
    r'\b(calorie|calories|nutrient|nutrients|healthy|recogni[sz]e|'
    r'recogni[sz]es|medical|diagnos\w*)\b',
    caseSensitive: false,
  );
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final data = text.data;
    if (data == null) continue;
    expect(
      forbidden.hasMatch(data),
      isFalse,
      reason: 'forbidden claim in sheet copy: "$data"',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MealPlateColorAnalyzer', () {
    test('maps each pure color family to its approved bucket', () {
      final cases = <MealColor, List<int>>{
        MealColor.red: _red,
        MealColor.orangeYellow: _orange,
        MealColor.green: _green,
        MealColor.bluePurple: _bluePurple,
        MealColor.whiteBrown: _brown,
      };
      for (final entry in cases.entries) {
        final result = MealPlateColorAnalyzer.analyzeRgba(
          _solidRgba(entry.value),
          width: 4,
          height: 4,
        );
        expect(result.suggestedColors, {entry.key}, reason: '${entry.key}');
        expect(result.shareOf(entry.key), 1.0);
        expect(result.usablePixels, 16);
        expect(result.ignoredPixels, 0);
        expect(result.usableFraction, 1.0);
        expect(result.hasSuggestion, isTrue);
      }
    });

    test('separates warm orange/yellow from brown and tan', () {
      final orange = MealPlateColorAnalyzer.analyzeRgba(
        _solidRgba([255, 140, 0]),
        width: 4,
        height: 4,
      );
      expect(orange.suggestedColors, {MealColor.orangeYellow});

      for (final brownish in [
        [139, 90, 60],
        [210, 180, 140],
      ]) {
        final result = MealPlateColorAnalyzer.analyzeRgba(
          _solidRgba(brownish),
          width: 4,
          height: 4,
        );
        expect(result.suggestedColors, {MealColor.whiteBrown});
      }
    });

    test('suggests every color in a mixed plate above the share threshold', () {
      final pixels = <List<int>>[
        ...List.generate(46, (_) => _red),
        ...List.generate(46, (_) => _green),
        ...List.generate(8, (_) => _orange),
      ];
      final result = MealPlateColorAnalyzer.analyzeRgba(
        _rowRgba(pixels),
        width: pixels.length,
        height: 1,
      );
      expect(result.suggestedColors, {
        MealColor.red,
        MealColor.orangeYellow,
        MealColor.green,
      });
      expect(result.shareOf(MealColor.orangeYellow), closeTo(0.08, 1e-9));
      expect(result.shareOf(MealColor.red), closeTo(0.46, 1e-9));
    });

    test('drops colors below the share threshold', () {
      final pixels = <List<int>>[
        ...List.generate(7, (_) => _orange),
        ...List.generate(93, (_) => _green),
      ];
      final result = MealPlateColorAnalyzer.analyzeRgba(
        _rowRgba(pixels),
        width: pixels.length,
        height: 1,
      );
      expect(result.suggestedColors, {MealColor.green});
      expect(result.shareOf(MealColor.orangeYellow), closeTo(0.07, 1e-9));
    });

    test('ignores neutral tableware, grey, black, and transparent pixels', () {
      for (final pixel in [
        [245, 245, 245],
        [128, 128, 128],
        [0, 0, 0],
        [20, 20, 20],
      ]) {
        final result = MealPlateColorAnalyzer.analyzeRgba(
          _solidRgba(pixel),
          width: 4,
          height: 4,
        );
        expect(result.suggestedColors, isEmpty);
        expect(result.usablePixels, 0);
        expect(result.ignoredPixels, 16);
        expect(result.usableFraction, 0);
        expect(result.hasSuggestion, isFalse);
      }

      final transparent = MealPlateColorAnalyzer.analyzeRgba(
        _solidRgba(_red, alpha: 0),
        width: 4,
        height: 4,
      );
      expect(transparent.suggestedColors, isEmpty);
      expect(transparent.usablePixels, 0);
    });

    test(
      'ignores alpha below the transparency threshold and counts alpha above',
      () {
        final below = MealPlateColorAnalyzer.analyzeRgba(
          _solidRgba(_red, alpha: 127),
          width: 4,
          height: 4,
        );
        expect(below.suggestedColors, isEmpty);
        expect(below.usablePixels, 0);

        final atThreshold = MealPlateColorAnalyzer.analyzeRgba(
          _solidRgba(_red, alpha: 128),
          width: 4,
          height: 4,
        );
        expect(atThreshold.suggestedColors, {MealColor.red});
        expect(atThreshold.usablePixels, 16);
      },
    );

    test('requires the minimum usable pixel count before suggesting', () {
      final tooSmall = MealPlateColorAnalyzer.analyzeRgba(
        _solidRgba(_red, width: 3, height: 5),
        width: 3,
        height: 5,
      );
      expect(tooSmall.usablePixels, 15);
      expect(tooSmall.suggestedColors, isEmpty);
      expect(tooSmall.shareOf(MealColor.red), 1.0);

      final enough = MealPlateColorAnalyzer.analyzeRgba(
        _solidRgba(_red, width: 4, height: 4),
        width: 4,
        height: 4,
      );
      expect(enough.usablePixels, MealPlateColorAnalyzer.minimumUsablePixels);
      expect(enough.suggestedColors, {MealColor.red});
    });

    test('detects all five colors in model order and stays immutable', () {
      final pixels = <List<int>>[
        for (final color in [_red, _orange, _green, _bluePurple, _brown])
          ...List.generate(20, (_) => color),
      ];
      final result = MealPlateColorAnalyzer.analyzeRgba(
        _rowRgba(pixels),
        width: pixels.length,
        height: 1,
      );
      expect(result.suggestedColors.toList(), MealColor.values);
      for (final color in MealColor.values) {
        expect(result.shareOf(color), closeTo(0.2, 1e-9));
      }
      expect(
        () => result.suggestedColors.add(MealColor.red),
        throwsUnsupportedError,
      );
      expect(() => result.shares[MealColor.red] = 0, throwsUnsupportedError);
    });

    test('stride-samples large images deterministically within the cap', () {
      final bytes = _solidRgba(_red, width: 200, height: 200);
      final first = MealPlateColorAnalyzer.analyzeRgba(
        bytes,
        width: 200,
        height: 200,
      );
      final second = MealPlateColorAnalyzer.analyzeRgba(
        bytes,
        width: 200,
        height: 200,
      );
      expect(first.suggestedColors, {MealColor.red});
      expect(first.sampledPixels, greaterThan(0));
      expect(
        first.sampledPixels,
        lessThanOrEqualTo(MealPlateColorAnalyzer.maxSampledPixels),
      );
      expect(first.usablePixels + first.ignoredPixels, first.sampledPixels);
      expect(second.sampledPixels, first.sampledPixels);
      expect(second.usablePixels, first.usablePixels);
      expect(second.suggestedColors, first.suggestedColors);
    });

    test('rejects invalid dimensions and buffer lengths', () {
      expect(
        () => MealPlateColorAnalyzer.analyzeRgba(
          Uint8List(0),
          width: 0,
          height: 4,
        ),
        throwsFormatException,
      );
      expect(
        () => MealPlateColorAnalyzer.analyzeRgba(
          Uint8List(0),
          width: 4,
          height: 0,
        ),
        throwsFormatException,
      );
      expect(
        () => MealPlateColorAnalyzer.analyzeRgba(
          Uint8List(0),
          width: 1,
          height: 1,
        ),
        throwsFormatException,
      );
      expect(
        () => MealPlateColorAnalyzer.analyzeRgba(
          Uint8List(5),
          width: 1,
          height: 1,
        ),
        throwsFormatException,
      );
    });
  });

  group('MealPlate scan service', () {
    test('default scanner decodes the synthetic PNG on device', () async {
      final outcome = await const DeviceMealPlatePhotoScanner().scan(_photo());
      expect(outcome.isSuccess, isTrue);
      final result = outcome.result!;
      expect(result.suggestedColors, MealColor.values.toSet());
      expect(result.usablePixels, 100);
      expect(result.sampledPixels, 100);
      expect(result.ignoredPixels, 0);
    });

    test(
      'default scanner reports empty, oversized, and invalid input honestly',
      () async {
        const scanner = DeviceMealPlatePhotoScanner(maxBytes: 3);
        final empty = await scanner.scan(
          MealPlatePickedPhoto(name: 'empty.png', bytes: Uint8List(0)),
        );
        expect(empty.isSuccess, isFalse);
        expect(empty.failure, MealPlateScanFailure.unreadableImage);

        final oversized = await scanner.scan(
          MealPlatePickedPhoto(
            name: 'large.png',
            bytes: Uint8List.fromList([1, 2, 3, 4]),
          ),
        );
        expect(oversized.isSuccess, isFalse);
        expect(oversized.failure, MealPlateScanFailure.imageTooLarge);

        final invalid = await const DeviceMealPlatePhotoScanner().scan(
          MealPlatePickedPhoto(
            name: 'not-an-image.png',
            bytes: Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]),
          ),
        );
        expect(invalid.isSuccess, isFalse);
        expect(invalid.failure, MealPlateScanFailure.unreadableImage);
      },
    );
  });

  group('MealPlateScanSheet', () {
    testWidgets(
      'shows suggested colors, toggles them, and returns only the reviewed set',
      (tester) async {
        final picker = _FakePicker([_photo()]);
        final scanner = _FakeScanner(
          (_) async => _successOutcome({MealColor.red, MealColor.green}),
        );
        final session = await _openSheet(
          tester,
          picker: picker,
          scanner: scanner,
        );
        expect(find.text('Scan meal colors'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('meal-plate-scan-confirm')),
          findsNothing,
        );

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-choose')),
        );
        expect(
          find.byKey(const ValueKey('meal-plate-scan-preview')),
          findsOneWidget,
        );
        expect(
          find.text(
            "Suggested from the photo's dominant colors — check before saving.",
          ),
          findsOneWidget,
        );
        for (final color in MealColor.values) {
          final tile = tester.widget<CheckboxListTile>(
            find.byKey(ValueKey('meal-plate-scan-color-${color.name}')),
          );
          expect(tile.value, {MealColor.red, MealColor.green}.contains(color));
          expect(find.text(color.displayLabel), findsOneWidget);
        }
        _expectNoForbiddenCopy(tester);

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-color-green')),
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-color-orangeYellow')),
        );
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const ValueKey('meal-plate-scan-color-green')),
              )
              .value,
          isFalse,
        );
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(
                  const ValueKey('meal-plate-scan-color-orangeYellow'),
                ),
              )
              .value,
          isTrue,
        );

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-confirm')),
        );
        expect(await session.result, {MealColor.red, MealColor.orangeYellow});
        expect(picker.calls, 1);
        expect(scanner.calls, 1);
      },
    );

    testWidgets(
      'cancel returns null without scanning and without side effects',
      (tester) async {
        final picker = _FakePicker([_photo()]);
        final scanner = _FakeScanner(
          (_) async => _successOutcome({MealColor.red}),
        );
        final session = await _openSheet(
          tester,
          picker: picker,
          scanner: scanner,
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-choose')),
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-cancel')),
        );
        expect(await session.result, isNull);
        expect(picker.calls, 1);
        expect(scanner.calls, 1);
      },
    );

    testWidgets('cancel before choosing never calls the picker or scanner', (
      tester,
    ) async {
      final picker = _FakePicker(const []);
      final scanner = _FakeScanner(
        (_) async => _successOutcome({MealColor.red}),
      );
      final session = await _openSheet(
        tester,
        picker: picker,
        scanner: scanner,
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-cancel')),
      );
      expect(await session.result, isNull);
      expect(picker.calls, 0);
      expect(scanner.calls, 0);
    });

    testWidgets('empty scan is honest and confirm waits for a manual color', (
      tester,
    ) async {
      final picker = _FakePicker([_photo()]);
      final scanner = _FakeScanner((_) async => _successOutcome(const {}));
      final session = await _openSheet(
        tester,
        picker: picker,
        scanner: scanner,
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-choose')),
      );
      expect(
        find.byKey(const ValueKey('meal-plate-scan-empty')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('meal-plate-scan-hint')), findsNothing);
      expect(find.textContaining('No clear plate colors'), findsOneWidget);
      for (final color in MealColor.values) {
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(ValueKey('meal-plate-scan-color-${color.name}')),
              )
              .value,
          isFalse,
        );
      }
      final confirm = find.byKey(const ValueKey('meal-plate-scan-confirm'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      _expectNoForbiddenCopy(tester);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-color-red')),
      );
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await _tapVisible(tester, confirm);
      expect(await session.result, {MealColor.red});
    });

    testWidgets('unreadable image fails honestly and a retry can succeed', (
      tester,
    ) async {
      var scans = 0;
      final picker = _FakePicker([_photo(), _photo()]);
      final scanner = _FakeScanner((_) async {
        scans++;
        return scans == 1
            ? _failureOutcome(MealPlateScanFailure.unreadableImage)
            : _successOutcome({MealColor.bluePurple});
      });
      final session = await _openSheet(
        tester,
        picker: picker,
        scanner: scanner,
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-choose')),
      );
      expect(
        find.text(
          'That file could not be read as an image. Choose another photo.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('meal-plate-scan-preview')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('meal-plate-scan-confirm')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('meal-plate-scan-color-red')),
        findsNothing,
      );
      _expectNoForbiddenCopy(tester);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-choose')),
      );
      expect(
        find.byKey(const ValueKey('meal-plate-scan-hint')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('meal-plate-scan-color-bluePurple')),
            )
            .value,
        isTrue,
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-confirm')),
      );
      expect(await session.result, {MealColor.bluePurple});
    });

    testWidgets('picker cancel, too-large, and unexpected errors recover', (
      tester,
    ) async {
      final picker = _FakePicker([
        null,
        const MealPlatePhotoTooLargeException(10),
        Exception('synthetic picker failure'),
        _photo(),
      ]);
      final scanner = _FakeScanner(
        (_) async => _successOutcome({MealColor.green}),
      );
      final session = await _openSheet(
        tester,
        picker: picker,
        scanner: scanner,
      );
      final choose = find.byKey(const ValueKey('meal-plate-scan-choose'));

      await _tapVisible(tester, choose);
      expect(find.byKey(const ValueKey('meal-plate-scan-error')), findsNothing);
      expect(
        find.byKey(const ValueKey('meal-plate-scan-confirm')),
        findsNothing,
      );

      await _tapVisible(tester, choose);
      expect(
        find.text('That photo is too large. Choose a smaller photo.'),
        findsOneWidget,
      );

      await _tapVisible(tester, choose);
      expect(
        find.text('The photo could not be opened. Choose another photo.'),
        findsOneWidget,
      );

      await _tapVisible(tester, choose);
      expect(
        find.byKey(const ValueKey('meal-plate-scan-hint')),
        findsOneWidget,
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-confirm')),
      );
      expect(await session.result, {MealColor.green});
      expect(scanner.calls, 1);
    });

    testWidgets(
      'busy state is a static label with no indeterminate animation',
      (tester) async {
        final completer = Completer<MealPlateScanOutcome>();
        final picker = _FakePicker([_photo()]);
        final scanner = _FakeScanner((_) => completer.future);
        final session = await _openSheet(
          tester,
          picker: picker,
          scanner: scanner,
        );
        await tester.tap(find.byKey(const ValueKey('meal-plate-scan-choose')));
        await tester.pump();
        await tester.pump();
        expect(
          find.byKey(const ValueKey('meal-plate-scan-busy')),
          findsOneWidget,
        );
        expect(find.text('Reading photo colors…'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(
          find.byKey(const ValueKey('meal-plate-scan-confirm')),
          findsNothing,
        );
        await tester.pump(const Duration(seconds: 2));
        expect(
          find.byKey(const ValueKey('meal-plate-scan-busy')),
          findsOneWidget,
        );

        completer.complete(_successOutcome({MealColor.bluePurple}));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('meal-plate-scan-hint')),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('meal-plate-scan-cancel')),
        );
        expect(await session.result, isNull);
      },
    );

    testWidgets('200% text and reduced motion stay usable without overflow', (
      tester,
    ) async {
      final picker = _FakePicker([_photo()]);
      final scanner = _FakeScanner(
        (_) async => _successOutcome(MealColor.values.toSet()),
      );
      final session = await _openSheet(
        tester,
        picker: picker,
        scanner: scanner,
        size: const Size(360, 640),
        textScale: 2.0,
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('meal-plate-scan-choose')),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('meal-plate-scan-hint')),
        findsOneWidget,
      );
      for (final color in MealColor.values) {
        expect(
          find.byKey(ValueKey('meal-plate-scan-color-${color.name}')),
          findsOneWidget,
        );
      }
      await tester.ensureVisible(
        find.byKey(const ValueKey('meal-plate-scan-confirm')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('meal-plate-scan-confirm')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await session.result, MealColor.values.toSet());
    });
  });
}

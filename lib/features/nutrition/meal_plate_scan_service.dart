/// Local meal-photo selection and on-device color scan (F-029).
///
/// The picker and scanner are separate injectable interfaces so widget tests
/// never touch platform channels. The default picker uses the existing
/// `file_picker` image filter and the default scanner decodes bytes with
/// `dart:ui`, analyses them with [MealPlateColorAnalyzer], and returns a
/// suggestion. No photo is saved, uploaded, copied into assets, or logged as a
/// meal here.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

import 'meal_plate_scan_analyzer.dart';

/// Maximum local photo size read for color analysis (12 MiB).
const int kMealPlatePhotoMaxBytes = 12 * 1024 * 1024;

/// Decoded width used for analysis; the codec preserves aspect ratio.
///
/// A bounded decode keeps memory use predictable while still giving the
/// analyzer thousands of pixels to sample.
const int kMealPlateScanDecodeWidth = 256;

/// A locally selected meal photo and its display name.
final class MealPlatePickedPhoto {
  /// Creates a locally selected photo. [bytes] stay in memory only.
  const MealPlatePickedPhoto({required this.name, required this.bytes});

  /// File name shown for context; never uploaded or persisted.
  final String name;

  /// Encoded image bytes, kept in memory for this selection only.
  final Uint8List bytes;
}

/// Thrown by a picker when the selected file is larger than the local cap.
final class MealPlatePhotoTooLargeException implements Exception {
  /// Creates the exception with the applied [maxBytes] cap.
  const MealPlatePhotoTooLargeException(this.maxBytes);

  /// Maximum accepted local file size.
  final int maxBytes;

  @override
  String toString() => 'MealPlatePhotoTooLargeException($maxBytes bytes)';
}

/// Injectable local photo picker (tests/embedding).
abstract interface class MealPlatePhotoPicker {
  /// Returns the selected photo, or `null` when the user cancels.
  Future<MealPlatePickedPhoto?> pickPhoto();
}

/// Why an image could not be analyzed.
enum MealPlateScanFailure {
  /// The bytes could not be decoded as an image.
  unreadableImage,

  /// The selected photo exceeded the local size cap.
  imageTooLarge,
}

/// Result of scanning one selected local photo.
final class MealPlateScanOutcome {
  /// A decoded photo with a color-scan result (possibly no suggestions).
  const MealPlateScanOutcome.success(this.result) : failure = null;

  /// An honest failure; no colors were derived.
  const MealPlateScanOutcome.failure(this.failure) : result = null;

  /// Analyzer result when the image decoded.
  final MealPlateColorScanResult? result;

  /// Failure reason when the image did not decode or was too large.
  final MealPlateScanFailure? failure;

  /// Whether the image decoded and produced a scan result.
  bool get isSuccess => result != null;
}

/// Injectable photo-to-color scanner (tests/embedding).
abstract interface class MealPlatePhotoScanner {
  /// Scans [photo] locally. Never uploads or stores the photo.
  Future<MealPlateScanOutcome> scan(MealPlatePickedPhoto photo);
}

/// Default picker backed by the existing local `file_picker` plugin.
///
/// `FileType.image` hands off to the platform's local image chooser, so the
/// app needs no new camera, media, or storage permission.
final class DeviceMealPlatePhotoPicker implements MealPlatePhotoPicker {
  /// Creates the default picker with an optional local size cap.
  const DeviceMealPlatePhotoPicker({this.maxBytes = kMealPlatePhotoMaxBytes});

  /// Maximum accepted local file size.
  final int maxBytes;

  @override
  Future<MealPlatePickedPhoto?> pickPhoto() async {
    final selection = await FilePicker.pickFile(
      dialogTitle: 'Choose a meal photo',
      type: FileType.image,
    );
    if (selection == null) return null;

    final knownSize = selection.lengthSync() ?? await selection.length();
    if (knownSize != null && knownSize > maxBytes) {
      throw MealPlatePhotoTooLargeException(maxBytes);
    }
    if (knownSize != null) {
      final bytes = await selection.readAsBytes();
      if (bytes.length > maxBytes) {
        throw MealPlatePhotoTooLargeException(maxBytes);
      }
      return MealPlatePickedPhoto(name: selection.name, bytes: bytes);
    }

    // Unknown-size providers are streamed with a hard cap so a wrongly
    // selected large file cannot exhaust memory.
    final builder = BytesBuilder(copy: false);
    await for (final chunk in selection.readAsByteStream()) {
      if (builder.length + chunk.length > maxBytes) {
        throw MealPlatePhotoTooLargeException(maxBytes);
      }
      builder.add(chunk);
    }
    return MealPlatePickedPhoto(
      name: selection.name,
      bytes: builder.takeBytes(),
    );
  }
}

/// Default on-device scanner using `dart:ui` decode and the pure analyzer.
final class DeviceMealPlatePhotoScanner implements MealPlatePhotoScanner {
  /// Creates the default scanner.
  const DeviceMealPlatePhotoScanner({
    this.maxBytes = kMealPlatePhotoMaxBytes,
    this.decodeWidth = kMealPlateScanDecodeWidth,
  });

  /// Maximum accepted local file size.
  final int maxBytes;

  /// Bounded decode width; aspect ratio is preserved.
  final int decodeWidth;

  @override
  Future<MealPlateScanOutcome> scan(MealPlatePickedPhoto photo) async {
    if (photo.bytes.length > maxBytes) {
      return const MealPlateScanOutcome.failure(
        MealPlateScanFailure.imageTooLarge,
      );
    }
    if (photo.bytes.isEmpty) {
      return const MealPlateScanOutcome.failure(
        MealPlateScanFailure.unreadableImage,
      );
    }

    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(
        photo.bytes,
        targetWidth: decodeWidth,
        allowUpscaling: false,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (byteData == null) {
        return const MealPlateScanOutcome.failure(
          MealPlateScanFailure.unreadableImage,
        );
      }
      final rgba = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final result = MealPlateColorAnalyzer.analyzeRgba(
        rgba,
        width: image.width,
        height: image.height,
      );
      return MealPlateScanOutcome.success(result);
    } catch (_) {
      return const MealPlateScanOutcome.failure(
        MealPlateScanFailure.unreadableImage,
      );
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }
}

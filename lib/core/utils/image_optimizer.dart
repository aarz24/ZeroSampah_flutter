import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

class CapturedPhotoMeta {
  const CapturedPhotoMeta({
    required this.file,
    required this.bytes,
    required this.capturedAt,
    required this.source,
    this.gpsPosition,
  });
  final XFile file;
  final Uint8List bytes;
  final DateTime capturedAt;
  final ImageSource source;
  final Position? gpsPosition;
  int get sizeInKb => (bytes.lengthInBytes / 1024).ceil();
  bool get isCameraCapture => source == ImageSource.camera;
}

abstract final class ImageOptimizer {
  static const maxBytes = 300 * 1024;
  static Future<XFile?> pickImage(ImageSource source) =>
      ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 72,
      );

  static Future<CapturedPhotoMeta?> pickAndOptimizeImage({
    required ImageSource source,
  }) async {
    final selected = await pickImage(source);
    if (selected == null) return null;
    return preparePhoto(selected, source: source, includeLocation: true);
  }

  static Future<CapturedPhotoMeta> preparePhoto(
    XFile selected, {
    required ImageSource source,
    required bool includeLocation,
  }) async {
    final capturedAt = DateTime.now();
    final location = includeLocation ? _position() : null;
    final bytes = await optimizeBytes(await selected.readAsBytes());
    return CapturedPhotoMeta(
      file: XFile.fromData(bytes, mimeType: 'image/jpeg', name: 'sampah.jpg'),
      bytes: bytes,
      capturedAt: capturedAt,
      source: source,
      gpsPosition: await location,
    );
  }

  static Future<Uint8List> optimizeBytes(Uint8List bytes) =>
      compute(_compress, bytes);

  static Future<Position?> _position() async {
    try {
      return await (() async {
        final permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          return null;
        }
        return Geolocator.getCurrentPosition();
      })().timeout(const Duration(seconds: 4), onTimeout: () => null);
    } catch (_) {
      return null;
    }
  }
}

Uint8List _compress(Uint8List bytes) {
  if (bytes.lengthInBytes > 20 * 1024 * 1024) {
    throw const FormatException(
      'Foto terlalu besar. Pilih foto maksimal 20 MB.',
    );
  }
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException(
      'Format foto belum didukung. Gunakan JPEG atau PNG.',
    );
  }
  var image = img.bakeOrientation(decoded);
  final ratio = math.min(1.0, 1024 / math.max(image.width, image.height));
  if (ratio < 1) {
    image = img.copyResize(
      image,
      width: (image.width * ratio).round(),
      height: (image.height * ratio).round(),
    );
  }
  image.exif = img.ExifData();
  var quality = 72;
  while (true) {
    final result = img.encodeJpg(image, quality: quality);
    if (result.lengthInBytes <= ImageOptimizer.maxBytes) return result;
    if (quality > 36) {
      quality -= 12;
    } else {
      image = img.copyResize(
        image,
        width: math.max(1, (image.width * 0.75).round()),
        height: math.max(1, (image.height * 0.75).round()),
      );
    }
  }
}

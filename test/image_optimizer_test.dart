import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:zerosampah_flutter/core/utils/image_optimizer.dart';

void main() {
  test('sort photos skip location; evidence photos check permission', () async {
    final original = GeolocatorPlatform.instance;
    final location = _DeniedLocation();
    GeolocatorPlatform.instance = location;
    addTearDown(() => GeolocatorPlatform.instance = original);
    final file = XFile.fromData(img.encodePng(img.Image(width: 3, height: 2)));

    final sort = await ImageOptimizer.preparePhoto(
      file,
      source: ImageSource.gallery,
      includeLocation: false,
    );
    expect(location.checks, 0);
    expect(sort.gpsPosition, isNull);
    expect(img.decodeJpg(sort.bytes)?.width, 3);
    expect(await sort.file.readAsBytes(), orderedEquals(sort.bytes));

    final evidence = await ImageOptimizer.preparePhoto(
      file,
      source: ImageSource.camera,
      includeLocation: true,
    );
    expect(location.checks, 1);
    expect(evidence.isCameraCapture, isTrue);
    expect(evidence.gpsPosition, isNull);
  });
  test('photo output is JPEG, at most 1024px and 300KB', () async {
    final input = img.Image(width: 1600, height: 1200);
    for (final pixel in input) {
      pixel
        ..r = (pixel.x * 73 + pixel.y * 37) % 256
        ..g = (pixel.x * 31) % 256
        ..b = (pixel.y * 53) % 256;
    }
    final result = await ImageOptimizer.optimizeBytes(img.encodePng(input));
    expect(result.lengthInBytes, lessThanOrEqualTo(300 * 1024));
    final decoded = img.decodeJpg(result)!;
    expect(decoded.width, lessThanOrEqualTo(1024));
    expect(decoded.height, lessThanOrEqualTo(1024));
  });
  test('invalid photo bytes fail explicitly', () async {
    await expectLater(
      ImageOptimizer.optimizeBytes(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}

class _DeniedLocation extends GeolocatorPlatform {
  int checks = 0;
  @override
  Future<LocationPermission> checkPermission() async {
    checks++;
    return LocationPermission.denied;
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zerosampah_flutter/core/utils/image_optimizer.dart';
import 'package:zerosampah_flutter/features/cleanup_verification/cleanup_verification_screen.dart';
import 'package:zerosampah_flutter/features/cleanup_verification/waste_detection_models.dart';

final takenAt = DateTime.utc(2026, 11, 16, 3);
Position position(
  DateTime timestamp, {
  double latitude = -7.4,
  double longitude = 109.2,
  double accuracy = 5,
  bool mocked = false,
}) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: timestamp,
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
  isMocked: mocked,
);
CapturedPhotoMeta photo(
  DateTime timestamp, {
  Position? gps,
  ImageSource source = ImageSource.camera,
}) => CapturedPhotoMeta(
  file: XFile.fromData(Uint8List(0)),
  bytes: Uint8List(0),
  capturedAt: timestamp,
  source: source,
  gpsPosition: gps,
);

void main() {
  final later = takenAt.add(const Duration(minutes: 15));
  final before = photo(takenAt, gps: position(takenAt));
  test('nearby fresh GPS and ordered camera captures pass together', () {
    final after = photo(later, gps: position(later, latitude: -7.3996));
    final evidence = CleanupEvidence.evaluate(before, after);
    expect(evidence.passed, isTrue);
    expect(evidence.distanceMeters, inInclusiveRange(40, 49));
    final payload = evidence.toJson(before, after);
    expect(payload['beforeTimestamp'], takenAt.toIso8601String());
    expect(payload['afterTimestamp'], later.toIso8601String());
    expect(payload['passed'], isTrue);
    expect(payload['beforePosition'], isA<Map<String, dynamic>>());
  });
  test('GPS beyond 50 metres never earns a matching-location badge', () {
    final evidence = CleanupEvidence.evaluate(
      before,
      photo(later, gps: position(later, latitude: -7.3995)),
    );
    expect(evidence.distanceMeters, greaterThan(50));
    expect(evidence.gpsMatches, isFalse);
    expect(evidence.passed, isFalse);
  });
  test(
    'missing, mock, stale, inaccurate and invalid GPS fail conservatively',
    () {
      for (final fix in <Position?>[
        null,
        position(later, mocked: true),
        position(takenAt),
        position(later, accuracy: 51),
        position(later, accuracy: -1),
        position(later, accuracy: double.nan),
        position(later, latitude: double.nan),
        position(later, longitude: 181),
      ]) {
        final evidence = CleanupEvidence.evaluate(
          before,
          photo(later, gps: fix),
        );
        expect(evidence.gpsMatches, isFalse, reason: 'Unusable GPS: $fix');
        expect(evidence.passed, isFalse);
      }
    },
  );
  test('reversed, identical and over-24-hour capture times fail', () {
    for (final time in [
      takenAt,
      takenAt.subtract(const Duration(seconds: 1)),
      takenAt.add(const Duration(hours: 24, seconds: 1)),
    ]) {
      final evidence = CleanupEvidence.evaluate(
        before,
        photo(time, gps: position(time)),
      );
      expect(evidence.timeOrdered, isFalse);
      expect(evidence.passed, isFalse);
    }
  });
  test('gallery photo does not qualify as fresh camera evidence', () {
    final evidence = CleanupEvidence.evaluate(
      before,
      photo(later, gps: position(later), source: ImageSource.gallery),
    );
    expect(evidence.gpsMatches, isTrue);
    expect(evidence.timeOrdered, isTrue);
    expect(evidence.cameraOnly, isFalse);
    expect(evidence.passed, isFalse);
  });
  test('AI confidence and score are bounded independently of metadata', () {
    final result = CleanupVerificationResult.fromJson({
      'sameLocation': true,
      'wasteRemoved': true,
      'cleanupScore': 150,
      'locationConfidence': -5,
    });
    expect(result.cleanupScore, 100);
    expect(result.locationConfidence, 0);
    expect(result.isVerified, isTrue);
    final evidence = CleanupEvidence.evaluate(before, photo(later));
    expect(evidence.passed, isFalse);
  });
  testWidgets('all three evidence indicators wrap at 320dp and 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CleanupEvidenceCard(
                evidence: const CleanupEvidence(
                  gpsMatches: false,
                  timeOrdered: true,
                  cameraOnly: true,
                  distanceMeters: 153.5,
                ),
                visualResult: CleanupVerificationResult(
                  sameLocation: true,
                  locationConfidence: 90,
                  wasteRemoved: true,
                  cleanupScore: 90,
                  summary: '',
                  removedWasteTypes: const [],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('GPS perlu diperiksa'), findsOneWidget);
    expect(find.text('Urutan waktu valid'), findsOneWidget);
    expect(find.text('Verifikasi visual AI: 90/100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

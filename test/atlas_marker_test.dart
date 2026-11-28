import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/core/theme/app_theme.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/maps/maps_screen.dart';

void main() {
  for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 840)]) {
    testWidgets('campus pins remain individually tappable at ${size.width}dp', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (ref) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const MapsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final destinations = banyumasDropPoints.map((point) => point.name);
      _expectDistinctTargets(tester, destinations);

      final controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      await tester.tap(find.byTooltip('Pusatkan ke titik acuan kampus'));
      await tester.pumpAndSettle();
      expect(controller.camera.center, kPurwokertoFallbackPosition);

      await tester.tap(find.byTooltip('Tampilkan semua penanda'));
      await tester.pumpAndSettle();
      _expectDistinctTargets(tester, [
        ...destinations,
        'Laporan Plastik simulasi',
      ]);
    });
  }
}

void _expectDistinctTargets(WidgetTester tester, Iterable<String> labels) {
  final targets = <String, Rect>{};
  for (final label in labels) {
    final pin = find.byTooltip(label);
    expect(pin.hitTestable(), findsOneWidget, reason: label);
    final rect = tester.getRect(pin);
    expect(
      rect.shortestSide,
      greaterThanOrEqualTo(kMinInteractiveDimension - precisionErrorTolerance),
      reason: label,
    );
    for (final earlier in targets.entries) {
      expect(
        rect.overlaps(earlier.value),
        isFalse,
        reason: 'Tap targets overlap: $label and ${earlier.key}',
      );
    }
    targets[label] = rect;
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../core/widgets/ui_kit.dart';
import 'purwokerto_basemap.dart';

/// A projected survey grid and the regional street and landscape extract.
class OfflineAtlasLayer extends StatelessWidget {
  const OfflineAtlasLayer({super.key});

  // Outer edges of the twelve zoom-13 tiles bundled with the app.
  static final _coverage = LatLngBounds(
    const LatLng(-7.49320, 109.16016),
    const LatLng(-7.36247, 109.33594),
  );

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    if (camera.nonRotatedSize.isEmpty) return const SizedBox.shrink();
    final colors = context.semanticColors;
    final paper = colors.isHighContrast
        ? colors.surfaceCard
        : colors.surfaceWarm;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: paper,
            child: CustomPaint(
              painter: _SurveyGridPainter(
                camera: camera,
                ink: colors.onSuccessContainer,
                highContrast: colors.isHighContrast,
              ),
            ),
          ),
          if (_coverage.isOverlapping(camera.visibleBounds))
            const PurwokertoBasemap()
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Text(
                  'Peta jalan offline tersedia di Purwokerto.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.textPrimary,
                    backgroundColor: paper,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SurveyGridPainter extends CustomPainter {
  const _SurveyGridPainter({
    required this.camera,
    required this.ink,
    required this.highContrast,
  });

  final MapCamera camera;
  final Color ink;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    // Anchor the lattice to the prime meridian and equator in Web Mercator.
    // Change interval by powers of two, so existing intersections stay put.
    final worldWidth = camera.getWorldWidthAtZoom();
    if (!worldWidth.isFinite || worldWidth < 48) return;
    final divisions = (math.log(worldWidth / 48) / math.ln2).floor();
    final spacing = worldWidth / math.pow(2, divisions);
    final origin =
        camera.projectAtZoom(const LatLng(0, 0)) -
        camera.projectAtZoom(camera.center);
    final area = Rect.fromCenter(
      center: Offset.zero,
      width: camera.size.width,
      height: camera.size.height,
    );
    final xStart = ((area.left - origin.dx) / spacing).ceil();
    final xEnd = ((area.right - origin.dx) / spacing).floor();
    final yStart = ((area.top - origin.dy) / spacing).ceil();
    final yEnd = ((area.bottom - origin.dy) / spacing).floor();
    final rules = Path();
    final crosses = Path();
    for (var column = xStart; column <= xEnd; column++) {
      final x = origin.dx + column * spacing;
      if (column.isEven) {
        rules.moveTo(x, area.top);
        rules.lineTo(x, area.bottom);
      }
      for (var row = yStart; row <= yEnd; row++) {
        final y = origin.dy + row * spacing;
        crosses.moveTo(x - 2.5, y);
        crosses.lineTo(x + 2.5, y);
        crosses.moveTo(x, y - 2.5);
        crosses.lineTo(x, y + 2.5);
      }
    }
    for (var row = yStart; row <= yEnd; row++) {
      if (row.isOdd) continue;
      final y = origin.dy + row * spacing;
      rules.moveTo(area.left, y);
      rules.lineTo(area.right, y);
    }
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(camera.rotationRad);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ink.withValues(alpha: highContrast ? .16 : .075);
    canvas.drawPath(rules, pen);
    pen.color = ink.withValues(alpha: highContrast ? .30 : .16);
    canvas.drawPath(crosses, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SurveyGridPainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.ink != ink ||
      oldDelegate.highContrast != highContrast;
}

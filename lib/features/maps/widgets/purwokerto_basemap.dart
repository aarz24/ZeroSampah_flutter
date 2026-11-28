import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/widgets/ui_kit.dart';

/// The vector extract is decoded once and reused as the map moves or rotates.
class PurwokertoBasemap extends StatelessWidget {
  const PurwokertoBasemap({super.key});

  static final _geometry = rootBundle.loadStructuredData(
    'assets/maps/purwokerto.json',
    (source) async => _Geometry.fromJson(jsonDecode(source)),
  );
  static final _railDash = StrokePattern.dashed(segments: const [5, 3]);

  @override
  Widget build(BuildContext context) {
    final highContrast = context.semanticColors.isHighContrast;
    return FutureBuilder(
      future: _geometry,
      builder: (context, snapshot) {
        final geometry = snapshot.data;
        if (geometry == null) return const SizedBox.shrink();
        // Keep land and water behind the routes, with the darkest inks
        // reserved for interactive markers above this layer.
        return Stack(
          fit: StackFit.expand,
          children: [
            PolygonLayer(
              polygons: [
                for (final (group, fill) in [
                  ('farmland', const Color(0xFFE9E8D4)),
                  ('park', const Color(0xFFDDE6D2)),
                  ('grass', const Color(0xFFDAE4CA)),
                  ('wood', const Color(0xFFCCDCC3)),
                  ('campus', const Color(0xFFE7DCC7)),
                  (
                    'surfaceWater',
                    highContrast
                        ? const Color(0xFFABCBD0)
                        : const Color(0xFFB7D4D6),
                  ),
                ])
                  for (final rings in geometry.areas[group]!)
                    Polygon(
                      points: rings.first,
                      holePointsList: rings.length > 1
                          ? rings.sublist(1)
                          : null,
                      color: fill,
                      borderStrokeWidth: 0,
                    ),
              ],
            ),
            PolylineLayer(
              polylines: [
                for (final (group, ink, width) in [
                  (
                    'water',
                    highContrast
                        ? const Color(0xFF4C7786)
                        : const Color(0xFF83ABB2),
                    1.8,
                  ),
                  (
                    'street',
                    highContrast
                        ? const Color(0xFF90897C)
                        : const Color(0xFFD1C7B4),
                    1.5,
                  ),
                  (
                    'main',
                    highContrast
                        ? const Color(0xFF756D5D)
                        : const Color(0xFFB3A384),
                    2.8,
                  ),
                  (
                    'rail',
                    highContrast
                        ? const Color(0xFF635F58)
                        : const Color(0xFF999087),
                    1.5,
                  ),
                ])
                  for (final line in geometry.lines[group]!)
                    Polyline(
                      points: line,
                      strokeWidth: width,
                      color: ink,
                      pattern: group == 'rail'
                          ? _railDash
                          : const StrokePattern.solid(),
                    ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Geometry {
  const _Geometry(this.lines, this.areas);

  final Map<String, List<List<LatLng>>> lines;
  final Map<String, List<List<List<LatLng>>>> areas;

  factory _Geometry.fromJson(Map<String, dynamic> data) {
    // Integer offsets in 1e-5 degrees around 7.4 S, 109.24 E.
    List<LatLng> path(List<dynamic> coordinates) => [
      for (int i = 0; i < coordinates.length; i += 2)
        LatLng(
          ((coordinates[i] as int) - 740000) / 100000,
          ((coordinates[i + 1] as int) + 10924000) / 100000,
        ),
    ];
    final lines = data['lines'] as Map<String, dynamic>;
    final areas = data['areas'] as Map<String, dynamic>;
    return _Geometry(
      {
        for (final entry in lines.entries)
          entry.key: [
            for (final coordinates in entry.value as List) path(coordinates),
          ],
      },
      {
        for (final entry in areas.entries)
          entry.key: [
            for (final polygon in entry.value as List)
              [for (final ring in polygon) path(ring)],
          ],
      },
    );
  }
}

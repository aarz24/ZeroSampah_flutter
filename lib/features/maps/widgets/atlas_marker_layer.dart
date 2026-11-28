import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../reports/report_service.dart';
import '../drop_point_models.dart';
import 'atlas_symbol.dart';

/// Places names and reference numbers together in screen space. A short leader
/// connects a crowded symbol to its surveyed position, even when the map turns.
class AtlasMarkerLayer extends StatelessWidget {
  const AtlasMarkerLayer({
    super.key,
    required this.points,
    required this.numbers,
    required this.position,
    required this.reports,
    required this.offline,
    required this.reference,
    required this.wideControls,
    required this.onPoint,
    required this.onReport,
  });

  final List<DropPoint> points;
  final Map<String, int> numbers;
  final LatLng position;
  final List<(Report, LatLng)> reports;
  final bool offline, reference, wideControls;
  final ValueChanged<DropPoint> onPoint;
  final ValueChanged<Report> onReport;

  static const _target = kMinInteractiveDimension;
  // Candidate offsets are in logical pixels, so symbols stay comfortably
  // separate at every zoom. Prefer the actual coordinate whenever possible.
  static const _directions = [
    Offset(0, -1),
    Offset(1, 0),
    Offset(-1, 0),
    Offset(0, 1),
    Offset(.707, -.707),
    Offset(-.707, -.707),
    Offset(.707, .707),
    Offset(-.707, .707),
  ];

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final size = camera.nonRotatedSize;
    if (size.isEmpty) return const SizedBox.shrink();
    final bounds = Offset.zero & size;
    final colors = context.semanticColors;
    final origin = camera.latLngToScreenOffset(position);
    final ink = colors.textPrimary;
    final names = <(Offset, String)>[];
    final buttons = <Widget>[];
    final leaders = <(Offset, Offset)>[];
    final occupied = [
      const Rect.fromLTWH(0, 0, 60, 60),
      Rect.fromLTWH(
        size.width - (wideControls ? 208 : 112),
        size.height - 60,
        wideControls ? 208 : 112,
        60,
      ),
      Rect.fromLTWH(0, size.height - 40, 70, 40),
      Rect.fromCircle(center: origin, radius: 9),
    ];

    void place({
      required String id,
      required LatLng location,
      required String tooltip,
      String? name,
      required Widget symbol,
      required VoidCallback open,
    }) {
      final anchor = camera.latLngToScreenOffset(location);
      if (!bounds.contains(anchor)) return;
      final rect = _findTarget(anchor, bounds, occupied);
      occupied.add(rect);
      if ((anchor - rect.center).distance > 1) {
        leaders.add((anchor, rect.center));
      }
      if (name != null && offline) names.add((rect.center, name));
      buttons.add(
        Positioned.fromRect(
          key: ValueKey(id),
          rect: rect,
          child: IconButton(
            tooltip: tooltip,
            onPressed: open,
            padding: EdgeInsets.zero,
            icon: symbol,
          ),
        ),
      );
    }

    for (final p in points) {
      final name = p.name
          .split(' / ')
          .last
          .replaceFirst(
            RegExp(r'^(Drop-Point |Bank Sampah |KSM |PDU |TPST )'),
            '',
          )
          .replaceFirst(RegExp(r' Purwokerto$'), '');
      place(
        id: p.id,
        location: LatLng(p.latitude, p.longitude),
        name: name,
        tooltip: p.name,
        symbol: AtlasSymbol(
          number: numbers[p.id]!,
          bank: p.type == 'bank_sampah',
        ),
        open: () => onPoint(p),
      );
    }
    for (final (report, coord) in reports) {
      place(
        id: 'report-${report.id}',
        location: coord,
        tooltip:
            'Laporan ${report.wasteType}${report.isDemo ? ' simulasi' : ''}',
        symbol: Icon(
          Icons.warning_rounded,
          color: colors.danger,
          size: 29,
          shadows: [Shadow(color: colors.surfaceCard, blurRadius: 3)],
        ),
        open: () => onReport(report),
      );
    }
    final radiusCaptions = offline && camera.zoom >= 12
        ? _labels(
            context,
            [
              for (final bearing in [135.0, 225.0, 45.0, 315.0, 90.0, 270.0])
                (
                  camera.latLngToScreenOffset(
                    const Distance().offset(position, 1000, bearing),
                  ),
                  '1 km',
                ),
            ],
            bounds,
            occupied,
            geography: true,
          ).take(1).toList()
        : const <Widget>[];
    return Stack(
      fit: StackFit.expand,
      children: [
        if (radiusCaptions.isNotEmpty)
          IgnorePointer(
            child: CircleLayer(
              circles: [
                CircleMarker(
                  point: position,
                  radius: 1000,
                  useRadiusInMeter: true,
                  color: colors.success.withValues(alpha: .045),
                  borderStrokeWidth: colors.borderWidth,
                  borderColor: colors.onSuccessContainer.withValues(
                    alpha: colors.isHighContrast ? .80 : .48,
                  ),
                ),
              ],
            ),
          ),
        ...radiusCaptions,
        IgnorePointer(child: CustomPaint(painter: _Leaders(leaders, ink))),
        if (bounds.contains(origin))
          Positioned.fromRect(
            rect: Rect.fromCircle(center: origin, radius: 7),
            child: Tooltip(
              message: reference ? 'Titik acuan kampus' : 'Lokasimu',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surfaceCard, width: 2),
                ),
              ),
            ),
          ),
        if (offline) ...[
          ..._labels(context, names, bounds, occupied),
          ..._labels(
            context,
            [
              for (final (coordinate, name) in const [
                (LatLng(-7.42790, 109.24085), 'Purwokerto'),
                (LatLng(-7.44334, 109.25217), 'Teluk'),
                (LatLng(-7.42563, 109.26492), 'Mersi'),
                (LatLng(-7.45292, 109.23971), 'Karangklesem'),
              ])
                if (camera.zoom >= 13 || name == 'Purwokerto')
                  (camera.latLngToScreenOffset(coordinate), name),
            ],
            bounds,
            occupied,
            geography: true,
          ),
        ],
        ...buttons,
      ],
    );
  }

  Rect _findTarget(Offset anchor, Rect bounds, List<Rect> occupied) {
    Rect target(Offset center) =>
        Rect.fromCenter(center: center, width: _target, height: _target);
    final fallback = target(anchor);
    for (final offset in [
      Offset.zero,
      for (final distance in [36.0, 52.0, 74.0, 96.0, 120.0])
        for (final direction in _directions) direction * distance,
    ]) {
      final candidate = target(anchor + offset);
      if (bounds.contains(candidate.topLeft) &&
          bounds.contains(candidate.bottomRight) &&
          !occupied.any(candidate.overlaps)) {
        return candidate;
      }
    }
    return fallback;
  }

  Iterable<Widget> _labels(
    BuildContext context,
    List<(Offset, String)> names,
    Rect bounds,
    List<Rect> occupied, {
    bool geography = false,
  }) sync* {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final style = geography
        ? text.titleSmall!.copyWith(
            fontFamily: 'DM Serif Text',
            fontWeight: FontWeight.w400,
            color: colors.textMuted,
            letterSpacing: .5,
          )
        : text.labelSmall!.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    for (final (center, name) in names) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final size = Size(
        painter.width.ceilToDouble() + 8,
        painter.height.ceilToDouble() + 2,
      );
      painter.dispose();
      final origins = geography
          ? [center - Offset(size.width, size.height) / 2]
          : [
              center + Offset(24, -size.height / 2),
              center + Offset(-24 - size.width, -size.height / 2),
              center + Offset(-size.width / 2, 24),
              center + Offset(-size.width / 2, -24 - size.height),
            ];
      for (final origin in origins) {
        final label = origin & size;
        if (!bounds.contains(label.topLeft) ||
            !bounds.contains(label.bottomRight) ||
            occupied.any(label.overlaps)) {
          continue;
        }
        occupied.add(label.inflate(2));
        yield Positioned.fromRect(
          rect: label,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: ColoredBox(
                color: colors.isHighContrast
                    ? colors.surfaceCard
                    : colors.surfaceWarm,
                child: Center(child: Text(name, style: style, maxLines: 1)),
              ),
            ),
          ),
        );
        break;
      }
    }
  }
}

class _Leaders extends CustomPainter {
  const _Leaders(this.lines, this.ink);
  final List<(Offset, Offset)> lines;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = ink.withValues(alpha: .7)
      ..strokeWidth = 1;
    for (final (anchor, symbol) in lines) {
      canvas.drawLine(anchor, symbol, pen);
      canvas.drawCircle(anchor, 2, pen);
    }
  }

  @override
  bool shouldRepaint(_Leaders oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.lines != lines;
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../core/config/env_config.dart';
import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../reports/report_service.dart';
import '../drop_point_models.dart';
import '../drop_point_service.dart';
import 'atlas_marker_layer.dart';
import 'offline_atlas_layer.dart';

enum _MapAction { offline, streets, zoomOut, zoomIn }

class AtlasMap extends StatefulWidget {
  const AtlasMap({
    super.key,
    required this.controller,
    required this.height,
    required this.position,
    required this.destinationFilter,
    required this.points,
    required this.numbers,
    required this.reports,
    required this.onPoint,
    required this.onReport,
    required this.legend,
  });

  final MapController controller;
  final double height;
  final LatLng position;
  final ({bool bank, bool processing, WasteStreamCategory? material})
  destinationFilter;
  final List<DropPoint> points;
  final Map<String, int> numbers;
  final List<(Report, LatLng)> reports;
  final ValueChanged<DropPoint> onPoint;
  final ValueChanged<Report> onReport;
  final Widget legend;

  @override
  State<AtlasMap> createState() => _AtlasMapState();
}

class _AtlasMapState extends State<AtlasMap> {
  bool _streets = !EnvConfig.isDemoMode;
  bool _tileError = false;
  int _layerRevision = 0;
  bool _ready = false;
  bool _framedDestinations = false;
  MapCamera? _lastOverview;
  static const _wideControlWidth = 490.0;

  void _setStreets(bool value) => setState(() {
    _streets = value;
    _tileError = false;
    _layerRevision++;
  });

  void _zoomBy(double delta) {
    final camera = widget.controller.camera;
    widget.controller.move(camera.center, (camera.zoom + delta).clamp(2, 19));
  }

  void _selectMapAction(_MapAction action) {
    switch (action) {
      case _MapAction.offline:
        _setStreets(false);
      case _MapAction.streets:
        _setStreets(true);
      case _MapAction.zoomOut:
        _zoomBy(-1);
      case _MapAction.zoomIn:
        _zoomBy(1);
    }
  }

  void _overview({bool includeReports = false}) {
    if (!_ready || !mounted) return;
    final locations = [
      for (final point in widget.points)
        LatLng(point.latitude, point.longitude),
      if (includeReports || widget.points.isEmpty)
        for (final (_, coord) in widget.reports) coord,
    ];
    widget.controller.rotate(0);
    if (locations.isEmpty) {
      widget.controller.move(widget.position, 13);
    } else {
      widget.controller.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(locations),
          // Space for rim controls, names, and the marker touch targets.
          padding: const EdgeInsets.fromLTRB(40, 48, 40, 56),
          maxZoom: 15,
        ),
      );
    }
    _lastOverview = widget.controller.camera;
    _framedDestinations = widget.points.isNotEmpty;
  }

  @override
  void didUpdateWidget(AtlasMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final filterChanged =
        oldWidget.destinationFilter != widget.destinationFilter;
    if (filterChanged || (!_framedDestinations && widget.points.isNotEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (filterChanged || !_framedDestinations)) _overview();
      });
    }
  }

  void _onMapEvent(MapEvent event) {
    // Preserve a deliberately zoomed/panned view across window resizes.
    if (event is MapEventNonRotatedSizeChange &&
        event.camera.center == _lastOverview?.center &&
        event.camera.zoom == _lastOverview?.zoom &&
        event.camera.rotation == _lastOverview?.rotation) {
      _overview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final token = EnvConfig.mapboxAccessToken;
    final revision = _layerRevision;
    final reference = widget.position == kPurwokertoFallbackPosition;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= _wideControlWidth;
                return FlutterMap(
                  mapController: widget.controller,
                  options: MapOptions(
                    initialCenter: kPurwokertoFallbackPosition,
                    initialZoom: 13,
                    minZoom: 2,
                    maxZoom: 19,
                    backgroundColor: colors.surfaceWarm,
                    onMapReady: () {
                      if (!mounted) return;
                      _ready = true;
                      _overview();
                    },
                    onMapEvent: _onMapEvent,
                  ),
                  children: [
                    if (_streets)
                      TileLayer(
                        urlTemplate: token.isEmpty
                            ? 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
                            : 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}?access_token=$token',
                        fallbackUrl: token.isEmpty
                            ? null
                            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'id.zerosampah.mobile',
                        maxNativeZoom: 19,
                        errorTileCallback: (_, _, _) {
                          if (_tileError) return;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted &&
                                revision == _layerRevision &&
                                !_tileError) {
                              setState(() => _tileError = true);
                            }
                          });
                        },
                      )
                    else
                      const OfflineAtlasLayer(),
                    AtlasMarkerLayer(
                      points: widget.points,
                      numbers: widget.numbers,
                      position: widget.position,
                      reports: widget.reports,
                      onPoint: widget.onPoint,
                      onReport: widget.onReport,
                      offline: !_streets,
                      reference: reference,
                      wideControls: wide,
                    ),
                    IgnorePointer(
                      child: Scalebar(
                        alignment: Alignment.bottomLeft,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        textStyle: text.labelSmall!.copyWith(
                          color: colors.textPrimary,
                          backgroundColor: colors.surfaceWarm,
                        ),
                        lineColor: colors.textPrimary,
                        strokeWidth: 1.5,
                        length: ScalebarLength.s,
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.xs,
                      top: AppSpacing.xs,
                      child: _Compass(
                        onNorth: () => widget.controller.rotate(0),
                      ),
                    ),
                    Positioned(
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                      child: Material(
                        color: colors.surfaceCard,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular(AppRadius.xs),
                          side: BorderSide(
                            color: colors.isHighContrast
                                ? colors.textPrimary
                                : colors.textMuted.withValues(alpha: .45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (wide)
                              for (final delta in [-1, 1])
                                IconButton(
                                  tooltip: delta < 0
                                      ? 'Perkecil peta'
                                      : 'Perbesar peta',
                                  onPressed: () => _zoomBy(delta.toDouble()),
                                  icon: Icon(
                                    delta < 0 ? Icons.remove : Icons.add,
                                    size: 19,
                                  ),
                                ),
                            IconButton(
                              tooltip: 'Tampilkan semua penanda',
                              onPressed: () => _overview(includeReports: true),
                              icon: const Icon(
                                Icons.fit_screen_outlined,
                                size: 21,
                              ),
                            ),
                            IconButton(
                              tooltip: reference
                                  ? 'Pusatkan ke titik acuan kampus'
                                  : 'Pusatkan ke lokasiku',
                              onPressed: () =>
                                  widget.controller.move(widget.position, 14),
                              icon: const Icon(
                                Icons.my_location_outlined,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          ColoredBox(
            color: colors.isHighContrast
                ? colors.surfaceCard
                : colors.surfaceWarm,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxWidth + 2 * AppSpacing.sm <
                          _wideControlWidth;
                      return PopupMenuButton<_MapAction>(
                        tooltip: 'Pilih tampilan peta',
                        initialValue: _streets
                            ? _MapAction.streets
                            : _MapAction.offline,
                        onSelected: _selectMapAction,
                        itemBuilder: (_) => [
                          CheckedPopupMenuItem(
                            value: _MapAction.offline,
                            checked: !_streets,
                            child: const Text('Peta offline'),
                          ),
                          CheckedPopupMenuItem(
                            value: _MapAction.streets,
                            checked: _streets,
                            child: const Text('Peta jalan online'),
                          ),
                          if (compact) ...[
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                              value: _MapAction.zoomIn,
                              child: Text('Perbesar peta'),
                            ),
                            const PopupMenuItem(
                              value: _MapAction.zoomOut,
                              child: Text('Perkecil peta'),
                            ),
                          ],
                        ],
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.layers_outlined,
                                size: 17,
                                color: colors.onSuccessContainer,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Text(
                                _streets ? 'Jalan' : 'Offline',
                                style: text.labelLarge,
                              ),
                              const Icon(Icons.expand_more, size: 17),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      _streets && token.isNotEmpty
                          ? '© Mapbox · © OpenStreetMap contributors'
                          : '© OpenStreetMap contributors',
                      style: text.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: colors.borderSubtle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: widget.legend,
          ),
          if (_streets && _tileError)
            InfoBanner(
              'Peta jalan belum termuat.',
              tone: StatusTone.warning,
              action: TextButton(
                onPressed: () => _setStreets(false),
                child: const Text('Gunakan peta offline'),
              ),
            ),
        ],
      ),
    );
  }
}

class _Compass extends StatelessWidget {
  const _Compass({required this.onNorth});
  final VoidCallback onNorth;

  @override
  Widget build(BuildContext context) {
    final rotation = MapCamera.of(context).rotationRad;
    final colors = context.semanticColors;
    return IconButton(
      tooltip: 'Arahkan peta ke utara',
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceCard,
        side: BorderSide(color: colors.textMuted.withValues(alpha: .5)),
        fixedSize: const Size.square(kMinInteractiveDimension),
      ),
      onPressed: onNorth,
      icon: Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size(21, 27),
          painter: _NorthNeedle(colors.onSuccessContainer, colors.surfaceCard),
        ),
      ),
    );
  }
}

/// A two-ended compass needle retains its direction when viewed in grayscale.
class _NorthNeedle extends CustomPainter {
  const _NorthNeedle(this.ink, this.paper);
  final Color ink, paper;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = Offset(size.width / 2, size.height / 2);
    final outline = Path()
      ..moveTo(middle.dx, 1)
      ..lineTo(middle.dx + 5, middle.dy)
      ..lineTo(middle.dx, size.height - 1)
      ..lineTo(middle.dx - 5, middle.dy)
      ..close();
    final pen = Paint()..color = paper;
    canvas.drawPath(outline, pen);
    pen.color = ink;
    canvas.drawPath(
      Path()
        ..moveTo(middle.dx, 1)
        ..lineTo(middle.dx + 5, middle.dy)
        ..lineTo(middle.dx - 5, middle.dy)
        ..close(),
      pen,
    );
    pen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(outline, pen);
  }

  @override
  bool shouldRepaint(_NorthNeedle oldDelegate) =>
      ink != oldDelegate.ink || paper != oldDelegate.paper;
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/widgets/responsive_content_shell.dart';
import '../../core/widgets/ui_kit.dart';
import '../deposit/deposit_hub_screen.dart';
import '../reports/report_service.dart';
import 'drop_point_models.dart';
import 'drop_point_service.dart';
import 'widgets/atlas_directory.dart';
import 'widgets/atlas_map.dart';
import 'widgets/atlas_masthead.dart';
import 'widgets/atlas_material_sheet.dart';
import 'widgets/drop_point_detail_sheet.dart';
import 'widgets/map_legend_bar.dart';

final mapReportsProvider = reportsProvider;

class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  final _controller = MapController();
  final _mapKey = GlobalKey();
  bool _bank = true, _processing = true, _reports = true;
  WasteStreamCategory? _material;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LatLng? _location(String value) {
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      return null;
    }
    return LatLng(lat, lng);
  }

  void _refresh() {
    ref.invalidate(dropPointsProvider);
    ref.invalidate(currentLocationProvider);
    ref.invalidate(reportsProvider);
  }

  void _chooseMaterial(List<DropPoint> points) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => AtlasMaterialSheet(
        points: points,
        selected: _material,
        onSelected: (category) {
          setState(() => _material = category);
          Navigator.pop(sheet);
        },
      ),
    );
  }

  void _details(DropPoint point, int number) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => DropPointDetailSheet(
        point: point,
        markerNumber: number,
        preferredMaterial: _material,
        onDeposit: () {
          Navigator.pop(sheet);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DepositHubScreen(initialDropPointId: point.id),
            ),
          );
        },
      ),
    );
  }

  void _reportDetails(Report report) {
    final (status, tone) = switch (report.status) {
      'validated' => ('Sudah divalidasi', StatusTone.success),
      'rejected' => ('Laporan ditolak', StatusTone.danger),
      _ => ('Menunggu validasi', StatusTone.warning),
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.sheetPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.warning_rounded,
                    color: sheet.semanticColors.danger,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      report.isDemo
                          ? 'Laporan sampah liar · Simulasi'
                          : 'Laporan sampah liar',
                      style: Theme.of(sheet).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              Semantics(
                headingLevel: 2,
                child: Text(
                  report.wasteType,
                  style: Theme.of(sheet).textTheme.displaySmall!.copyWith(
                    fontFamily: 'DM Serif Text',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              StatusBadge(status, Icons.flag_outlined, tone: tone),
              const Divider(),
              LabelValueRow(
                label: const Text('Perkiraan jumlah'),
                value: Text(report.amount),
              ),
              LabelValueRow(
                label: const Text('Koordinat'),
                value: SelectableText(report.location),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nearest = ref.watch(nearestDropPointsProvider);
    final position =
        ref.watch(currentLocationProvider).asData?.value ??
        kPurwokertoFallbackPosition;
    final points =
        nearest.asData?.value ??
        (<DropPoint>[...?ref.watch(dropPointsProvider).asData?.value]..sort(
          (a, b) => a
              .distanceKmFrom(position.latitude, position.longitude)
              .compareTo(
                b.distanceKmFrom(position.latitude, position.longitude),
              ),
        ));
    final reports =
        ref.watch(reportsProvider).asData?.value ?? const <Report>[];
    final numbers = {for (final (i, point) in points.indexed) point.id: i + 1};
    final enabledPoints = points
        .where((p) => p.type == 'bank_sampah' ? _bank : _processing)
        .toList();
    final visible = [
      for (final point in enabledPoints)
        if (_material == null || point.acceptedCategories.contains(_material))
          point,
    ];
    final visibleReports = [
      if (_reports)
        for (final report in reports)
          if (_location(report.location) case final LatLng coord)
            (report, coord),
    ];
    final header = AtlasMasthead(
      material: _material,
      onChooseMaterial: enabledPoints.isEmpty && _material == null
          ? null
          : () => _chooseMaterial(enabledPoints),
      simulated:
          EnvConfig.isDemoMode ||
          (points.isNotEmpty && points.every((p) => p.isDemo)),
    );
    final legend = MapLegendBar(
      bank: _bank,
      processing: _processing,
      reports: _reports,
      onBank: (v) => setState(() => _bank = v),
      onProcessing: (v) => setState(() => _processing = v),
      onReports: (v) => setState(() => _reports = v),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;

    Widget? state;
    if (points.isEmpty && nearest.isLoading) {
      state = const SkeletonCardList();
    } else if (points.isEmpty && nearest.hasError) {
      state = AppErrorView('Tujuan belum dapat dimuat.', onRetry: _refresh);
    } else if (points.isEmpty) {
      state = const AppEmptyView(
        'Belum ada tujuan setoran',
        'Lokasi akan muncul di sini saat tersedia.',
        icon: Icons.place_outlined,
      );
    } else if (visible.isEmpty) {
      state = AppEmptyView(
        'Tidak ada tujuan yang cocok',
        _material != null && enabledPoints.isNotEmpty
            ? 'Belum ada lokasi di pilihan ini yang menerima ${_material!.label}.'
            : 'Pilih bank sampah atau tempat pengolahan untuk melihat tujuan setoran.',
        icon: Icons.layers_outlined,
        action: TextButton(
          onPressed: () => setState(() {
            _bank = true;
            _processing = true;
            _material = null;
          }),
          child: const Text('Reset filter'),
        ),
      );
    }

    final directory = <Widget>[
      SliverToBoxAdapter(
        child: AtlasDirectoryHeader(
          count: visible.length,
          referenceLocation: position == kPurwokertoFallbackPosition,
          onRefresh: _refresh,
        ),
      ),
      if (state != null) SliverToBoxAdapter(child: state),
      SliverList.builder(
        itemCount: visible.length,
        itemBuilder: (_, index) {
          final point = visible[index];
          final number = numbers[point.id]!;
          return AtlasDestinationRow(
            point: point,
            number: number,
            material: _material,
            distance: formatDistance(
              point.distanceKmFrom(position.latitude, position.longitude),
            ),
            onTap: () {
              if (_mapKey.currentContext != null) {
                _controller.move(LatLng(point.latitude, point.longitude), 15);
              }
              _details(point, number);
            },
          );
        },
      ),
    ];

    return Scaffold(
      appBar: ModalRoute.of(context)?.impliesAppBarDismissal == true
          ? AppBar(toolbarHeight: kMinInteractiveDimension)
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final spread =
                bounds.maxWidth >= (largeText ? 1150 : 870) &&
                bounds.maxHeight >= 510;
            AtlasMap map(double height) => AtlasMap(
              key: _mapKey,
              controller: _controller,
              height: height,
              position: position,
              destinationFilter: (
                bank: _bank,
                processing: _processing,
                material: _material,
              ),
              points: visible,
              numbers: numbers,
              reports: visibleReports,
              onPoint: (point) => _details(point, numbers[point.id]!),
              onReport: _reportDetails,
              legend: legend,
            );
            const padding = EdgeInsets.symmetric(horizontal: AppSpacing.md);
            return ResponsiveContentShell(
              maxWidth: spread ? 1180 : 720,
              child: spread
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.xl,
                              AppSpacing.lg,
                              AppSpacing.xl,
                              0,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: LayoutBuilder(
                                    builder: (context, pane) {
                                      // Reserve a row each for sources and filters.
                                      // Keep the pane scrollable if enlarged text wraps.
                                      const footer =
                                          2 * kMinInteractiveDimension + 1;
                                      return SingleChildScrollView(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.md,
                                        ),
                                        child: map(
                                          (pane.maxHeight -
                                                  footer -
                                                  AppSpacing.md)
                                              .clamp(282.0, 560.0),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xxl),
                                Expanded(
                                  flex: 2,
                                  child: CustomScrollView(slivers: directory),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: header),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.md,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: map(
                              largeText || bounds.maxWidth < 360 ? 282 : 304,
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: padding,
                          sliver: SliverMainAxisGroup(slivers: directory),
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppSpacing.xl),
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

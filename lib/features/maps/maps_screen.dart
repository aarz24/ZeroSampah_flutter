import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/config/env_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_layout.dart';
import '../deposit/deposit_hub_screen.dart';
import '../reports/report_service.dart';
import 'drop_point_models.dart';
import 'drop_point_service.dart';

final mapReportsProvider = reportsProvider;

class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});
  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  final _controller = MapController();
  bool _bank = true, _processing = true, _reports = true, _tileError = false;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LatLng? _location(String value) {
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0].trim()),
        lng = double.tryParse(parts[1].trim());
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

  void _details(DropPoint point) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              point.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text('${point.typeLabel} / ${point.openingHours}'),
            Text(point.address),
            if (point.isDemo)
              Text(
                point.sourceNote ??
                    'Data simulasi; konfirmasi layanan dan jadwal sebelum datang.',
              ),
            const SizedBox(height: 12),
            const Text(
              'Jenis diterima dan harga per kg',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final category in point.acceptedCategories)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '${category.label}: ${formatRupiah(point.pricePerKg[category] ?? 0)} / ${point.pointsPerKg[category] ?? 0} poin',
                ),
              ),
            if (point.phone != null) SelectableText('Kontak: ${point.phone}'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  this.context,
                  MaterialPageRoute(
                    builder: (_) =>
                        DepositHubScreen(initialDropPointId: point.id),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Setor ke sini'),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final points =
        ref.watch(nearestDropPointsProvider).asData?.value ??
        ref.watch(dropPointsProvider).asData?.value ??
        const <DropPoint>[];
    final position =
        ref.watch(currentLocationProvider).asData?.value ??
        kPurwokertoFallbackPosition;
    final reports =
        ref.watch(reportsProvider).asData?.value ?? const <Report>[];
    final visible = points.where(
      (p) => p.type == 'bank_sampah' ? _bank : _processing,
    );
    final token = EnvConfig.mapboxAccessToken;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta drop-point'),
        actions: [
          IconButton(
            tooltip: 'Perbarui peta dan lokasi',
            onPressed: () {
              ref.invalidate(dropPointsProvider);
              ref.invalidate(currentLocationProvider);
              ref.invalidate(reportsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageLayout(
        maxWidth: 1000,
        children: [
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Bank sampah'),
                selected: _bank,
                onSelected: (v) => setState(() => _bank = v),
              ),
              FilterChip(
                label: const Text('KSM / TPST / PDU'),
                selected: _processing,
                onSelected: (v) => setState(() => _processing = v),
              ),
              FilterChip(
                label: const Text('Sampah liar'),
                selected: _reports,
                onSelected: (v) => setState(() => _reports = v),
              ),
            ],
          ),
          SizedBox(
            height: 300,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: FlutterMap(
                mapController: _controller,
                options: const MapOptions(
                  initialCenter: kPurwokertoFallbackPosition,
                  initialZoom: 12,
                ),
                children: [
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
                      if (!_tileError) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _tileError = true);
                        });
                      }
                    },
                  ),
                  MarkerLayer(
                    markers: [
                      for (final p in visible)
                        Marker(
                          point: LatLng(p.latitude, p.longitude),
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: p.name,
                            onPressed: () => _details(p),
                            icon: Icon(
                              p.type == 'bank_sampah'
                                  ? Icons.savings
                                  : Icons.recycling,
                              color: p.type == 'bank_sampah'
                                  ? AppColors.green700
                                  : Colors.blue.shade700,
                              size: 34,
                            ),
                          ),
                        ),
                      if (_reports)
                        for (final r in reports)
                          if (_location(r.location) != null)
                            Marker(
                              point: _location(r.location)!,
                              width: 48,
                              height: 48,
                              child: IconButton(
                                tooltip:
                                    'Laporan ${r.wasteType}${r.isDemo ? ' simulasi' : ''}',
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(r.wasteType),
                                    content: Text(
                                      '${r.amount}\n${r.isDemo
                                          ? 'Laporan simulasi'
                                          : r.status == 'validated'
                                          ? 'Sudah divalidasi'
                                          : 'Menunggu validasi'}',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Tutup'),
                                      ),
                                    ],
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.location_on,
                                  color: Colors.red,
                                  size: 34,
                                ),
                              ),
                            ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          token.isEmpty
                              ? '\u00a9 OpenStreetMap contributors'
                              : '\u00a9 Mapbox / \u00a9 OpenStreetMap contributors',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Text(
            '\u00a9 OpenStreetMap contributors / peta dasar memerlukan internet.',
          ),
          if (token.isNotEmpty) const Text('\u00a9 Mapbox'),
          if (_tileError)
            const Text(
              'Peta dasar belum termuat. Daftar tujuan tetap dapat digunakan di bawah.',
            ),
          const SizedBox(height: 12),
          const Text(
            'Tujuan terdekat',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Jarak lurus menggunakan GPS yang tersedia, atau titik acuan kampus saat lokasi belum tersedia. Data simulasi perlu dikonfirmasi sebelum berkunjung.',
          ),
          for (final point in visible)
            Card(
              child: ListTile(
                title: Text(point.name),
                subtitle: Text(
                  '${point.typeLabel} / ${point.distanceKmFrom(position.latitude, position.longitude).toStringAsFixed(1)} km\n${point.openingHours}${point.isDemo ? ' / Simulasi' : ''}',
                ),
                onTap: () => _details(point),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          if (points.isEmpty) const Text('Sedang memuat daftar tujuan...'),
        ],
      ),
    );
  }
}

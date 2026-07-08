import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../reports/report_service.dart';

// Create a FutureProvider to fetch reports
final mapReportsProvider = FutureProvider<List<Report>>((ref) async {
  return ref.watch(reportServiceProvider).getReports();
});

class MapsScreen extends ConsumerWidget {
  const MapsScreen({super.key});

  LatLng? _parseLocation(String locationStr) {
    try {
      final parts = locationStr.split(',');
      if (parts.length == 2) {
        final lat = double.parse(parts[0].trim());
        final lng = double.parse(parts[1].trim());
        return LatLng(lat, lng);
      }
    } catch (e) {
      // Ignore parse errors for invalid location formats
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsyncValue = ref.watch(mapReportsProvider);
    final mapboxToken = dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Waste Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.refresh(mapReportsProvider),
          ),
        ],
      ),
      body: reportsAsyncValue.when(
        data: (reports) {
          final markers = reports.map((report) {
            final latLng = _parseLocation(report.location);
            if (latLng == null) return null;

            return Marker(
              point: latLng,
              width: 80,
              height: 80,
              child: GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => _buildReportDetails(report),
                  );
                },
                child: const Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 40,
                ),
              ),
            );
          }).whereType<Marker>().toList();

          return FlutterMap(
            options: MapOptions(
              initialCenter: const LatLng(-6.200000, 106.816666), // Default Jakarta
              initialZoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate: "https://api.mapbox.com/styles/v1/mapbox/streets-v11/tiles/{z}/{x}/{y}?access_token=$mapboxToken",
                userAgentPackageName: 'com.example.zerosampah',
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildReportDetails(Report report) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Waste Type: ${report.wasteType}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Amount: ${report.amount}'),
          Text('Status: ${report.status}'),
          if (report.imageUrl != null && report.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                report.imageUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Text('Could not load image'),
              ),
            ),
          ]
        ],
      ),
    );
  }
}

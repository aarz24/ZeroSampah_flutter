import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/supabase/supabase_client_provider.dart';

final reportRevisionProvider = NotifierProvider<ReportRevisionNotifier, int>(
  ReportRevisionNotifier.new,
);

class ReportRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

final Provider<ReportService> reportServiceProvider = Provider<ReportService>(
  (ref) => ReportService(
    client: ref.watch(supabaseClientProvider),
    userId: ref.watch(userProfileProvider.select((p) => p.id)),
    submitAction: (action) =>
        ref.read(offlineQueueProvider.notifier).sendOrQueue(action),
    onChanged: () => ref.read(reportRevisionProvider.notifier).changed(),
  ),
);
final reportsProvider = FutureProvider<List<Report>>((ref) {
  ref.watch(reportRevisionProvider);
  return ref.watch(reportServiceProvider).getReports();
});

class ReportService {
  ReportService({
    required this.client,
    required this.userId,
    required this.onChanged,
    required this.submitAction,
  });
  final SupabaseClient? client;
  final String userId;
  final void Function() onChanged;
  final Future<Object?> Function(OfflineAction action) submitAction;
  final List<Report> _local = [];
  Future<void> submitReport({
    required String userId,
    required String location,
    required String wasteType,
    required String amount,
    required String imageUrl,
    String? afterImageUrl,
    Map<String, dynamic>? verificationResult,
    String? clientRequestId,
  }) async {
    if (userId != this.userId || userId.isEmpty) {
      throw StateError('Sesi pengguna tidak sesuai.');
    }
    final key = clientRequestId ?? const Uuid().v4();
    if (EnvConfig.isDemoMode) {
      if (!_local.any((r) => r.id == key)) {
        _local.insert(
          0,
          Report(
            id: key,
            location: location,
            wasteType: wasteType,
            amount: amount,
            status:
                afterImageUrl != null &&
                    verificationResult?['metadataEvidence']?['passed'] ==
                        true &&
                    verificationResult?['sameLocation'] == true &&
                    verificationResult?['wasteRemoved'] == true
                ? 'validated'
                : 'pending',
            imageUrl: imageUrl,
            isDemo: true,
          ),
        );
      }
      onChanged();
      return;
    }
    if (client == null) {
      throw StateError('Backend belum tersedia. Laporan belum dikirim.');
    }
    final coords = location.split(',');
    final lat = coords.length == 2 ? double.tryParse(coords[0].trim()) : null;
    final lng = coords.length == 2 ? double.tryParse(coords[1].trim()) : null;
    // AI evidence is stored for review, never used as client authority for points.
    await submitAction(
      OfflineAction(
        id: key,
        userId: userId,
        kind: OfflineActionKind.report,
        payload: {
          'location': location,
          'waste_type': wasteType,
          'amount': amount,
          'image_url': imageUrl,
          'after_image_url': afterImageUrl,
          'verification_result': verificationResult,
          if (lat != null &&
              lng != null &&
              lat.isFinite &&
              lng.isFinite &&
              lat.abs() <= 90 &&
              lng.abs() <= 180)
            'latitude': lat,
          if (lat != null &&
              lng != null &&
              lat.isFinite &&
              lng.isFinite &&
              lat.abs() <= 90 &&
              lng.abs() <= 180)
            'longitude': lng,
        },
      ),
    );
    onChanged();
  }

  Future<List<Report>> getReports() async {
    if (EnvConfig.isDemoMode) return [..._local, ..._sampleReports];
    if (client == null) return _sampleReports;
    try {
      return (await client!
              .from('reports')
              .select()
              .order('created_at', ascending: false)
              .limit(100))
          .map(Report.fromJson)
          .toList();
    } catch (_) {
      return _sampleReports;
    }
  }
}

class Report {
  const Report({
    required this.id,
    required this.location,
    required this.wasteType,
    required this.amount,
    required this.status,
    this.imageUrl,
    this.isDemo = false,
  });
  final String id, location, wasteType, amount, status;
  final String? imageUrl;
  final bool isDemo;
  factory Report.fromJson(Map<String, dynamic> row) => Report(
    id: row['id'].toString(),
    location: row['location'] as String,
    wasteType: row['waste_type'] as String,
    amount: row['amount'] as String,
    status: row['status'] as String,
    imageUrl: row['image_url'] as String?,
  );
}

const _sampleReports = [
  Report(
    id: 'demo-report-1',
    location: '-7.4215, 109.2410',
    wasteType: 'Plastik',
    amount: '1 kantong (simulasi)',
    status: 'pending',
    isDemo: true,
  ),
];

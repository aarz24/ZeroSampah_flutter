import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/data/banyumas_seed_data.dart';
import '../../core/supabase/supabase_client_provider.dart';
import 'drop_point_models.dart';

final dropPointsProvider =
    AsyncNotifierProvider<DropPointNotifier, List<DropPoint>>(
      DropPointNotifier.new,
    );

class DropPointNotifier extends AsyncNotifier<List<DropPoint>> {
  @override
  Future<List<DropPoint>> build() async {
    final client = ref.watch(supabaseClientProvider);
    if (client == null) return List.of(banyumasDropPoints);
    try {
      final rows = await client
          .from('drop_points')
          .select('*,price_list(*)')
          .eq('is_active', true);
      return rows.map(DropPoint.fromJson).toList();
    } catch (_) {
      return List.of(banyumasDropPoints);
    }
  }

  Future<void> updatePrice(
    String dropPointId,
    WasteStreamCategory category,
    int rupiah,
  ) async {
    if (rupiah < 0 || rupiah > 10000000) {
      throw ArgumentError('Harga tidak valid.');
    }
    final current = state.asData?.value ?? await future;
    final point = current.firstWhere((d) => d.id == dropPointId);
    if (!point.acceptedCategories.contains(category)) {
      throw StateError('Kategori tidak diterima.');
    }
    if (!EnvConfig.isDemoMode) {
      final profile = ref.read(userProfileProvider);
      final client = ref.read(supabaseClientProvider);
      if (client == null) throw StateError('Backend belum tersedia.');
      if (profile.role != AppUserRole.operatorDropPoint ||
          profile.managedDropPointId != dropPointId) {
        throw StateError(
          'Hanya operator drop-point ini yang dapat mengubah harga.',
        );
      }
      final rows = await client
          .from('price_list')
          .update({
            'rp_per_kg': rupiah,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('drop_point_id', dropPointId)
          .eq('category_id', category.id)
          .select('id');
      if (rows.isEmpty) throw StateError('Perubahan harga tidak diizinkan.');
    }
    state = AsyncData([
      for (final d in current)
        if (d.id == dropPointId) d.withPrice(category, rupiah) else d,
    ]);
  }
}

const kPurwokertoFallbackPosition = LatLng(-7.4353, 109.2491);
final currentLocationProvider = FutureProvider<LatLng>((ref) async {
  try {
    return await (() async {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return kPurwokertoFallbackPosition;
      }
      final p = await Geolocator.getCurrentPosition();
      return LatLng(p.latitude, p.longitude);
    })().timeout(
      const Duration(seconds: 4),
      onTimeout: () => kPurwokertoFallbackPosition,
    );
  } catch (_) {
    return kPurwokertoFallbackPosition;
  }
});
final nearestDropPointsProvider = FutureProvider<List<DropPoint>>((ref) async {
  final pendingPoints = ref.watch(dropPointsProvider.future);
  final pendingPosition = ref.watch(currentLocationProvider.future);
  final points = await pendingPoints;
  final position = await pendingPosition;
  return [...points]..sort(
    (a, b) => a
        .distanceKmFrom(position.latitude, position.longitude)
        .compareTo(b.distanceKmFrom(position.latitude, position.longitude)),
  );
});

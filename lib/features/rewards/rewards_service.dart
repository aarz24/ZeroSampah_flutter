import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/env_config.dart';
import '../../core/supabase/supabase_client_provider.dart';
import 'reward_catalog.dart';
export 'reward_catalog.dart';

final rewardsCatalogProvider = FutureProvider<List<Reward>>((ref) async {
  if (EnvConfig.isDemoMode) return rewardCatalog;
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Katalog live belum tersedia.');
  final rows = await client
      .from('reward_catalog')
      .select()
      .eq('is_active', true);
  return rows.map((row) {
    final info = rewardCatalog.where((r) => r.id == row['id']).firstOrNull;
    return Reward(
      id: row['id'] as String,
      title: row['title'] as String,
      pointsCost: (row['points_cost'] as num).toInt(),
      description: info?.description ?? 'Hadiah simulasi MVP',
      category: info?.category ?? RewardCategory.eco,
      emoji: info?.emoji ?? '?',
      partner: info?.partner,
    );
  }).toList();
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../home/user_stats_service.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.userName,
    required this.points,
    this.isDemo = false,
  });
  final String userName;
  final int points;
  final bool isDemo;
}

final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  final points = ref.watch(pointsBalanceProvider);
  final user = ref.watch(userProfileProvider);
  final client = ref.watch(supabaseClientProvider);
  if (!EnvConfig.isDemoMode && client != null) {
    try {
      final rows = await client
          .from('v_individual_leaderboard')
          .select()
          .order('points_balance', ascending: false)
          .limit(100);
      return rows
          .map(
            (r) => LeaderboardEntry(
              userName: r['display_name'] as String,
              points: (r['points_balance'] as num).toInt(),
              isDemo: r['is_demo'] == true,
            ),
          )
          .toList();
    } catch (_) {
      /* The visible fallback is labelled simulation. */
    }
  }
  final entries = [
    const LeaderboardEntry(
      userName: 'Sari (simulasi)',
      points: 280,
      isDemo: true,
    ),
    const LeaderboardEntry(
      userName: 'Darto (simulasi)',
      points: 240,
      isDemo: true,
    ),
    const LeaderboardEntry(
      userName: 'Budi (simulasi)',
      points: 160,
      isDemo: true,
    ),
    if (EnvConfig.isDemoMode)
      LeaderboardEntry(
        userName: '${user.name} (kamu)',
        points: points,
        isDemo: true,
      ),
  ];
  entries.sort((a, b) => b.points.compareTo(a.points));
  return entries;
});
final communityMembershipServiceProvider = Provider<CommunityMembershipService>(
  (ref) => CommunityMembershipService(ref),
);

class CommunityMembershipService {
  const CommunityMembershipService(this.ref);
  final Ref ref;
  Future<void> join(String id, String name) async {
    final userId = ref.read(userProfileProvider).id;
    if (userId.isEmpty) throw StateError('Masuk terlebih dahulu.');
    if (!EnvConfig.isDemoMode) {
      final client = ref.read(supabaseClientProvider);
      if (client == null) throw StateError('Backend belum terhubung.');
      final rows = await client
          .from('profiles')
          .update({'community_id': id})
          .eq('id', userId)
          .select('id');
      if (rows.isEmpty) throw StateError('Profil belum tersedia.');
    }
    if (!ref.mounted || ref.read(userProfileProvider).id != userId) return;
    ref.read(selectedCommunityProvider.notifier).select(id, name);
    ref.invalidate(savedCommunityProvider);
    ref.invalidate(communityImpactProvider);
  }
}

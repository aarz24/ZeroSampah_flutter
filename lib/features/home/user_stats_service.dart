import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/data/banyumas_seed_data.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../impact/impact_models.dart';
export '../impact/impact_models.dart';

DateTime weekStart(DateTime date) {
  final wib = date.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(
    wib.year,
    wib.month,
    wib.day,
  ).subtract(Duration(days: wib.weekday - 1, hours: 7));
}

PersonalImpactStats calculatePersonalImpact(
  List<DepositTicket> tickets,
  int balance, {
  DateTime? now,
  bool isFallback = false,
}) {
  final verified = tickets
      .where((t) => t.status == DepositStatus.verified)
      .toList();
  double kg = 0, organic = 0, recyclable = 0, co2 = 0;
  var rp = 0;
  final organicWeeks = List<double>.filled(7, 0),
      recyclingWeeks = List<double>.filled(7, 0);
  final weeks = <int>{};
  final currentWeek = weekStart(now ?? DateTime.now());
  for (final ticket in verified) {
    kg += ticket.totalWeightKg;
    co2 += ticket.totalCo2eKg;
    rp += ticket.totalRp;
    final week =
        currentWeek
            .difference(weekStart(ticket.verifiedAt ?? ticket.createdAt))
            .inDays ~/
        7;
    if (week >= 0) weeks.add(week);
    for (final i in ticket.items) {
      final weight = i.actualWeightKg ?? 0;
      if (i.category.isOrganic) {
        organic += weight;
        if (week >= 0 && week < 7) organicWeeks[6 - week] += weight;
      } else if (i.category.isSellable) {
        recyclable += weight;
        if (week >= 0 && week < 7) recyclingWeeks[6 - week] += weight;
      }
    }
  }
  var streak = 0;
  var index = weeks.contains(0) ? 0 : 1;
  while (weeks.contains(index)) {
    streak++;
    index++;
  }
  return PersonalImpactStats(
    pointsBalance: balance,
    rupiahBalance: rp,
    totalDivertedKg: kg,
    organicDivertedKg: organic,
    recyclableDivertedKg: recyclable,
    totalCo2eSavedKg: co2,
    depositsCount: verified.length,
    weeklyStreak: streak,
    weeklyOrganicKg: organicWeeks,
    weeklyRecyclableKg: recyclingWeeks,
    isFallback: isFallback,
  );
}

final personalImpactProvider = FutureProvider<PersonalImpactStats>((ref) async {
  final user = ref.watch(userProfileProvider).id;
  final tickets = ref
      .watch(depositsProvider)
      .where((t) => t.userId == user)
      .toList();
  final balance = ref.watch(pointsBalanceProvider);
  final client = ref.watch(supabaseClientProvider);
  final local = calculatePersonalImpact(
    tickets,
    balance,
    isFallback: !EnvConfig.isDemoMode,
  );
  if (EnvConfig.isDemoMode || client == null || user.isEmpty) return local;
  try {
    final row = await client
        .from('v_user_impact')
        .select()
        .eq('user_id', user)
        .maybeSingle();
    if (row == null) return local;
    double value(String key) => (row[key] as num?)?.toDouble() ?? 0;
    return PersonalImpactStats(
      pointsBalance: value('points_balance').toInt(),
      rupiahBalance: value('total_rp').toInt(),
      totalDivertedKg: value('total_weight_kg'),
      totalCo2eSavedKg: value('total_co2e_kg'),
      organicDivertedKg: value('organik_weight_kg'),
      recyclableDivertedKg: value('recyclable_weight_kg'),
      depositsCount: value('deposits_count').toInt(),
      reportsCount: value('reports_count').toInt(),
      verifiedCleanupsCount: value('verified_cleanups_count').toInt(),
      weeklyStreak: local.weeklyStreak,
      weeklyOrganicKg: local.weeklyOrganicKg,
      weeklyRecyclableKg: local.weeklyRecyclableKg,
    );
  } catch (_) {
    return local;
  }
});
final communityImpactProvider = FutureProvider<List<CommunityImpactStats>>((
  ref,
) async {
  final client = ref.watch(supabaseClientProvider);
  final profile = ref.watch(userProfileProvider);
  final tickets = ref.watch(depositsProvider);
  if (client != null && !EnvConfig.isDemoMode) {
    try {
      final rows = await client.from('v_community_leaderboard').select();
      final weekly = await client.from('v_community_weekly').select();
      return _rank([
        for (final row in rows)
          CommunityImpactStats(
            id: row['community_id'] as String,
            communityName: row['name'] as String,
            totalCommunityKg: (row['total_weight_kg'] as num).toDouble(),
            totalCommunityCo2eKg: (row['total_co2e_kg'] as num).toDouble(),
            organicKg: (row['organik_weight_kg'] as num).toDouble(),
            memberCount: (row['population_estimate'] as num).toInt(),
            activeHouseholds: (row['active_depositors'] as num).toInt(),
            isDemo: row['is_demo'] == true,
            weeklyKgTrend: [
              for (var i = 6; i >= 0; i--)
                weekly
                    .where(
                      (w) =>
                          w['community_id'] == row['community_id'] &&
                          weekStart(DateTime.now())
                                      .difference(
                                        DateTime.parse(
                                          w['week_start'] as String,
                                        ),
                                      )
                                      .inDays ~/
                                  7 ==
                              i,
                    )
                    .fold<double>(
                      0,
                      (n, w) => n + (w['total_kg'] as num).toDouble(),
                    ),
            ],
          ),
      ]);
    } catch (_) {
      /* Clearly marked sample aggregates, never unlabelled live values. */
    }
  }
  final personal = EnvConfig.isDemoMode
      ? calculatePersonalImpact(
          tickets.where((t) => t.userId == profile.id).toList(),
          0,
        )
      : const PersonalImpactStats();
  return _rank([
    for (final c in banyumasCommunities)
      CommunityImpactStats(
        id: c.id,
        communityName: c.name,
        totalCommunityKg:
            c.totalKg +
            (c.id == profile.communityId ? personal.totalDivertedKg : 0),
        totalCommunityCo2eKg:
            c.co2eSavedKg +
            (c.id == profile.communityId ? personal.totalCo2eSavedKg : 0),
        organicKg:
            c.organikKg +
            (c.id == profile.communityId ? personal.organicDivertedKg : 0),
        memberCount: c.memberCount,
        activeHouseholds:
            c.activeDepositors +
            (c.id == profile.communityId && personal.depositsCount > 0 ? 1 : 0),
        isDemo: true,
        weeklyKgTrend: [
          for (var i = 0; i < 7; i++)
            (i == 6 - ((banyumasCommunities.indexOf(c) + 1) % 7 + 1)
                    ? c.totalKg
                    : 0) +
                (c.id == profile.communityId
                    ? personal.weeklyOrganicKg[i] +
                          personal.weeklyRecyclableKg[i]
                    : 0),
        ],
      ),
  ]);
});
List<CommunityImpactStats> _rank(List<CommunityImpactStats> rows) {
  rows.sort((a, b) => b.kgPer100.compareTo(a.kgPer100));
  return [
    for (var i = 0; i < rows.length; i++)
      CommunityImpactStats(
        id: rows[i].id,
        communityName: rows[i].communityName,
        totalCommunityKg: rows[i].totalCommunityKg,
        totalCommunityCo2eKg: rows[i].totalCommunityCo2eKg,
        organicKg: rows[i].organicKg,
        memberCount: rows[i].memberCount,
        activeHouseholds: rows[i].activeHouseholds,
        currentRank: i + 1,
        weeklyKgTrend: rows[i].weeklyKgTrend,
        isDemo: rows[i].isDemo,
      ),
  ];
}

final cityImpactProvider = FutureProvider<CityImpactStats>((ref) async {
  final communities = await ref.watch(communityImpactProvider.future);
  return CityImpactStats(
    totalKg: communities.fold(0, (n, c) => n + c.totalCommunityKg),
    co2eKg: communities.fold(0, (n, c) => n + c.totalCommunityCo2eKg),
    organicKg: communities.fold(0, (n, c) => n + c.organicKg),
    activeHouseholds: communities.fold(0, (n, c) => n + c.activeHouseholds),
    isDemo: communities.any((c) => c.isDemo),
  );
});

// Compatibility for the original individual leaderboard until the community UI is selected.
class UserStats {
  const UserStats({
    required this.points,
    required this.reportsCount,
    required this.eventsAttendedCount,
    required this.rank,
    required this.impact,
  });
  final int points, reportsCount, eventsAttendedCount;
  final String rank, impact;
  static const empty = UserStats(
    points: 0,
    reportsCount: 0,
    eventsAttendedCount: 0,
    rank: 'Pemula Hijau',
    impact: 'Belum ada setoran',
  );
}

final userStatsProvider = FutureProvider.family<UserStats, String>((
  ref,
  userId,
) async {
  if (userId != ref.watch(userProfileProvider).id) return UserStats.empty;
  final s = await ref.watch(personalImpactProvider.future);
  return UserStats(
    points: s.pointsBalance,
    reportsCount: s.reportsCount,
    eventsAttendedCount: 0,
    rank: s.rankTitle,
    impact: '${s.totalDivertedKg.toStringAsFixed(1)} kg',
  );
});

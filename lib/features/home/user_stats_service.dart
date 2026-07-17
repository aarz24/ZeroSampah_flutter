import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';

/// User statistics shown on the dashboard, matching the web app's
/// `/api/users/{id}/stats` response.
class UserStats {
  final int points;
  final int reportsCount;
  final int eventsAttendedCount;
  final String rank;
  final String impact;

  const UserStats({
    required this.points,
    required this.reportsCount,
    required this.eventsAttendedCount,
    required this.rank,
    required this.impact,
  });

  static const empty = UserStats(
    points: 0,
    reportsCount: 0,
    eventsAttendedCount: 0,
    rank: 'Pemula',
    impact: 'Rendah',
  );

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      points: (json['points'] as num?)?.toInt() ?? 0,
      reportsCount: (json['reportsCount'] as num?)?.toInt() ?? 0,
      eventsAttendedCount: (json['eventsAttendedCount'] as num?)?.toInt() ?? 0,
      rank: json['rank']?.toString() ?? 'Pemula',
      impact: json['impact']?.toString() ?? 'Rendah',
    );
  }
}

/// Fetches the signed-in user's stats from the backend, keyed by Clerk user id.
final userStatsProvider =
    FutureProvider.family<UserStats, String>((ref, userId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get('/api/users/$userId/stats');
  return UserStats.fromJson(res.data as Map<String, dynamic>);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';

/// A single entry in the global leaderboard.
class LeaderboardEntry {
  final String userId;
  final String userName;
  final int points;
  final int reportsCount;
  final String rank;
  final String? profileImage;

  const LeaderboardEntry({
    required this.userId,
    required this.userName,
    required this.points,
    required this.reportsCount,
    required this.rank,
    this.profileImage,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final points = (json['points'] as num?)?.toInt() ?? 0;
    return LeaderboardEntry(
      userId: json['clerkId']?.toString() ??
          json['userId']?.toString() ??
          json['id']?.toString() ??
          '',
      userName: json['fullName']?.toString() ??
          json['userName']?.toString() ??
          json['name']?.toString() ??
          'Pengguna',
      points: points,
      reportsCount: (json['reportsCount'] as num?)?.toInt() ?? 0,
      rank: json['rank']?.toString() ?? _deriveRank(points),
      profileImage: json['profileImage']?.toString(),
    );
  }

  /// Derives a rank label from points when the backend doesn't provide one.
  static String _deriveRank(int points) {
    if (points >= 200) return 'Juara';
    if (points >= 100) return 'Ahli';
    if (points >= 50) return 'Aktif';
    if (points >= 20) return 'Berkembang';
    return 'Pemula';
  }
}

/// Fetches the global leaderboard sorted by points (descending).
///
/// Falls back to sample data when the backend endpoint is unavailable
/// so the feature stays usable during development.
final leaderboardProvider =
    FutureProvider<List<LeaderboardEntry>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final res = await dio.get('/api/leaderboard');
    final List<dynamic> data = res.data is List ? res.data : [];
    final entries = data
        .map((j) => LeaderboardEntry.fromJson(j as Map<String, dynamic>))
        .toList();
    entries.sort((a, b) => b.points.compareTo(a.points));
    return entries;
  } catch (_) {
    // Endpoint not available yet — return sample data sorted by points.
    final sample = List<LeaderboardEntry>.of(_sampleLeaderboard);
    sample.sort((a, b) => b.points.compareTo(a.points));
    return sample;
  }
});

/// Sample leaderboard data used when the backend endpoint is unavailable.
final List<LeaderboardEntry> _sampleLeaderboard = [
  LeaderboardEntry(
      userId: 'u_001',
      userName: 'Sari Dewi',
      points: 480,
      reportsCount: 32,
      rank: 'Juara'),
  LeaderboardEntry(
      userId: 'u_002',
      userName: 'Budi Santoso',
      points: 395,
      reportsCount: 27,
      rank: 'Ahli'),
  LeaderboardEntry(
      userId: 'u_003',
      userName: 'Rina Wijaya',
      points: 320,
      reportsCount: 22,
      rank: 'Ahli'),
  LeaderboardEntry(
      userId: 'u_004',
      userName: 'Andi Pratama',
      points: 265,
      reportsCount: 19,
      rank: 'Aktif'),
  LeaderboardEntry(
      userId: 'u_005',
      userName: 'Maya Sari',
      points: 210,
      reportsCount: 15,
      rank: 'Aktif'),
  LeaderboardEntry(
      userId: 'u_006',
      userName: 'Doni Hartono',
      points: 175,
      reportsCount: 12,
      rank: 'Aktif'),
  LeaderboardEntry(
      userId: 'u_007',
      userName: 'Lina Marlina',
      points: 140,
      reportsCount: 10,
      rank: 'Berkembang'),
  LeaderboardEntry(
      userId: 'u_008',
      userName: 'Eko Susilo',
      points: 95,
      reportsCount: 7,
      rank: 'Berkembang'),
  LeaderboardEntry(
      userId: 'u_009',
      userName: 'Fitri Handayani',
      points: 60,
      reportsCount: 4,
      rank: 'Pemula'),
  LeaderboardEntry(
      userId: 'u_010',
      userName: 'Joko Wibowo',
      points: 30,
      reportsCount: 2,
      rank: 'Pemula'),
];

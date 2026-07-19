import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../home/user_stats_service.dart';
import 'leaderboard_service.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ClerkAuth.of(context).user;
    final currentUserId = user?.id ?? '';
    final leaderboardAsync = ref.watch(leaderboardProvider);
    final stats = currentUserId.isNotEmpty
        ? ref.watch(userStatsProvider(currentUserId)).asData?.value
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Papan Peringkat'),
        automaticallyImplyLeading: false,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.pageGradient),
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.green600,
            onRefresh: () async {
              ref.invalidate(leaderboardProvider);
              if (currentUserId.isNotEmpty) {
                ref.invalidate(userStatsProvider(currentUserId));
              }
              await ref.read(leaderboardProvider.future);
            },
            child: leaderboardAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.emerald500),
              ),
              error: (e, _) => ListView(
                children: [
                  const SizedBox(height: 120),
                  Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text('Gagal memuat papan peringkat',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: () => ref.invalidate(leaderboardProvider),
                      child: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              ),
              data: (entries) => _LeaderboardContent(
                entries: entries,
                currentUserId: currentUserId,
                currentUserStats: stats,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LeaderboardContent extends StatelessWidget {
  final List<LeaderboardEntry> entries;
  final String currentUserId;
  final UserStats? currentUserStats;

  const _LeaderboardContent({
    required this.entries,
    required this.currentUserId,
    this.currentUserStats,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Icon(Icons.emoji_events_outlined,
              size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('Belum ada data peringkat',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600])),
        ],
      );
    }

    final top3 = entries.take(3).toList();
    final rest = entries.skip(3).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (top3.isNotEmpty) ...[
          _Podium(top3: top3, currentUserId: currentUserId),
          const SizedBox(height: 24),
        ],
        if (rest.isNotEmpty) ...[
          const _SectionHeader(),
          const SizedBox(height: 12),
          for (int i = 0; i < rest.length; i++)
            _RankTile(
              entry: rest[i],
              rank: i + 4,
              isCurrentUser: rest[i].userId == currentUserId,
            ),
        ],
        const SizedBox(height: 24),
        if (currentUserStats != null)
          _YourPositionCard(
            stats: currentUserStats!,
            entries: entries,
            currentUserId: currentUserId,
          ),
      ],
    );
  }
}

/// Podium showing the top 3 users (2nd — 1st — 3rd layout).
class _Podium extends StatelessWidget {
  final List<LeaderboardEntry> top3;
  final String currentUserId;

  const _Podium({required this.top3, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final second = top3.length > 1 ? top3[1] : null;
    final first = top3[0];
    final third = top3.length > 2 ? top3[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(
              child: _PodiumColumn(
                entry: second,
                rank: 2,
                height: 80,
                color: const Color(0xFF94A3B8), // slate-400 (silver)
                isCurrentUser: second.userId == currentUserId,
              ),
            ),
          if (second != null) const SizedBox(width: 8),
          Expanded(
            child: _PodiumColumn(
              entry: first,
              rank: 1,
              height: 110,
              color: const Color(0xFFF59E0B), // amber-500 (gold)
              isCurrentUser: first.userId == currentUserId,
              isWinner: true,
            ),
          ),
          if (third != null) const SizedBox(width: 8),
          if (third != null)
            Expanded(
              child: _PodiumColumn(
                entry: third,
                rank: 3,
                height: 64,
                color: const Color(0xFFB45309), // amber-700 (bronze)
                isCurrentUser: third.userId == currentUserId,
              ),
            ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;
  final double height;
  final Color color;
  final bool isCurrentUser;
  final bool isWinner;

  const _PodiumColumn({
    required this.entry,
    required this.rank,
    required this.height,
    required this.color,
    this.isCurrentUser = false,
    this.isWinner = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isWinner)
          const Icon(Icons.emoji_events, color: Color(0xFFF59E0B), size: 28),
        if (isWinner) const SizedBox(height: 4),
        _Avatar(
          name: entry.userName,
          color: color,
          radius: isWinner ? 26 : 22,
          imageUrl: entry.profileImage,
        ),
        const SizedBox(height: 8),
        Text(
          entry.userName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isWinner ? 14 : 12,
            fontWeight: FontWeight.w700,
            color: AppColors.green900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.points} poin',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.7)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Center(
            child: Text(
              '$rank',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Circular avatar showing the user's profile image or initial.
class _Avatar extends StatelessWidget {
  final String name;
  final Color color;
  final double radius;
  final String? imageUrl;

  const _Avatar({
    required this.name,
    required this.color,
    this.radius = 22,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        gradient: hasImage
            ? null
            : LinearGradient(
                colors: [color, color.withValues(alpha: 0.7)],
              ),
        color: hasImage ? color : null,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
        image: hasImage
            ? DecorationImage(
                image: NetworkImage(imageUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: hasImage
          ? null
          : Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: radius * 0.9,
                ),
              ),
            ),
    );
  }
}

/// A single row for ranks 4 and below.
class _RankTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;
  final bool isCurrentUser;

  const _RankTile({
    required this.entry,
    required this.rank,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = _avatarColor(entry.userName);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrentUser ? AppColors.green50 : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrentUser
              ? AppColors.green400
              : const Color(0xFFF1F5F9),
          width: isCurrentUser ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? AppColors.green100
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: isCurrentUser
                      ? AppColors.green700
                      : Colors.grey[600],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _Avatar(
            name: entry.userName,
            color: color,
            radius: 20,
            imageUrl: entry.profileImage,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: isCurrentUser
                              ? AppColors.green900
                              : Colors.black87,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.green600,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Anda',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.reportsCount > 0
                      ? '${entry.reportsCount} laporan · ${entry.rank}'
                      : entry.rank,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.green50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${entry.points}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppColors.green700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section header for the "other rankings" list.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: AppColors.logoGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.leaderboard,
              color: Colors.white, size: 20),
        ),
        const SizedBox(width: 10),
        const Text(
          'Peringkat Lainnya',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.green900,
          ),
        ),
      ],
    );
  }
}

/// Gradient card showing the current user's position and points.
class _YourPositionCard extends StatelessWidget {
  final UserStats stats;
  final List<LeaderboardEntry> entries;
  final String currentUserId;

  const _YourPositionCard({
    required this.stats,
    required this.entries,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    int? position;
    for (int i = 0; i < entries.length; i++) {
      if (entries[i].userId == currentUserId) {
        position = i + 1;
        break;
      }
    }
    final effectivePosition = position ??
        (entries.where((e) => e.points > stats.points).length + 1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.green600.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                '#$effectivePosition',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Posisi Anda',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stats.points} poin · ${stats.rank}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.emoji_events,
              color: Colors.white.withValues(alpha: 0.8), size: 32),
        ],
      ),
    );
  }
}

/// Deterministically picks an avatar colour from a name.
Color _avatarColor(String name) {
  const colors = [
    AppColors.green600,
    AppColors.emerald500,
    AppColors.teal500,
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
  ];
  final hash = name.hashCode;
  return colors[hash.abs() % colors.length];
}

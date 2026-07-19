import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:go_router/go_router.dart';
// Clerk's built-in account editor pages (not exported from the public library).
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/ui/clerk_page.dart';
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/user/clerk_user_profile.dart';
import '../reports/report_screen.dart';
import '../ai_chat/ai_chat_screen.dart';
import '../events/events_screen.dart';
import '../maps/maps_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../rewards/rewards_screen.dart';
import '../events/event_model.dart';
import '../events/event_service.dart';
import '../../core/theme/app_theme.dart';
import 'user_stats_service.dart';
import '../reports/report_service.dart';

// Provider for tab index to avoid protected member access
final _tabIndexProvider =
    NotifierProvider<_TabIndexNotifier, int>(_TabIndexNotifier.new);

class _TabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

// Stat-card gradients (match the web dashboard).
const _pinkGrad = LinearGradient(colors: [Color(0xFFEC4899), Color(0xFFDB2777)]);
const _amberGrad = LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]);
const _purpleGrad = LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF9333EA)]);
const _blueGrad = LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF06B6D4)]);

// Welcome banner gradient (green-500 -> emerald-500 -> teal-500).
const _bannerGrad = LinearGradient(
  colors: [Color(0xFF22C55E), Color(0xFF10B981), Color(0xFF14B8A6)],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);

// Recent reports for the dashboard "Laporan Terbaru" section.
final recentReportsProvider = FutureProvider<List<Report>>((ref) async {
  return ref.watch(reportServiceProvider).getReports();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(_tabIndexProvider);

    final pages = const [
      _DashboardPage(),
      AiChatScreen(),
      ReportScreen(),
      EventsScreen(),
      MapsScreen(),
      LeaderboardScreen(),
      RewardsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(_tabIndexProvider.notifier).set(index),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy),
            label: 'AI Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Lapor',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Event',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Peta',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Peringkat',
          ),
          NavigationDestination(
            icon: Icon(Icons.redeem_outlined),
            selectedIcon: Icon(Icons.redeem),
            label: 'Hadiah',
          ),
        ],
      ),
    );
  }
}

// Dashboard page content
class _DashboardPage extends ConsumerWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ClerkAuth.of(context).user;
    final userName = user?.firstName ?? user?.username ?? 'Pengguna';
    final userId = user?.id;

    final events = ref.watch(eventsProvider);
    final upcomingEvents =
        events.where((e) => e.status == EventStatus.upcoming).toList();

    final stats = (userId == null
            ? null
            : ref.watch(userStatsProvider(userId)).asData?.value) ??
        UserStats.empty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.pageGradient),
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.green600,
            onRefresh: () async {
              ref.read(eventsProvider.notifier).refresh();
              if (userId != null) {
                ref.invalidate(userStatsProvider(userId));
                await ref.read(userStatsProvider(userId).future);
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _WelcomeBanner(
                  userName: userName,
                  onNewReport: () => ref.read(_tabIndexProvider.notifier).set(2),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Poin',
                        value: '${stats.points}',
                        icon: Icons.emoji_events,
                        gradient: _pinkGrad,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Laporan Dikirim',
                        value: '${stats.reportsCount}',
                        icon: Icons.delete_outline,
                        gradient: _amberGrad,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Peringkat',
                        value: stats.rank,
                        icon: Icons.trending_up,
                        gradient: _purpleGrad,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Dampak Lingkungan',
                        value: stats.impact,
                        icon: Icons.eco,
                        gradient: _blueGrad,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildRecentReports(context, ref),
                const SizedBox(height: 24),
                const _RecyclingGuide(),
                const SizedBox(height: 24),
                _buildTipsCard(theme),
                const SizedBox(height: 24),
                if (upcomingEvents.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Event Mendatang',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(_tabIndexProvider.notifier).set(3),
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...upcomingEvents.take(2).map((e) => _buildEventTile(context, e)),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipsCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primaryContainer, colorScheme.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Tips Hari Ini',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tahukah kamu? Indonesia menghasilkan 67,8 juta ton sampah per tahun. '
            'Dengan memilah sampah dari rumah, kamu sudah berkontribusi besar untuk lingkungan! 🌍♻️',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentReports(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(recentReportsProvider);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 5,
            decoration: const BoxDecoration(gradient: AppColors.accentGradient),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.logoGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_long,
                          color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Laporan Terbaru',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.green900),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => ref.invalidate(recentReportsProvider),
                      icon: const Icon(Icons.refresh, color: AppColors.emerald600),
                      tooltip: 'Segarkan',
                    ),
                  ],
                ),
                reportsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emerald500)),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('Gagal memuat laporan.',
                        style: TextStyle(color: Colors.grey[600])),
                  ),
                  data: (reports) {
                    if (reports.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          children: [
                            Icon(Icons.inbox_outlined,
                                size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            Text('Belum ada laporan.',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[700])),
                            Text('Mulai dengan membuat laporan pertama Anda.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[500])),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: [
                        const SizedBox(height: 4),
                        for (final r in reports.take(4))
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.green50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.green100),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: AppColors.logoGradient,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.recycling,
                                      color: Colors.white, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(r.wasteType,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: AppColors.green900)),
                                      const SizedBox(height: 2),
                                      Text(r.amount,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600])),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _statusColor(r.status)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(r.status,
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _statusColor(r.status))),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
      case 'collected':
      case 'completed':
        return AppColors.green600;
      case 'rejected':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Widget _buildEventTile(BuildContext context, CleanUpEvent event) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${event.date.day}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  fontSize: 16,
                ),
              ),
              Text(
                _shortMonth(event.date.month),
                style: TextStyle(color: colorScheme.primary, fontSize: 10),
              ),
            ],
          ),
        ),
        title: Text(
          event.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          event.location,
          style: const TextStyle(fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          '${event.currentParticipants}/${event.maxParticipants}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ),
    );
  }

  String _shortMonth(int month) {
    const m = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return m[month];
  }
}

/// Gradient welcome banner matching the web dashboard hero.
class _WelcomeBanner extends StatelessWidget {
  final String userName;
  final VoidCallback onNewReport;

  const _WelcomeBanner({required this.userName, required this.onNewReport});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: _bannerGrad,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.green500.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat datang kembali,',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName,
                      style: const TextStyle(
                        color: Color(0xFFFEF08A),
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const _ProfileMenu(),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onNewReport,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: AppColors.logoGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Laporan Baru',
                        style: TextStyle(
                          color: AppColors.green700,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward,
                          color: AppColors.green500, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Web-style stat card: white, gradient top accent, gradient icon box, big value.
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final LinearGradient gradient;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final color = gradient.colors.first;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 5, decoration: BoxDecoration(gradient: gradient)),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Expandable recycling guide matching the web "Panduan Daur Ulang" section.
class _RecyclingGuide extends StatelessWidget {
  const _RecyclingGuide();

  @override
  Widget build(BuildContext context) {
    final items = <({String name, IconData icon, Color color, String desc})>[
      (
        name: 'Plastik',
        icon: Icons.water_drop_outlined,
        color: const Color(0xFFEF4444),
        desc:
            'Bisa memakan waktu hingga 450 tahun untuk terurai. Cuci hingga bersih, pisahkan tutup & label, lalu buang di tempat sampah plastik.',
      ),
      (
        name: 'Elektronik',
        icon: Icons.devices_other,
        color: const Color(0xFFF59E0B),
        desc:
            'Mengandung bahan beracun sekaligus berharga. Lepas baterai, hapus data pribadi, dan serahkan ke titik pengumpulan e-waste resmi.',
      ),
      (
        name: 'Kertas',
        icon: Icons.description_outlined,
        color: const Color(0xFF3B82F6),
        desc:
            'Salah satu bahan paling mudah didaur ulang. Lepas staples/plastik, hindari kertas berminyak, dan buang di tempat sampah kertas.',
      ),
      (
        name: 'Organik',
        icon: Icons.eco,
        color: AppColors.green600,
        desc:
            'Sisa makanan & kulit buah dapat dijadikan kompos. Pisahkan dari plastik/logam dan olah menjadi pupuk alami di rumah.',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 5,
            decoration: const BoxDecoration(gradient: AppColors.accentGradient),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppColors.logoGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.recycling,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Panduan Daur Ulang',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.green900),
                ),
              ],
            ),
          ),
          for (final item in items)
            Material(
              type: MaterialType.transparency,
              child: Theme(
                data:
                    Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  title: Text(item.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.green900)),
                  childrenPadding:
                      const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(item.desc,
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: Colors.grey[700])),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// Compact profile avatar + popup menu (name/email + sign out).
/// Replaces the bulky inline ClerkUserButton card for a tidier look.
class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu();

  @override
  Widget build(BuildContext context) {
    final authState = ClerkAuth.of(context);
    final user = authState.user;
    final name = user?.name ?? user?.firstName ?? user?.username ?? 'Akun';
    final email = user?.email ?? '';
    final imageUrl = user?.imageUrl;
    final initial = (name.isNotEmpty ? name[0] : 'U').toUpperCase();

    return PopupMenuButton<String>(
      tooltip: 'Akun',
      offset: const Offset(0, 50),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) async {
        if (value == 'profile') {
          await ClerkPage.show(
            context,
            builder: (context) => const ClerkUserProfile(),
          );
        } else if (value == 'signout') {
          await authState.safelyCall(context, () => authState.signOut());
          if (context.mounted) GoRouter.of(context).go('/login');
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppColors.green900),
              ),
              if (email.isNotEmpty)
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.manage_accounts_outlined,
                  size: 18, color: AppColors.green700),
              SizedBox(width: 10),
              Text('Profil',
                  style: TextStyle(
                      color: AppColors.green900, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: Color(0xFFEF4444)),
              SizedBox(width: 10),
              Text('Keluar',
                  style: TextStyle(
                      color: Color(0xFFEF4444), fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.2),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.7), width: 1.5),
          image: (imageUrl != null && imageUrl.isNotEmpty)
              ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
              : null,
        ),
        alignment: Alignment.center,
        child: (imageUrl != null && imageUrl.isNotEmpty)
            ? null
            : Text(
                initial,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
      ),
    );
  }
}

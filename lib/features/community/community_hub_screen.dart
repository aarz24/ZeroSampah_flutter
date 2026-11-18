import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../events/events_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../reports/report_screen.dart';
import '../rewards/rewards_screen.dart';

class CommunityHubScreen extends StatelessWidget {
  const CommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Material(
              color: AppColors.green50,
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                labelColor: AppColors.green800,
                tabs: const [
                  Tab(text: 'Peringkat'),
                  Tab(text: 'Hadiah'),
                  Tab(text: 'Kegiatan & Lapor'),
                ],
              ),
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                LeaderboardScreen(),
                RewardsScreen(),
                _CommunityActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunityActions extends StatelessWidget {
  const _CommunityActions();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ReportScreen())),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Laporkan Sampah Liar'),
          ),
        ),
        const Expanded(child: EventsScreen()),
      ],
    );
  }
}

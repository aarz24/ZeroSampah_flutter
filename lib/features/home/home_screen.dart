import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:go_router/go_router.dart';
// Clerk's built-in account editor pages (not exported from the public library).
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/ui/clerk_page.dart';
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/user/clerk_user_profile.dart';
import 'impact_dashboard.dart';
import '../ai_scan/ai_scan_sort_screen.dart';
import '../maps/maps_screen.dart';
import '../community/community_hub_screen.dart';
import '../deposit/deposit_hub_screen.dart';
import '../operator/operator_scan_screen.dart';
import '../operator/operator_dashboard_screen.dart';
import '../../core/theme/app_theme.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/data/demo_scenario_controller.dart';
import '../../core/offline/offline_queue_banner.dart';
import '../../core/offline/offline_queue_service.dart';
import '../reports/report_service.dart';
import '../deposit/deposit_service.dart';
import 'user_stats_service.dart';
import 'widgets/demo_role_switcher_card.dart';

// Provider for tab index to avoid protected member access
final tabIndexProvider = NotifierProvider<TabIndexNotifier, int>(
  TabIndexNotifier.new,
);

class TabIndexNotifier extends Notifier<int> {
  @override
  int build() {
    ref.watch(userRoleProvider);
    return 0;
  }

  void set(int index) {
    final count = ref.read(userRoleProvider) == AppUserRole.operatorDropPoint
        ? 3
        : 5;
    if (index >= 0 && index < count) state = index;
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.offlineDemo = false, this.onLeaveDemo});
  final bool offlineDemo;
  final VoidCallback? onLeaveDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(offlineQueueProvider.select((s) => s.syncRevision), (
      previous,
      next,
    ) {
      if (next <= (previous ?? 0)) return;
      unawaited(ref.read(depositsProvider.notifier).refresh());
      ref.invalidate(reportsProvider);
      ref.invalidate(personalImpactProvider);
      ref.invalidate(communityImpactProvider);
    });
    final currentIndex = ref.watch(tabIndexProvider);
    final demoRevision = ref.watch(demoScenarioControllerProvider);
    final profileMenu = offlineDemo
        ? _DemoProfileMenu(onLeaveDemo: onLeaveDemo)
        : const _ProfileMenu();
    final isOperator =
        ref.watch(userRoleProvider) == AppUserRole.operatorDropPoint;
    final pages = isOperator
        ? [
            OperatorScanScreen(),
            OperatorDashboardScreen(),
            ImpactDashboard(
              profileMenu: profileMenu,
              onNavigate: isOperator
                  ? null
                  : (i) => ref.read(tabIndexProvider.notifier).set(i),
            ),
          ]
        : [
            ImpactDashboard(
              profileMenu: profileMenu,
              onNavigate: isOperator
                  ? null
                  : (i) => ref.read(tabIndexProvider.notifier).set(i),
            ),
            AiScanSortScreen(),
            DepositHubScreen(),
            MapsScreen(),
            CommunityHubScreen(),
          ];

    return Scaffold(
      // Build only the visible screen. This avoids starting map, camera, or
      // remote-list work for destinations the user has not opened.
      body: Column(
        children: [
          const SafeArea(bottom: false, child: OfflineQueueBanner()),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(
                '${isOperator ? 'operator' : 'warga'}-$currentIndex-$demoRevision',
              ),
              child: pages[currentIndex],
            ),
          ),
        ],
      ),
      bottomNavigationBar: HomeNavigationBar(
        isOperator: isOperator,
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(tabIndexProvider.notifier).set(index),
      ),
    );
  }
}

class _DemoProfileMenu extends StatelessWidget {
  const _DemoProfileMenu({this.onLeaveDemo});
  final VoidCallback? onLeaveDemo;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Profil dan skenario demo',
    icon: const Icon(Icons.account_circle_outlined),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Rina • Profil simulasi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'RT 05 RW 02 Karangpucung. Data demo hanya tersimpan dalam sesi ini.',
              ),
              const DemoRoleSwitcherCard(),
              if (onLeaveDemo != null)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onLeaveDemo!();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar dari demo'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A compact bar at normal text sizes, scrollable at large text sizes so every
/// label and touch target retains its full width.
class HomeNavigationBar extends StatelessWidget {
  const HomeNavigationBar({
    super.key,
    required this.isOperator,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final bool isOperator;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final destinations = isOperator
        ? const [
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner),
              label: 'Scan Setoran',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Rekap & Harga',
            ),
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda Warga',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              selectedIcon: Icon(Icons.document_scanner),
              label: 'Pilah AI',
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_2_outlined),
              selectedIcon: Icon(Icons.qr_code_2),
              label: 'Setor QR',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Peta',
            ),
            NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events),
              label: 'Komunitas',
            ),
          ];
    final textScale = MediaQuery.textScalerOf(context).scale(11) / 11;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minItemWidth = (isOperator ? 100.0 : 68.0) * textScale;
        final contentWidth = (destinations.length * minItemWidth).clamp(
          constraints.maxWidth,
          double.infinity,
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentWidth,
            child: NavigationBarTheme(
              data: NavigationBarTheme.of(context).copyWith(
                labelTextStyle: const WidgetStatePropertyAll(
                  TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              child: NavigationBar(
                height: textScale > 1.3 ? 96 : 80,
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: destinations,
              ),
            ),
          ),
        );
      },
    );
  }
}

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
        } else if (value == 'role') {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (context) => const SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: DemoRoleSwitcherCard(),
              ),
            ),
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
                  fontWeight: FontWeight.bold,
                  color: AppColors.green900,
                ),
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
          value: 'role',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.swap_horiz, color: AppColors.green700),
            title: Text('Mode & Peran'),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'profile',
          child: Row(
            children: [
              Icon(
                Icons.manage_accounts_outlined,
                size: 18,
                color: AppColors.green700,
              ),
              SizedBox(width: 10),
              Text(
                'Profil',
                style: TextStyle(
                  color: AppColors.green900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: Color(0xFFEF4444)),
              SizedBox(width: 10),
              Text(
                'Keluar',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.green700,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.7),
            width: 1.5,
          ),
          image: (imageUrl != null && imageUrl.isNotEmpty)
              ? DecorationImage(
                  image: NetworkImage(imageUrl),
                  fit: BoxFit.cover,
                )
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
                  fontSize: 16,
                ),
              ),
      ),
    );
  }
}

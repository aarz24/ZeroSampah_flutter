import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../deposit/deposit_models.dart';
import '../operator/operator_scan_screen.dart';
import '../operator/operator_dashboard_screen.dart';
import '../../core/widgets/ui_kit.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/data/demo_scenario_controller.dart';
import '../../core/offline/offline_queue_banner.dart';
import '../../core/offline/offline_queue_service.dart';
import '../reports/report_service.dart';
import '../deposit/deposit_service.dart';
import 'user_stats_service.dart';
import '../tour/app_tour_provider.dart';
import '../tour/widgets/app_tour_dock.dart';
import 'widgets/demo_role_switcher_card.dart';
import 'widgets/home_navigation_bar.dart';

export 'widgets/home_navigation_bar.dart' show HomeNavigationBar;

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
    ref.listen<AppTourState>(appTourProvider, (previous, next) {
      if (!next.active) return;
      final changed =
          previous == null ||
          !previous.active ||
          previous.stepIndex != next.stepIndex ||
          previous.mode != next.mode;
      if (changed) {
        ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        ref.read(tabIndexProvider.notifier).set(next.currentStep.tabIndex);
      }
    });
    final currentIndex = ref.watch(tabIndexProvider);
    final demoRevision = ref.watch(demoScenarioControllerProvider);
    final profile = ref.watch(userProfileProvider);
    final now = ref.watch(depositClockProvider)();
    final isOperator =
        ref.watch(userRoleProvider) == AppUserRole.operatorDropPoint;
    final tourActive = ref.watch(appTourProvider.select((s) => s.active));
    final pendingCount = ref
        .watch(depositsProvider)
        .where(
          (t) =>
              t.effectiveStatus(now) == DepositStatus.pending &&
              (isOperator
                  ? (EnvConfig.isDemoMode ||
                        t.dropPointId == profile.managedDropPointId)
                  : t.userId == profile.id),
        )
        .length;
    final profileMenu = offlineDemo
        ? _DemoProfileMenu(onLeaveDemo: onLeaveDemo)
        : const _ProfileMenu();
    void navigateToTab(int index) {
      ref.read(tabIndexProvider.notifier).set(index);
      ref.read(appTourProvider.notifier).syncWithTab(index);
    }

    final pages = isOperator
        ? [
            OperatorScanScreen(),
            OperatorDashboardScreen(),
            ImpactDashboard(
              profileMenu: profileMenu,
              onNavigate: isOperator ? null : navigateToTab,
            ),
          ]
        : [
            ImpactDashboard(
              profileMenu: profileMenu,
              onNavigate: isOperator ? null : navigateToTab,
            ),
            AiScanSortScreen(),
            DepositHubScreen(),
            MapsScreen(),
            CommunityHubScreen(),
          ];

    return CallbackShortcuts(
      bindings: tourActive
          ? {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  ref.read(appTourProvider.notifier).close(),
            }
          : const {},
      child: Scaffold(
        // Build only the visible screen. This avoids starting map, camera, or
        // remote-list work for destinations the user has not opened.
        body: OfflineSyncDriver(
          child: Column(
            children: [
              const OfflineQueueBanner(),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(
                    '${isOperator ? 'operator' : 'warga'}-$currentIndex-$demoRevision',
                  ),
                  child: pages[currentIndex],
                ),
              ),
              const AppTourDock(),
            ],
          ),
        ),
        bottomNavigationBar: HomeNavigationBar(
          isOperator: isOperator,
          selectedIndex: currentIndex,
          pendingCount: pendingCount,
          onDestinationSelected: navigateToTab,
        ),
      ),
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({required this.initial, this.imageUrl});
  final String initial;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surfaceWarm,
        border: Border.all(
          color: colors.onSuccessContainer,
          width: colors.isHighContrast ? 2 : 1.5,
        ),
      ),
      child: SizedBox(
        width: 34,
        height: 34,
        child: CircleAvatar(
          radius: 16,
          backgroundColor: Colors.transparent,
          foregroundImage: imageUrl != null && imageUrl!.isNotEmpty
              ? NetworkImage(imageUrl!)
              : null,
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontFamily: 'DM Serif Text',
              fontSize: 17,
              fontWeight: FontWeight.w400,
              color: colors.onSuccessContainer,
            ),
          ),
        ),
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
    icon: const ExcludeSemantics(child: _AvatarBadge(initial: 'R')),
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
              Consumer(
                builder: (context, ref, _) {
                  final profile = ref.watch(userProfileProvider);
                  return Row(
                    spacing: AppSpacing.sm,
                    children: [
                      ExcludeSemantics(
                        child: CircleAvatar(
                          radius: 26,
                          backgroundColor: context.semanticColors.surfaceTinted,
                          child: Text(
                            profile.name.characters.firstOrNull ?? 'R',
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.xxs,
                          children: [
                            Text(
                              profile.name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            if (profile.communityName case final name?)
                              Text(name),
                            const DemoPill(label: 'Profil simulasi'),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              const DemoRoleSwitcherCard(),
              if (onLeaveDemo != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: context.semanticColors.danger,
                  ),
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
      color: context.semanticColors.surfaceCard,
      elevation: 3,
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
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleMedium),
              if (email.isNotEmpty)
                Text(email, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const PopupMenuDivider(),
        for (final row in [
          ('role', 'Mode & peran', Icons.swap_horiz),
          ('profile', 'Profil', Icons.manage_accounts_outlined),
          ('signout', 'Keluar', Icons.logout),
        ])
          PopupMenuItem(
            value: row.$1,
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  row.$3,
                  color: row.$1 == 'signout'
                      ? context.semanticColors.danger
                      : Theme.of(context).colorScheme.primary,
                ),
                Flexible(child: Text(row.$2)),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: _AvatarBadge(initial: initial, imageUrl: imageUrl),
      ),
    );
  }
}

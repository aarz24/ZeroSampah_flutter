import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/accessibility/accessibility_settings_provider.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/widgets/responsive_content_shell.dart';
import '../../core/widgets/ui_kit.dart';
import '../ai_chat/ai_chat_screen.dart';
import '../ai_scan/ai_scan_sort_screen.dart';
import '../challenges/weekly_challenge_widget.dart';
import '../cleanup_verification/cleanup_verification_screen.dart';
import '../community/community_hub_screen.dart';
import '../deposit/deposit_hub_screen.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../events/event_detail_screen.dart';
import '../events/event_model.dart';
import '../events/event_service.dart';
import '../events/events_screen.dart';
import '../maps/maps_screen.dart';
import '../reports/report_screen.dart';
import '../reports/report_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'user_stats_service.dart';
import 'widgets/dashboard_quick_actions.dart';
import 'widgets/home_deposit_summary.dart';
import 'widgets/impact_trend_chart.dart';
import 'widgets/quick_sort_guide_section.dart';

class ImpactDashboard extends ConsumerWidget {
  const ImpactDashboard({
    super.key,
    this.profileMenu = const SizedBox.shrink(),
    this.onNavigate,
  });
  final Widget profileMenu;
  final ValueChanged<int>? onNavigate;
  static const _maxWidth = 1104.0;

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final stats = ref.watch(personalImpactProvider);
    final community = ref
        .watch(communityImpactProvider)
        .asData
        ?.value
        .where((c) => c.id == profile.communityId)
        .firstOrNull;
    final city = ref.watch(cityImpactProvider).asData?.value;
    final now = DateTime.now();
    final upcoming =
        ref.watch(eventsProvider).where((e) => e.date.isAfter(now)).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    final reports = ref.watch(reportsProvider);
    final featured = _featuredTicket(ref, profile.id);
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final scaler = MediaQuery.textScalerOf(context);
    final wide = width >= 900 && width >= scaler.scale(760);
    final compactType = width < scaler.scale(250);
    final greetingStyle = compactType
        ? text.headlineMedium!
        : wide
        ? text.displayLarge!
        : text.displayMedium!;
    final margin = wide ? AppSpacing.xxl : AppSpacing.md;
    void tab(int index, Widget screen) =>
        onNavigate == null ? _open(context, screen) : onNavigate!(index);

    final toolbar = ResponsiveContentShell(
      maxWidth: _maxWidth + 2 * margin,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: margin),
        child: Row(
          children: [
            if (ModalRoute.of(context)?.impliesAppBarDismissal == true)
              const BackButton(),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(wordmark: !compactType, size: 28),
              ),
            ),
            const HelpActionButton(),
            IconButton(
              tooltip: 'Pengaturan aksesibilitas',
              onPressed: () =>
                  _open(context, const AccessibilitySettingsScreen()),
              icon: const Icon(Icons.accessibility_new_rounded),
            ),
            profileMenu,
          ],
        ),
      ),
    );
    final statement = stats.when(
      loading: () => const SkeletonCardList(count: 1),
      error: (_, _) => AppErrorView(
        'Dampak belum dapat dimuat.',
        onRetry: () => ref.invalidate(personalImpactProvider),
      ),
      data: (s) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          HomeDepositSummary(
            stats: s,
            onMethodology: () => _methodology(context, s),
          ),
          if (s.isFallback)
            const InfoBanner(
              'Menampilkan setoran yang tersimpan. Total akan diperbarui saat terhubung kembali.',
            ),
        ],
      ),
    );
    final shortcuts = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (featured != null)
          HomeDepositTicket(
            ticket: featured,
            onOpen: () async {
              final createAnother = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => DepositTicketScreen(ticket: featured),
                ),
              );
              if (context.mounted && createAnother == true) {
                tab(2, const DepositHubScreen());
              }
            },
          ),
        DashboardQuickActions(
          onScan: () => tab(1, const AiScanSortScreen()),
          onDeposit: () => tab(2, const DepositHubScreen()),
          onMap: () => tab(3, const MapsScreen()),
          onChat: () => _open(context, const AiChatScreen()),
        ),
      ],
    );
    final trend = stats.asData == null
        ? null
        : ImpactTrendChart(
            personal: stats.requireValue,
            community: community,
            city: city,
            onCommunity: () => tab(4, const CommunityHubScreen()),
          );
    final guide = const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [_SectionHeading('Panduan pemilahan'), QuickSortGuideSection()],
    );
    final agenda = _Agenda(
      events: upcoming.take(3).toList(),
      onAll: () => _open(context, const EventsScreen()),
      onEvent: (e) => _open(context, EventDetailScreen(eventId: e.id)),
    );
    final reportList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        _SectionHeading(
          'Laporan terbaru',
          action: 'Laporkan',
          onAction: () => _open(context, const ReportScreen()),
        ),
        reports.when(
          loading: () => const SkeletonCardList(count: 1),
          error: (_, _) => AppErrorView(
            'Laporan belum dapat dimuat.',
            onRetry: () => ref.invalidate(reportsProvider),
          ),
          data: (rows) => rows.isEmpty
              ? const Text('Belum ada laporan sampah.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final r in rows.take(3)) ...[
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xxs,
                          children: [
                            Text(
                              '${r.wasteType} · ${r.amount}',
                              style: text.titleSmall,
                            ),
                            Text(switch (r.status) {
                              'validated' => 'Sudah divalidasi',
                              'rejected' => 'Laporan ditolak',
                              _ => 'Menunggu validasi',
                            }, style: text.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _open(context, const CleanupVerificationScreen()),
            icon: const Icon(Icons.cleaning_services_outlined, size: 19),
            label: const Text('Verifikasi pembersihan'),
          ),
        ),
      ],
    );

    final title = profile.name.trim().isEmpty
        ? 'Beranda warga'
        : 'Halo, ${profile.name.trim()}.';
    return Scaffold(
      backgroundColor: colors.surfaceCard,
      appBar: AppBar(
        titleSpacing: 0,
        automaticallyImplyLeading: false,
        backgroundColor: colors.surfaceCard,
        title: toolbar,
      ),
      body: PageLayout(
        maxWidth: wide ? _maxWidth : 680,
        padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.xxl),
        gap: wide ? AppSpacing.xl : AppSpacing.md,
        onRefresh: () async {
          await Future.wait([
            ref.read(depositsProvider.notifier).refresh(),
            ref.read(eventsProvider.notifier).refresh(),
          ]);
          if (!context.mounted) return;
          ref.invalidate(communityImpactProvider);
          ref.invalidate(reportsProvider);
          ref.invalidate(personalImpactProvider);
          await ref.read(personalImpactProvider.future);
        },
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Divider(
                color: colors.onSuccessContainer,
                thickness: 2,
                height: 2,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                children: [
                  Text(
                    EnvConfig.isDemoMode ? 'Banyumas · Simulasi' : 'Banyumas',
                    style: text.labelMedium!.copyWith(
                      color: colors.onSuccessContainer,
                    ),
                  ),
                  Text(
                    _today(now, shortMonth: compactType),
                    style: text.labelMedium!.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Semantics(
                container: true,
                headingLevel: 1,
                child: Text(
                  title,
                  style: greetingStyle.copyWith(
                    fontFamily: 'DM Serif Text',
                    fontWeight: FontWeight.w400,
                    color: colors.onSuccessContainer,
                    height: 1.12,
                  ),
                ),
              ),
            ],
          ),
          if (wide) ...[
            _Spread(main: statement, side: shortcuts),
            const Divider(),
            _Spread(
              main: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xxl,
                children: [?trend, guide, reportList],
              ),
              side: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xxl,
                children: [const WeeklyChallengeBanner(), agenda],
              ),
            ),
          ] else ...[
            statement,
            shortcuts,
            const Divider(),
            ?trend,
            const Divider(),
            const WeeklyChallengeBanner(),
            guide,
            agenda,
            reportList,
          ],
        ],
      ),
    );
  }

  // Surface the next expiring QR. Once it expires, fall back to the latest receipt.
  DepositTicket? _featuredTicket(WidgetRef ref, String userId) {
    DepositTicket? active, receipt;
    for (final ticket in ref.watch(depositsProvider)) {
      if (ticket.userId != userId) continue;
      if (ticket.status == DepositStatus.pending &&
          !ref.watch(depositDeadlinePassedProvider(ticket.expiresAt)) &&
          (active == null || ticket.expiresAt.isBefore(active.expiresAt))) {
        active = ticket;
      } else if (ticket.status == DepositStatus.verified &&
          (receipt == null ||
              (ticket.verifiedAt ?? ticket.createdAt).isAfter(
                receipt.verifiedAt ?? receipt.createdAt,
              ))) {
        receipt = ticket;
      }
    }
    return active ?? receipt;
  }

  String _today(DateTime now, {required bool shortMonth}) {
    final wib = now.toUtc().add(const Duration(hours: 7));
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return '${weekdays[wib.weekday - 1]}, ${formatTanggal(wib, shortMonth: shortMonth)}';
  }

  void _methodology(
    BuildContext context,
    PersonalImpactStats stats,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: AppSpacing.sheetPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            _SectionHeading(
              'Metodologi dampak',
              action: 'Tutup',
              onAction: () => Navigator.pop(sheet),
            ),
            const Text(
              'Berat berasal dari setoran yang sudah ditimbang. Estimasi emisi memakai faktor per kategori sampah.',
            ),
            LabelValueRow(
              label: const Text('Estimasi emisi dihindari'),
              value: Text(formatCo2e(stats.totalCo2eSavedKg)),
            ),
            const Text(
              'SDG 12.3 mencakup pengurangan sampah pangan. SDG 12.5 mencakup guna ulang dan daur ulang.',
            ),
            const ExpansionTile(
              title: Text('Rujukan perhitungan'),
              children: [Text(kEmissionMethodologyNote)],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Spread extends StatelessWidget {
  const _Spread({required this.main, required this.side});
  final Widget main, side;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xxl,
    children: [
      Expanded(flex: 3, child: main),
      Expanded(flex: 2, child: side),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, {this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.xs,
    children: [
      Semantics(
        container: true,
        headingLevel: 2,
        child: Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium!.copyWith(
            fontFamily: 'DM Serif Text',
            fontWeight: FontWeight.w400,
            color: context.semanticColors.onSuccessContainer,
          ),
        ),
      ),
      if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
    ],
  );
}

class _Agenda extends StatelessWidget {
  const _Agenda({
    required this.events,
    required this.onEvent,
    required this.onAll,
  });
  final List<CleanUpEvent> events;
  final ValueChanged<CleanUpEvent> onEvent;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(
          'Kegiatan mendatang',
          action: 'Lihat semua',
          onAction: onAll,
        ),
        if (events.isEmpty) const Text('Belum ada kegiatan terjadwal.'),
        for (final event in events) ...[
          const Divider(),
          InkWell(
            onTap: () => onEvent(event),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Semantics(
                    label: formatTanggal(event.date),
                    excludeSemantics: true,
                    child: SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(46),
                      child: Column(
                        children: [
                          Text(
                            '${event.date.day}',
                            style: tabularNumbers(text.headlineMedium!)
                                .copyWith(
                                  fontFamily: 'DM Serif Text',
                                  fontWeight: FontWeight.w400,
                                  color: colors.onSuccessContainer,
                                ),
                          ),
                          Text(
                            formatTanggal(event.date).split(' ')[1],
                            style: text.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.title, style: text.titleMedium),
                        Text(event.location, style: text.bodySmall),
                        if (event.isDemo && !EnvConfig.isDemoMode)
                          Text('Simulasi', style: text.labelMedium),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

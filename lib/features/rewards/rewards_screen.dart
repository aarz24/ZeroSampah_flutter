import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/env_config.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/widgets/ui_kit.dart';
import 'rewards_service.dart';
import 'widgets/reward_catalog_card.dart';
import 'widgets/reward_wallet_header.dart';
import 'widgets/reward_wallet_sheet.dart';

class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen>
    with AutomaticKeepAliveClientMixin {
  RewardCategory? _category;
  String? _busy;
  final _retryKeys = <String, String>{};

  @override
  bool get wantKeepAlive => true;

  Future<void> _refresh() async {
    final ledgerRefresh = ref.read(pointsLedgerProvider.notifier).refresh();
    final catalogRefresh = ref.refresh(rewardsCatalogProvider.future);
    try {
      await catalogRefresh;
    } catch (_) {
      // The catalog's error state contains the retry control.
    }
    await ledgerRefresh;
  }

  Future<void> _redeem(Reward reward) async {
    if (_busy != null) return;
    final balance = ref.read(pointsLedgerProvider).balance;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Tukar ${reward.title}?',
      message:
          'Biaya penukaran ${formatPoints(reward.pointsCost)}. '
          'Sisa saldo ${formatPoints(balance - reward.pointsCost)}. '
          'Voucher simulasi hanya berlaku di aplikasi.',
      icon: Icons.confirmation_number_outlined,
      confirm: 'Tukar poin',
    );
    if (!mounted || !confirmed || _busy != null) return;
    setState(() => _busy = reward.id);
    try {
      final key = _retryKeys.putIfAbsent(reward.id, () => const Uuid().v4());
      final voucher = await ref
          .read(pointsLedgerProvider.notifier)
          .redeem(reward.id, idempotencyKey: key);
      _retryKeys.remove(reward.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xl,
          ),
          title: const Text('Penukaran berhasil'),
          contentPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          content: SizedBox(
            width: 360,
            child: RewardVoucherTicket(voucher: voucher),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Penukaran belum berhasil. Periksa saldo dan koneksi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _openWallet(RewardWalletPage page) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => RewardWalletSheet(page: page),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ledger = ref.watch(pointsLedgerProvider);
    final catalogState = ref.watch(rewardsCatalogProvider);
    final catalog = catalogState.asData?.value;
    final balance = EnvConfig.isDemoMode
        ? ledger.balance
        : ledger.serverBalance;
    final affordableCount = balance == null
        ? null
        : catalog?.where((r) => r.pointsCost <= balance).length;
    final filtered =
        [
          for (final reward in catalog ?? const <Reward>[])
            if (_category == null || reward.category == _category) reward,
        ]..sort((a, b) {
          final cost = a.pointsCost.compareTo(b.pointsCost);
          if (cost != 0) return cost;
          final category = a.category.index.compareTo(b.category.index);
          return category != 0 ? category : a.title.compareTo(b.title);
        });
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final body = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final sidebar =
                  bounds.maxWidth / scale >= 980 &&
                  bounds.maxHeight / scale >= 480;
              final margin = bounds.maxWidth / scale >= 650
                  ? AppSpacing.xl
                  : AppSpacing.md;
              final wallet = RewardWalletHeader(
                balance: balance,
                affordableCount: affordableCount,
                voucherCount: balance == null ? null : ledger.vouchers.length,
                tall: sidebar,
                onVouchers: () => _openWallet(RewardWalletPage.vouchers),
                onHistory: () => _openWallet(RewardWalletPage.history),
              );
              final sidebarWidth = (bounds.maxWidth * .25).clamp(260.0, 324.0);
              final catalogWidth =
                  bounds.maxWidth -
                  2 * margin -
                  (sidebar ? sidebarWidth + AppSpacing.xl : 0);
              final columns = catalogWidth / scale >= 670 ? 2 : 1;
              final list = RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  key: const PageStorageKey('hadiah-katalog'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidebar ? 0 : margin,
                        AppSpacing.md,
                        margin,
                        AppSpacing.xl,
                      ),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (!sidebar)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xl,
                                ),
                                child: wallet,
                              ),
                            ),
                          if (ledger.error != null)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: AppErrorView(
                                  'Saldo belum bisa diperbarui.',
                                  onRetry: () => ref
                                      .read(pointsLedgerProvider.notifier)
                                      .refresh(),
                                ),
                              ),
                            ),
                          SliverToBoxAdapter(
                            child: _CatalogHeading(
                              count: catalog == null ? null : filtered.length,
                              category: _category,
                              onSelect: (value) =>
                                  setState(() => _category = value),
                            ),
                          ),
                          if (catalogState.hasError)
                            SliverToBoxAdapter(
                              child: AppErrorView(
                                'Katalog hadiah belum termuat.',
                                onRetry: () =>
                                    ref.invalidate(rewardsCatalogProvider),
                              ),
                            )
                          else if (catalog == null)
                            const SliverToBoxAdapter(child: SkeletonCardList())
                          else if (filtered.isEmpty)
                            SliverToBoxAdapter(
                              child: AppEmptyView(
                                'Belum ada hadiah',
                                _category == null
                                    ? 'Hadiah akan muncul saat katalog tersedia.'
                                    : 'Pilih kategori lain untuk melihat hadiah yang tersedia.',
                                icon: Icons.redeem_outlined,
                              ),
                            )
                          else
                            SliverList.separated(
                              itemCount: (filtered.length / columns).ceil(),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.sm),
                              itemBuilder: (context, index) {
                                Widget card(Reward reward) => RewardCatalogCard(
                                  key: ValueKey(reward.id),
                                  reward: reward,
                                  balance: balance,
                                  busy: _busy == reward.id,
                                  alignActions: columns > 1,
                                  onRedeem:
                                      _busy == null &&
                                          ledger.error == null &&
                                          balance != null &&
                                          balance >= reward.pointsCost
                                      ? () => _redeem(reward)
                                      : null,
                                );
                                if (columns == 1) return card(filtered[index]);
                                final start = index * columns;
                                return IntrinsicHeight(
                                  child: Row(
                                    spacing: AppSpacing.sm,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: card(filtered[start])),
                                      Expanded(
                                        child: start + 1 < filtered.length
                                            ? card(filtered[start + 1])
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
              if (!sidebar) return list;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      margin,
                      AppSpacing.md,
                      AppSpacing.xl,
                      AppSpacing.md,
                    ),
                    child: SizedBox(
                      width: sidebarWidth,
                      child: SingleChildScrollView(
                        primary: false,
                        child: wallet,
                      ),
                    ),
                  ),
                  Expanded(child: list),
                ],
              );
            },
          ),
        ),
      ),
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hadiah & poin'),
        actions: [
          IconButton(
            tooltip: 'Perbarui saldo poin',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: body,
    );
  }
}

class _CatalogHeading extends StatelessWidget {
  const _CatalogHeading({
    required this.count,
    required this.category,
    required this.onSelect,
  });

  final int? count;
  final RewardCategory? category;
  final ValueChanged<RewardCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final chips = [
      for (final value in [null, ...RewardCategory.values])
        ChoiceChip(
          label: Text(value?.label ?? 'Semua'),
          selected: category == value,
          onSelected: (_) => onSelect(value),
          showCheckmark: false,
          selectedColor: colors.onSuccessContainer,
          backgroundColor: colors.surfaceCard,
          labelStyle: text.labelMedium!.copyWith(
            color: category == value ? Colors.white : colors.textPrimary,
            fontWeight: category == value ? FontWeight.w700 : FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.circular(AppRadius.xs),
          ),
          side: BorderSide(
            color: category == value
                ? colors.onSuccessContainer
                : colors.borderSubtle,
          ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Katalog hadiah',
                  style: text.headlineMedium!.copyWith(
                    fontFamily: 'DM Serif Text',
                    fontSize: 30,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -.5,
                    height: 1.15,
                  ),
                ),
              ),
              if (count != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    '$count pilihan',
                    style: text.labelMedium!.copyWith(color: colors.textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Voucher simulasi hanya berlaku di aplikasi.',
            style: text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (MediaQuery.textScalerOf(context).scale(16) > 21)
            Wrap(spacing: AppSpacing.xs, children: chips)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              primary: false,
              child: Row(spacing: AppSpacing.xs, children: chips),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/user_role_provider.dart';
import '../../../core/config/env_config.dart';
import '../../../core/services/points_ledger_service.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/widgets/ui_kit.dart';

enum RewardWalletPage { vouchers, history }

class RewardWalletSheet extends ConsumerWidget {
  const RewardWalletSheet({super.key, required this.page});

  final RewardWalletPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(pointsLedgerProvider);
    final vouchersPage = page == RewardWalletPage.vouchers;
    final title = vouchersPage ? 'Voucher saya' : 'Riwayat poin';
    final vouchers = [...ledger.vouchers]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final entries = [...ledger.entries]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final count = vouchersPage ? vouchers.length : entries.length;
    final waiting = !EnvConfig.isDemoMode && ledger.serverBalance == null;
    final unavailable =
        waiting &&
        (ref.watch(supabaseClientProvider) == null ||
            ref.watch(userProfileProvider.select((value) => value.id.isEmpty)));
    final error =
        ledger.error ?? (unavailable ? 'Dompet poin belum tersambung.' : null);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: text.headlineSmall!.copyWith(
                          fontFamily: 'DM Serif Text',
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: AppSpacing.lg),
              Flexible(
                child: CustomScrollView(
                  shrinkWrap: true,
                  slivers: [
                    if (error != null)
                      SliverToBoxAdapter(
                        child: Semantics(
                          liveRegion: true,
                          child: AppErrorView(
                            error,
                            onRetry: () => ref
                                .read(pointsLedgerProvider.notifier)
                                .refresh(),
                          ),
                        ),
                      ),
                    if (count > 0)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        sliver: SliverList.separated(
                          itemCount: count,
                          separatorBuilder: (_, _) => vouchersPage
                              ? const SizedBox(height: AppSpacing.sm)
                              : const Divider(height: 1),
                          itemBuilder: (_, index) => vouchersPage
                              ? RewardVoucherTicket(voucher: vouchers[index])
                              : _HistoryEntry(entry: entries[index]),
                        ),
                      )
                    else if (error == null)
                      SliverToBoxAdapter(
                        child: waiting
                            ? const SkeletonCardList(count: 1)
                            : vouchersPage
                            ? const AppEmptyView(
                                'Belum ada voucher',
                                'Tukar hadiah di katalog untuk menyimpan kode voucher di sini.',
                                icon: Icons.confirmation_number_outlined,
                              )
                            : const AppEmptyView(
                                'Belum ada transaksi poin',
                                'Poin masuk dan penukaran hadiah akan tercatat di sini.',
                                icon: Icons.receipt_long_outlined,
                              ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RewardVoucherTicket extends StatelessWidget {
  const RewardVoucherTicket({super.key, required this.voucher});

  final RewardVoucher voucher;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        border: Border.all(
          color: colors.borderSubtle,
          width: colors.borderWidth,
        ),
        borderRadius: AppRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  spacing: AppSpacing.xs,
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 18,
                      color: colors.onRewardGoldContainer,
                    ),
                    Expanded(
                      child: Text(
                        'Voucher simulasi',
                        style: text.labelLarge!.copyWith(
                          color: colors.onRewardGoldContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  voucher.title,
                  style: text.titleLarge!.copyWith(
                    fontFamily: 'DM Serif Text',
                    fontWeight: FontWeight.normal,
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    Text(
                      formatPoints(voucher.pointsCost),
                      style: tabularNumbers(text.labelLarge!),
                    ),
                    Text(
                      formatTanggal(voucher.createdAt.toLocal()),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const TicketDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                _VoucherCode(key: ValueKey(voucher.code), code: voucher.code),
                Text(
                  'Hanya berlaku di aplikasi. Voucher simulasi tidak dapat dicairkan.',
                  style: text.bodySmall!.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VoucherCode extends StatefulWidget {
  const _VoucherCode({super.key, required this.code});
  final String code;

  @override
  State<_VoucherCode> createState() => _VoucherCodeState();
}

class _VoucherCodeState extends State<_VoucherCode> {
  bool? _copied;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Column(
      spacing: AppSpacing.xxs,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodeCopyBox(
          widget.code,
          onCopied: () => setState(() => _copied = true),
          onCopyFailed: () => setState(() => _copied = false),
        ),
        if (_copied case final copied?)
          Semantics(
            liveRegion: true,
            child: Text(
              copied
                  ? CodeCopyBox.copiedMessage
                  : CodeCopyBox.copyFailedMessage,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: copied ? colors.success : colors.danger,
              ),
            ),
          ),
      ],
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.entry});
  final PointTransaction entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final amount = Text(
      '${entry.delta > 0 ? '+' : ''}${formatPoints(entry.delta)}',
      style: tabularNumbers(
        text.labelLarge!.copyWith(
          color: entry.delta < 0
              ? colors.onRewardGoldContainer
              : colors.success,
        ),
      ),
    );
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(entry.description, style: text.titleSmall),
        Text(
          formatTanggalWaktu(entry.createdAt.toLocal()),
          style: text.bodySmall!.copyWith(color: colors.textMuted),
        ),
      ],
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (bounds.maxWidth / scale < 280) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [detail, amount],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                Expanded(flex: 2, child: detail),
                Flexible(
                  child: Align(alignment: Alignment.centerRight, child: amount),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

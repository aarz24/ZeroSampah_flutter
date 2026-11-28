import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class RewardWalletHeader extends StatelessWidget {
  const RewardWalletHeader({
    super.key,
    required this.balance,
    required this.affordableCount,
    required this.voucherCount,
    required this.tall,
    required this.onVouchers,
    required this.onHistory,
  });

  final int? balance, affordableCount, voucherCount;
  final bool tall;
  final VoidCallback onVouchers, onHistory;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final green = colors.isHighContrast
        ? Colors.black
        : const Color(0xFF173D2C);
    final cream = colors.isHighContrast
        ? Colors.white
        : const Color(0xFFFFF5D8);
    final balanceLabel = balance == null ? '—' : formatPoints(balance!);
    final amount = balanceLabel.split(' ').first;
    final count = affordableCount;
    final balancePanel = Padding(
      padding: EdgeInsets.all(tall ? AppSpacing.lg : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Saldo poin aktif',
            style: text.labelLarge!.copyWith(color: cream),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text.rich(
            TextSpan(
              text: amount,
              children: [
                if (balance != null)
                  TextSpan(
                    text: ' poin',
                    style: text.titleMedium!.copyWith(color: cream),
                  ),
              ],
            ),
            semanticsLabel: balance == null
                ? 'Saldo belum tersedia'
                : balanceLabel,
            style: tabularNumbers(text.displaySmall!).copyWith(
              color: cream,
              fontFamily: 'DM Serif Text',
              fontSize: amount.length > 8 ? 34 : 52,
              fontWeight: FontWeight.w400,
              height: 1.05,
            ),
          ),
          if (count != null && balance != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$count hadiah bisa ditukar',
              style: text.bodySmall!.copyWith(color: cream),
            ),
          ],
        ],
      ),
    );
    final art = Image.asset(
      'assets/images/hadiah-counter.webp',
      fit: BoxFit.cover,
      alignment: const Alignment(0, .1),
      excludeFromSemantics: true,
    );
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth / scale;
          final sideArt = !tall && available >= 265 && amount.length <= 6;
          final stackActions = tall || available < 320;
          final vouchers = _WalletShortcut(
            icon: Icons.confirmation_number_outlined,
            label: 'Voucher saya',
            count: voucherCount,
            stacked: stackActions,
            onPressed: onVouchers,
          );
          final history = _WalletShortcut(
            icon: Icons.receipt_long_outlined,
            label: 'Riwayat poin',
            stacked: stackActions,
            onPressed: onHistory,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tall) AspectRatio(aspectRatio: 1.85, child: art),
              ColoredBox(
                color: green,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (sideArt)
                      Positioned(
                        top: 0,
                        right: 0,
                        bottom: 0,
                        width: constraints.maxWidth * .38,
                        child: art,
                      ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: tall ? 142 : 134,
                        maxWidth: constraints.maxWidth * (sideArt ? .62 : 1),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: balancePanel,
                      ),
                    ),
                  ],
                ),
              ),
              if (stackActions) ...[
                vouchers,
                Divider(
                  height: 1,
                  indent: AppSpacing.md,
                  endIndent: AppSpacing.md,
                  color: colors.borderSubtle,
                ),
                history,
              ] else
                Row(
                  children: [
                    Expanded(child: vouchers),
                    SizedBox(
                      height: 20,
                      child: VerticalDivider(
                        width: 1,
                        color: colors.borderSubtle,
                      ),
                    ),
                    Expanded(child: history),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _WalletShortcut extends StatelessWidget {
  const _WalletShortcut({
    required this.icon,
    required this.label,
    required this.stacked,
    required this.onPressed,
    this.count,
  });

  final IconData icon;
  final String label;
  final bool stacked;
  final VoidCallback onPressed;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: const RoundedRectangleBorder(),
        foregroundColor: colors.textPrimary,
        padding: EdgeInsets.symmetric(
          horizontal: stacked ? AppSpacing.md : AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
      ),
      child: Semantics(
        label: label,
        value: count == null ? null : '$count voucher',
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: stacked
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              fit: stacked ? FlexFit.tight : FlexFit.loose,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xxs,
                children: [
                  Text(label, style: text.labelMedium),
                  if (count != null)
                    Text(
                      '($count)',
                      style: tabularNumbers(
                        text.labelMedium!,
                      ).copyWith(color: colors.textMuted),
                    ),
                ],
              ),
            ),
            if (stacked)
              Icon(Icons.chevron_right, size: 18, color: colors.textMuted),
          ],
        ),
      ),
    );
  }
}

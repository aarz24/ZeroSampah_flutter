import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../deposit_models.dart';

class DepositPassbook extends StatelessWidget {
  const DepositPassbook({
    super.key,
    required this.rupiah,
    required this.verifiedKg,
    required this.verifiedCount,
    required this.simulated,
    required this.tall,
    required this.showCover,
    this.activeTicket,
    this.onOpenTicket,
  });

  final int rupiah, verifiedCount;
  final double verifiedKg;
  final bool simulated, tall, showCover;
  final DepositTicket? activeTicket;
  final VoidCallback? onOpenTicket;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final ink = colors.onSuccessContainer;
    final ticket = activeTicket;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    final balance = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          simulated ? 'Saldo simulasi' : 'Saldo bank sampah',
          style: text.labelLarge!.copyWith(color: ink),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          formatRupiah(rupiah),
          style: tabularNumbers(text.displaySmall!).copyWith(
            fontFamily: 'DM Serif Text',
            fontWeight: FontWeight.w400,
            color: ink,
          ),
        ),
      ],
    );
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showCover && (!largeText || tall))
            AspectRatio(
              aspectRatio: tall ? 2.1 : 2.7,
              child: Image.asset(
                'assets/images/setor-counter.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.35),
                semanticLabel:
                    'Warga menunjukkan tiket di meja timbang bank sampah.',
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                balance,
                _BookEntry(
                  'Sudah ditimbang',
                  '${formatKg(verifiedKg)} · $verifiedCount setoran',
                ),
              ],
            ),
          ),
          if (ticket != null)
            Material(
              color: ink,
              child: Semantics(
                container: true,
                button: true,
                enabled: onOpenTicket != null,
                child: InkWell(
                  onTap: onOpenTicket,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.qr_code_2,
                          color: colors.surfaceCard,
                          size: 30,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Buka QR aktif',
                                style: text.titleMedium!.copyWith(
                                  color: colors.surfaceCard,
                                ),
                              ),
                              Text(
                                ticket.dropPointName,
                                style: text.bodySmall!.copyWith(
                                  color: colors.surfaceCard,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(Icons.arrow_forward, color: colors.surfaceCard),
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

class _BookEntry extends StatelessWidget {
  const _BookEntry(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall!.copyWith(
              color: context.semanticColors.textMuted,
            ),
          ),
          Text(value, style: tabularNumbers(text.titleMedium!)),
        ],
      ),
    );
  }
}

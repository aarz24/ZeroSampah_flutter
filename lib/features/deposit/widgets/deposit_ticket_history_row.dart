import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../deposit_models.dart';
import 'deposit_material_picker.dart';

String depositStatusLabel(DepositStatus status) => switch (status) {
  DepositStatus.pending => 'Menunggu penimbangan',
  DepositStatus.verified => 'Terverifikasi',
  DepositStatus.expired => 'Kedaluwarsa',
  DepositStatus.cancelled => 'Dibatalkan',
};

IconData depositStatusIcon(DepositStatus status) => switch (status) {
  DepositStatus.pending => Icons.qr_code_2_rounded,
  DepositStatus.verified => Icons.verified_outlined,
  DepositStatus.expired => Icons.timer_off_outlined,
  DepositStatus.cancelled => Icons.block_outlined,
};

class DepositTicketHistoryRow extends StatelessWidget {
  const DepositTicketHistoryRow({
    super.key,
    required this.ticket,
    required this.onTap,
    this.status,
  });

  final DepositTicket ticket;
  final VoidCallback onTap;
  final DepositStatus? status;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final status = this.status ?? ticket.effectiveStatus();
    final pending = status == DepositStatus.pending;
    final verified = status == DepositStatus.verified;
    final date = verified
        ? ticket.verifiedAt ?? ticket.createdAt
        : ticket.createdAt;
    final when = pending
        ? 'Berlaku hingga ${formatTanggalWaktu(ticket.expiresAt.toLocal())}'
        : formatTanggal(date.toLocal());
    final weight = formatKg(ticket.totalWeightKg);
    final amount = verified ? formatRupiah(ticket.totalRp) : null;
    final accent = switch (status) {
      DepositStatus.pending ||
      DepositStatus.verified => colors.onSuccessContainer,
      DepositStatus.expired || DepositStatus.cancelled => colors.textMuted,
    };
    final label = [
      depositStatusLabel(status),
      ticket.dropPointName,
      for (final item in ticket.items) item.category.label,
      when,
      ?amount,
      verified ? weight : 'Perkiraan $weight',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      hint: pending ? 'Tampilkan QR' : 'Buka rincian tiket',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: pending ? colors.surfaceTinted : colors.surfaceCard,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: pending ? accent : colors.borderSubtle,
            width: colors.borderWidth,
          ),
          borderRadius: AppRadius.circular(AppRadius.sm),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                if (ticket.items.isNotEmpty &&
                    MediaQuery.textScalerOf(context).scale(16) < 24) ...[
                  ClipRRect(
                    borderRadius: AppRadius.circular(AppRadius.xs),
                    child: DepositMaterialImage(
                      ticket.items.first.category,
                      size: 48,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            depositStatusIcon(status),
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              depositStatusLabel(status),
                              style: text.labelLarge!.copyWith(color: accent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(ticket.dropPointName, style: text.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          Text(when, style: text.bodySmall),
                          Text(
                            verified ? weight : 'Perkiraan $weight',
                            style: tabularNumbers(text.bodySmall!),
                          ),
                          if (amount != null)
                            Text(
                              amount,
                              style: tabularNumbers(text.labelLarge!),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.arrow_forward_rounded, color: accent, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

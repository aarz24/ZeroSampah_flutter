import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../deposit/deposit_models.dart';
import '../../deposit/widgets/deposit_material_picker.dart';
import '../../deposit/widgets/ticket_countdown_badge.dart';
import 'counter_palette.dart';

/// A resident's open QR ticket waiting at the counter.
class OperatorQueueRow extends StatelessWidget {
  const OperatorQueueRow({
    super.key,
    required this.ticket,
    required this.now,
    required this.onWeigh,
  });

  final DepositTicket ticket;
  final DateTime Function() now;
  final VoidCallback? onWeigh;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final materials = ticket.items.map((i) => i.category.label).join(', ');
    final estimate = 'Perkiraan ${formatKg(ticket.totalEstimatedWeightKg)}';
    final accent = colors.onSuccessContainer;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ticket.userName,
          style: text.titleMedium!.copyWith(fontWeight: FontWeight.w700),
        ),
        if (materials.isNotEmpty)
          Text(
            materials,
            style: text.bodySmall!.copyWith(color: colors.textMuted),
          ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          estimate,
          style: tabularNumbers(text.labelLarge!).copyWith(color: accent),
        ),
        const SizedBox(height: 2),
        TicketCountdownBadge(expires: ticket.expiresAt, now: now),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      enabled: onWeigh != null,
      label: [
        'Timbang setoran ${ticket.userName}',
        if (materials.isNotEmpty) materials,
        estimate,
        'Berlaku hingga ${formatTanggalWaktu(ticket.expiresAt.toLocal())}',
      ].join(', '),
      excludeSemantics: true,
      onTap: onWeigh,
      child: Material(
        color: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.sm),
          side: BorderSide(
            color: colors.isHighContrast
                ? colors.textPrimary
                : colors.borderSubtle,
            width: colors.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onWeigh,
          child: Ink(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: palette.cloth, width: 4)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  if (scale < 1.5 && ticket.items.isNotEmpty)
                    CounterMaterialTile(
                      DepositMaterialImage(
                        ticket.items.first.category,
                        size: 44,
                      ),
                      extra: ticket.items.length - 1,
                    ),
                  Expanded(child: details),
                  if (scale < 1.5)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.cloth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          child: Icon(
                            Icons.scale_outlined,
                            size: 18,
                            color: palette.paper,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

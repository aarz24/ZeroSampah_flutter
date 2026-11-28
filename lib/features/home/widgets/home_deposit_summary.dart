import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../deposit/deposit_models.dart';
import '../../impact/impact_models.dart';

class HomeDepositSummary extends StatelessWidget {
  const HomeDepositSummary({
    super.key,
    required this.stats,
    required this.onMethodology,
  });

  final PersonalImpactStats stats;
  final VoidCallback onMethodology;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final compactType =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(250);
    final paper = colors.surfaceWarm;
    final weight = formatKg(stats.totalDivertedKg);
    final labelStyle = text.labelMedium!.copyWith(color: paper);
    final measureStyle = tabularNumbers(
      text.headlineSmall!.copyWith(color: paper),
    );
    Widget balance(String label, String value) => Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: labelStyle),
          Text(value, style: measureStyle),
        ],
      ),
    );
    return Material(
      color: colors.onSuccessContainer,
      borderRadius: AppRadius.circular(AppRadius.xs),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Berat terverifikasi',
                    style: text.titleSmall!.copyWith(color: paper),
                  ),
                ),
                IconButton(
                  tooltip: 'Cara menghitung',
                  onPressed: onMethodology,
                  color: paper,
                  icon: const Icon(Icons.info_outline_rounded, size: 20),
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    text: weight.split(' ').first,
                    children: [
                      TextSpan(
                        text: ' kg',
                        style: text.headlineMedium!.copyWith(
                          color: paper,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  semanticsLabel: weight,
                  style: (compactType ? text.displaySmall! : text.displayLarge!)
                      .copyWith(
                        fontFamily: 'DM Serif Text',
                        fontWeight: FontWeight.w400,
                        height: 1.05,
                        color: paper,
                      ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    'dari ${stats.depositsCount} setoran',
                    style: text.bodySmall!.copyWith(color: paper),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(
                color: paper.withValues(
                  alpha: colors.isHighContrast ? .85 : .38,
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, size) {
                final tabungan = balance(
                  'Tabungan sampah',
                  formatRupiah(stats.rupiahBalance),
                );
                final points = balance(
                  'Saldo poin',
                  formatPoints(stats.pointsBalance),
                );
                if (size.maxWidth <
                    MediaQuery.textScalerOf(context).scale(250)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.sm,
                    children: [tabungan, points],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.md,
                  children: [
                    Expanded(child: tabungan),
                    Expanded(child: points),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class HomeDepositTicket extends StatelessWidget {
  const HomeDepositTicket({
    super.key,
    required this.ticket,
    required this.onOpen,
  });

  final DepositTicket ticket;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final pending = ticket.status == DepositStatus.pending;
    final status = pending ? 'Menunggu timbang' : 'Setoran terakhir';
    final action = pending ? 'Buka tiket' : 'Lihat struk';
    final weight = formatKg(
      pending ? ticket.totalEstimatedWeightKg : ticket.totalWeightKg,
    );
    final detail = pending ? 'Estimasi $weight' : weight;
    return Semantics(
      container: true,
      button: true,
      label: '$action, $status, ${ticket.dropPointName}, $detail',
      excludeSemantics: true,
      onTap: onOpen,
      child: Material(
        color: colors.surfaceWarm,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.xs),
          side: BorderSide(
            color: colors.isHighContrast
                ? colors.textPrimary
                : colors.onRewardGoldContainer.withValues(alpha: .32),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  spacing: AppSpacing.xs,
                  children: [
                    Icon(
                      pending
                          ? Icons.confirmation_number_outlined
                          : Icons.receipt_long_outlined,
                      size: 20,
                      color: colors.onRewardGoldContainer,
                    ),
                    Expanded(
                      child: Text(
                        status,
                        style: text.labelLarge!.copyWith(
                          color: colors.onRewardGoldContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(ticket.dropPointName, style: text.titleLarge),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(detail, style: tabularNumbers(text.bodyMedium!)),
                    Text.rich(
                      TextSpan(
                        text: '$action ',
                        children: const [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(Icons.arrow_forward_rounded, size: 18),
                          ),
                        ],
                      ),
                      style: text.labelLarge!.copyWith(
                        color: colors.onSuccessContainer,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

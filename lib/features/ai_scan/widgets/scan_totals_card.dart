import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../maps/drop_point_models.dart';

class ScanTotalsCard extends StatelessWidget {
  const ScanTotalsCard({
    super.key,
    required this.total,
    required this.destination,
    required this.rateMessage,
    required this.weightKg,
    required this.co2eKg,
    required this.groupsItems,
    required this.onDeposit,
    required this.onSpeak,
    required this.onAdd,
    required this.speaking,
  });

  final WasteImpact? total;
  final DropPoint? destination;
  final String rateMessage;
  final double weightKg, co2eKg;
  final bool groupsItems, speaking;
  final VoidCallback? onDeposit;
  final VoidCallback onSpeak, onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final quote = total;
    final point = destination;
    return AppSurfaceCard(
      backgroundColor: colors.surfaceWarm,
      radius: AppRadius.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Estimasi setoran', style: text.titleMedium),
          ),
          if (quote != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              formatRupiah(quote.rupiah),
              style: tabularNumbers(text.headlineLarge!).copyWith(
                fontFamily: 'DM Serif Text',
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: colors.textMuted),
          const SizedBox(height: AppSpacing.sm),
          for (final (label, value) in [
            ('Total berat', formatKg(quote?.weightKg ?? weightKg)),
            if (quote != null) ('Perkiraan poin', formatPoints(quote.points)),
            ('Perkiraan emisi dihindari', formatCo2e(quote?.co2eKg ?? co2eKg)),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: MergeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(label, style: text.bodyMedium),
                    Text(value, style: tabularNumbers(text.titleSmall!)),
                  ],
                ),
              ),
            ),
          Divider(height: 1, color: colors.borderSubtle),
          const SizedBox(height: AppSpacing.sm),
          if (point != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: colors.textMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(point.name, style: text.titleSmall),
                      Text(
                        point.isDemo ? 'Tarif simulasi' : 'Lokasi setoran',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (quote == null) Text(rateMessage, style: text.bodyMedium),
          if (groupsItems && quote != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Total dibulatkan per kategori, sesuai formulir setoran.',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onDeposit,
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Lanjut buat tiket setoran'),
          ),
          if (onDeposit == null) ...[
            const SizedBox(height: AppSpacing.xs),
            const Text('Isi berat setiap jenis sampah untuk membuat tiket.'),
          ],
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('Tambah jenis sampah'),
              ),
              TextButton.icon(
                onPressed: onSpeak,
                icon: Icon(
                  speaking
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_outlined,
                ),
                label: Text(
                  speaking ? 'Hentikan suara' : 'Bacakan hasil pilah',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

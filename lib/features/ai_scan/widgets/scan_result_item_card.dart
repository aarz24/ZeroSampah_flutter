import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../scan_models.dart';

class ScanResultItemCard extends StatelessWidget {
  const ScanResultItemCard({
    super.key,
    required this.item,
    required this.quote,
    required this.pricePerKg,
    required this.onEdit,
    required this.onRemove,
  });

  final DetectedWasteItem item;
  final WasteImpact? quote;
  final int? pricePerKg;
  final VoidCallback onEdit, onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final category = item.category;
    final estimate = quote;
    final knownWeight = item.estimatedWeightKg > 0;
    final muted = text.bodySmall!.copyWith(color: colors.textMuted);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        border: BorderDirectional(
          start: BorderSide(
            color: colors.isHighContrast ? colors.textPrimary : category.color,
            width: 3,
          ),
          bottom: BorderSide(color: colors.borderSubtle),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xxs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.itemName != category.label) ...[
                        Text(category.label, style: muted),
                        const SizedBox(height: AppSpacing.xxs),
                      ],
                      Semantics(
                        header: true,
                        child: Text(item.itemName, style: text.titleLarge),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(category.icon, color: colors.textMuted),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(item.sortingInstruction, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            Text('Perkiraan', style: muted),
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  knownWeight
                      ? formatKg(item.estimatedWeightKg)
                      : 'Berat belum diisi',
                  style: tabularNumbers(text.titleMedium!),
                ),
                if (estimate != null && knownWeight) ...[
                  Text(
                    formatRupiah(estimate.rupiah),
                    style: tabularNumbers(text.titleMedium!),
                  ),
                  Text(
                    formatPoints(estimate.points),
                    style: tabularNumbers(text.bodyMedium!),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Divider(height: 1, color: colors.borderSubtle),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  [
                    if (pricePerKg != null && estimate != null)
                      pricePerKg == 0
                          ? 'Tanpa nilai jual'
                          : '${formatRupiah(pricePerKg!)}/kg',
                    category.sdgTarget,
                  ].join(' · '),
                  style: muted,
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Tooltip(
                      message: 'Koreksi ${item.itemName}',
                      excludeFromSemantics: true,
                      child: TextButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          'Koreksi',
                          semanticsLabel: 'Koreksi ${item.itemName}',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus ${item.itemName}',
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

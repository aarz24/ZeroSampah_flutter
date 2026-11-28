import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../scan_models.dart';

class ScanResultOverview extends StatelessWidget {
  const ScanResultOverview({
    super.key,
    required this.result,
    required this.fromPhoto,
  });

  final SmartSortScanResult result;
  final bool fromPhoto;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    if (result.isFallback) {
      return AppSurfaceCard(
        backgroundColor: colors.warningContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('Belum ada hasil pemilahan', style: text.titleLarge),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(result.summaryTip),
          ],
        ),
      );
    }
    final origin = result.isDemo
        ? 'Contoh simulasi'
        : fromPhoto
        ? 'Hasil dari foto'
        : 'Hasil pilihan manual';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                result.isDemo
                    ? Icons.menu_book_outlined
                    : fromPhoto
                    ? Icons.photo_outlined
                    : Icons.edit_outlined,
                size: 18,
                color: colors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(origin, style: text.labelLarge)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            header: true,
            child: Text(
              '${result.items.length} barang dalam daftar',
              style: text.headlineMedium!.copyWith(
                fontFamily: 'DM Serif Text',
                fontWeight: FontWeight.w400,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(result.summaryTip, style: text.bodyMedium),
          if (fromPhoto && !result.isDemo && result.confidence > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Keyakinan AI ${result.confidence}%', style: text.bodySmall),
          ],
          if (result.needsManualReview && result.items.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const InfoBanner(
              'Periksa kategori dan berat sebelum menyetor.',
              tone: StatusTone.warning,
            ),
          ],
        ],
      ),
    );
  }
}

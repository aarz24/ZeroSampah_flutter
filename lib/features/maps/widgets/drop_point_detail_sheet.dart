import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/widgets/deposit_material_picker.dart';
import '../drop_point_models.dart';
import 'atlas_symbol.dart';

class DropPointDetailSheet extends StatelessWidget {
  const DropPointDetailSheet({
    super.key,
    required this.point,
    required this.onDeposit,
    this.markerNumber,
    this.preferredMaterial,
  });

  final DropPoint point;
  final VoidCallback onDeposit;
  final int? markerNumber;
  final WasteStreamCategory? preferredMaterial;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final bank = point.type == 'bank_sampah';
    final ink = bank ? colors.onSuccessContainer : colors.onInfoContainer;
    final type = switch (point.type) {
      'ksm' => 'Kelompok swadaya masyarakat',
      'tpst' => 'Tempat pengolahan sampah terpadu',
      'pdu' => 'Pusat daur ulang',
      _ => point.typeLabel,
    };
    final source = point.sourceNote?.trim();
    final categories = [
      if (preferredMaterial case final category?
          when point.acceptedCategories.contains(category))
        category,
      ...point.acceptedCategories.where(
        (category) => category != preferredMaterial,
      ),
    ];
    final note = source != null && source.isNotEmpty
        ? source
        : point.isDemo
        ? 'Data simulasi. Konfirmasi jadwal dan harga ke pengelola sebelum berkunjung.'
        : null;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .84,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.isHighContrast
                            ? colors.surfaceCard
                            : colors.surfaceWarm,
                        border: Border(
                          bottom: BorderSide(color: ink, width: 2),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                if (markerNumber case final number?)
                                  Semantics(
                                    label: 'Titik $number',
                                    excludeSemantics: true,
                                    child: AtlasSymbol(
                                      number: number,
                                      bank: bank,
                                    ),
                                  )
                                else
                                  Icon(
                                    bank
                                        ? Icons.storefront_outlined
                                        : Icons.warehouse_outlined,
                                    color: ink,
                                  ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    point.isDemo ? '$type · Simulasi' : type,
                                    style: text.labelLarge!.copyWith(
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Semantics(
                              headingLevel: 2,
                              child: Text(
                                point.name,
                                style: text.displaySmall!.copyWith(
                                  fontFamily: 'DM Serif Text',
                                  fontWeight: FontWeight.w400,
                                  color: ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _LocationFact(
                              'Alamat',
                              point.address,
                              copyLabel: 'Salin alamat',
                            ),
                            const Divider(),
                            _LocationFact('Jam buka', point.openingHours),
                            if (point.phone case final phone?
                                when phone.trim().isNotEmpty) ...[
                              const Divider(),
                              _LocationFact(
                                'Telepon',
                                phone,
                                copyLabel: 'Salin nomor telepon',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            headingLevel: 3,
                            child: Text(
                              'Harga beli sampah',
                              style: text.headlineSmall!.copyWith(
                                fontFamily: 'DM Serif Text',
                                fontWeight: FontWeight.w400,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const Divider(),
                          if (point.acceptedCategories.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              child: Text(
                                'Daftar bahan yang diterima belum tersedia.',
                                style: text.bodyMedium,
                              ),
                            ),
                          for (final category in categories) ...[
                            _MaterialRate(
                              category: category,
                              price: point.pricePerKg[category],
                              points: point.pointsPerKg[category],
                            ),
                            const Divider(),
                          ],
                          if (note != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(note, style: text.bodySmall),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            StickyBottomActionBar(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onSuccessContainer,
                ),
                onPressed: onDeposit,
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Setor ke sini'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationFact extends StatelessWidget {
  const _LocationFact(this.label, this.value, {this.copyLabel});
  final String label, value;
  final String? copyLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final name = Text(
      label,
      style: text.labelMedium!.copyWith(color: colors.textMuted),
    );
    final detail = Text(
      value,
      style: text.bodyMedium!.copyWith(color: colors.textPrimary),
    );
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: '$label, $value',
            excludeSemantics: true,
            child: LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth <
                    MediaQuery.textScalerOf(context).scale(230)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, detail],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(70),
                      child: name,
                    ),
                    Expanded(child: detail),
                  ],
                );
              },
            ),
          ),
        ),
        if (copyLabel != null)
          IconButton(
            tooltip: copyLabel,
            icon: const Icon(Icons.copy_outlined, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$label disalin')));
              }
            },
          ),
      ],
    );
  }
}

class _MaterialRate extends StatelessWidget {
  const _MaterialRate({
    required this.category,
    required this.price,
    required this.points,
  });
  final WasteStreamCategory category;
  final int? price, points;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    return LayoutBuilder(
      builder: (context, bounds) {
        final stack =
            bounds.maxWidth < MediaQuery.textScalerOf(context).scale(250);
        final name = Text(category.label, style: text.titleSmall);
        final amount = Column(
          crossAxisAlignment: stack
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Text(
              price != null
                  ? '${formatRupiah(price!)}/kg'
                  : 'Tarif belum tersedia',
              textAlign: stack ? TextAlign.start : TextAlign.end,
              style:
                  tabularNumbers(
                    price == null ? text.bodySmall! : text.titleMedium!,
                  ).copyWith(
                    color: price == null
                        ? colors.textMuted
                        : colors.onSuccessContainer,
                  ),
            ),
            if (points case final reward?)
              Text(
                '${formatPoints(reward)}/kg',
                style: tabularNumbers(
                  text.bodySmall!,
                ).copyWith(color: colors.textMuted),
              ),
          ],
        );
        return MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                DepositMaterialImage(category, size: 48),
                const SizedBox(width: AppSpacing.sm),
                if (stack)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xxs,
                      children: [name, amount],
                    ),
                  )
                else ...[
                  Expanded(flex: 3, child: name),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(flex: 2, fit: FlexFit.tight, child: amount),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../drop_point_models.dart';
import 'atlas_symbol.dart';

class AtlasDirectoryHeader extends StatelessWidget {
  const AtlasDirectoryHeader({
    super.key,
    required this.count,
    required this.referenceLocation,
    required this.onRefresh,
  });

  final int count;
  final bool referenceLocation;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final origin = referenceLocation ? 'titik acuan kampus' : 'lokasimu';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  headingLevel: 2,
                  child: Text(
                    'Tujuan terdekat',
                    style: text.headlineMedium!.copyWith(
                      fontFamily: 'DM Serif Text',
                      fontWeight: FontWeight.w400,
                      color: colors.onSuccessContainer,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Perbarui peta dan lokasi',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          Text(
            '$count lokasi · Jarak lurus dari $origin',
            style: text.bodySmall!.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class AtlasDestinationRow extends StatelessWidget {
  const AtlasDestinationRow({
    super.key,
    required this.point,
    required this.number,
    required this.distance,
    required this.onTap,
    this.material,
  });

  final DropPoint point;
  final int number;
  final String distance;
  final VoidCallback onTap;
  final WasteStreamCategory? material;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final bank = point.type == 'bank_sampah';
    final ink = bank ? colors.onSuccessContainer : colors.onInfoContainer;
    final rate = point.pricePerKg[material];
    final rateLabel = rate == null
        ? 'Tarif belum tersedia'
        : '${formatRupiah(rate)}/kg';
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(point.name, style: text.titleMedium!.copyWith(height: 1.26)),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          point.address,
          style: text.bodySmall!.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xxs),
        if (material != null)
          Text(
            rateLabel,
            style: tabularNumbers(text.labelLarge!).copyWith(color: ink),
          )
        else
          Text(
            point.openingHours,
            style: tabularNumbers(
              text.labelSmall!,
            ).copyWith(color: colors.textMuted),
          ),
      ],
    );
    final length = Text(
      distance,
      style: tabularNumbers(text.labelLarge!).copyWith(color: ink),
    );
    return Semantics(
      button: true,
      container: true,
      excludeSemantics: true,
      label:
          'Titik $number, ${point.name}, ${point.typeLabel}, $distance. ${point.address}. Jam buka ${point.openingHours}.${material == null ? '' : ' ${material!.label}, $rateLabel.'}',
      hint: 'Buka detail lokasi',
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: colors.borderSubtle,
                  width: colors.borderWidth,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final stack =
                      bounds.maxWidth <
                      MediaQuery.textScalerOf(context).scale(275);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: AtlasSymbol(number: number, bank: bank),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            details,
                            if (stack) ...[
                              const SizedBox(height: AppSpacing.xxs),
                              length,
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (!stack) ...[
                        length,
                        const SizedBox(width: AppSpacing.xxs),
                      ],
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/widgets/deposit_material_picker.dart';

const _groups = [
  (
    title: 'Organik',
    examples: 'Sisa makanan, daun dan ranting',
    sample: WasteStreamCategory.organikKebun,
    categories: [
      WasteStreamCategory.organikSisaMakanan,
      WasteStreamCategory.organikKebun,
    ],
  ),
  (
    title: 'Daur ulang',
    examples: 'Plastik, kertas, logam, kaca dan jelantah',
    sample: WasteStreamCategory.plastikPet,
    categories: [
      WasteStreamCategory.plastikPet,
      WasteStreamCategory.plastikKeras,
      WasteStreamCategory.kertasKarton,
      WasteStreamCategory.logamKaleng,
      WasteStreamCategory.kacaBotol,
      WasteStreamCategory.minyakJelantah,
    ],
  ),
  (
    title: 'B3 & residu',
    examples: 'Baterai, elektronik dan saset',
    sample: WasteStreamCategory.b3Elektronik,
    categories: [
      WasteStreamCategory.b3Elektronik,
      WasteStreamCategory.residuSachet,
    ],
  ),
];

class QuickSortGuideSection extends StatelessWidget {
  const QuickSortGuideSection({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    return LayoutBuilder(
      builder: (context, bounds) {
        final largePrint =
            bounds.maxWidth < MediaQuery.textScalerOf(context).scale(205);
        return Material(
          color: colors.surfaceCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final group in _groups) ...[
                Divider(height: 1, color: colors.borderSubtle),
                ExpansionTile(
                  key: PageStorageKey(group.title),
                  backgroundColor: colors.isHighContrast
                      ? colors.surfaceCard
                      : colors.surfaceWarm,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  leading: largePrint
                      ? null
                      : DepositMaterialImage(group.sample, size: 48),
                  title: Text(group.title, style: text.titleMedium),
                  subtitle: Text(
                    group.examples,
                    style: text.bodySmall!.copyWith(color: colors.textMuted),
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  children: [
                    for (final category in group.categories) ...[
                      Divider(height: 1, color: colors.borderSubtle),
                      _MaterialInstruction(category),
                    ],
                  ],
                ),
              ],
              Divider(height: 1, color: colors.borderSubtle),
            ],
          ),
        );
      },
    );
  }
}

class _MaterialInstruction extends StatelessWidget {
  const _MaterialInstruction(this.category);

  final WasteStreamCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final illustration = DepositMaterialImage(category, size: 40);
    final name = Text(
      category.label,
      style: text.titleSmall!.copyWith(color: colors.onSuccessContainer),
    );
    final instructions = Text(
      category.handlingInstruction,
      style: text.bodyMedium,
    );

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final stack =
                bounds.maxWidth < MediaQuery.textScalerOf(context).scale(280);
            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      illustration,
                      Expanded(child: name),
                    ],
                  ),
                  instructions,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                illustration,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xxs,
                    children: [name, instructions],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

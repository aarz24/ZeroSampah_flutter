import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/widgets/deposit_material_picker.dart';
import '../drop_point_models.dart';

/// A material index showing how many of the enabled destinations accept each item.
class AtlasMaterialSheet extends StatelessWidget {
  const AtlasMaterialSheet({
    super.key,
    required this.points,
    required this.selected,
    required this.onSelected,
  });

  final List<DropPoint> points;
  final WasteStreamCategory? selected;
  final ValueChanged<WasteStreamCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final counts = <WasteStreamCategory, int>{};
    for (final point in points) {
      for (final category in point.acceptedCategories.toSet()) {
        counts.update(category, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final categories = counts.keys.toList()
      ..sort((a, b) => a.label.compareTo(b.label));

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Pilih bahan setoran',
                      style: text.headlineMedium!.copyWith(
                        fontFamily: 'DM Serif Text',
                        fontWeight: FontWeight.w400,
                        color: colors.onSuccessContainer,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _MaterialEntry(
              count: points.length,
              selected: selected == null,
              onTap: () => onSelected(null),
            ),
            LayoutBuilder(
              builder: (context, bounds) {
                final twoColumns =
                    bounds.maxWidth >=
                    MediaQuery.textScalerOf(context).scale(520);
                final width = twoColumns
                    ? (bounds.maxWidth - AppSpacing.lg) / 2
                    : bounds.maxWidth;
                return Wrap(
                  spacing: AppSpacing.lg,
                  children: [
                    for (final category in categories)
                      SizedBox(
                        width: width,
                        child: _MaterialEntry(
                          category: category,
                          count: counts[category]!,
                          selected: selected == category,
                          onTap: () => onSelected(category),
                        ),
                      ),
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

class _MaterialEntry extends StatelessWidget {
  const _MaterialEntry({
    this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final WasteStreamCategory? category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final material = category;
    final label = material?.label ?? 'Semua bahan';
    return Semantics(
      selected: selected,
      button: true,
      label: '$label, $count lokasi',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? colors.surfaceTinted : colors.surfaceCard,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  if (material == null)
                    SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        Icons.layers_outlined,
                        color: colors.onSuccessContainer,
                      ),
                    )
                  else
                    DepositMaterialImage(material, size: 48),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: text.titleSmall),
                        Text('$count lokasi', style: text.bodySmall),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected
                          ? colors.onSuccessContainer
                          : colors.textMuted,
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

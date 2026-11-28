import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';

class DepositMaterialImage extends StatelessWidget {
  const DepositMaterialImage(this.category, {super.key, required this.size});

  final WasteStreamCategory category;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/deposit-materials/${category.id}.webp',
    width: size,
    height: size,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

class DepositMaterialPicker extends StatelessWidget {
  const DepositMaterialPicker({
    super.key,
    required this.categories,
    required this.rateFor,
    required this.onSelected,
  });

  final List<WasteStreamCategory> categories;
  final String Function(WasteStreamCategory) rateFor;
  final ValueChanged<WasteStreamCategory>? onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final largePrint = MediaQuery.textScalerOf(context).scale(16) >= 24;
        final columns = largePrint ? 1 : (bounds.maxWidth >= 530 ? 3 : 2);
        final tileWidth =
            (bounds.maxWidth - (columns - 1) * AppSpacing.xs) / columns;
        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in categories)
              SizedBox(
                width: tileWidth,
                child: _MaterialTile(
                  category: category,
                  rate: rateFor(category),
                  columns: columns,
                  onTap: onSelected == null
                      ? null
                      : () => onSelected!(category),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MaterialTile extends StatelessWidget {
  const _MaterialTile({
    required this.category,
    required this.rate,
    required this.columns,
    required this.onTap,
  });
  final WasteStreamCategory category;
  final String rate;
  final int columns;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final caption = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: columns == 2
                ? 2 *
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(text.titleSmall!.fontSize!) *
                      (text.titleSmall!.height ?? 1)
                : 0,
          ),
          child: Text(category.label, style: text.titleSmall),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(rate, style: text.bodySmall!.copyWith(color: colors.textMuted)),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: 'Tambah ${category.label}, $rate',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.xs),
          side: BorderSide(
            color: colors.borderSubtle,
            width: colors.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: columns == 1
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    children: [
                      DepositMaterialImage(category, size: 56),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: caption),
                      Icon(
                        Icons.add,
                        size: 20,
                        color: colors.onSuccessContainer,
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Ink(
                      color: const Color(0xFFFCF7E9),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          DepositMaterialImage(
                            category,
                            size: columns == 3 ? 108 : 88,
                          ),
                          Positioned(
                            top: AppSpacing.xs,
                            right: AppSpacing.xs,
                            child: Icon(
                              Icons.add_circle_outline,
                              size: 18,
                              color: AppColors.green900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: caption,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

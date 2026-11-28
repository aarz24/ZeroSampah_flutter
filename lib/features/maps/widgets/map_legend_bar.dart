import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

/// The legend doubles as a filter. Each symbol matches its marker on the map.
class MapLegendBar extends StatelessWidget {
  const MapLegendBar({
    super.key,
    required this.bank,
    required this.processing,
    required this.reports,
    required this.onBank,
    required this.onProcessing,
    required this.onReports,
  });

  final bool bank, processing, reports;
  final ValueChanged<bool> onBank, onProcessing, onReports;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final labelStyle = Theme.of(context).textTheme.labelMedium!;
    return LayoutBuilder(
      builder: (context, bounds) {
        final singleRow =
            bounds.maxWidth >= MediaQuery.textScalerOf(context).scale(285);
        return Wrap(
          children: [
            for (final (label, symbol, outline, ink, active, toggle) in [
              (
                'Bank sampah',
                Icons.circle,
                Icons.circle_outlined,
                colors.onSuccessContainer,
                bank,
                onBank,
              ),
              (
                'Pengolahan',
                Icons.square_rounded,
                Icons.crop_square_rounded,
                colors.info,
                processing,
                onProcessing,
              ),
              (
                'Sampah liar',
                Icons.warning_rounded,
                Icons.warning_amber_rounded,
                colors.danger,
                reports,
                onReports,
              ),
            ])
              SizedBox(
                width: singleRow ? bounds.maxWidth / 3 : bounds.maxWidth,
                child: MergeSemantics(
                  child: Semantics(
                    toggled: active,
                    child: TextButton(
                      onPressed: () => toggle(!active),
                      style: TextButton.styleFrom(
                        foregroundColor: active ? ink : colors.textMuted,
                        minimumSize: const Size(48, 48),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        visualDensity: VisualDensity.standard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        alignment: singleRow
                            ? Alignment.center
                            : Alignment.centerLeft,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular(AppRadius.xs),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.xxs,
                        children: [
                          Icon(active ? symbol : outline, size: 15),
                          Flexible(
                            child: Text(
                              label,
                              style: labelStyle.copyWith(
                                color: active
                                    ? colors.textPrimary
                                    : colors.textMuted,
                                decoration: active
                                    ? null
                                    : TextDecoration.lineThrough,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

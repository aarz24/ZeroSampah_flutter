import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import 'counter_palette.dart';

/// One figure on a counter ledger: a small label over a serif number.
class CounterFigure {
  const CounterFigure({
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
  });

  final IconData icon;
  final String label, value;

  /// A smaller word after the number, as "tiket" or "kg".
  final String? unit;
}

/// Figures in a paper strip, split by hairlines. Narrow or enlarged layouts
/// stack them.
class CounterLedger extends StatelessWidget {
  const CounterLedger({super.key, required this.figures, this.size = 26});

  final List<CounterFigure> figures;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final entries = [
      for (final figure in figures) _FigureEntry(figure, size: size),
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        if (bounds.maxWidth / scale < 110.0 * figures.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, entry) in entries.indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: colors.borderWidth,
                    indent: AppSpacing.md,
                    endIndent: AppSpacing.md,
                    color: colors.borderSubtle,
                  ),
                entry,
              ],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, entry) in entries.indexed) ...[
                if (i > 0)
                  VerticalDivider(
                    width: 1,
                    thickness: colors.borderWidth,
                    indent: AppSpacing.sm,
                    endIndent: AppSpacing.sm,
                    color: colors.borderSubtle,
                  ),
                Expanded(child: entry),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FigureEntry extends StatelessWidget {
  const _FigureEntry(this.figure, {required this.size});

  final CounterFigure figure;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final ink = colors.onSuccessContainer;
    final unit = figure.unit;
    return Semantics(
      container: true,
      label: unit == null
          ? '${figure.label}, ${figure.value}'
          : '${figure.label}, ${figure.value} $unit',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              spacing: AppSpacing.xxs,
              children: [
                Icon(figure.icon, size: 15, color: ink),
                Expanded(
                  child: Text(
                    figure.label,
                    style: text.labelMedium!.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  text: figure.value,
                  children: [
                    if (unit != null)
                      TextSpan(
                        text: ' $unit',
                        style: text.labelMedium!.copyWith(color: ink),
                      ),
                  ],
                ),
                maxLines: 1,
                style: tabularNumbers(counterSerif(context, size, ink)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

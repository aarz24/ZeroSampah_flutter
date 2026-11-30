import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

/// Inks of the weighing counter panels: forest cloth, cream paper and gold
/// foil, as on the passbook and podium. High contrast uses black and white.
class CounterPalette {
  const CounterPalette._(this.cloth, this.paper, this.gold);

  factory CounterPalette.of(BuildContext context) =>
      context.semanticColors.isHighContrast
      ? const CounterPalette._(Colors.black, Colors.white, Colors.white)
      : const CounterPalette._(
          AppColors.brandForest,
          AppColors.brandCream,
          AppColors.brandGold,
        );

  final Color cloth, paper, gold;
}

TextStyle counterSerif(BuildContext context, double size, Color color) =>
    Theme.of(context).textTheme.headlineMedium!.copyWith(
      fontFamily: 'DM Serif Text',
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: -.4,
      height: 1.12,
      color: color,
    );

/// Spaced gold capitals above a panel title, as "PERINGKAT 1".
TextStyle counterEyebrow(BuildContext context, Color color) => Theme.of(context)
    .textTheme
    .labelMedium!
    .copyWith(color: color, fontWeight: FontWeight.w700, letterSpacing: 1.3);

/// A waste material print on a cream tile, as in the deposit picker.
class CounterMaterialTile extends StatelessWidget {
  const CounterMaterialTile(
    this.image, {
    super.key,
    this.size = 56,
    this.extra = 0,
  });

  final Widget image;
  final double size;

  /// Further materials on the same ticket, shown as "+N".
  final int extra;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final palette = CounterPalette.of(context);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.isHighContrast
                    ? colors.surfaceCard
                    : const Color(0xFFFCF7E9),
                borderRadius: AppRadius.circular(AppRadius.xs),
                border: Border.all(
                  color: colors.borderSubtle,
                  width: colors.borderWidth,
                ),
              ),
              child: Padding(padding: EdgeInsets.all(size * .1), child: image),
            ),
          ),
          if (extra > 0)
            Positioned(
              right: -4,
              bottom: -4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.cloth,
                  borderRadius: AppRadius.circular(AppRadius.pill),
                  border: Border.all(color: colors.surfaceCard, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  child: Text(
                    '+$extra',
                    style:
                        tabularNumbers(
                          Theme.of(context).textTheme.labelSmall!,
                        ).copyWith(
                          color: palette.paper,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Serif section heading of the operator screens, with an optional note.
class CounterHeading extends StatelessWidget {
  const CounterHeading(this.title, {super.key, this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: counterSerif(context, 22, colors.onSuccessContainer),
          ),
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(note, style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';

class AtlasMasthead extends StatelessWidget {
  const AtlasMasthead({
    super.key,
    required this.simulated,
    required this.material,
    required this.onChooseMaterial,
  });

  final bool simulated;
  final WasteStreamCategory? material;
  final VoidCallback? onChooseMaterial;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 720;
        final scale = MediaQuery.textScalerOf(context);
        // Give enlarged type the full page width on a narrow device.
        final showArt = bounds.maxWidth >= scale.scale(285);
        final inkWidth = showArt
            ? bounds.maxWidth * (wide ? .43 : .54)
            : bounds.maxWidth;
        final inset = wide ? AppSpacing.xl : AppSpacing.md;
        return ColoredBox(
          color: colors.onSuccessContainer,
          child: Stack(
            children: [
              if (showArt)
                Positioned.fill(
                  left: inkWidth,
                  child: Image.asset(
                    'assets/images/peta-banyumas.webp',
                    fit: BoxFit.cover,
                    alignment: const Alignment(.72, .40),
                    excludeFromSemantics: true,
                  ),
                ),
              SizedBox(
                width: inkWidth,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: inset,
                    vertical: wide ? AppSpacing.lg : AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        simulated ? 'Banyumas · Simulasi' : 'Banyumas',
                        style: text.labelMedium!.copyWith(
                          color: colors.surfaceWarm,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Semantics(
                        header: true,
                        child: Text(
                          'Peta setoran',
                          style:
                              (wide ? text.displayMedium : text.displaySmall)!
                                  .copyWith(
                                    fontFamily: 'DM Serif Text',
                                    fontWeight: FontWeight.w400,
                                    color: colors.surfaceWarm,
                                    height: 1.08,
                                  ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      OutlinedButton(
                        onPressed: onChooseMaterial,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.onSuccessContainer,
                          backgroundColor: colors.surfaceWarm,
                          disabledForegroundColor: colors.textMuted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.circular(AppRadius.xs),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.tune_rounded, size: 16),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(material?.label ?? 'Semua bahan'),
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            const Icon(Icons.expand_more, size: 17),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

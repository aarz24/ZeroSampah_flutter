import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class LoginPassbookCover extends StatelessWidget {
  const LoginPassbookCover({super.key, this.tall = false});

  final bool tall;

  // The jacket picks up the three inks in the Banyumas landscape print.
  static const _cloth = Color(0xFF193E32);
  static const _binding = Color(0xFF102E24);
  static const _paper = Color(0xFFFBF2DC);
  static const _foil = Color(0xFFE3C788);
  static const pageShape = BorderRadius.horizontal(
    left: Radius.circular(4),
    right: Radius.circular(AppRadius.xs),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contrast = context.semanticColors.isHighContrast;
    final cloth = contrast ? theme.colorScheme.primary : _cloth;
    final ink = contrast ? theme.colorScheme.onPrimary : _paper;
    final gold = contrast ? ink : _foil;
    final line = gold.withValues(alpha: contrast ? 1 : .62);
    final landscape = Image.asset(
      'assets/images/banyumas-passbook.webp',
      fit: BoxFit.cover,
      // Keep both the weighing dial and the mountain in the narrow crop.
      alignment: tall ? Alignment.center : const Alignment(.65, 0),
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) =>
          Center(child: Icon(Icons.scale_outlined, color: gold, size: 48)),
    );
    final imprint = Text(
      'BANK SAMPAH',
      style: theme.textTheme.labelSmall!.copyWith(
        color: gold,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    );
    final location = Text(
      'Banyumas, Jawa Tengah',
      style: theme.textTheme.labelMedium!.copyWith(
        color: ink,
        fontWeight: FontWeight.w500,
      ),
    );

    return Semantics(
      image: true,
      label: 'Buku setoran bank sampah Banyumas, Jawa Tengah',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: tall
            ? const BorderRadius.horizontal(left: Radius.circular(4))
            : pageShape,
        child: ColoredBox(
          color: cloth,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final title = Text(
                tall ? 'Buku setoran' : 'Buku\nsetoran',
                style: TextStyle(
                  fontFamily: 'DM Serif Text',
                  fontSize: tall ? (width * .133).clamp(40, 62).toDouble() : 35,
                  height: 1.03,
                  letterSpacing: tall ? -1.7 : -.8,
                  color: ink,
                ),
              );
              // The compact jacket takes its height from its typesetting,
              // leaving the image free to crop or grow with the user's font.
              final imageWidth = width * .46;
              return Stack(
                children: [
                  if (tall)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xxl,
                            AppSpacing.xl,
                            AppSpacing.lg,
                            AppSpacing.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              imprint,
                              const SizedBox(height: AppSpacing.xs),
                              title,
                            ],
                          ),
                        ),
                        ColoredBox(
                          color: line,
                          child: const SizedBox(height: 1),
                        ),
                        Expanded(child: landscape),
                        ColoredBox(
                          color: line,
                          child: const SizedBox(height: 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xxl,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.sm,
                          ),
                          child: location,
                        ),
                      ],
                    )
                  else ...[
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 146),
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.sm,
                        imageWidth + AppSpacing.xs,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          imprint,
                          const SizedBox(height: AppSpacing.xxs),
                          title,
                          const SizedBox(height: AppSpacing.xs),
                          location,
                        ],
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: imageWidth,
                      child: landscape,
                    ),
                  ],
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 0,
                    width: tall ? 9 : 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: contrast ? cloth : _binding,
                        border: Border(right: BorderSide(color: line)),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

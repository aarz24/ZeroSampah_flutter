import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import 'leaderboard_standing.dart';

class RankMark extends StatelessWidget {
  const RankMark(this.rank, {super.key});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final (fill, ink) = switch (rank) {
      2 => (AppColors.silverTint, AppColors.silverInk),
      3 => (AppColors.bronzeTint, AppColors.bronzeInk),
      _ => (Colors.transparent, colors.textMuted),
    };
    return Container(
      alignment: Alignment.center,
      constraints: const BoxConstraints(minWidth: 25, minHeight: 25),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadius.circular(AppRadius.pill),
        border: rank <= 3
            ? Border.all(
                color: colors.isHighContrast
                    ? colors.textPrimary
                    : ink.withValues(alpha: .45),
              )
            : null,
      ),
      child: Text(
        '$rank',
        style: tabularNumbers(
          Theme.of(context).textTheme.labelLarge!.copyWith(color: ink),
        ),
      ),
    );
  }
}

class StandingRow extends StatelessWidget {
  const StandingRow({
    super.key,
    required this.standing,
    required this.markDemo,
    this.onOpen,
  });

  final LeaderboardStanding standing;
  final bool markDemo;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final own = standing.personalLabel != null;
    final metadata = [
      ?standing.district,
      ?standing.personalLabel,
      if (markDemo && standing.isDemo) 'Simulasi',
    ].join(' · ');
    final score = Text(
      standing.score,
      style: tabularNumbers(
        text.titleMedium!.copyWith(
          color: colors.onSuccessContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return Material(
      color: own ? colors.surfaceTinted : Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colors.borderSubtle,
              width: colors.borderWidth,
            ),
            left: BorderSide(
              color: own ? colors.onSuccessContainer : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: StandingTarget(
          standing: standing,
          markDemo: markDemo,
          onOpen: onOpen,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final stacked = bounds.maxWidth / scale < 300;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    RankMark(standing.rank),
                    if (standing.community == null && !stacked)
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        constraints: const BoxConstraints(
                          minHeight: 36,
                          minWidth: 36,
                        ),
                        decoration: BoxDecoration(
                          color: own
                              ? colors.successContainer
                              : colors.surfaceWarm,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          standing.name
                                  .trim()
                                  .characters
                                  .firstOrNull
                                  ?.toUpperCase() ??
                              '•',
                          style: standingsSerif(
                            context,
                            18,
                            color: colors.onSuccessContainer,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(standing.name, style: text.titleMedium),
                          if (metadata.isNotEmpty)
                            Text(
                              metadata,
                              style: own
                                  ? text.labelMedium!.copyWith(
                                      color: colors.onSuccessContainer,
                                    )
                                  : text.bodySmall,
                            ),
                          if (stacked) score,
                        ],
                      ),
                    ),
                    if (!stacked)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: bounds.maxWidth * .34,
                        ),
                        child: score,
                      ),
                    if (onOpen != null)
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colors.textMuted,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

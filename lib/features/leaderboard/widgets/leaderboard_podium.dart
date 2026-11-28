import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../impact/impact_models.dart';
import 'leaderboard_standing.dart';
import 'standing_row.dart';

class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({
    super.key,
    required this.places,
    required this.markDemo,
    required this.onOpen,
  });

  final List<LeaderboardStanding> places;
  final bool markDemo;
  final ValueChanged<CommunityImpactStats> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final winner = places.first;
    final others = places.skip(1);
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FirstPlace(
            standing: winner,
            markDemo: markDemo,
            onOpen: winner.community == null
                ? null
                : () => onOpen(winner.community!),
          ),
          if (others.isNotEmpty)
            LayoutBuilder(
              builder: (context, bounds) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                if (others.length == 1 || bounds.maxWidth / scale < 335) {
                  return Column(
                    children: [
                      for (final standing in others)
                        StandingRow(
                          standing: standing,
                          markDemo: markDemo,
                          onOpen: () => onOpen(standing.community!),
                        ),
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, standing) in others.indexed) ...[
                        if (index > 0)
                          VerticalDivider(
                            width: colors.borderWidth,
                            thickness: colors.borderWidth,
                            color: colors.borderSubtle,
                          ),
                        Expanded(
                          child: _RunnerUp(
                            standing: standing,
                            markDemo: markDemo,
                            onOpen: () => onOpen(standing.community!),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _FirstPlace extends StatelessWidget {
  const _FirstPlace({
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
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    return Material(
      color: colors.isHighContrast
          ? colors.onSuccessContainer
          : const Color(0xFF163D32),
      child: StandingTarget(
        standing: standing,
        markDemo: markDemo,
        onOpen: onOpen,
        onDark: true,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final scaler = MediaQuery.textScalerOf(context);
            final nameStyle = standingsSerif(context, 29, color: paper);
            // Reserve the longest word before allocating space to the print.
            final nameMeasure = TextPainter(
              text: TextSpan(text: standing.name, style: nameStyle),
              textDirection: Directionality.of(context),
              textScaler: scaler,
            )..layout();
            final artWidth =
                (bounds.maxWidth -
                        AppSpacing.lg -
                        AppSpacing.xs -
                        nameMeasure.minIntrinsicWidth)
                    .clamp(0.0, (bounds.maxWidth * .44).clamp(0.0, 250.0));
            nameMeasure.dispose();
            final showArt =
                artWidth >= 104 &&
                bounds.maxWidth / (scaler.scale(16) / 16) >= 290;
            return Stack(
              alignment: AlignmentDirectional.bottomEnd,
              children: [
                if (showArt)
                  Positioned(
                    right: AppSpacing.xs,
                    top: AppSpacing.xxl + AppSpacing.xs,
                    bottom: AppSpacing.sm,
                    width: artWidth - AppSpacing.xs,
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/images/peringkat-banyumas.webp',
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomRight,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: AppSpacing.xs,
                        children: [
                          const Icon(
                            Icons.emoji_events_outlined,
                            size: 18,
                            color: gold,
                          ),
                          Expanded(
                            child: Text(
                              'PERINGKAT ${standing.rank}',
                              style: text.labelMedium!.copyWith(
                                color: gold,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                          if (onOpen != null)
                            const Icon(
                              Icons.arrow_forward,
                              size: 18,
                              color: paper,
                            ),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          right: showArt ? artWidth - AppSpacing.lg : 0,
                          top: AppSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(standing.name, style: nameStyle),
                            if (standing.district case final district?)
                              Text(
                                district,
                                style: text.bodySmall!.copyWith(color: paper),
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                Text(
                                  standing.score,
                                  style: tabularNumbers(
                                    text.headlineSmall!.copyWith(color: paper),
                                  ),
                                ),
                                if (standing.community != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text(
                                      'per 100 warga',
                                      style: text.labelMedium!.copyWith(
                                        color: paper,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (standing.personalLabel != null ||
                                (markDemo && standing.isDemo)) ...[
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                [
                                  ?standing.personalLabel,
                                  if (markDemo && standing.isDemo) 'Simulasi',
                                ].join(' · '),
                                style: text.labelMedium!.copyWith(color: gold),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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

class _RunnerUp extends StatelessWidget {
  const _RunnerUp({
    required this.standing,
    required this.markDemo,
    required this.onOpen,
  });
  final LeaderboardStanding standing;
  final bool markDemo;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return Material(
      color: standing.personalLabel == null
          ? colors.surfaceWarm
          : colors.surfaceTinted,
      child: StandingTarget(
        standing: standing,
        markDemo: markDemo,
        onOpen: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: AppSpacing.xxs,
                children: [
                  RankMark(standing.rank),
                  Expanded(
                    child: standing.personalLabel == null
                        ? const SizedBox.shrink()
                        : Text(
                            standing.personalLabel!,
                            style: text.labelMedium!.copyWith(
                              color: colors.onSuccessContainer,
                            ),
                          ),
                  ),
                  Icon(Icons.chevron_right, color: colors.textMuted, size: 16),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                standing.name,
                style: text.titleMedium!.copyWith(fontWeight: FontWeight.w700),
              ),
              if (standing.district case final district?)
                Text(district, style: text.bodySmall),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                standing.score,
                style: tabularNumbers(
                  text.titleSmall!.copyWith(color: colors.onSuccessContainer),
                ),
              ),
              if (markDemo && standing.isDemo)
                Text('Simulasi', style: text.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

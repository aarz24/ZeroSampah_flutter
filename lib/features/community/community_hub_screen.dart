import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../events/events_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../reports/report_screen.dart';
import '../rewards/rewards_screen.dart';
import '../tour/widgets/help_action_button.dart';

class CommunityHubScreen extends StatelessWidget {
  const CommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final scrollTabs = screenWidth < 360 || textScale > 1.15;
    final wide = screenWidth / textScale >= 680;
    final inset = screenWidth / textScale >= 650
        ? AppSpacing.xxl
        : AppSpacing.md;
    final tabHeight = 44.0 + (textScale - 1).clamp(0, double.infinity) * 18;

    void openReport() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReportScreen()),
    );

    final reportButton = textScale > 1.5
        ? IconButton(
            tooltip: 'Laporkan sampah liar',
            icon: Icon(Icons.report_problem_outlined, color: colors.danger),
            onPressed: openReport,
          )
        : Tooltip(
            message: 'Laporkan sampah liar',
            child: OutlinedButton.icon(
              onPressed: openReport,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 38),
                backgroundColor: colors.dangerContainer.withValues(
                  alpha: colors.isHighContrast ? 1 : .45,
                ),
                foregroundColor: colors.onDangerContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                side: BorderSide(
                  color: colors.isHighContrast
                      ? colors.onDangerContainer
                      : colors.danger.withValues(alpha: .35),
                  width: colors.borderWidth,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.circular(AppRadius.sm),
                ),
                textStyle: text.labelMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.report_problem_outlined, size: 17),
              label: const Text('Lapor'),
            ),
          );

    final tabTrack = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.isHighContrast
            ? colors.surfaceTinted
            : colors.surfaceWarm,
        borderRadius: AppRadius.circular(AppRadius.sm),
        border: Border.all(
          color: colors.borderSubtle,
          width: colors.borderWidth,
        ),
      ),
      child: TabBar(
        isScrollable: scrollTabs,
        tabAlignment: scrollTabs ? TabAlignment.start : TabAlignment.fill,
        indicator: BoxDecoration(
          color: colors.onSuccessContainer,
          borderRadius: AppRadius.circular(AppRadius.xs),
          border: colors.isHighContrast
              ? Border.all(color: colors.textPrimary, width: 1.5)
              : null,
        ),
        labelColor: Colors.white,
        unselectedLabelColor: colors.textMuted,
        dividerHeight: 0,
        splashBorderRadius: AppRadius.circular(AppRadius.xs),
        labelPadding: EdgeInsets.symmetric(horizontal: scrollTabs ? 12 : 4),
        labelStyle: text.labelMedium!.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.labelMedium!.copyWith(
          fontWeight: FontWeight.w600,
        ),
        tabs: [
          for (final (label, icon) in const [
            ('Peringkat', Icons.emoji_events_outlined),
            ('Hadiah', Icons.card_giftcard_outlined),
            ('Kegiatan', Icons.event_outlined),
          ])
            Tab(
              height: tabHeight,
              child: scrollTabs
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.xxs,
                      children: [Icon(icon, size: 16), Text(label)],
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.xxs,
                        children: [Icon(icon, size: 16), Text(label)],
                      ),
                    ),
            ),
        ],
      ),
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: colors.surfaceCard,
          titleSpacing: 0,
          title: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Komunitas',
                        style: text.titleLarge!.copyWith(
                          fontFamily: 'DM Serif Text',
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          color: colors.onSuccessContainer,
                        ),
                      ),
                    ),
                    const HelpActionButton(),
                    const SizedBox(width: AppSpacing.xs),
                    reportButton,
                  ],
                ),
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(tabHeight + AppSpacing.md + 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceCard,
                border: Border(
                  bottom: BorderSide(
                    color: colors.borderSubtle,
                    width: colors.borderWidth,
                  ),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      2,
                      inset,
                      AppSpacing.sm,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: wide ? 500 : double.infinity,
                        ),
                        child: tabTrack,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: const TabBarView(
          children: [
            LeaderboardScreen(embedded: true),
            RewardsScreen(embedded: true),
            EventsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}

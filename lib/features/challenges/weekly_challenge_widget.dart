import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/ui_kit.dart';
import '../home/user_stats_service.dart' show weekStart;
import 'weekly_challenge_service.dart';

class WeeklyChallengeBanner extends ConsumerStatefulWidget {
  const WeeklyChallengeBanner({super.key});

  @override
  ConsumerState<WeeklyChallengeBanner> createState() =>
      _WeeklyChallengeBannerState();
}

class _WeeklyChallengeBannerState extends ConsumerState<WeeklyChallengeBanner> {
  final _busy = <String>{};

  Future<void> _claim(WeeklyChallenge challenge) async {
    if (_busy.contains(challenge.id)) return;
    setState(() => _busy.add(challenge.id));
    try {
      await ref.read(weeklyChallengeServiceProvider).claim(challenge.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Bonus ${formatPoints(challenge.points)} masuk ke saldo.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bonus belum dapat diklaim. Periksa target dan koneksi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(challenge.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(weeklyChallengesProvider);
    final challenges = [
      ...goals.where((g) => g.eligible),
      ...goals.where((g) => !g.eligible && !g.claimed),
      ...goals.where((g) => g.claimed),
    ];
    // weekStart returns an instant in UTC. Convert to the WIB calendar date
    // before formatting the Sunday at the end of the challenge period.
    final sunday = weekStart(
      ref.watch(challengeClockProvider),
    ).add(const Duration(hours: 7, days: 6));
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          headingLevel: 2,
          child: Text(
            'Tantangan minggu ini',
            style: text.headlineMedium!.copyWith(
              fontFamily: 'DM Serif Text',
              fontWeight: FontWeight.w400,
              color: colors.onSuccessContainer,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Hingga Minggu, ${formatTanggal(sunday)} (WIB)',
          style: text.bodySmall!.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (challenges.isEmpty)
          Text(
            'Belum ada tantangan minggu ini.',
            style: text.bodyMedium!.copyWith(color: colors.textMuted),
          ),
        for (final challenge in challenges) ...[
          Divider(
            height: 1,
            thickness: colors.borderWidth,
            color: colors.borderSubtle,
          ),
          Semantics(
            container: true,
            child: _ChallengeRow(
              challenge: challenge,
              busy: _busy.contains(challenge.id),
              onClaim: () => _claim(challenge),
            ),
          ),
        ],
        if (challenges.isNotEmpty)
          Divider(
            height: 1,
            thickness: colors.borderWidth,
            color: colors.borderSubtle,
          ),
      ],
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({
    required this.challenge,
    required this.busy,
    required this.onClaim,
  });

  final WeeklyChallenge challenge;
  final bool busy;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final bonus = formatPoints(challenge.points);
    final unit = switch (challenge.id) {
      'food' => 'kg sisa makanan ditimbang',
      'packaging' => 'jenis bahan daur ulang dipindai',
      'community' => 'setoran QR terverifikasi',
      _ => '',
    };
    final icon = switch (challenge.id) {
      'food' => Icons.restaurant_outlined,
      'packaging' => Icons.recycling_rounded,
      'community' => Icons.groups_outlined,
      _ => Icons.flag_outlined,
    };
    final progress =
        '${_number(challenge.progress)} dari ${_number(challenge.target)}';
    final completion = challenge.target > 0
        ? (challenge.progress / challenge.target).clamp(0.0, 1.0)
        : 0.0;
    final done = challenge.eligible || challenge.claimed;
    final title = Text(
      challenge.title,
      style: text.titleMedium!.copyWith(fontWeight: FontWeight.w700),
    );
    // Finished rows state the bonus on the claim button or the claimed note.
    final reward = done
        ? null
        : StatusBadge('+$bonus', Icons.toll_outlined, tone: StatusTone.gold);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        if (unit.isEmpty) Text(challenge.description, style: text.bodySmall),
        Text(
          unit.isEmpty ? progress : '$progress $unit',
          style: tabularNumbers(
            text.bodySmall!,
          ).copyWith(color: colors.textMuted),
        ),
        if (challenge.claimed)
          Row(
            spacing: AppSpacing.xs,
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 17,
                color: colors.onSuccessContainer,
              ),
              Expanded(
                child: Text(
                  'Bonus sudah diklaim · $bonus',
                  style: text.labelMedium!.copyWith(
                    color: colors.onSuccessContainer,
                  ),
                ),
              ),
            ],
          )
        else if (challenge.eligible)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButtonTheme(
              // The claim shares the forest ink of the page's primary action.
              data: FilledButtonThemeData(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onSuccessContainer,
                ).merge(FilledButtonTheme.of(context).style),
              ),
              child: BusyFilledButton(
                'Klaim +$bonus',
                busy: busy,
                busyLabel: 'Mengklaim…',
                icon: Icons.redeem_outlined,
                onPressed: onClaim,
              ),
            ),
          )
        else
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: completion,
              minHeight: 6,
              color: colors.onSuccessContainer,
              backgroundColor: colors.isHighContrast
                  ? colors.surfaceTinted
                  : colors.borderSubtle,
              borderRadius: AppRadius.circular(AppRadius.pill),
              stopIndicatorRadius: 0,
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final narrow = bounds.maxWidth / scale < 300;
          final stamp = IconStamp(
            done ? Icons.emoji_events_outlined : icon,
            color: done
                ? colors.onRewardGoldContainer
                : colors.onSuccessContainer,
            background: done
                ? colors.rewardGoldContainer
                : colors.surfaceTinted,
          );
          final header = reward == null
              ? title
              : narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [title, reward],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(child: title),
                    reward,
                  ],
                );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              if (scale < 1.5) stamp,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [header, details],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _number(double value) => value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', ',');
}

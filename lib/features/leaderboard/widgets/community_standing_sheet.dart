import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/user_role_provider.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../home/user_stats_service.dart';
import 'leaderboard_standing.dart';

typedef CommunityJoinStatus = ({String? pendingId, String? failedId});
const noCommunityJoin = (pendingId: null, failedId: null);
const communityJoinError =
    'Komunitas belum berubah. Periksa koneksi dan coba lagi.';

class CommunityStandingSheet extends ConsumerWidget {
  const CommunityStandingSheet({
    super.key,
    required this.community,
    required this.joinStatus,
    required this.onJoin,
  });

  final CommunityImpactStats community;
  final ValueListenable<CommunityJoinStatus> joinStatus;
  final void Function(BuildContext, CommunityImpactStats) onJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place =
        ref
            .watch(communityImpactProvider)
            .value
            ?.where((entry) => entry.id == community.id)
            .firstOrNull ??
        community;
    final mine =
        ref.watch(userProfileProvider.select((p) => p.communityId)) == place.id;
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpacing.xs,
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 20,
                  color: colors.onRewardGoldContainer,
                ),
                Expanded(
                  child: Text(
                    'Peringkat ${place.currentRank}${place.isDemo ? ' · Data simulasi' : ''}',
                    style: text.labelLarge!.copyWith(color: colors.textMuted),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup rincian',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              header: true,
              child: Text(
                place.communityName,
                style: standingsSerif(context, 28),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceTinted,
                borderRadius: AppRadius.circular(AppRadius.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [
                    Text(
                      'Berat setoran per 100 warga',
                      style: text.labelLarge!.copyWith(
                        color: colors.onSuccessContainer,
                      ),
                    ),
                    Text(
                      formatKg(place.kgPer100, decimals: 1),
                      style: tabularNumbers(
                        standingsSerif(
                          context,
                          32,
                          color: colors.onSuccessContainer,
                        ),
                      ),
                    ),
                    Text(
                      'Total setoran dibagi perkiraan jumlah penduduk, lalu dikalikan 100.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final (label, value) in [
              ('Total setoran terpilah', formatKg(place.totalCommunityKg)),
              ('Perkiraan penduduk', '${place.memberCount} warga'),
              (
                'Estimasi emisi yang dihindari',
                formatCo2e(place.totalCommunityCo2eKg),
              ),
            ]) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: MergeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      Text(label, style: text.bodyMedium),
                      Text(value, style: tabularNumbers(text.titleMedium!)),
                    ],
                  ),
                ),
              ),
              const Divider(),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (mine)
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(
                  'Komunitas saya',
                  Icons.check_circle_outline,
                  tone: StatusTone.success,
                ),
              )
            else
              ValueListenableBuilder<CommunityJoinStatus>(
                valueListenable: joinStatus,
                builder: (_, status, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    if (status.failedId == place.id)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          communityJoinError,
                          style: text.bodyMedium!.copyWith(
                            color: colors.danger,
                          ),
                        ),
                      ),
                    BusyFilledButton(
                      'Gabung komunitas',
                      icon: Icons.group_add_outlined,
                      busy: status.pendingId == place.id,
                      busyLabel: 'Sedang bergabung…',
                      onPressed: status.pendingId == null
                          ? () => onJoin(context, place)
                          : null,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

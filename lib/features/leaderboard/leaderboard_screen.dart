import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/user_role_provider.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/widgets/ui_kit.dart';
import '../home/user_stats_service.dart';
import 'leaderboard_service.dart';
import 'widgets/community_standing_sheet.dart';
import 'widgets/leaderboard_header.dart';
import 'widgets/leaderboard_podium.dart';
import 'widgets/leaderboard_standing.dart';
import 'widgets/standing_row.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen>
    with AutomaticKeepAliveClientMixin {
  bool _individual = false;
  final _headerKey = GlobalKey();
  final _joinStatus = ValueNotifier<CommunityJoinStatus>(noCommunityJoin);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _joinStatus.dispose();
    super.dispose();
  }

  void _openCommunity(CommunityImpactStats place) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => CommunityStandingSheet(
        community: place,
        joinStatus: _joinStatus,
        onJoin: _join,
      ),
    );
  }

  Future<void> _join(
    BuildContext sheetContext,
    CommunityImpactStats place,
  ) async {
    if (_joinStatus.value.pendingId != null) return;
    final ok = await showAppConfirmDialog(
      sheetContext,
      title: 'Gabung komunitas?',
      message: 'Setoran berikutnya akan dicatat untuk ${place.communityName}.',
      confirm: 'Gabung',
      icon: Icons.group_add_outlined,
    );
    if (!ok ||
        !mounted ||
        !sheetContext.mounted ||
        _joinStatus.value.pendingId != null) {
      return;
    }
    _joinStatus.value = (pendingId: place.id, failedId: null);
    try {
      await ref
          .read(communityMembershipServiceProvider)
          .join(place.id, place.communityName);
      if (!mounted) return;
      _joinStatus.value = noCommunityJoin;
      if (sheetContext.mounted &&
          ModalRoute.of(sheetContext)?.isCurrent == true) {
        Navigator.pop(sheetContext);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berhasil bergabung ke ${place.communityName}')),
      );
    } catch (_) {
      if (!mounted) return;
      _joinStatus.value = (pendingId: null, failedId: place.id);
      if (!sheetContext.mounted ||
          ModalRoute.of(sheetContext)?.isCurrent != true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(communityJoinError)));
      }
    }
  }

  Future<void> _refresh() async {
    try {
      final updated = _individual
          ? ref.refresh(leaderboardProvider.future)
          : ref.refresh(communityImpactProvider.future);
      await updated;
    } catch (_) {
      // The provider's error view offers a retry for the selected standings.
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final balance = ref.watch(pointsBalanceProvider);
    final myId = ref.watch(
      userProfileProvider.select((profile) => profile.communityId),
    );
    final results = _individual
        ? ref
              .watch(leaderboardProvider)
              .whenData(
                (rows) => [
                  for (final (index, entry) in rows.indexed)
                    LeaderboardStanding.resident(entry, index + 1),
                ],
              )
        : ref.watch(communityImpactProvider).whenData((rows) {
            final ranked = [...rows]
              ..sort((a, b) => a.currentRank.compareTo(b.currentRank));
            return [
              for (final place in ranked)
                LeaderboardStanding.community(place, myId),
            ];
          });
    final entries = results.value;
    final allDemo =
        entries != null &&
        entries.isNotEmpty &&
        entries.every((row) => row.isDemo);
    final body = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final wide = bounds.maxWidth / scale >= 840;
              final inset = wide ? AppSpacing.xxl : AppSpacing.md;
              return RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  key: PageStorageKey(
                    _individual ? 'peringkat-warga' : 'peringkat-komunitas',
                  ),
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        inset,
                        AppSpacing.lg,
                        inset,
                        AppSpacing.xl,
                      ),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: LeaderboardHeader(
                              key: _headerKey,
                              individual: _individual,
                              balance: balance,
                              onSelect: (value) {
                                if (value != _individual) {
                                  setState(() => _individual = value);
                                }
                              },
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: StandingsCaption(
                              individual: _individual,
                              demo: allDemo,
                            ),
                          ),
                          results.when(
                            loading: () => const SliverToBoxAdapter(
                              child: SkeletonCardList(),
                            ),
                            error: (_, _) => SliverToBoxAdapter(
                              child: AppErrorView(
                                _individual
                                    ? 'Peringkat warga belum termuat.'
                                    : 'Peringkat komunitas belum termuat.',
                                onRetry: _refresh,
                              ),
                            ),
                            data: (rows) => rows.isEmpty
                                ? SliverToBoxAdapter(
                                    child: _individual
                                        ? const AppEmptyView(
                                            'Belum ada peringkat',
                                            'Poin warga akan tampil setelah ada transaksi.',
                                            icon: Icons.person_outline,
                                          )
                                        : const AppEmptyView(
                                            'Belum ada komunitas',
                                            'Peringkat akan tampil setelah setoran tercatat.',
                                            icon: Icons.groups_outlined,
                                          ),
                                  )
                                : _Standings(
                                    rows: rows,
                                    wide: wide,
                                    markDemo: !allDemo,
                                    onOpen: _openCommunity,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    return widget.embedded
        ? body
        : Scaffold(
            appBar: AppBar(title: const Text('Peringkat aksi hijau')),
            body: body,
          );
  }
}

class _Standings extends StatelessWidget {
  const _Standings({
    required this.rows,
    required this.wide,
    required this.markDemo,
    required this.onOpen,
  });
  final List<LeaderboardStanding> rows;
  final bool wide, markDemo;
  final ValueChanged<CommunityImpactStats> onOpen;

  @override
  Widget build(BuildContext context) {
    final communities = rows.first.community != null;
    final featuredCount = communities ? math.min(3, rows.length) : 1;
    final podium = SliverToBoxAdapter(
      child: LeaderboardPodium(
        places: rows.sublist(0, featuredCount),
        markDemo: markDemo,
        onOpen: onOpen,
      ),
    );
    if (featuredCount == rows.length) return podium;
    final rest = rows.skip(featuredCount);
    final mine = communities
        ? rest.where((r) => r.personalLabel != null).firstOrNull
        : null;
    final list = SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(
              top: wide ? 0 : AppSpacing.xl,
              bottom: AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Peringkat berikutnya',
                        style: standingsSerif(context, 22),
                      ),
                    ),
                    if (mine != null)
                      TextButton(
                        onPressed: () => onOpen(mine.community!),
                        child: Text('Komunitas saya · #${mine.rank}'),
                      )
                    else
                      Text(
                        '${rest.length} ${communities ? 'komunitas' : 'warga'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: rows.length - featuredCount,
          itemBuilder: (context, index) {
            final standing = rows[index + featuredCount];
            final place = standing.community;
            return StandingRow(
              key: ValueKey(place?.id ?? standing.rank),
              standing: standing,
              markDemo: markDemo,
              onOpen: place == null ? null : () => onOpen(place),
            );
          },
        ),
      ],
    );
    if (!wide) return SliverMainAxisGroup(slivers: [podium, list]);
    return SliverCrossAxisGroup(
      slivers: [
        SliverCrossAxisExpanded(
          flex: 5,
          sliver: SliverPadding(
            padding: const EdgeInsets.only(right: AppSpacing.xl),
            sliver: podium,
          ),
        ),
        SliverCrossAxisExpanded(flex: 6, sliver: list),
      ],
    );
  }
}

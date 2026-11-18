import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/widgets/page_layout.dart';
import '../home/user_stats_service.dart';
import 'leaderboard_service.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});
  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  bool _individual = false, _busy = false;
  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final communities = ref.watch(communityImpactProvider);
    final individuals = ref.watch(leaderboardProvider);
    final balance = ref.watch(pointsBalanceProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Peringkat aksi hijau')),
      body: PageLayout(
        children: [
          const Text(
            'Maju bersama komunitas',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          Text('Poin aktifmu: $balance'),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Komunitas RT / kampus'),
                selected: !_individual,
                onSelected: (_) => setState(() => _individual = false),
              ),
              ChoiceChip(
                label: const Text('Warga individu'),
                selected: _individual,
                onSelected: (_) => setState(() => _individual = true),
              ),
            ],
          ),
          if (!_individual) ...[
            const Text(
              'Peringkat memakai kg per 100 penduduk agar komunitas kecil dan besar dapat dibandingkan. Jumlah penduduk merupakan estimasi.',
            ),
            communities.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Peringkat belum termuat.'),
              data: (list) => Column(
                children: [
                  for (final c in list)
                    InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '#${c.currentRank} ${c.communityName}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (profile.communityId == c.id)
                            const Chip(
                              avatar: Icon(Icons.home),
                              label: Text('Komunitas saya'),
                            ),
                          Text(
                            '${c.kgPer100.toStringAsFixed(1)} kg / 100 warga',
                          ),
                          Text(
                            '${c.totalCommunityKg.toStringAsFixed(1)} kg terpilah - ${c.totalCommunityCo2eKg.toStringAsFixed(1)} kg CO2e (estimasi)',
                          ),
                          if (c.isDemo) const Text('Data simulasi'),
                          OutlinedButton(
                            onPressed: _busy || profile.communityId == c.id
                                ? null
                                : () async {
                                    setState(() => _busy = true);
                                    try {
                                      await ref
                                          .read(
                                            communityMembershipServiceProvider,
                                          )
                                          .join(c.id, c.communityName);
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Komunitas belum berubah. Periksa koneksi dan sesi.',
                                            ),
                                          ),
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _busy = false);
                                      }
                                    }
                                  },
                            child: Text(
                              profile.communityId == c.id
                                  ? 'Sudah bergabung'
                                  : 'Pilih komunitas ini',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ] else ...[
            const Text(
              'Peringkat memakai saldo poin aktif. Identitas warga live ditampilkan sebagai nama samaran.',
            ),
            individuals.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Peringkat warga belum termuat.'),
              data: (list) => Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    ListTile(
                      leading: Text('#${i + 1}'),
                      title: Text(list[i].userName),
                      subtitle: Text(
                        '${list[i].points} poin${list[i].isDemo ? ' - simulasi' : ''}',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

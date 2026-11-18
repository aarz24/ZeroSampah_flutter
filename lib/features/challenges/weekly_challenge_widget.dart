import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/page_layout.dart';
import 'weekly_challenge_service.dart';

class WeeklyChallengeBanner extends ConsumerStatefulWidget {
  const WeeklyChallengeBanner({super.key});
  @override
  ConsumerState<WeeklyChallengeBanner> createState() =>
      _WeeklyChallengeBannerState();
}

class _WeeklyChallengeBannerState extends ConsumerState<WeeklyChallengeBanner> {
  String? _busy;
  @override
  Widget build(BuildContext context) {
    final challenges = ref.watch(weeklyChallengesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tantangan minggu ini',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Pekan dihitung mulai Senin dalam WIB. Mengurangi sampah dimulai sebelum membeli dan memasak.',
        ),
        for (final c in challenges)
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  c.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(c.description),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (c.progress / c.target).clamp(0, 1),
                  semanticsLabel:
                      '${c.title}, ${c.progress.toStringAsFixed(1)} dari ${c.target}',
                ),
                Text(
                  '${c.progress.toStringAsFixed(1)} / ${c.target.toStringAsFixed(1)} - +${c.points} poin',
                ),
                FilledButton.icon(
                  onPressed: !c.eligible || _busy != null
                      ? null
                      : () async {
                          setState(() => _busy = c.id);
                          try {
                            await ref
                                .read(weeklyChallengeServiceProvider)
                                .claim(c.id);
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Bonus belum dapat diklaim. Periksa target dan koneksi.',
                                  ),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _busy = null);
                          }
                        },
                  icon: Icon(c.claimed ? Icons.check_circle : Icons.stars),
                  label: Text(
                    c.claimed
                        ? 'Bonus sudah diklaim'
                        : _busy == c.id
                        ? 'Memproses...'
                        : 'Klaim bonus poin',
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../ai_scan/scan_models.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../home/user_stats_service.dart';

class ScanActivity {
  const ScanActivity({
    required this.id,
    required this.categories,
    required this.createdAt,
  });
  final String id;
  final Set<WasteStreamCategory> categories;
  final DateTime createdAt;
}

final scanHistoryProvider =
    NotifierProvider<ScanHistoryNotifier, List<ScanActivity>>(
      ScanHistoryNotifier.new,
    );

class ScanHistoryNotifier extends Notifier<List<ScanActivity>> {
  int _generation = 0;
  @override
  List<ScanActivity> build() {
    ref.watch(userProfileProvider.select((p) => p.id));
    ref.watch(supabaseClientProvider);
    final generation = ++_generation;
    if (!EnvConfig.isDemoMode) {
      scheduleMicrotask(() {
        if (ref.mounted && generation == _generation) unawaited(refresh());
      });
    }
    return [];
  }

  Future<void> recordResult(SmartSortScanResult result) async {
    if (result.isFallback || result.items.isEmpty) return;
    if (!EnvConfig.isDemoMode) {
      await refresh();
      return;
    }
    state = [
      ScanActivity(
        id: const Uuid().v4(),
        categories: result.items.map((i) => i.category).toSet(),
        createdAt: DateTime.now(),
      ),
      ...state,
    ];
  }

  Future<void> refresh() async {
    final client = ref.read(supabaseClientProvider);
    final userId = ref.read(userProfileProvider).id;
    final generation = _generation;
    if (client == null || userId.isEmpty) return;
    try {
      final rows = await client
          .from('scan_records')
          .select('id,category_ids,created_at')
          .eq('user_id', userId)
          .gte('created_at', weekStart(DateTime.now()).toIso8601String());
      if (ref.mounted && generation == _generation) {
        state = [
          for (final r in rows)
            ScanActivity(
              id: r['id'] as String,
              categories: (r['category_ids'] as List)
                  .map((c) => WasteStreamCategory.tryFromId(c.toString()))
                  .nonNulls
                  .toSet(),
              createdAt: DateTime.parse(r['created_at'] as String),
            ),
        ];
      }
    } catch (_) {
      /* No invented live scan progress when disconnected. */
    }
  }
}

class WeeklyChallenge {
  const WeeklyChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
    required this.points,
    required this.claimed,
  });
  final String id, title, description;
  final double progress, target;
  final int points;
  final bool claimed;
  bool get eligible => progress >= target && !claimed;
}

final challengeClockProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final next = weekStart(now).add(const Duration(days: 7));
  final timer = Timer(next.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});
String challengeWeekKey([DateTime? now]) => weekStart(
  now ?? DateTime.now(),
).add(const Duration(hours: 7)).toIso8601String().substring(0, 10);
final liveWeeklyProgressProvider = FutureProvider<Map<String, dynamic>?>((
  ref,
) async {
  ref.watch(challengeClockProvider);
  ref.watch(depositsProvider);
  ref.watch(scanHistoryProvider);
  ref.watch(pointsLedgerProvider);
  final client = ref.watch(supabaseClientProvider);
  if (EnvConfig.isDemoMode || client == null) return null;
  try {
    return Map<String, dynamic>.from(
      await client.rpc('weekly_challenge_progress') as Map,
    );
  } catch (_) {
    return null;
  }
});
final weeklyChallengesProvider = Provider<List<WeeklyChallenge>>((ref) {
  final profile = ref.watch(userProfileProvider);
  final now = ref.watch(challengeClockProvider);
  final start = weekStart(now);
  final end = start.add(const Duration(days: 7));
  final tickets = ref
      .watch(depositsProvider)
      .where(
        (t) =>
            t.userId == profile.id &&
            t.status == DepositStatus.verified &&
            !(t.verifiedAt ?? t.createdAt).isBefore(start) &&
            (t.verifiedAt ?? t.createdAt).isBefore(end),
      );
  final scans = ref
      .watch(scanHistoryProvider)
      .where((s) => !s.createdAt.isBefore(start) && s.createdAt.isBefore(end));
  final ledger = ref.watch(pointsLedgerProvider);
  final live = ref.watch(liveWeeklyProgressProvider).asData?.value;
  final food = tickets
      .expand((t) => t.items)
      .where((i) => i.category == WasteStreamCategory.organikSisaMakanan)
      .fold<double>(0, (n, i) => n + (i.actualWeightKg ?? 0));
  final categories = scans
      .expand((s) => s.categories)
      .where(
        (c) => const {
          WasteStreamCategory.plastikPet,
          WasteStreamCategory.plastikKeras,
          WasteStreamCategory.kertasKarton,
          WasteStreamCategory.logamKaleng,
          WasteStreamCategory.kacaBotol,
        }.contains(c),
      )
      .toSet();
  final definitions = [
    (
      'food',
      'Pekan pilah sisa makanan',
      'SDG 12.3: kumpulkan 2 kg sisa makanan terpilah untuk pengolahan organik.',
      food,
      2.0,
      50,
    ),
    (
      'packaging',
      'Minggu tanpa sachet',
      'SDG 12.5: kenali dan pilah 3 jenis bahan daur ulang melalui scan.',
      categories.length.toDouble(),
      3.0,
      40,
    ),
    (
      'community',
      'Gerakan komunitas',
      'Selesaikan 1 setoran QR terverifikasi minggu ini.',
      tickets.length.toDouble(),
      1.0,
      30,
    ),
  ];
  return [
    for (final d in definitions)
      WeeklyChallenge(
        id: d.$1,
        title: d.$2,
        description: d.$3,
        progress: (live?[d.$1] as num?)?.toDouble() ?? d.$4,
        target: d.$5,
        points: d.$6,
        claimed:
            (live?['claimed'] as List?)?.contains(d.$1) ??
            ledger.entries.any(
              (e) =>
                  e.source == 'weekly_challenge' &&
                  e.referenceId == '${d.$1}:${challengeWeekKey(now)}',
            ),
      ),
  ];
});
final weeklyChallengeServiceProvider = Provider<WeeklyChallengeService>(
  (ref) => WeeklyChallengeService(ref),
);

class WeeklyChallengeService {
  const WeeklyChallengeService(this.ref);
  final Ref ref;
  Future<void> claim(String id) async {
    final challenge = ref
        .read(weeklyChallengesProvider)
        .firstWhere((c) => c.id == id);
    if (!challenge.eligible) {
      throw StateError('Target belum tercapai atau bonus sudah diklaim.');
    }
    if (EnvConfig.isDemoMode) {
      ref
          .read(pointsLedgerProvider.notifier)
          .earnPoints(
            points: challenge.points,
            source: 'weekly_challenge',
            referenceId:
                '$id:${challengeWeekKey(ref.read(challengeClockProvider))}',
            description: 'Bonus ${challenge.title}',
          );
      return;
    }
    final client = ref.read(supabaseClientProvider);
    if (client == null) throw StateError('Backend belum tersedia.');
    await client.rpc('claim_weekly_challenge', params: {'p_challenge_id': id});
    if (ref.mounted) await ref.read(pointsLedgerProvider.notifier).refresh();
  }
}

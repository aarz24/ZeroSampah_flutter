import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../auth/user_role_provider.dart';
import '../config/env_config.dart';
import '../supabase/supabase_client_provider.dart';
import '../../features/deposit/deposit_models.dart';
import '../../features/deposit/deposit_service.dart';
import '../../features/rewards/reward_catalog.dart';

class PointTransaction {
  const PointTransaction({
    required this.id,
    required this.delta,
    required this.source,
    required this.referenceId,
    required this.description,
    required this.createdAt,
  });
  final String id, source, referenceId, description;
  final int delta;
  final DateTime createdAt;
  factory PointTransaction.fromJson(Map<String, dynamic> row) =>
      PointTransaction(
        id: row['id'].toString(),
        delta: (row['delta'] as num).toInt(),
        source: row['source'] as String,
        referenceId: row['reference_id'] as String,
        description: row['description'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}

class RewardVoucher {
  const RewardVoucher({
    required this.id,
    required this.rewardId,
    required this.title,
    required this.pointsCost,
    required this.code,
    required this.idempotencyKey,
    required this.createdAt,
  });
  final String id, rewardId, title, code, idempotencyKey;
  final int pointsCost;
  final DateTime createdAt;
  factory RewardVoucher.fromJson(Map<String, dynamic> row) => RewardVoucher(
    id: row['id'] as String,
    rewardId: row['reward_id'] as String,
    title: row['reward_title'] as String,
    pointsCost: (row['points_cost'] as num).toInt(),
    code: row['voucher_code'] as String,
    idempotencyKey: row['idempotency_key'] as String,
    createdAt: DateTime.parse(row['created_at'] as String),
  );
}

class PointsLedgerState {
  const PointsLedgerState({
    this.entries = const [],
    this.vouchers = const [],
    this.error,
    this.serverBalance,
  });
  final List<PointTransaction> entries;
  final List<RewardVoucher> vouchers;
  final String? error;
  final int? serverBalance;
  int get balance =>
      serverBalance ?? entries.fold(0, (sum, row) => sum + row.delta);
}

final pointsLedgerProvider =
    NotifierProvider<PointsLedgerService, PointsLedgerState>(
      PointsLedgerService.new,
    );
final pointsBalanceProvider = Provider<int>(
  (ref) => ref.watch(pointsLedgerProvider.select((s) => s.balance)),
);

class PointsLedgerService extends Notifier<PointsLedgerState> {
  int _generation = 0;
  final _pending = <String, Future<RewardVoucher>>{};
  final _pendingRewards = <String, String>{};
  @override
  PointsLedgerState build() {
    final user = ref.watch(userProfileProvider.select((p) => p.id));
    final client = ref.watch(supabaseClientProvider);
    final generation = ++_generation;
    _pending.clear();
    _pendingRewards.clear();
    ref.listen(depositsProvider, (_, next) {
      if (EnvConfig.isDemoMode) {
        _updateDemoDeposits(next, user);
      } else {
        unawaited(refresh());
      }
    });
    if (EnvConfig.isDemoMode) {
      return PointsLedgerState(
        entries: [
          PointTransaction(
            id: 'demo-welcome',
            delta: 95,
            source: 'welcome_bonus',
            referenceId: 'welcome',
            description: 'Saldo awal simulasi',
            createdAt: DateTime.now().subtract(const Duration(days: 21)),
          ),
          ..._depositEntries(ref.read(depositsProvider), user),
        ],
      );
    }
    if (client != null && user.isNotEmpty) {
      final channel = client
          .channel('ledger-$user-$generation')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'points_ledger',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: user,
            ),
            callback: (_) {
              if (ref.mounted && generation == _generation) {
                unawaited(refresh());
              }
            },
          )
          .subscribe();
      ref.onDispose(() => unawaited(client.removeChannel(channel)));
    }
    scheduleMicrotask(() {
      if (ref.mounted && generation == _generation) unawaited(refresh());
    });
    return const PointsLedgerState();
  }

  Iterable<PointTransaction> _depositEntries(
    List<DepositTicket> tickets,
    String user,
  ) => tickets
      .where((t) => t.userId == user && t.status == DepositStatus.verified)
      .map(
        (t) => PointTransaction(
          id: 'deposit-${t.id}',
          delta: t.totalPoints,
          source: 'deposit',
          referenceId: t.id,
          description: 'Setoran ${t.dropPointName}',
          createdAt: t.verifiedAt ?? t.createdAt,
        ),
      );
  void _updateDemoDeposits(List<DepositTicket> tickets, String user) {
    state = PointsLedgerState(
      entries: [
        ...state.entries.where((e) => e.source != 'deposit'),
        ..._depositEntries(tickets, user),
      ],
      vouchers: state.vouchers,
    );
  }

  Future<void> refresh() async {
    if (EnvConfig.isDemoMode) return;
    final generation = _generation;
    final client = ref.read(supabaseClientProvider);
    final user = ref.read(userProfileProvider).id;
    if (client == null || user.isEmpty) return;
    try {
      final entries = await client
          .from('points_ledger')
          .select()
          .eq('user_id', user)
          .order('created_at', ascending: false)
          .limit(100);
      final vouchers = await client
          .from('reward_redemptions')
          .select()
          .eq('user_id', user)
          .order('created_at', ascending: false)
          .limit(100);
      final impact = await client
          .from('v_user_impact')
          .select('points_balance')
          .eq('user_id', user)
          .maybeSingle();
      if (ref.mounted && generation == _generation) {
        state = PointsLedgerState(
          serverBalance: (impact?['points_balance'] as num?)?.toInt() ?? 0,
          entries: entries.map(PointTransaction.fromJson).toList(),
          vouchers: vouchers.map(RewardVoucher.fromJson).toList(),
        );
      }
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = PointsLedgerState(
          entries: state.entries,
          vouchers: state.vouchers,
          serverBalance: state.serverBalance,
          error: 'Saldo belum diperbarui. Periksa koneksi.',
        );
      }
    }
  }

  /// Only demo rewards can be issued on-device. Live earning is a server action.
  void earnPoints({
    required int points,
    required String source,
    required String referenceId,
    required String description,
  }) {
    if (!EnvConfig.isDemoMode) {
      throw StateError('Poin live hanya diberikan setelah validasi server.');
    }
    if (points <= 0 ||
        referenceId.isEmpty ||
        !{
          'cleanup_verify',
          'waste_report',
          'weekly_challenge',
        }.contains(source)) {
      throw ArgumentError('Sumber poin tidak valid.');
    }
    if (state.entries.any(
      (e) => e.source == source && e.referenceId == referenceId,
    )) {
      return;
    }
    state = PointsLedgerState(
      entries: [
        PointTransaction(
          id: const Uuid().v4(),
          delta: points,
          source: source,
          referenceId: referenceId,
          description: description,
          createdAt: DateTime.now(),
        ),
        ...state.entries,
      ],
      vouchers: state.vouchers,
    );
  }

  Future<RewardVoucher> redeem(
    String rewardId, {
    required String idempotencyKey,
  }) {
    if (_pendingRewards.containsKey(idempotencyKey) &&
        _pendingRewards[idempotencyKey] != rewardId) {
      return Future.error(
        StateError('Permintaan sedang dipakai untuk hadiah lain.'),
      );
    }
    _pendingRewards[idempotencyKey] = rewardId;
    return _pending.putIfAbsent(
      idempotencyKey,
      () => _redeem(rewardId, idempotencyKey).whenComplete(() {
        _pending.remove(idempotencyKey);
        _pendingRewards.remove(idempotencyKey);
      }),
    );
  }

  Future<RewardVoucher> _redeem(String rewardId, String key) async {
    if (key.isEmpty || key.length > 200) {
      throw ArgumentError('Kunci penukaran tidak valid.');
    }
    final old = state.vouchers
        .where((v) => v.idempotencyKey == key)
        .firstOrNull;
    if (old != null) {
      if (old.rewardId != rewardId) {
        throw StateError('Permintaan sudah digunakan untuk hadiah lain.');
      }
      return old;
    }
    final generation = _generation;
    if (!EnvConfig.isDemoMode) {
      final client = ref.read(supabaseClientProvider);
      if (client == null) {
        throw StateError('Backend belum tersedia. Poin belum dipotong.');
      }
      final result = await client.rpc(
        'redeem_user_reward',
        params: {
          'p_user_id': ref.read(userProfileProvider).id,
          'p_reward_id': rewardId,
          'p_reward_title': '',
          'p_points_cost': 0,
          'p_idempotency_key': key,
        },
      );
      if (!ref.mounted || generation != _generation) {
        throw StateError('Sesi berubah.');
      }
      final voucher = RewardVoucher.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
      await refresh();
      return voucher;
    }
    final reward = rewardCatalog.where((r) => r.id == rewardId).firstOrNull;
    if (reward == null) throw StateError('Hadiah tidak tersedia.');
    if (state.balance < reward.pointsCost) {
      throw StateError('Poin belum cukup.');
    }
    final id = const Uuid().v4();
    final voucher = RewardVoucher(
      id: id,
      rewardId: reward.id,
      title: reward.title,
      pointsCost: reward.pointsCost,
      code: 'ZS-SIM-${id.toUpperCase()}',
      idempotencyKey: key,
      createdAt: DateTime.now(),
    );
    // No await separates the balance check and debit: concurrent demo requests
    // observe the updated balance. Production uses a database row lock.
    state = PointsLedgerState(
      entries: [
        PointTransaction(
          id: id,
          delta: -reward.pointsCost,
          source: 'reward_redeem',
          referenceId: id,
          description: 'Tukar simulasi: ${reward.title}',
          createdAt: voucher.createdAt,
        ),
        ...state.entries,
      ],
      vouchers: [voucher, ...state.vouchers],
    );
    return voucher;
  }
}

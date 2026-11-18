import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/config/env_config.dart';
import '../../core/widgets/page_layout.dart';
import 'rewards_service.dart';

class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});
  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  RewardCategory? _category;
  bool _busy = false;
  final _retryKeys = <String, String>{};
  Future<void> _redeem(Reward reward) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tukar ${reward.title}?'),
        content: Text(
          '${reward.pointsCost} poin akan dipotong. Mitra simulasi MVP: voucher belum dapat digunakan di mitra nyata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tukar poin'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final key = _retryKeys.putIfAbsent(reward.id, () => const Uuid().v4());
      final voucher = await ref
          .read(pointsLedgerProvider.notifier)
          .redeem(reward.id, idempotencyKey: key);
      _retryKeys.remove(reward.id);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Penukaran berhasil'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(voucher.title),
                  Text('-${voucher.pointsCost} poin'),
                  SelectableText(voucher.code),
                  const Text('Kode simulasi MVP; belum dapat dicairkan.'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: voucher.code)),
                child: const Text('Salin kode'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Selesai'),
              ),
            ],
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Penukaran belum berhasil. Periksa saldo dan koneksi. Percobaan ulang memakai kunci yang sama.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(pointsLedgerProvider);
    final catalogState = ref.watch(rewardsCatalogProvider);
    final catalog = (catalogState.asData?.value ?? rewardCatalog).where(
      (r) => _category == null || r.category == _category,
    );
    final catalogReady = EnvConfig.isDemoMode || catalogState.hasValue;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hadiah & poin'),
        actions: [
          IconButton(
            tooltip: 'Perbarui saldo poin',
            onPressed: () => ref.read(pointsLedgerProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageLayout(
        children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ledger.balance} poin aktif',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Mitra simulasi MVP - tidak ada afiliasi atau penukaran saldo nyata.',
                ),
                if (ledger.error != null) Text(ledger.error!),
              ],
            ),
          ),
          if (!catalogReady)
            const Text(
              'Katalog live belum termuat. Contoh hadiah ditampilkan; penukaran menunggu koneksi.',
            ),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final c in RewardCategory.values)
                ChoiceChip(
                  label: Text(c.label),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          for (final reward in catalog)
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${reward.emoji} ${reward.title}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text('Contoh hadiah: ${reward.description}'),
                  Text('${reward.pointsCost} poin - Mitra simulasi MVP'),
                  FilledButton(
                    onPressed:
                        _busy ||
                            !catalogReady ||
                            ledger.balance < reward.pointsCost
                        ? null
                        : () => _redeem(reward),
                    child: Text(
                      ledger.balance < reward.pointsCost
                          ? 'Poin belum cukup'
                          : 'Tukar ${reward.pointsCost} poin',
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Voucher saya',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (ledger.vouchers.isEmpty) const Text('Belum ada penukaran.'),
          for (final v in ledger.vouchers)
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.title),
                  SelectableText(v.code),
                  Text('-${v.pointsCost} poin - simulasi'),
                ],
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Riwayat mutasi poin',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (ledger.entries.isEmpty) const Text('Belum ada mutasi poin.'),
          for (final e in [
            ...ledger.entries,
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
            ListTile(
              leading: Icon(
                e.delta >= 0
                    ? Icons.add_circle_outline
                    : Icons.remove_circle_outline,
              ),
              title: Text(e.description),
              subtitle: Text(
                '${e.delta >= 0 ? '+' : ''}${e.delta} poin - ${e.createdAt.toLocal().toString().substring(0, 16)}',
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/widgets/page_layout.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../maps/drop_point_models.dart';
import '../maps/drop_point_service.dart';

class OperatorDashboardScreen extends ConsumerStatefulWidget {
  const OperatorDashboardScreen({super.key});
  @override
  ConsumerState<OperatorDashboardScreen> createState() =>
      _OperatorDashboardScreenState();
}

class _OperatorDashboardScreenState
    extends ConsumerState<OperatorDashboardScreen> {
  String? _target;
  Future<void> _edit(DropPoint point, WasteStreamCategory category) async {
    final controller = TextEditingController(
      text: '${point.pricePerKg[category]}',
    );
    final form = GlobalKey<FormState>();
    final price = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Harga ${category.label}'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Rupiah per kg'),
              validator: (s) {
                final n = int.tryParse(s ?? '');
                return n == null || n < 0 || n > 10000000
                    ? 'Isi harga 0 sampai 10.000.000.'
                    : null;
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, int.parse(controller.text));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 400), controller.dispose);
    if (price == null || !mounted) return;
    try {
      await ref
          .read(dropPointsProvider.notifier)
          .updatePrice(point.id, category, price);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Harga belum tersimpan. Periksa koneksi dan penugasan operator.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final points = ref.watch(dropPointsProvider);
    final deposits = ref.watch(depositsProvider);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Rekap & harga')),
      body: points.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('Daftar drop-point belum tersedia.')),
        data: (list) {
          final options = list
              .where(
                (p) =>
                    EnvConfig.isDemoMode || p.id == profile.managedDropPointId,
              )
              .toList();
          if (options.isEmpty) {
            return const PageLayout(
              children: [
                Text(
                  'Akun ini belum ditugaskan ke drop-point. Minta pengelola menetapkan operator di backend.',
                ),
              ],
            );
          }
          final point =
              options
                  .where((p) => p.id == (_target ?? profile.managedDropPointId))
                  .firstOrNull ??
              options.first;
          final today = deposits.where((t) {
            final at = t.verifiedAt?.toLocal();
            return t.status == DepositStatus.verified &&
                t.dropPointId == point.id &&
                at?.year == now.year &&
                at?.month == now.month &&
                at?.day == now.day;
          }).toList();
          final categories = <WasteStreamCategory, double>{};
          for (final t in today) {
            for (final i in t.items) {
              categories.update(
                i.category,
                (v) => v + (i.actualWeightKg ?? 0),
                ifAbsent: () => i.actualWeightKg ?? 0,
              );
            }
          }
          return PageLayout(
            children: [
              if (EnvConfig.isDemoMode)
                DropdownButtonFormField<String>(
                  initialValue: point.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Drop-point simulasi',
                  ),
                  items: [
                    for (final d in options)
                      DropdownMenuItem(
                        value: d.id,
                        child: Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _target = v),
                )
              else
                Text(point.name),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Operasional hari ini',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${today.map((t) => t.userId).toSet().length} warga - ${today.length} setoran',
                    ),
                    Text(
                      '${today.fold<double>(0, (n, t) => n + t.totalWeightKg).toStringAsFixed(2)} kg terkumpul',
                    ),
                    Text(
                      '${formatRupiah(today.fold<int>(0, (n, t) => n + t.totalRp))} disalurkan',
                    ),
                    for (final e in categories.entries) ...[
                      Text('${e.key.label}: ${e.value.toStringAsFixed(2)} kg'),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: LinearProgressIndicator(
                          value:
                              categories.values.fold<double>(
                                    0,
                                    (n, w) => n + w,
                                  ) ==
                                  0
                              ? 0
                              : e.value /
                                    categories.values.fold<double>(
                                      0,
                                      (n, w) => n + w,
                                    ),
                          semanticsLabel:
                              'Bagian ${e.key.label} dari berat hari ini',
                        ),
                      ),
                    ],
                    if (today.isEmpty)
                      const Text('Belum ada setoran terverifikasi hari ini.'),
                  ],
                ),
              ),
              const Text(
                'Harga beli sampah (Rp/kg)',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Perubahan berlaku pada verifikasi berikutnya. Riwayat tetap memakai harga saat transaksi.',
              ),
              for (final category in point.acceptedCategories)
                Card(
                  child: ListTile(
                    title: Text(category.label),
                    subtitle: Text(
                      '${formatRupiah(point.pricePerKg[category] ?? 0)} / kg',
                    ),
                    trailing: IconButton(
                      tooltip: 'Ubah harga ${category.label}',
                      onPressed: () => _edit(point, category),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

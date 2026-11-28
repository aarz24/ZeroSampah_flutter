import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/widgets/ui_kit.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../maps/drop_point_models.dart';
import '../maps/drop_point_service.dart';
import '../tour/widgets/help_action_button.dart';

class OperatorDashboardScreen extends ConsumerStatefulWidget {
  const OperatorDashboardScreen({super.key});
  @override
  ConsumerState<OperatorDashboardScreen> createState() =>
      _OperatorDashboardScreenState();
}

class _OperatorDashboardScreenState
    extends ConsumerState<OperatorDashboardScreen> {
  String? _target;
  bool _saving = false;
  Future<void> _refresh() async {
    await Future.wait([
      ref.refresh(dropPointsProvider.future),
      ref.read(depositsProvider.notifier).refresh(),
    ]);
  }

  Future<void> _edit(DropPoint point, WasteStreamCategory category) async {
    final controller = TextEditingController(
      text: '${point.pricePerKg[category]}',
    );
    final form = GlobalKey<FormState>();
    final price = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Harga ${category.label}'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga per kg',
                    prefixText: 'Rp ',
                  ),
                  validator: (s) {
                    final n = int.tryParse(s ?? '');
                    return n == null || n < 0 || n > 10000000
                        ? 'Isi harga 0 sampai 10.000.000.'
                        : null;
                  },
                ),
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (_, v, _) =>
                      Text('${formatRupiah(int.tryParse(v.text) ?? 0)}/kg'),
                ),
              ],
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
    if (price == null || !mounted || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(dropPointsProvider.notifier)
          .updatePrice(point.id, category, price);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Harga ${category.label} diperbarui ke ${formatRupiah(price)}/kg',
            ),
          ),
        );
      }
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final points = ref.watch(dropPointsProvider);
    final deposits = ref.watch(depositsProvider);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap & harga'),
        actions: [
          const HelpActionButton(),
          IconButton(
            tooltip: 'Perbarui rekap',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: points.when(
        loading: () => const PageLayout(children: [SkeletonCardList()]),
        error: (_, _) => PageLayout(
          children: [
            AppErrorView(
              'Daftar drop-point belum tersedia.',
              onRetry: _refresh,
            ),
          ],
        ),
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
                AppEmptyView(
                  'Belum ada penugasan',
                  'Hubungi admin bank sampah untuk menghubungkan akun operator dengan drop-point.',
                  icon: Icons.storefront_outlined,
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
          final weight = today.fold<double>(0, (n, t) => n + t.totalWeightKg);
          final rupiah = today.fold<int>(0, (n, t) => n + t.totalRp);
          return PageLayout(
            onRefresh: _refresh,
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
              SectionHeader(
                'Operasional hari ini',
                subtitle: formatTanggal(now, shortMonth: false),
              ),
              ResponsiveMetricGrid(
                columns: 3,
                minTileWidth: 85,
                children: [
                  StatTile(
                    'Setoran',
                    '${today.length}',
                    Icons.receipt_long_outlined,
                  ),
                  StatTile(
                    'Berat',
                    formatKg(weight, decimals: 1),
                    Icons.scale_outlined,
                  ),
                  StatTile(
                    'Disalurkan',
                    formatRupiah(rupiah),
                    Icons.payments_outlined,
                    tone: StatusTone.success,
                  ),
                ],
              ),
              if (categories.isEmpty)
                const AppEmptyView(
                  'Belum ada setoran hari ini',
                  'Setoran terverifikasi akan masuk ke rekap lokasi ini.',
                  icon: Icons.scale_outlined,
                )
              else
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      const SectionHeader('Komposisi hari ini'),
                      for (final e in categories.entries) ...[
                        LabelValueRow(
                          label: Text(e.key.label),
                          value: Text(
                            '${formatKg(e.value)} • ${weight <= 0 ? 0 : (100 * e.value / weight).round()}%',
                          ),
                        ),
                        LinearProgressIndicator(
                          value: weight <= 0
                              ? 0
                              : (e.value / weight).clamp(0, 1),
                          color: e.key.color,
                          semanticsLabel: e.key.label,
                        ),
                      ],
                    ],
                  ),
                ),
              const SectionHeader(
                'Harga beli sampah',
                subtitle: 'Tarif baru berlaku untuk penimbangan berikutnya.',
              ),
              AppSurfaceCard(
                child: Column(
                  children: [
                    for (final (i, c) in point.acceptedCategories.indexed) ...[
                      if (i != 0) const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: WasteCategoryBadge(
                              c,
                              subtitle:
                                  '${formatRupiah(point.pricePerKg[c] ?? 0)}/kg • ${point.pointsPerKg[c] ?? 0} poin/kg',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Ubah harga ${c.label}',
                            onPressed: _saving ? null : () => _edit(point, c),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

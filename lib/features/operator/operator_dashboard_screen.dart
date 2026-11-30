import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/widgets/ui_kit.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../deposit/widgets/deposit_material_picker.dart';
import '../maps/drop_point_models.dart';
import '../maps/drop_point_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'widgets/counter_palette.dart';
import 'widgets/recap_panels.dart';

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
    final current = point.pricePerKg[category];
    final controller = TextEditingController(text: '${current ?? ''}');
    final form = GlobalKey<FormState>();
    final price = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        // The dialog stretches its icon; Center keeps the tile square.
        icon: Center(
          child: CounterMaterialTile(DepositMaterialImage(category, size: 56)),
        ),
        title: Text('Harga ${category.label}'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                if (current != null)
                  Text(
                    'Tarif sekarang ${formatRupiah(current)}/kg',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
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
                  builder: (_, v, _) => Text(
                    '${formatRupiah(int.tryParse(v.text) ?? 0)}/kg',
                    style: tabularNumbers(
                      counterSerif(
                        context,
                        24,
                        context.semanticColors.onSuccessContainer,
                      ),
                    ),
                  ),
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
          final header = RecapHeader(
            date: now,
            pointName: point.name,
            deposits: today.length,
            weightKg: weight,
            rupiah: rupiah,
            onChangePoint: EnvConfig.isDemoMode && options.length > 1
                ? () => _choosePoint(options, point)
                : null,
          );
          final composition = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              CounterHeading(
                'Komposisi hari ini',
                note: categories.isEmpty
                    ? 'Berat terverifikasi per bahan.'
                    : '${formatKg(weight)} dari ${today.length} setoran terverifikasi.',
              ),
              RecapComposition(weights: categories),
            ],
          );
          final prices = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              const CounterHeading(
                'Harga beli sampah',
                note: 'Tarif baru berlaku untuk penimbangan berikutnya.',
              ),
              PriceBoard(
                categories: point.acceptedCategories,
                priceFor: (c) => point.pricePerKg[c],
                pointsFor: (c) => point.pointsPerKg[c],
                onEdit: _saving ? null : (c) => _edit(point, c),
              ),
            ],
          );
          return LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              if (bounds.maxWidth >= 920 && scale <= 1.5) {
                return PageLayout(
                  maxWidth: 1104,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.xxl,
                  ),
                  onRefresh: _refresh,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xl,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.lg,
                            children: [header, composition],
                          ),
                        ),
                        Expanded(flex: 6, child: prices),
                      ],
                    ),
                  ],
                );
              }
              return PageLayout(
                onRefresh: _refresh,
                gap: AppSpacing.lg,
                children: [header, composition, prices],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _choosePoint(List<DropPoint> options, DropPoint current) async {
    final next = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * .8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: CounterHeading(
                  'Drop-point simulasi',
                  note: 'Pilih lokasi yang rekap dan tarifnya ingin dilihat.',
                ),
              ),
              for (final d in options)
                ListTile(
                  selected: d.id == current.id,
                  leading: Icon(
                    d.type == 'bank_sampah'
                        ? Icons.storefront_outlined
                        : Icons.warehouse_outlined,
                  ),
                  title: Text(d.name),
                  subtitle: Text(d.address),
                  trailing: d.id == current.id ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(sheet, d.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && next != null && next != current.id) {
      setState(() => _target = next);
    }
  }
}

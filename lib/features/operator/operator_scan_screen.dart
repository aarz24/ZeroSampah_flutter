import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/supabase/storage_service.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/widgets/ui_kit.dart';
import '../deposit/deposit_hub_screen.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../maps/drop_point_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'widgets/qr_scanner_viewfinder.dart';

class OperatorScanScreen extends ConsumerStatefulWidget {
  const OperatorScanScreen({super.key});
  @override
  ConsumerState<OperatorScanScreen> createState() => _OperatorScanScreenState();
}

class _OperatorScanScreenState extends ConsumerState<OperatorScanScreen> {
  final _manual = TextEditingController();
  MobileScannerController? _camera;
  bool _scanning = false, _busy = false;
  String? _error;
  @override
  void dispose() {
    _manual.dispose();
    unawaited(_camera?.dispose());
    super.dispose();
  }

  Future<void> _lookup(String code) async {
    if (_busy || code.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _camera?.stop();
      final ticket = await ref
          .read(depositsProvider.notifier)
          .lookupTicketByQr(code.trim());
      if (ticket.effectiveStatus() != DepositStatus.pending) {
        throw DepositException(
          'Tiket ${depositStatusLabel(ticket.effectiveStatus()).toLowerCase()}.',
        );
      }
      if (!mounted) return;
      setState(() => _scanning = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WeightVerificationScreen(ticket: ticket),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is DepositException
              ? e.message
              : 'Tiket belum dapat diperiksa. Periksa koneksi dan kode QR.';
          _scanning = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final pending = ref
        .watch(depositsProvider)
        .where(
          (t) =>
              t.effectiveStatus() == DepositStatus.pending &&
              (EnvConfig.isDemoMode ||
                  t.dropPointId == profile.managedDropPointId),
        );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan setoran'),
        actions: [
          const HelpActionButton(),
          IconButton(
            tooltip: 'Perbarui tiket',
            onPressed: _busy
                ? null
                : () => ref.read(depositsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageLayout(
        onRefresh: () => ref.read(depositsProvider.notifier).refresh(),
        children: [
          if (_scanning)
            QrScannerViewfinder(
              controller: _camera!,
              onCode: _lookup,
              onClose: () async {
                await _camera?.stop();
                if (mounted) setState(() => _scanning = false);
              },
            )
          else
            HeroSummaryCard(
              eyebrow: 'Penimbangan',
              title: 'Pindai tiket warga',
              subtitle:
                  'Arahkan kamera ke QR setoran sebelum menimbang sampah.',
              footer: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _busy
                      ? null
                      : () {
                          _camera ??= MobileScannerController(
                            formats: const [BarcodeFormat.qrCode],
                          );
                          setState(() => _scanning = true);
                        },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Buka kamera pemindai'),
                ),
              ),
            ),
          AppSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                const SectionHeader('Masukkan kode manual'),
                TextField(
                  controller: _manual,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Kode QR',
                    hintText: 'ZSDEP…',
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: _manual,
                  builder: (_, value, _) => BusyFilledButton(
                    'Periksa kode',
                    outlined: true,
                    busy: _busy,
                    icon: Icons.search,
                    onPressed: value.text.trim().isEmpty
                        ? null
                        : () => _lookup(value.text),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            InfoBanner(
              _error!,
              tone: StatusTone.danger,
              icon: Icons.error_outline,
            ),
          SectionHeader(
            'Menunggu penimbangan',
            subtitle: '${pending.length} tiket',
          ),
          if (pending.isEmpty)
            const AppEmptyView(
              'Antrean kosong',
              'Pindai QR warga untuk memulai penimbangan.',
              icon: Icons.scale_outlined,
            ),
          for (final t in pending)
            AppSurfaceCard(
              onTap: _busy ? null : () => _lookup(t.qrToken),
              child: WasteRow(
                icon: Icons.receipt_long_outlined,
                title: t.userName,
                subtitle:
                    '${t.dropPointName} • ${formatKg(t.totalEstimatedWeightKg)}',
              ),
            ),
        ],
      ),
    );
  }
}

class WeightVerificationScreen extends ConsumerStatefulWidget {
  const WeightVerificationScreen({super.key, required this.ticket});
  final DepositTicket ticket;
  @override
  ConsumerState<WeightVerificationScreen> createState() =>
      _WeightVerificationScreenState();
}

class _WeightVerificationScreenState
    extends ConsumerState<WeightVerificationScreen> {
  final _form = GlobalKey<FormState>();
  final _weights = <WasteStreamCategory, TextEditingController>{};
  CapturedPhotoMeta? _photo;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    for (final item in widget.ticket.items) {
      _weights[item.category] = TextEditingController(
        text: item.estimatedWeightKg.toString(),
      );
    }
  }

  @override
  void dispose() {
    for (final c in _weights.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = _photo == null
          ? null
          : await ref.read(storageServiceProvider).uploadPhoto(_photo!);
      final verified = await ref
          .read(depositsProvider.notifier)
          .verifyTicketByQr(
            qrToken: widget.ticket.qrToken,
            actualWeights: {
              for (final e in _weights.entries)
                e.key: double.parse(e.value.text.replaceAll(',', '.')),
            },
            scalePhotoUrl: url,
          );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DepositTicketScreen(ticket: verified),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is DepositException
              ? e.message
              : 'Verifikasi belum berhasil. Periksa hak operator dan koneksi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = ref
        .watch(dropPointsProvider)
        .asData
        ?.value
        .where((d) => d.id == widget.ticket.dropPointId)
        .firstOrNull;
    final weights = <WasteStreamCategory, double>{};
    for (final e in _weights.entries) {
      final kg = parseWeightKg(e.value.text);
      if (kg != null) {
        weights[e.key] = kg;
      }
    }
    final quote = point?.estimate(
      weights,
      allowLocalRates: EnvConfig.isDemoMode,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Timbang & verifikasi')),
      body: Form(
        key: _form,
        child: PageLayout(
          children: [
            AppSurfaceCard(
              backgroundColor: context.semanticColors.surfaceTinted,
              child: WasteRow(
                icon: Icons.receipt_long_outlined,
                title: widget.ticket.userName,
                subtitle: widget.ticket.dropPointName,
              ),
            ),
            const SectionHeader(
              'Berat timbangan',
              subtitle:
                  'Sesuaikan perkiraan warga dengan hasil timbang aktual.',
            ),
            Column(
              spacing: 8,
              children: [
                for (final e in _weights.entries)
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        WasteCategoryBadge(e.key),
                        TextFormField(
                          controller: e.value,
                          enabled: !_busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Berat aktual',
                            suffixText: 'kg',
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: validateWeightKg,
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final step in [.5, 1.0])
                              OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(
                                        () => e.value.text =
                                            ((double.tryParse(
                                                          e.value.text
                                                              .replaceAll(
                                                                ',',
                                                                '.',
                                                              ),
                                                        ) ??
                                                        0) +
                                                    step)
                                                .toStringAsFixed(2),
                                      ),
                                child: Text(
                                  '+${step.toStringAsFixed(1).replaceAll(".", ",")} kg',
                                ),
                              ),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() => e.value.text = ''),
                              child: const Text('Reset'),
                            ),
                            if (_weights.length > 1)
                              IconButton(
                                tooltip: 'Hapus ${e.key.label}',
                                onPressed: _busy
                                    ? null
                                    : () {
                                        final old = _weights.remove(e.key);
                                        Future.delayed(
                                          const Duration(milliseconds: 400),
                                          () => old?.dispose(),
                                        );
                                        setState(() {});
                                      },
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (point != null &&
                point.acceptedCategories.any((c) => !_weights.containsKey(c)))
              const SectionHeader('Tambah kategori'),
            if (point != null)
              Wrap(
                spacing: 8,
                children: [
                  for (final c in point.acceptedCategories.where(
                    (c) => !_weights.containsKey(c),
                  ))
                    ActionChip(
                      avatar: Icon(c.icon, size: 18, color: c.color),
                      label: Text(c.label),
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _weights[c] = TextEditingController(
                                text: '0.5',
                              ),
                            ),
                    ),
                ],
              ),
            if (quote != null && weights.length == _weights.length) ...[
              const SectionHeader('Ringkasan untuk warga'),
              ResponsiveMetricGrid(
                children: [
                  StatTile(
                    'Total berat',
                    formatKg(quote.weightKg),
                    Icons.scale_outlined,
                  ),
                  StatTile(
                    'Saldo warga',
                    formatRupiah(quote.rupiah),
                    Icons.savings_outlined,
                  ),
                  StatTile(
                    'Poin warga',
                    formatPoints(quote.points),
                    Icons.stars_outlined,
                    tone: StatusTone.gold,
                  ),
                  StatTile(
                    'Estimasi CO₂e',
                    formatKg(quote.co2eKg),
                    Icons.eco_outlined,
                    tone: StatusTone.info,
                  ),
                ],
              ),
            ] else
              InfoBanner(
                point == null || quote == null
                    ? 'Tarif tujuan belum tersedia. Perbarui data sebelum mengirim saldo.'
                    : 'Isi berat aktual pada setiap kategori.',
                tone: StatusTone.warning,
              ),
            PhotoCaptureCard(
              title: 'Bukti timbangan',
              hint: 'Foto opsional. Pastikan angka timbangan terlihat jelas.',
              photo: _photo?.bytes,
              onRemove: _busy ? null : () => setState(() => _photo = null),
              onCamera: _busy
                  ? null
                  : () async {
                      try {
                        final photo = await ImageOptimizer.pickAndOptimizeImage(
                          source: ImageSource.camera,
                        );
                        if (mounted && photo != null) {
                          setState(() => _photo = photo);
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Foto belum tersedia. Penimbangan dapat dilanjutkan tanpa foto.',
                              ),
                            ),
                          );
                        }
                      }
                    },
            ),
            if (_error != null)
              InfoBanner(
                _error!,
                tone: StatusTone.danger,
                icon: Icons.error_outline,
              ),
          ],
        ),
      ),
      bottomNavigationBar: StickyBottomActionBar(
        child: BusyFilledButton(
          'Konfirmasi & kirim saldo/poin',
          icon: Icons.check,
          busy: _busy,
          onPressed:
              quote == null ||
                  weights.isEmpty ||
                  weights.length != _weights.length
              ? null
              : () async {
                  final ok = await showAppConfirmDialog(
                    context,
                    title: 'Kirim hasil penimbangan?',
                    message:
                        '${widget.ticket.userName} akan menerima ${formatRupiah(quote.rupiah)} dan ${formatPoints(quote.points)} untuk ${formatKg(quote.weightKg)}.',
                    confirm: 'Kirim saldo & poin',
                  );
                  if (ok && mounted) await _verify();
                },
        ),
      ),
    );
  }
}

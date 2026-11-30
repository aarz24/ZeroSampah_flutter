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
import '../deposit/widgets/deposit_material_picker.dart';
import '../maps/drop_point_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'widgets/counter_palette.dart';
import 'widgets/operator_queue_row.dart';
import 'widgets/qr_scanner_viewfinder.dart';
import 'widgets/scan_counter_card.dart';
import 'widgets/weigh_in_panels.dart';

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

  void _openCamera() {
    _camera ??= MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    setState(() => _scanning = true);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final clock = ref.watch(depositClockProvider);
    final now = clock();
    bool atCounter(DepositTicket t) =>
        EnvConfig.isDemoMode || t.dropPointId == profile.managedDropPointId;
    final tickets = ref.watch(depositsProvider).where(atCounter);
    // First come, first weighed.
    final pending =
        tickets
            .where((t) => t.effectiveStatus(now) == DepositStatus.pending)
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final local = now.toLocal();
    final weighedToday = tickets.where((t) {
      final at = t.verifiedAt?.toLocal();
      return t.status == DepositStatus.verified &&
          at != null &&
          at.year == local.year &&
          at.month == local.month &&
          at.day == local.day;
    }).length;
    final scanner = _scanning && _camera != null
        ? QrScannerViewfinder(
            controller: _camera!,
            onCode: _lookup,
            onClose: () async {
              await _camera?.stop();
              if (mounted) setState(() => _scanning = false);
            },
          )
        : ScanCounterCard(
            counterName: profile.managedDropPointName,
            waiting: pending.length,
            incomingKg: pending.fold(
              0,
              (sum, t) => sum + t.totalEstimatedWeightKg,
            ),
            weighedToday: weighedToday,
            onOpenCamera: _busy ? null : _openCamera,
          );
    final manual = _ManualCodeEntry(
      controller: _manual,
      busy: _busy,
      onSubmit: _lookup,
    );
    final error = _error == null
        ? null
        : InfoBanner(
            _error!,
            tone: StatusTone.danger,
            icon: Icons.error_outline,
          );
    final queue = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        _QueueHeading(count: pending.length),
        if (pending.isEmpty)
          const AppEmptyView(
            'Antrean kosong',
            'Pindai QR warga untuk memulai penimbangan.',
            icon: Icons.scale_outlined,
          )
        else
          for (final t in pending)
            OperatorQueueRow(
              key: ValueKey(t.id),
              ticket: t,
              now: clock,
              onWeigh: _busy ? null : () => _lookup(t.qrToken),
            ),
      ],
    );
    Future<void> refresh() => ref.read(depositsProvider.notifier).refresh();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan setoran'),
        actions: [
          const HelpActionButton(),
          IconButton(
            tooltip: 'Perbarui tiket',
            onPressed: _busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: LayoutBuilder(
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
              onRefresh: refresh,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xl,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.md,
                        children: [scanner, manual, ?error],
                      ),
                    ),
                    Expanded(flex: 6, child: queue),
                  ],
                ),
              ],
            );
          }
          return PageLayout(
            onRefresh: refresh,
            children: [scanner, manual, ?error, queue],
          );
        },
      ),
    );
  }
}

class _ManualCodeEntry extends StatelessWidget {
  const _ManualCodeEntry({
    required this.controller,
    required this.busy,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool busy;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                if (MediaQuery.textScalerOf(context).scale(16) < 24)
                  IconStamp(
                    Icons.keyboard_outlined,
                    color: colors.onSuccessContainer,
                    background: colors.surfaceTinted,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Masukkan kode manual',
                          style: counterSerif(
                            context,
                            21,
                            colors.onSuccessContainer,
                          ),
                        ),
                      ),
                      Text(
                        'Untuk QR yang rusak atau layar ponsel warga yang redup.',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: controller,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Kode QR',
                hintText: 'ZSDEP…',
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ValueListenableBuilder(
              valueListenable: controller,
              builder: (_, value, _) => BusyFilledButton(
                'Periksa kode',
                outlined: true,
                busy: busy,
                icon: Icons.search,
                onPressed: value.text.trim().isEmpty
                    ? null
                    : () => onSubmit(value.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueHeading extends StatelessWidget {
  const _QueueHeading({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Semantics(
      header: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colors.borderSubtle,
              width: colors.borderWidth,
            ),
          ),
        ),
        padding: const EdgeInsets.only(
          top: AppSpacing.xs,
          bottom: AppSpacing.xs,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: 2,
          children: [
            Text(
              'Menunggu penimbangan',
              style: counterSerif(context, 22, colors.onSuccessContainer),
            ),
            Text(
              '$count tiket',
              style: Theme.of(
                context,
              ).textTheme.labelMedium!.copyWith(color: colors.textMuted),
            ),
          ],
        ),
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
        text: _kg(item.estimatedWeightKg),
      );
    }
  }

  // The form shows the Indonesian decimal comma; both separators parse.
  static String _kg(double value) =>
      value.toStringAsFixed(2).replaceAll('.', ',');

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
    String rate(WasteStreamCategory category) {
      final price = point?.pricePerKg[category];
      if (price == null) return 'Tarif belum tersedia';
      final reward = point?.pointsPerKg[category] ?? 0;
      return '${formatRupiah(price)}/kg · $reward poin/kg';
    }

    final addable = point == null
        ? const <WasteStreamCategory>[]
        : point.acceptedCategories.where((c) => !_weights.containsKey(c));
    return Scaffold(
      appBar: AppBar(title: const Text('Timbang & verifikasi')),
      body: Form(
        key: _form,
        child: PageLayout(
          children: [
            WeighTicketHeader(ticket: widget.ticket),
            const CounterHeading(
              'Berat timbangan',
              note: 'Sesuaikan perkiraan warga dengan hasil timbang aktual.',
            ),
            Column(
              spacing: AppSpacing.sm,
              children: [
                for (final e in _weights.entries)
                  WeighItemCard(
                    key: ValueKey(e.key),
                    category: e.key,
                    controller: e.value,
                    rate: rate(e.key),
                    estimateKg: widget.ticket.items
                        .where((i) => i.category == e.key)
                        .firstOrNull
                        ?.estimatedWeightKg,
                    busy: _busy,
                    onChanged: () => setState(() {}),
                    onStep: (step) => setState(
                      () => e.value.text = _kg(
                        (double.tryParse(e.value.text.replaceAll(',', '.')) ??
                                0) +
                            step,
                      ),
                    ),
                    onReset: () => setState(() => e.value.text = ''),
                    onRemove: _weights.length > 1
                        ? () {
                            final old = _weights.remove(e.key);
                            Future.delayed(
                              const Duration(milliseconds: 400),
                              () => old?.dispose(),
                            );
                            setState(() {});
                          }
                        : null,
                  ),
              ],
            ),
            if (addable.isNotEmpty) ...[
              const CounterHeading(
                'Tambah kategori',
                note: 'Untuk bahan yang ikut dibawa tetapi belum ada di tiket.',
              ),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final c in addable)
                    ActionChip(
                      avatar: DepositMaterialImage(c, size: 24),
                      label: Text(c.label),
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _weights[c] = TextEditingController(
                                text: _kg(.5),
                              ),
                            ),
                    ),
                ],
              ),
            ],
            if (quote != null && weights.length == _weights.length) ...[
              const CounterHeading(
                'Ringkasan untuk warga',
                note: 'Saldo dan poin dikirim setelah kamu mengonfirmasi.',
              ),
              WeighReceipt(quote: quote),
            ] else
              InfoBanner(
                point == null || quote == null
                    ? 'Tarif tujuan belum tersedia. Perbarui data sebelum mengirim saldo.'
                    : 'Isi berat aktual pada setiap kategori.',
                tone: StatusTone.warning,
              ),
            WeighPhotoPanel(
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

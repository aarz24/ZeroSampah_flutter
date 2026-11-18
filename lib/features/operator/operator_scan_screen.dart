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
import '../../core/widgets/page_layout.dart';
import '../deposit/deposit_hub_screen.dart';
import '../deposit/deposit_models.dart';
import '../deposit/deposit_service.dart';
import '../maps/drop_point_service.dart';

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
      appBar: AppBar(title: const Text('Scan setoran')),
      body: PageLayout(
        children: [
          const Text(
            'Timbang dan verifikasi',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Periksa kategori serta hasil timbangan sebelum mengirim saldo dan poin.',
          ),
          const SizedBox(height: 12),
          if (_scanning) ...[
            SizedBox(
              height: 240,
              child: MobileScanner(
                controller: _camera,
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code != null) unawaited(_lookup(code));
                },
                errorBuilder: (_, _) => const Center(
                  child: Text(
                    'Kamera tidak tersedia. Gunakan kode manual atau pilih tiket.',
                  ),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _camera?.toggleTorch(),
              icon: const Icon(Icons.flashlight_on),
              label: const Text('Nyalakan / matikan lampu'),
            ),
          ] else
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () {
                      _camera ??= MobileScannerController();
                      setState(() => _scanning = true);
                    },
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Buka kamera pemindai'),
            ),
          TextField(
            controller: _manual,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Kode QR manual',
              hintText: 'Tempel kode ZSDEP...',
            ),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _lookup(_manual.text),
            child: const Text('Periksa kode'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 20),
          const Text(
            'Pilih tiket menunggu',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (pending.isEmpty)
            const Text(
              'Belum ada tiket menunggu. Pindai QR warga atau perbarui riwayat.',
            ),
          for (final ticket in pending)
            Card(
              child: ListTile(
                title: Text(ticket.userName),
                subtitle: Text(
                  '${ticket.dropPointName} - ${ticket.totalEstimatedWeightKg} kg',
                ),
                onTap: _busy ? null : () => _lookup(ticket.qrToken),
              ),
            ),
          TextButton(
            onPressed: _busy
                ? null
                : () => ref.read(depositsProvider.notifier).refresh(),
            child: const Text('Perbarui tiket'),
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
    if (!_form.currentState!.validate()) return;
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
      final kg = double.tryParse(e.value.text.replaceAll(',', '.'));
      if (kg != null && kg >= 0.01 && kg <= 1000) {
        weights[e.key] = kg;
      }
    }
    final quote = point?.estimate(
      weights,
      allowLocalRates: EnvConfig.isDemoMode,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi timbangan')),
      body: PageLayout(
        children: [
          Text(
            widget.ticket.userName,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(widget.ticket.dropPointName),
          const Text(
            'Angka awal adalah perkiraan warga. Sesuaikan dengan timbangan aktual.',
          ),
          Form(
            key: _form,
            child: Column(
              children: [
                for (final e in _weights.entries)
                  InfoCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: e.value,
                          enabled: !_busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: '${e.key.label} (kg aktual)',
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (s) {
                            final n = double.tryParse(
                              (s ?? '').replaceAll(',', '.'),
                            );
                            return n == null ||
                                    !n.isFinite ||
                                    n < 0.01 ||
                                    n > 1000
                                ? 'Isi 0,01 sampai 1.000 kg.'
                                : null;
                          },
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
                                child: Text('+$step kg'),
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
          ),
          if (point != null)
            Wrap(
              spacing: 8,
              children: [
                for (final c in point.acceptedCategories.where(
                  (c) => !_weights.containsKey(c),
                ))
                  ActionChip(
                    label: Text('+ ${c.label}'),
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
          InfoCard(
            child: weights.length != _weights.length
                ? const Text(
                    'Isi berat aktual setiap kategori untuk melihat total.',
                  )
                : quote == null
                ? const Text('Tarif tujuan belum tersedia.')
                : Text(
                    'Total ${quote.weightKg.toStringAsFixed(2)} kg\nBayar ${formatRupiah(quote.rupiah)} - +${quote.points} poin\nEstimasi ${quote.co2eKg.toStringAsFixed(2)} kg CO2e dihindari',
                  ),
          ),
          OutlinedButton.icon(
            onPressed: _busy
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
                      if (mounted) {
                        setState(
                          () => _error =
                              'Foto belum tersedia. Anda dapat melanjutkan tanpa foto timbangan.',
                        );
                      }
                    }
                  },
            icon: const Icon(Icons.camera_alt),
            label: const Text('Foto bukti timbangan (opsional)'),
          ),
          if (_photo != null)
            Image.memory(_photo!.bytes, height: 160, fit: BoxFit.cover),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: _busy || point == null ? null : _verify,
            child: Text(
              _busy ? 'Memverifikasi...' : 'Konfirmasi & kirim saldo/poin',
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/widgets/page_layout.dart';
import '../maps/drop_point_service.dart';
import '../home/user_stats_service.dart';
import 'deposit_models.dart';
import 'deposit_service.dart';
import 'widgets/deposit_verified_celebration_dialog.dart';

class DepositHubScreen extends ConsumerStatefulWidget {
  const DepositHubScreen({
    super.key,
    this.initialItems = const [],
    this.initialDropPointId,
  });
  final List<DepositTicketItem> initialItems;
  final String? initialDropPointId;
  @override
  ConsumerState<DepositHubScreen> createState() => _DepositHubScreenState();
}

class _DepositHubScreenState extends ConsumerState<DepositHubScreen> {
  final _weights = <WasteStreamCategory, TextEditingController>{};
  final _form = GlobalKey<FormState>();
  final _celebrated = <String>{};
  String? _target;
  bool _busy = false;
  String _requestId = const Uuid().v4();
  @override
  void initState() {
    super.initState();
    _target = widget.initialDropPointId;
    for (final item in widget.initialItems) {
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

  void _changed() {
    _requestId = const Uuid().v4();
    setState(() {});
  }

  Future<void> _create(String pointId) async {
    if (!_form.currentState!.validate() || _weights.isEmpty) return;
    setState(() => _busy = true);
    try {
      final ticket = await ref
          .read(depositsProvider.notifier)
          .createTicket(
            dropPointId: pointId,
            items: [
              for (final e in _weights.entries)
                DepositTicketItem(
                  category: e.key,
                  estimatedWeightKg: double.parse(
                    e.value.text.replaceAll(',', '.'),
                  ),
                ),
            ],
            clientRequestId: _requestId,
          );
      if (mounted) {
        _requestId = const Uuid().v4();
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DepositTicketScreen(ticket: ticket),
          ),
        );
      }
    } on OfflineQueuedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Draf setoran tersimpan di perangkat. Sinkronkan dari Beranda untuk menerbitkan QR.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tiket belum tersimpan. Periksa kategori, berat, dan koneksi lalu coba lagi.',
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
    ref.listen(depositsProvider, (previous, next) {
      if (previous == null) return;
      for (final ticket in next) {
        final old = previous.where((t) => t.id == ticket.id).firstOrNull;
        if (old?.status == DepositStatus.pending &&
            ticket.status == DepositStatus.verified &&
            ticket.userId == ref.read(userProfileProvider).id &&
            _celebrated.add(ticket.id)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog<void>(
                context: context,
                builder: (_) => DepositVerifiedCelebrationDialog(
                  ticket: ticket,
                  communityName:
                      ref.read(userProfileProvider).communityName ??
                      'Komunitasmu',
                ),
              );
            }
          });
        }
      }
    });
    final tickets = ref
        .watch(depositsProvider)
        .where((t) => t.userId == ref.watch(userProfileProvider).id)
        .toList();
    final verified = tickets.where((t) => t.status == DepositStatus.verified);
    final impact = ref.watch(personalImpactProvider).asData?.value;
    final points = ref.watch(nearestDropPointsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setor QR'),
        actions: [
          IconButton(
            tooltip: 'Perbarui riwayat',
            onPressed: () => ref.read(depositsProvider.notifier).refresh(),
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
                  'Saldo tabungan sampah: ${formatRupiah(impact?.rupiahBalance ?? verified.fold<int>(0, (n, t) => n + t.totalRp))}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Total disetor: ${(impact?.totalDivertedKg ?? verified.fold<double>(0, (n, t) => n + t.totalWeightKg)).toStringAsFixed(2)} kg',
                ),
                if (EnvConfig.isDemoMode)
                  const Text('Mode demo - saldo simulasi'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Buat tiket setoran baru',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          points.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) =>
                const Text('Daftar tujuan belum tersedia. Coba perbarui.'),
            data: (list) {
              if (list.isEmpty) {
                return const Text('Belum ada drop-point aktif.');
              }
              final point =
                  list.where((d) => d.id == _target).firstOrNull ?? list.first;
              final accepted = _weights.keys.every(
                point.acceptedCategories.contains,
              );
              final weights = <WasteStreamCategory, double>{};
              for (final e in _weights.entries) {
                final kg =
                    double.tryParse(e.value.text.replaceAll(',', '.')) ?? 0;
                if (kg.isFinite && kg >= 0.01 && kg <= 1000) {
                  weights[e.key] = kg;
                }
              }
              final estimate = point.estimate(
                weights,
                allowLocalRates: EnvConfig.isDemoMode,
              );
              return Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey(point.id),
                      initialValue: point.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Drop-point tujuan (urutan terdekat)',
                      ),
                      items: [
                        for (final d in list)
                          DropdownMenuItem(
                            value: d.id,
                            child: Text(
                              d.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) {
                              _target = value;
                              _changed();
                            },
                    ),
                    Text(point.address),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in point.acceptedCategories)
                          FilterChip(
                            label: Text(c.label),
                            selected: _weights.containsKey(c),
                            onSelected: _busy
                                ? null
                                : (selected) {
                                    if (selected) {
                                      _weights[c] = TextEditingController();
                                    } else {
                                      final old = _weights.remove(c);
                                      Future.delayed(
                                        const Duration(milliseconds: 400),
                                        () => old?.dispose(),
                                      );
                                    }
                                    _changed();
                                  },
                          ),
                      ],
                    ),
                    for (final e in _weights.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: TextFormField(
                          controller: e.value,
                          enabled: !_busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: '${e.key.label} (kg)',
                            suffixIcon: IconButton(
                              tooltip: 'Hapus ${e.key.label}',
                              onPressed: _busy
                                  ? null
                                  : () {
                                      final old = _weights.remove(e.key);
                                      Future.delayed(
                                        const Duration(milliseconds: 400),
                                        () => old?.dispose(),
                                      );
                                      _changed();
                                    },
                              icon: const Icon(Icons.close),
                            ),
                          ),
                          onChanged: (_) => _changed(),
                          validator: (s) {
                            final v = double.tryParse(
                              (s ?? '').replaceAll(',', '.'),
                            );
                            return v == null ||
                                    !v.isFinite ||
                                    v < 0.01 ||
                                    v > 1000
                                ? 'Isi 0,01 sampai 1.000 kg.'
                                : null;
                          },
                        ),
                      ),
                    if (!accepted)
                      const Text(
                        'Tujuan ini tidak menerima semua kategori. Ganti tujuan atau hapus kategori yang tidak diterima.',
                      ),
                    if (weights.length != _weights.length)
                      const Text(
                        'Isi berat setiap kategori untuk melihat estimasi.',
                      )
                    else if (estimate != null)
                      Text(
                        'Estimasi ${formatRupiah(estimate.rupiah)} - ${estimate.points} poin - ${estimate.co2eKg.toStringAsFixed(2)} kg CO2e',
                      )
                    else if (accepted)
                      const Text('Tarif tujuan belum tersedia.'),
                    const Text(
                      'Berat dan nilai akhir ditentukan setelah penimbangan operator.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _busy || !accepted || _weights.isEmpty
                          ? null
                          : () => _create(point.id),
                      icon: const Icon(Icons.qr_code_2),
                      label: Text(
                        _busy ? 'Menyiapkan tiket...' : 'Buat QR setoran',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Riwayat setoran',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (tickets.isEmpty)
            const Text('Belum ada setoran. Mulai dengan membuat tiket.'),
          for (final ticket in tickets)
            Card(
              child: ListTile(
                isThreeLine: true,
                title: Text(ticket.dropPointName),
                subtitle: Text(
                  '${depositStatusLabel(ticket.effectiveStatus())} - ${ticket.totalWeightKg.toStringAsFixed(2)} kg\n${formatRupiah(ticket.totalRp)} - ${ticket.totalPoints} poin',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DepositTicketScreen(ticket: ticket),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String depositStatusLabel(DepositStatus status) => switch (status) {
  DepositStatus.pending => 'Menunggu penimbangan',
  DepositStatus.verified => 'Terverifikasi',
  DepositStatus.expired => 'Kedaluwarsa',
  DepositStatus.cancelled => 'Dibatalkan',
};

class DepositTicketScreen extends ConsumerStatefulWidget {
  const DepositTicketScreen({super.key, required this.ticket});
  final DepositTicket ticket;
  @override
  ConsumerState<DepositTicketScreen> createState() =>
      _DepositTicketScreenState();
}

class _DepositTicketScreenState extends ConsumerState<DepositTicketScreen> {
  Timer? _timer;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ticket =
        ref
            .watch(depositsProvider)
            .where((t) => t.id == widget.ticket.id)
            .firstOrNull ??
        widget.ticket;
    final remaining = ticket.expiresAt.difference(DateTime.now());
    final status = ticket.effectiveStatus();
    return Scaffold(
      appBar: AppBar(title: const Text('Tiket setoran')),
      body: PageLayout(
        children: [
          Text(
            ticket.dropPointName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(depositStatusLabel(status)),
          if (ticket.isDemo)
            const Text(
              'QR simulasi - hanya untuk pengujian demo. Verifikasi offline antarperangkat tidak menjamin anti-pakai-ulang.',
            ),
          for (final item in ticket.items)
            Text(
              '${item.category.label}: ${(item.actualWeightKg ?? item.estimatedWeightKg).toStringAsFixed(2)} kg',
            ),
          if (status == DepositStatus.pending) ...[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Semantics(
                  label: 'QR tiket setoran',
                  child: QrImageView(
                    data: ticket.qrToken,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
            ),
            Text(
              'Berlaku ${remaining.inHours} jam ${remaining.inMinutes.remainder(60)} menit ${remaining.inSeconds.remainder(60)} detik',
            ),
            ExpansionTile(
              title: const Text('Kode untuk input manual'),
              children: [SelectableText(ticket.qrToken)],
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: ticket.qrToken));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kode tiket disalin.')),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Salin kode QR'),
            ),
            if (EnvConfig.isDemoMode)
              FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await ref
                              .read(depositsProvider.notifier)
                              .verifyTicketByQr(
                                qrToken: ticket.qrToken,
                                actualWeights: {
                                  for (final i in ticket.items)
                                    i.category: i.estimatedWeightKg,
                                },
                                simulateAsOperator: true,
                              );
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e is DepositException
                                      ? e.message
                                      : 'Verifikasi belum berhasil.',
                                ),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                child: const Text('Simulasikan scan operator (demo 1 HP)'),
              ),
          ] else if (status == DepositStatus.verified) ...[
            const Icon(Icons.verified, color: Colors.green, size: 72),
            Text(
              '${formatRupiah(ticket.totalRp)} - +${ticket.totalPoints} poin',
            ),
            Text(
              'Estimasi ${ticket.totalCo2eKg.toStringAsFixed(2)} kg CO2e dihindari',
            ),
          ],
        ],
      ),
    );
  }
}

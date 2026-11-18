import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/config/env_config.dart';
import '../../core/accessibility/accessibility_settings_provider.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/services/tts_service.dart';
import '../../core/supabase/scan_request_timing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/widgets/page_layout.dart';
import '../ai_chat/ai_chat_screen.dart';
import '../ai_chat/gemini_service.dart';
import '../deposit/deposit_hub_screen.dart';
import '../deposit/deposit_models.dart';
import '../maps/drop_point_service.dart';
import '../challenges/weekly_challenge_service.dart';
import 'scan_models.dart';

class AiScanSortScreen extends ConsumerStatefulWidget {
  const AiScanSortScreen({super.key});
  @override
  ConsumerState<AiScanSortScreen> createState() => _AiScanSortScreenState();
}

class _AiScanSortScreenState extends ConsumerState<AiScanSortScreen> {
  SmartSortScanResult? _result;
  CapturedPhotoMeta? _photo;
  bool _busy = false;
  late final TtsService _voice;
  @override
  void initState() {
    super.initState();
    _voice = ref.read(ttsServiceProvider.notifier);
  }

  @override
  void dispose() {
    unawaited(_voice.stop());
    super.dispose();
  }

  Future<void> _scan(ImageSource source) async {
    const measure = ScanRequestTiming.enabled;
    final fromTap = measure ? (Stopwatch()..start()) : null;
    setState(() => _busy = true);
    try {
      // Refresh prices while the resident takes or selects the photo.
      if (!EnvConfig.isDemoMode) {
        ref.refresh(dropPointsProvider.future).ignore();
      }
      final selected = await ImageOptimizer.pickImage(source);
      if (selected == null || !mounted) return;
      final fromPhoto = measure ? (Stopwatch()..start()) : null;
      final photo = await ImageOptimizer.preparePhoto(
        selected,
        source: source,
        includeLocation: false,
      );
      if (!mounted) return;
      final preparedMs = fromPhoto?.elapsedMilliseconds ?? 0;
      setState(() {
        _photo = photo;
        _result = null;
      });
      final service = ref.read(geminiServiceProvider);
      Future<SmartSortScanResult> classify() => service.scanAndSort(photo.file);
      final timing = measure ? ScanRequestTiming() : null;
      final result = await (timing?.run(classify) ?? classify());
      if (mounted) {
        setState(() => _result = result);
        if (fromPhoto != null && fromTap != null) {
          final serviceMs = fromPhoto.elapsedMilliseconds - preparedMs;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !identical(_result, result)) return;
            debugPrintSynchronously(
              'ZS_SCAN items=${result.items.length} fallback=${result.isFallback} '
              'from_tap_ms=${fromTap.elapsedMilliseconds} '
              'from_photo_ms=${fromPhoto.elapsedMilliseconds} prep_ms=$preparedMs '
              'service_ms=$serviceMs jpeg_bytes=${photo.bytes.lengthInBytes} '
              'token_start_ms=${timing?.tokenStartMs ?? -1} '
              'token_end_ms=${timing?.tokenEndMs ?? -1}',
            );
          });
        }
        unawaited(ref.read(scanHistoryProvider.notifier).recordResult(result));
        if (ref.read(accessibilitySettingsProvider).autoSpeak &&
            result.items.isNotEmpty) {
          unawaited(
            _voice.speak(
              result.items.map((item) => item.spokenDescription).join(' '),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) setState(() => _result = SmartSortScanResult.fallback());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([int? index]) async {
    final old = index == null ? null : _result!.items[index];
    var category = old?.category ?? WasteStreamCategory.plastikPet;
    final weight = TextEditingController(
      text: old?.estimatedWeightKg.toString() ?? '',
    );
    final form = GlobalKey<FormState>();
    final item = await showDialog<DetectedWasteItem>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(index == null ? 'Tambah jenis sampah' : 'Koreksi hasil'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<WasteStreamCategory>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      for (final c in WasteStreamCategory.values)
                        DropdownMenuItem(value: c, child: Text(c.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialog(() => category = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: weight,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Perkiraan berat (kg)',
                      hintText: 'Contoh: 2,4',
                    ),
                    validator: (s) {
                      final n = double.tryParse((s ?? '').replaceAll(',', '.'));
                      return n == null || depositWeightHundredths(n) == null
                          ? 'Isi 0,01 sampai 1.000 kg.'
                          : null;
                    },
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
                  final kg = double.parse(weight.text.replaceAll(',', '.'));
                  Navigator.pop(
                    context,
                    old != null && old.category == category
                        ? old.copyWith(estimatedWeightKg: kg)
                        : DetectedWasteItem(
                            itemName: category.label,
                            category: category,
                            estimatedWeightKg: kg,
                          ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    // The route owns the editing field until its closing animation completes.
    Future.delayed(const Duration(milliseconds: 400), weight.dispose);
    if (item == null || !mounted) return;
    final items = [...?_result?.items];
    if (index == null) {
      items.add(item);
    } else {
      items[index] = item;
    }
    setState(
      () => _result = SmartSortScanResult(
        items: items,
        confidence: _result?.confidence ?? 0,
        summaryTip:
            'Kategori dan berat dapat dikoreksi. Berat akhir ditimbang operator.',
        isDemo: _result?.isDemo ?? false,
      ),
    );
  }

  void _deposit(String? destinationId) {
    final weights = _result!.weightsByCategory;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DepositHubScreen(
          initialDropPointId: destinationId,
          initialItems: [
            for (final e in weights.entries)
              DepositTicketItem(category: e.key, estimatedWeightKg: e.value),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final speaking = ref.watch(ttsServiceProvider);
    final catalog = ref.watch(nearestDropPointsProvider);
    final weights =
        result?.weightsByCategory ?? const <WasteStreamCategory, double>{};
    final destination = catalog.asData?.value
        .where((point) => weights.keys.every(point.acceptedCategories.contains))
        .firstOrNull;
    final allowLocalRates = EnvConfig.isDemoMode;
    final total = destination?.estimate(
      weights,
      allowLocalRates: allowLocalRates,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilah AI'),
        actions: [
          IconButton(
            tooltip: 'Tanya EcoBot',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
        ],
      ),
      body: PageLayout(
        children: [
          const Text(
            'Kenali, pilah, lalu setorkan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.green900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Foto membantu memperkirakan jenis sampah. Koreksi kategori dan berat sebelum membuat tiket.',
          ),
          const SizedBox(height: 16),
          if (_photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _photo!.bytes,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : () => _scan(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Foto sampah'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _scan(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _edit(),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Pilih manual'),
              ),
              if (EnvConfig.isDemoMode)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final sample = SmartSortScanResult.demo();
                          setState(() => _result = sample);
                          unawaited(
                            ref
                                .read(scanHistoryProvider.notifier)
                                .recordResult(sample),
                          );
                        },
                  child: const Text('Coba contoh demo'),
                ),
            ],
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Mengenali foto dan menyiapkan panduan pilah...'),
                ],
              ),
            ),
          if (result != null) ...[
            const SizedBox(height: 16),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.isDemo
                        ? 'Contoh simulasi'
                        : result.isFallback
                        ? 'Belum ada hasil pemilahan'
                        : 'Hasil pemilahan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(result.summaryTip),
                  if (!result.isFallback && !result.isDemo)
                    Text('Keyakinan AI: ${result.confidence}%'),
                  if (result.needsManualReview && result.items.isNotEmpty)
                    const Text(
                      'Ada hasil yang perlu diperiksa. Koreksi sebelum menyetor.',
                    ),
                ],
              ),
            ),
            for (final (i, item) in result.items.indexed)
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(item.category.icon, color: item.category.color),
                        Text(
                          item.itemName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Koreksi ${item.itemName}',
                          onPressed: () => _edit(i),
                          icon: const Icon(Icons.edit),
                        ),
                        IconButton(
                          tooltip: 'Hapus ${item.itemName}',
                          onPressed: () => setState(
                            () => _result = SmartSortScanResult(
                              items: [...result.items]..removeAt(i),
                              confidence: result.confidence,
                              summaryTip: result.summaryTip,
                              isDemo: result.isDemo,
                            ),
                          ),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    if (item.itemName != item.category.label)
                      Text(item.category.label),
                    if (destination?.estimate({
                          item.category: item.estimatedWeightKg,
                        }, allowLocalRates: allowLocalRates)
                        case final quote?) ...[
                      Text(
                        '${quote.weightKg.toStringAsFixed(2)} kg - ${formatRupiah(quote.rupiah)} - ${quote.points} poin (estimasi)',
                      ),
                      Text(
                        '${item.category.sdgTarget} · ${destination!.pricePerKg[item.category]! > 0 ? 'Laku dijual' : 'Tanpa nilai jual'} · ${formatRupiah(destination.pricePerKg[item.category]!)} / kg',
                      ),
                    ] else
                      Text(
                        '${item.estimatedWeightKg.toStringAsFixed(2)} kg · ${item.category.sdgTarget}',
                      ),
                    Text(item.sortingInstruction),
                  ],
                ),
              ),
            if (result.items.isNotEmpty) ...[
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (total != null) ...[
                      Text(
                        'Estimasi total ${formatRupiah(total.rupiah)} - ${total.points} poin',
                      ),
                      Text(
                        '${destination!.isDemo ? 'Tarif simulasi' : 'Tarif'} · ${destination.name}',
                      ),
                      if (weights.length < result.items.length)
                        const Text(
                          'Total dibulatkan per kategori, sesuai formulir setoran.',
                        ),
                    ] else if (catalog.isLoading)
                      const Text('Memuat tarif tujuan…')
                    else if (destination == null &&
                        catalog.hasValue &&
                        catalog.requireValue.isNotEmpty)
                      const Text(
                        'Belum ada satu tujuan yang menerima semua kategori ini. Sesuaikan isi setoran.',
                      )
                    else
                      const Text('Tarif tujuan belum tersedia.'),
                    Text(
                      '${(total?.co2eKg ?? result.totalEstimatedCo2eKg).toStringAsFixed(2)} kg CO2e berpotensi dihindari.',
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  if (speaking) {
                    await _voice.stop();
                    return;
                  }
                  final ok = await _voice.speak(
                    result.items
                        .map((item) => item.spokenDescription)
                        .join(' '),
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Suara belum tersedia di perangkat ini. Panduan tetap dapat dibaca.',
                        ),
                      ),
                    );
                  }
                },
                icon: Icon(
                  speaking ? Icons.stop_circle_outlined : Icons.volume_up,
                ),
                label: Text(
                  speaking ? 'Hentikan suara' : 'Bacakan hasil pilah',
                ),
              ),
              FilledButton.icon(
                onPressed: result.items.any((i) => i.estimatedWeightKg <= 0)
                    ? null
                    : () => _deposit(destination?.id),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Lanjut buat tiket setoran'),
              ),
              ExpansionTile(
                title: const Text('Cara menghitung dampak'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(kEmissionMethodologyNote),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

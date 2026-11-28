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
import '../../core/widgets/ui_kit.dart';
import '../../core/utils/image_optimizer.dart';
import '../ai_chat/ai_chat_screen.dart';
import '../ai_chat/gemini_service.dart';
import '../deposit/deposit_hub_screen.dart';
import '../deposit/deposit_models.dart';
import '../maps/drop_point_service.dart';
import '../challenges/weekly_challenge_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'scan_models.dart';
import 'widgets/scan_result_item_card.dart';
import 'widgets/scan_capture_panel.dart';
import 'widgets/scan_item_editor.dart';
import 'widgets/scan_result_overview.dart';
import 'widgets/scan_totals_card.dart';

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
  final _feedback = GlobalKey<ScaffoldMessengerState>();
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
    if (_busy) return;
    _feedback.currentState?.removeCurrentSnackBar();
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
      setState(() => _photo = null);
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
    final item = await showDialog<DetectedWasteItem>(
      context: context,
      builder: (_) => ScanItemEditor(item: old),
    );
    if (item == null || !mounted) return;
    _feedback.currentState?.removeCurrentSnackBar();
    final items = [...?_result?.items];
    if (index == null) {
      items.add(item);
    } else {
      items[index] = item;
    }
    setState(() {
      if (_result?.isFallback == true) _photo = null;
      _result = SmartSortScanResult(
        items: items,
        confidence: 0,
        summaryTip:
            'Kategori dan berat dapat dikoreksi. Berat akhir ditimbang operator.',
        isDemo: _result?.isDemo ?? false,
      );
    });
  }

  void _removeItem(int index) {
    final previous = _result!;
    final removed = previous.items[index];
    final next = previous.copyWith(
      items: [...previous.items]..removeAt(index),
      confidence: 0,
    );
    setState(() => _result = next);
    _feedback.currentState!
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${removed.itemName} dihapus.'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              if (mounted && identical(_result, next)) {
                setState(() => _result = previous);
              }
            },
          ),
        ),
      );
  }

  Future<void> _readAloud(SmartSortScanResult result, bool speaking) async {
    if (speaking) {
      await _voice.stop();
      return;
    }
    final ok = await _voice.speak(
      result.items.map((item) => item.spokenDescription).join(' '),
    );
    if (!ok && mounted) {
      _feedback.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'Suara belum tersedia di perangkat ini. Panduan tetap dapat dibaca.',
          ),
        ),
      );
    }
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

  Widget _manualAction() => ScanEntryAction(
    icon: Icons.edit_note_rounded,
    title: 'Pilih manual',
    detail: 'Isi kategori dan perkiraan berat sendiri.',
    onTap: () => _edit(),
  );

  void _showDemo() {
    _feedback.currentState?.removeCurrentSnackBar();
    final result = SmartSortScanResult.demo();
    setState(() {
      _photo = null;
      _result = result;
    });
    unawaited(ref.read(scanHistoryProvider.notifier).recordResult(result));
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
    return ScaffoldMessenger(
      key: _feedback,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            result != null && !result.isFallback ? 'Hasil pilah' : 'Pilah AI',
          ),
          actions: [
            const HelpActionButton(iconOnly: true),
            if (result != null && !_busy)
              IconButton(
                tooltip: 'Pindai ulang',
                onPressed: () {
                  _feedback.currentState?.removeCurrentSnackBar();
                  setState(() {
                    _result = null;
                    _photo = null;
                  });
                },
                icon: const Icon(Icons.restart_alt),
              ),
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
        body: result == null || result.isFallback || _busy
            ? PageLayout(
                key: const ValueKey('scan-capture'),
                maxWidth: 860,
                children: [
                  if (result?.isFallback == true && !_busy)
                    ScanResultOverview(
                      result: result!,
                      fromPhoto: _photo != null,
                    ),
                  if (result?.isFallback == true && !_busy) _manualAction(),
                  ScanCapturePanel(
                    busy: _busy,
                    retry: result?.isFallback == true,
                    photo: _photo?.bytes,
                    onCamera: () => _scan(ImageSource.camera),
                    onGallery: () => _scan(ImageSource.gallery),
                  ),
                  if ((result == null || result.isFallback) && !_busy)
                    Column(
                      children: [
                        if (result == null) _manualAction(),
                        if (EnvConfig.isDemoMode) ...[
                          const Divider(),
                          ScanEntryAction(
                            icon: Icons.menu_book_outlined,
                            title: 'Coba contoh demo',
                            detail:
                                'Lihat hasil pilah dari tiga contoh barang.',
                            onTap: _showDemo,
                          ),
                        ],
                      ],
                    ),
                ],
              )
            : _ScanResultLayout(
                entries: [
                  if (result.items.isNotEmpty)
                    ScanResultOverview(
                      result: result,
                      fromPhoto: _photo != null,
                    ),
                  for (final (i, item) in result.items.indexed)
                    ScanResultItemCard(
                      item: item,
                      quote: destination?.estimate({
                        item.category: item.estimatedWeightKg,
                      }, allowLocalRates: allowLocalRates),
                      pricePerKg: destination?.pricePerKg[item.category],
                      onEdit: () => _edit(i),
                      onRemove: () => _removeItem(i),
                    ),
                  if (result.items.isEmpty)
                    AppEmptyView(
                      'Belum ada barang dalam daftar',
                      'Tambahkan jenis sampah dan perkiraan beratnya untuk membuat setoran.',
                      icon: Icons.recycling_outlined,
                      action: OutlinedButton.icon(
                        onPressed: () => _edit(),
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah jenis sampah'),
                      ),
                    ),
                ],
                summary: [
                  if (result.items.isNotEmpty) ...[
                    ScanTotalsCard(
                      weightKg: result.totalEstimatedWeightKg,
                      total: total,
                      destination: destination,
                      co2eKg: result.totalEstimatedCo2eKg,
                      groupsItems: weights.length < result.items.length,
                      rateMessage: catalog.isLoading
                          ? 'Memuat tarif tujuan…'
                          : destination == null &&
                                (catalog.asData?.value.isNotEmpty ?? false)
                          ? 'Belum ada satu tujuan yang menerima semua kategori ini. Sesuaikan isi setoran.'
                          : 'Tarif tujuan belum tersedia.',
                      onDeposit:
                          result.items.any((i) => i.estimatedWeightKg <= 0)
                          ? null
                          : () => _deposit(destination?.id),
                      speaking: speaking,
                      onSpeak: () => _readAloud(result, speaking),
                      onAdd: () => _edit(),
                    ),
                    AppSurfaceCard(
                      padding: EdgeInsets.zero,
                      child: ExpansionTile(
                        title: const Text('Cara menghitung dampak'),
                        childrenPadding: AppSpacing.cardPadding,
                        children: const [Text(kEmissionMethodologyNote)],
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _ScanResultLayout extends StatelessWidget {
  const _ScanResultLayout({required this.entries, required this.summary});

  final List<Widget> entries, summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide =
            bounds.maxWidth >= 960 &&
            MediaQuery.textScalerOf(context).scale(16) <= 24 &&
            summary.isNotEmpty;
        if (!wide) {
          return PageLayout(maxWidth: 720, children: [...entries, ...summary]);
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: PageLayout(children: entries)),
                Expanded(
                  flex: 2,
                  child: PageLayout(
                    padding: const EdgeInsets.fromLTRB(
                      0,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    children: summary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

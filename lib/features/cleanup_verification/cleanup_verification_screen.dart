import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/widgets/ui_kit.dart';
import '../../core/config/env_config.dart';
import '../../core/services/points_ledger_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import 'package:uuid/uuid.dart';
import '../ai_chat/gemini_service.dart';
import '../reports/report_service.dart';
import 'waste_detection_models.dart';

class CleanupVerificationScreen extends ConsumerStatefulWidget {
  const CleanupVerificationScreen({super.key});

  @override
  ConsumerState<CleanupVerificationScreen> createState() =>
      _CleanupVerificationScreenState();
}

class _CleanupVerificationScreenState
    extends ConsumerState<CleanupVerificationScreen> {
  int _currentStep = 0; // 0=before, 1=cleaning, 2=after, 3=results
  CapturedPhotoMeta? _beforeImage;
  CapturedPhotoMeta? _afterImage;
  WasteDetectionResult? _detectionResult;
  CleanupVerificationResult? _verificationResult;
  bool _isAnalyzing = false;
  bool _isSubmitting = false;
  String _location = '';
  String _submissionId = const Uuid().v4();
  CleanupEvidence? get _evidence => _beforeImage == null || _afterImage == null
      ? null
      : CleanupEvidence.evaluate(_beforeImage!, _afterImage!);

  // ── Image capture ──────────────────────────────────────────────

  Future<CapturedPhotoMeta?> _capturePhoto() async {
    // Ask before opening the camera; ImageOptimizer records a fresh GPS fix
    // after the shutter returns. A missing fix remains explicit evidence.
    try {
      final enabled = await Geolocator.isLocationServiceEnabled().timeout(
        const Duration(seconds: 4),
      );
      if (enabled) {
        final permission = await Geolocator.checkPermission().timeout(
          const Duration(seconds: 4),
        );
        if (permission == LocationPermission.denied) {
          await Geolocator.requestPermission().timeout(
            const Duration(seconds: 30),
          );
        }
      }
    } catch (_) {
      // Taking a photo is still useful when GPS is unavailable.
    }
    if (!mounted) return null;
    try {
      return await ImageOptimizer.pickAndOptimizeImage(
        source: ImageSource.camera,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto belum dapat dibuka. Coba ambil ulang.'),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _takeBeforePhoto() async {
    if (_isAnalyzing || _isSubmitting) return;
    setState(() => _isAnalyzing = true);
    try {
      final image = await _capturePhoto();
      if (image == null || !mounted) return;
      setState(() {
        _beforeImage = image;
        _afterImage = null;
        _verificationResult = null;
        _submissionId = const Uuid().v4();
        _detectionResult = null;
        final position = image.gpsPosition;
        _location = position == null
            ? ''
            : '${position.latitude}, ${position.longitude}';
      });
      final result = await ref
          .read(geminiServiceProvider)
          .detectWaste(image.file);
      if (mounted) setState(() => _detectionResult = result);
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _takeAfterPhoto() async {
    if (_isAnalyzing || _isSubmitting || _beforeImage == null) return;
    setState(() => _isAnalyzing = true);
    try {
      final image = await _capturePhoto();
      if (image == null || !mounted) return;
      setState(() {
        _afterImage = image;
        _verificationResult = null;
      });
      final result = await ref
          .read(geminiServiceProvider)
          .verifyCleanup(
            beforeImage: _beforeImage!.file,
            afterImage: image.file,
          );
      if (mounted) setState(() => _verificationResult = result);
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  // ── Report submission ──────────────────────────────────────────

  Future<void> _submitReport() async {
    if (_isSubmitting || _isAnalyzing || _beforeImage == null) return;
    final userId = ref.read(userProfileProvider).id;
    if (userId.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      final beforeUrl =
          'data:image/jpeg;base64,${base64Encode(_beforeImage!.bytes)}';
      final afterUrl = _afterImage == null
          ? null
          : 'data:image/jpeg;base64,${base64Encode(_afterImage!.bytes)}';

      final wasteType = _detectionResult?.wasteTypes.isNotEmpty == true
          ? _detectionResult!.wasteTypes.first
          : 'Lainnya';

      await ref
          .read(reportServiceProvider)
          .submitReport(
            userId: userId,
            location: _location.isNotEmpty
                ? _location
                : 'Lokasi tidak tersedia',
            wasteType: wasteType,
            amount: _detectionResult?.estimatedAmount ?? '-',
            imageUrl: beforeUrl,
            afterImageUrl: afterUrl,
            clientRequestId: _submissionId,
            verificationResult: {
              ...?_verificationResult?.toJson(),
              if (_evidence != null)
                'metadataEvidence': _evidence!.toJson(
                  _beforeImage!,
                  _afterImage!,
                ),
            },
          );

      if (EnvConfig.isDemoMode &&
          _evidence?.passed == true &&
          _verificationResult?.isVerified == true) {
        ref
            .read(pointsLedgerProvider.notifier)
            .earnPoints(
              points: 30,
              source: 'cleanup_verify',
              referenceId: _submissionId,
              description: 'Pembersihan tervalidasi dalam simulasi',
            );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan pembersihan tersimpan. Pengelola akan memeriksa bukti pembersihan.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } on OfflineQueuedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Foto dan laporan tersimpan di perangkat. Poin menunggu sinkronisasi dan validasi.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan belum tersimpan. Periksa koneksi lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _applySimulatedDetection() {
    setState(() {
      _detectionResult = WasteDetectionResult(
        wasteDetected: true,
        wasteTypes: const ['Botol Plastik PET', 'Kemasan Plastik'],
        category: 'Simulasi deteksi lokal',
        estimatedAmount: '1,20 kg (simulasi)',
        confidence: 88,
        description:
            'Deteksi simulasi lokal saat AI server tidak aktif. Lanjutkan pembersihan lalu ambil foto sesudah.',
        suggestedAction:
            'Pilah sampah plastik bersih ke wadah daur ulang lalu dokumentasikan area setelah dibersihkan.',
      );
    });
  }

  void _applySimulatedVerification() {
    setState(() {
      _verificationResult = CleanupVerificationResult(
        sameLocation: true,
        locationConfidence: 86,
        wasteRemoved: true,
        cleanupScore: 88,
        removedWasteTypes: _detectionResult?.wasteTypes.isNotEmpty == true
            ? _detectionResult!.wasteTypes
            : const ['Botol Plastik PET', 'Kemasan Plastik'],
        summary:
            'Verifikasi simulasi lokal (mode demo tanpa server AI). Bukti foto sebelum-sesudah, GPS, dan waktu tetap dicatat.',
      );
    });
  }

  // ── Navigation ─────────────────────────────────────────────────

  void _nextStep() {
    if (_isAnalyzing || _isSubmitting) return;
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_isAnalyzing || _isSubmitting) return;
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  bool get _canProceedFromStep0 =>
      _beforeImage != null &&
      _detectionResult != null &&
      !_isAnalyzing &&
      _detectionResult!.wasteDetected;

  bool get _canProceedFromStep2 =>
      _afterImage != null && _verificationResult != null && !_isAnalyzing;

  @override
  Widget build(BuildContext context) {
    final detection = _detectionResult,
        result = _verificationResult,
        evidence = _evidence;
    final demoOfflineAi =
        EnvConfig.isDemoMode && ref.watch(supabaseClientProvider) == null;
    final gps = _beforeImage?.gpsPosition;
    final canProceed = switch (_currentStep) {
      0 => _canProceedFromStep0,
      2 => _canProceedFromStep2,
      _ => true,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi pembersihan')),
      body: PageLayout(
        key: ValueKey(_currentStep),
        children: [
          _StepIndicator(step: _currentStep),
          if (_currentStep == 0 || _currentStep == 2)
            PhotoCaptureCard(
              title: _currentStep == 0
                  ? 'Foto sebelum dibersihkan'
                  : 'Foto setelah dibersihkan',
              hint: _currentStep == 0
                  ? 'Ambil foto area yang akan dibersihkan.'
                  : 'Ambil dari posisi dan sudut yang sama dengan foto pertama.',
              photo: _currentStep == 0
                  ? _beforeImage?.bytes
                  : _afterImage?.bytes,
              onCamera: _currentStep == 0 ? _takeBeforePhoto : _takeAfterPhoto,
              busy: _isAnalyzing,
              busyLabel: _currentStep == 0
                  ? 'Memeriksa foto awal…'
                  : 'Membandingkan kedua foto…',
            ),
          if (_currentStep == 1) ...[
            const SectionHeader(
              'Bersihkan area',
              subtitle:
                  'Pilah sampah yang terlihat di foto awal. Setelah selesai, ambil foto dari posisi yang sama.',
            ),
            if (_beforeImage != null)
              _ComparisonPhoto('Kondisi awal', _beforeImage!),
          ],
          if (_currentStep == 3 && result != null) ...[
            AppSurfaceCard(
              backgroundColor: result.isVerified
                  ? context.semanticColors.surfaceTinted
                  : context.semanticColors.surfaceWarm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  StatusBadge(
                    result.isVerified
                        ? 'Pembersihan lolos AI'
                        : 'Perlu pemeriksaan',
                    result.isVerified ? Icons.verified_outlined : Icons.search,
                    tone: result.isVerified
                        ? StatusTone.success
                        : StatusTone.warning,
                  ),
                  Text(
                    '${result.cleanupScore}/100',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  Text(result.summary),
                ],
              ),
            ),
            ResponsiveMetricGrid(
              children: [
                if (_beforeImage != null)
                  _ComparisonPhoto('Sebelum', _beforeImage!),
                if (_afterImage != null)
                  _ComparisonPhoto('Sesudah', _afterImage!),
              ],
            ),
            if (evidence != null)
              CleanupEvidenceCard(evidence: evidence, visualResult: result),
            WasteRow(
              icon: Icons.location_on_outlined,
              title: 'Lokasi pengambilan',
              subtitle: gps == null
                  ? 'GPS belum tersedia'
                  : formatCoordinatesFriendly(gps.latitude, gps.longitude),
            ),
          ],
          if (result != null && !_isAnalyzing && _currentStep >= 2)
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const SectionHeader('Perbandingan visual'),
                  _CheckLine(
                    result.sameLocation,
                    'Kecocokan lokasi • ${result.locationConfidence}%',
                  ),
                  _CheckLine(
                    result.wasteRemoved,
                    result.wasteRemoved
                        ? 'Sampah sudah terangkat'
                        : 'Sampah masih terlihat',
                  ),
                  if (_currentStep == 2) Text(result.summary),
                  if (result.removedWasteTypes.isNotEmpty)
                    Text(
                      'Sampah terangkat • ${result.removedWasteTypes.join(", ")}',
                    ),
                  if (_currentStep == 2 &&
                      demoOfflineAi &&
                      result.cleanupScore == 0)
                    OutlinedButton.icon(
                      onPressed: _applySimulatedVerification,
                      icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
                      label: const Text('Gunakan verifikasi simulasi'),
                    ),
                ],
              ),
            ),
          if (detection != null && !_isAnalyzing && _currentStep != 2)
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  SectionHeader(
                    detection.wasteDetected
                        ? 'Sampah terdeteksi'
                        : 'Sampah belum terdeteksi',
                  ),
                  Text(detection.description),
                  Text(
                    '${detection.category} • ${detection.estimatedAmount} • keyakinan ${detection.confidence}%',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (detection.wasteTypes.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final w in detection.wasteTypes)
                          StatusBadge(w, Icons.recycling_outlined),
                      ],
                    ),
                  if (detection.suggestedAction.isNotEmpty)
                    Text(detection.suggestedAction),
                  if (_currentStep == 0 &&
                      !detection.wasteDetected &&
                      demoOfflineAi)
                    OutlinedButton.icon(
                      onPressed: _applySimulatedDetection,
                      icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
                      label: const Text('Gunakan deteksi simulasi'),
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: StickyBottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_currentStep > 0)
              TextButton(
                onPressed: _isAnalyzing || _isSubmitting ? null : _prevStep,
                child: const Text('Kembali'),
              ),
            BusyFilledButton(
              [
                'Lanjut ke pembersihan',
                'Saya sudah membersihkan',
                'Lihat hasil',
                'Kirim bukti pembersihan',
              ][_currentStep],
              icon: _currentStep == 3
                  ? Icons.send_outlined
                  : Icons.arrow_forward,
              busy: _isSubmitting,
              onPressed: _isAnalyzing || !canProceed
                  ? null
                  : _currentStep == 3
                  ? _submitReport
                  : _nextStep,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});
  final int step;
  static const labels = ['Sebelum', 'Bersihkan', 'Sesudah', 'Hasil'];
  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    if (MediaQuery.textScalerOf(context).scale(16) >= 24) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Langkah ${step + 1} dari 4 • ${labels[step]}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          LinearProgressIndicator(value: (step + 1) / 4),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Semantics(
              selected: i == step,
              child: Column(
                spacing: 5,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: i <= step
                        ? Theme.of(context).colorScheme.primary
                        : c.surfaceTinted,
                    child: i < step
                        ? Icon(
                            Icons.check,
                            size: 16,
                            color: Theme.of(context).colorScheme.onPrimary,
                          )
                        : Text(
                            '${i + 1}',
                            style: Theme.of(context).textTheme.labelMedium!
                                .copyWith(
                                  color: i <= step
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : c.textMuted,
                                ),
                          ),
                  ),
                  Text(
                    labels[i],
                    style: Theme.of(context).textTheme.labelMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ComparisonPhoto extends StatelessWidget {
  const _ComparisonPhoto(this.label, this.photo);
  final String label;
  final CapturedPhotoMeta photo;
  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Image.memory(
          photo.bytes,
          height: 145,
          fit: BoxFit.cover,
          semanticLabel: label,
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
      ],
    ),
  );
}

class CleanupEvidenceCard extends StatelessWidget {
  const CleanupEvidenceCard({
    super.key,
    required this.evidence,
    this.visualResult,
  });
  final CleanupEvidence evidence;
  final CleanupVerificationResult? visualResult;
  @override
  Widget build(BuildContext context) {
    final distance = evidence.distanceMeters
        ?.toStringAsFixed(1)
        .replaceAll('.', ',');
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const SectionHeader('Bukti verifikasi'),
          _CheckLine(
            evidence.gpsMatches,
            distance == null
                ? 'GPS belum tersedia untuk diperiksa'
                : evidence.gpsMatches
                ? 'Lokasi GPS cocok ($distance m)'
                : 'GPS perlu diperiksa • $distance m atau akurasi tidak memadai',
          ),
          _CheckLine(
            evidence.timeOrdered,
            evidence.timeOrdered
                ? 'Urutan waktu valid'
                : 'Urutan waktu tidak valid',
          ),
          _CheckLine(
            visualResult?.isVerified == true,
            'Verifikasi visual AI: ${visualResult?.cleanupScore ?? 0}/100',
          ),
          if (!evidence.cameraOnly)
            const _CheckLine(
              false,
              'Foto harus diambil langsung melalui kamera',
            ),
          Text(
            'Pengelola memeriksa metadata perangkat dan hasil AI sebelum memvalidasi laporan.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine(this.passed, this.text);
  final bool passed;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Icon(
        passed ? Icons.check_circle_outline : Icons.warning_amber_rounded,
        color: passed
            ? context.semanticColors.success
            : context.semanticColors.warning,
      ),
      Expanded(child: Text(text)),
    ],
  );
}

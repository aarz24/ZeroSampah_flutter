import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import '../../core/theme/app_theme.dart';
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
  XFile? _beforeImage;
  XFile? _afterImage;
  WasteDetectionResult? _detectionResult;
  CleanupVerificationResult? _verificationResult;
  bool _isAnalyzing = false;
  bool _isSubmitting = false;
  String _location = '';

  // ── Image capture ──────────────────────────────────────────────

  Future<void> _takeBeforePhoto() async {
    final picker = ImagePicker();
    final image =
        await picker.pickImage(source: ImageSource.camera, imageQuality: 40);
    if (image == null) return;

    setState(() {
      _beforeImage = image;
      _detectionResult = null;
      _isAnalyzing = true;
    });

    // Capture location in parallel with AI analysis
    _captureLocation();

    final gemini = ref.read(geminiServiceProvider);
    final result = await gemini.detectWaste(image);

    if (mounted) {
      setState(() {
        _detectionResult = result;
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _takeAfterPhoto() async {
    final picker = ImagePicker();
    final image =
        await picker.pickImage(source: ImageSource.camera, imageQuality: 40);
    if (image == null) return;

    setState(() {
      _afterImage = image;
      _verificationResult = null;
      _isAnalyzing = true;
    });

    final gemini = ref.read(geminiServiceProvider);
    final result = await gemini.verifyCleanup(
      beforeImage: _beforeImage!,
      afterImage: image,
    );

    if (mounted) {
      setState(() {
        _verificationResult = result;
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _captureLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _location = '${position.latitude}, ${position.longitude}';
        });
      }
    } catch (_) {}
  }

  // ── Report submission ──────────────────────────────────────────

  Future<void> _submitReport() async {
    final userId = ClerkAuth.of(context).user?.id;
    if (userId == null) return;

    setState(() => _isSubmitting = true);

    try {
      final beforeBytes = await _beforeImage!.readAsBytes();
      final beforeBase64 = 'data:image/jpeg;base64,${base64Encode(beforeBytes)}';

      String? afterBase64;
      if (_afterImage != null) {
        final afterBytes = await _afterImage!.readAsBytes();
        afterBase64 = 'data:image/jpeg;base64,${base64Encode(afterBytes)}';
      }

      final wasteType = _detectionResult?.wasteTypes.isNotEmpty == true
          ? _detectionResult!.wasteTypes.first
          : 'Lainnya';

      await ref.read(reportServiceProvider).submitReport(
            userId: userId,
            location: _location.isNotEmpty
                ? _location
                : 'Lokasi tidak tersedia',
            wasteType: wasteType,
            amount: _detectionResult?.estimatedAmount ?? '-',
            imageUrl: beforeBase64,
            afterImageUrl: afterBase64,
            verificationResult: _verificationResult?.toJson(),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan pembersihan terverifikasi berhasil dikirim!'),
            backgroundColor: AppColors.green600,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ── Navigation ─────────────────────────────────────────────────

  void _nextStep() {
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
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
      _afterImage != null &&
      _verificationResult != null &&
      !_isAnalyzing;

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Pembersihan AI'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.pageGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildStepIndicator(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildStepContent(),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step Indicator ─────────────────────────────────────────────

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(4, (index) {
          final isActive = index == _currentStep;
          final isDone = index < _currentStep;
          return Expanded(
            child: Row(
              children: [
                if (index > 0)
                  Expanded(
                    child: Container(
                      height: 3,
                      color: isDone ? AppColors.green500 : Colors.grey.shade300,
                    ),
                  ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? AppColors.green600
                        : isActive
                            ? AppColors.green100
                            : Colors.grey.shade200,
                    border: isActive
                        ? Border.all(color: AppColors.green600, width: 2)
                        : null,
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isActive
                                  ? AppColors.green700
                                  : Colors.grey.shade500,
                            ),
                          ),
                  ),
                ),
                if (index < 3)
                  Expanded(
                    child: Container(
                      height: 3,
                      color:
                          isDone ? AppColors.green500 : Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ── Step Content ───────────────────────────────────────────────

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildBeforeStep();
      case 1:
        return _buildCleaningStep();
      case 2:
        return _buildAfterStep();
      case 3:
        return _buildResultsStep();
      default:
        return const SizedBox();
    }
  }

  // Step 0: Before Photo
  Widget _buildBeforeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          icon: Icons.camera_alt,
          title: 'Foto Sebelum Dibersihkan',
          subtitle: 'Ambil foto area yang kotor untuk dianalisis AI',
        ),
        const SizedBox(height: 16),
        _imageCaptureCard(
          image: _beforeImage,
          onTap: _isAnalyzing ? null : _takeBeforePhoto,
          placeholderText: 'Ketuk untuk ambil foto',
        ),
        if (_isAnalyzing) ...[
          const SizedBox(height: 16),
          _analyzingCard('AI menganalisis sampah...'),
        ],
        if (_detectionResult != null && !_isAnalyzing) ...[
          const SizedBox(height: 16),
          _detectionResultCard(_detectionResult!),
        ],
      ],
    );
  }

  // Step 1: Cleaning
  Widget _buildCleaningStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          icon: Icons.cleaning_services,
          title: 'Bersihkan Area',
          subtitle: 'Sekarang bersihkan sampah di area tersebut',
        ),
        const SizedBox(height: 20),
        if (_beforeImage != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(_beforeImage!.path),
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.green100),
          ),
          child: Column(
            children: [
              const Icon(Icons.eco, size: 48, color: AppColors.green600),
              const SizedBox(height: 12),
              Text(
                'Waktunya Membersihkan!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.green900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bersihkan sampah yang terdeteksi di area foto. '
                'Pastikan area benar-benar bersih sebelum mengambil foto "sesudah".',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              if (_detectionResult?.wasteTypes.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: _detectionResult!.wasteTypes.map((type) {
                    return Chip(
                      label: Text(type),
                      avatar: const Icon(Icons.delete_outline, size: 18),
                      backgroundColor: AppColors.green50,
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Step 2: After Photo
  Widget _buildAfterStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          icon: Icons.camera_alt,
          title: 'Foto Setelah Dibersihkan',
          subtitle: 'Ambil foto area yang sudah dibersihkan dari posisi yang sama',
        ),
        const SizedBox(height: 16),
        _imageCaptureCard(
          image: _afterImage,
          onTap: _isAnalyzing ? null : _takeAfterPhoto,
          placeholderText: 'Ketuk untuk ambil foto',
        ),
        if (_isAnalyzing) ...[
          const SizedBox(height: 16),
          _analyzingCard('AI membandingkan foto sebelum & sesudah...'),
        ],
        if (_verificationResult != null && !_isAnalyzing) ...[
          const SizedBox(height: 16),
          _verificationResultCard(_verificationResult!),
        ],
      ],
    );
  }

  // Step 3: Results
  Widget _buildResultsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          icon: Icons.verified,
          title: 'Hasil Verifikasi AI',
          subtitle: 'Verifikasi pembersihan selesai',
        ),
        const SizedBox(height: 16),
        // Before/After comparison
        Row(
          children: [
            Expanded(
              child: _comparisonImage('Sebelum', _beforeImage),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _comparisonImage('Sesudah', _afterImage),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Verification badge
        if (_verificationResult != null)
          _verificationBadge(_verificationResult!),
        const SizedBox(height: 16),
        // Details
        if (_verificationResult != null)
          _detailsCard(_verificationResult!),
        if (_detectionResult != null) ...[
          const SizedBox(height: 16),
          _detectionSummaryCard(_detectionResult!),
        ],
        const SizedBox(height: 16),
        // Location
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.green100),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.green600),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      _location.isNotEmpty
                          ? _location
                          : 'Lokasi tidak tersedia',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── UI Components ──────────────────────────────────────────────

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: AppColors.logoGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.green900,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imageCaptureCard({
    XFile? image,
    VoidCallback? onTap,
    required String placeholderText,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.green100,
            width: 2,
          ),
        ),
        child: image != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(image.path),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (onTap != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo,
                    size: 48,
                    color: AppColors.green400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    placeholderText,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _analyzingCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.green600,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.green900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detectionResultCard(WasteDetectionResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_toy, color: AppColors.green600, size: 22),
              const SizedBox(width: 8),
              Text(
                'Hasil Deteksi AI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.green900,
                ),
              ),
              const Spacer(),
              _confidenceChip(result.confidence),
            ],
          ),
          const Divider(height: 20),
          if (result.wasteDetected) ...[
            _infoRow('Sampah Terdeteksi', result.wasteTypes.join(', ')),
            const SizedBox(height: 10),
            _infoRow('Kategori', result.category),
            const SizedBox(height: 10),
            _infoRow('Estimasi Jumlah', result.estimatedAmount),
            if (result.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              _infoRow('Deskripsi', result.description),
            ],
            if (result.suggestedAction.isNotEmpty) ...[
              const SizedBox(height: 10),
              _infoRow('Saran', result.suggestedAction),
            ],
          ] else
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Tidak ada sampah terdeteksi dalam foto ini.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _verificationResultCard(CleanupVerificationResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check, color: AppColors.green600, size: 22),
              const SizedBox(width: 8),
              Text(
                'Hasil Verifikasi AI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.green900,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _verificationRow(
            'Lokasi Sama',
            result.sameLocation,
            '${result.locationConfidence}%',
          ),
          const SizedBox(height: 10),
          _verificationRow(
            'Sampah Dibersihkan',
            result.wasteRemoved,
            result.wasteRemoved ? 'Berhasil' : 'Belum',
          ),
          const SizedBox(height: 16),
          Text(
            'Skor Pembersihan',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          _scoreBar(result.cleanupScore),
          if (result.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.green50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                result.summary,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.green900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _verificationBadge(CleanupVerificationResult result) {
    final verified = result.isVerified;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: verified ? AppColors.green50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: verified ? AppColors.green400 : Colors.orange.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(
            verified ? Icons.verified : Icons.warning,
            size: 48,
            color: verified ? AppColors.green600 : Colors.orange.shade600,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  verified ? 'Terverifikasi!' : 'Perlu Perhatian',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: verified
                        ? AppColors.green700
                        : Colors.orange.shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  verified
                      ? 'Pembersihan terverifikasi oleh AI. Lokasi sama dan sampah berhasil dibersihkan.'
                      : 'Verifikasi AI menunjukkan area mungkin belum sepenuhnya bersih atau foto bukan di lokasi yang sama.',
                  style: TextStyle(
                    fontSize: 13,
                    color: verified
                        ? AppColors.green800
                        : Colors.orange.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(CleanupVerificationResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail Verifikasi',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.green900,
            ),
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.place,
            'Lokasi sama',
            result.sameLocation
                ? 'Ya (${result.locationConfidence}%)'
                : 'Tidak (${result.locationConfidence}%)',
          ),
          const SizedBox(height: 8),
          _detailRow(
            Icons.delete_sweep,
            'Sampah dibersihkan',
            result.wasteRemoved ? 'Ya' : 'Tidak',
          ),
          const SizedBox(height: 8),
          _detailRow(
            Icons.grade,
            'Skor pembersihan',
            '${result.cleanupScore}/100',
          ),
          if (result.removedWasteTypes.isNotEmpty) ...[
            const SizedBox(height: 8),
            _detailRow(
              Icons.recycling,
              'Sampah yang dibersihkan',
              result.removedWasteTypes.join(', '),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detectionSummaryCard(WasteDetectionResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deteksi Sampah (Foto Sebelum)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.green900,
            ),
          ),
          const SizedBox(height: 12),
          _detailRow(
            Icons.category,
            'Jenis',
            result.wasteTypes.isNotEmpty
                ? result.wasteTypes.join(', ')
                : '-',
          ),
          const SizedBox(height: 8),
          _detailRow(
            Icons.label,
            'Kategori',
            result.category,
          ),
          const SizedBox(height: 8),
          _detailRow(
            Icons.scale,
            'Estimasi Jumlah',
            result.estimatedAmount,
          ),
        ],
      ),
    );
  }

  Widget _comparisonImage(String label, XFile? image) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.green900,
          ),
        ),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.green100),
            ),
            child: image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.file(
                      File(image.path),
                      fit: BoxFit.cover,
                    ),
                  )
                : Container(
                    color: Colors.grey.shade100,
                    child: const Icon(Icons.image, color: Colors.grey),
                  ),
          ),
        ),
      ],
    );
  }

  // ── Helpers ────────────────────────────────────────────────────

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.green600),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _confidenceChip(int confidence) {
    Color color;
    if (confidence >= 70) {
      color = AppColors.green600;
    } else if (confidence >= 40) {
      color = Colors.orange;
    } else {
      color = Colors.red;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Keyakinan $confidence%',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _verificationRow(String label, bool passed, String detail) {
    return Row(
      children: [
        Icon(
          passed ? Icons.check_circle : Icons.cancel,
          color: passed ? AppColors.green600 : Colors.red.shade400,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Text(
          detail,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: passed ? AppColors.green700 : Colors.red.shade600,
          ),
        ),
      ],
    );
  }

  Widget _scoreBar(int score) {
    final color = score >= 70
        ? AppColors.green600
        : score >= 40
            ? Colors.orange
            : Colors.red;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: score / 100,
            minHeight: 12,
            backgroundColor: Colors.grey.shade200,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$score/100',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // ── Bottom Bar ─────────────────────────────────────────────────

  Widget _buildBottomBar() {
    if (_currentStep == 3) {
      return Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: 12 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            if (_currentStep > 0)
              TextButton(
                onPressed: _isSubmitting ? null : _prevStep,
                child: const Text('Kembali'),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: GradientButton(
                onPressed: _isSubmitting ? null : _submitReport,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Kirim Laporan'),
              ),
            ),
          ],
        ),
      );
    }

    final canProceed = _currentStep == 0
        ? _canProceedFromStep0
        : _currentStep == 1
            ? true
            : _currentStep == 2
                ? _canProceedFromStep2
                : true;

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            TextButton(
              onPressed: _prevStep,
              child: const Text('Kembali'),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: GradientButton(
              onPressed: canProceed ? _nextStep : null,
              child: Text(
                _currentStep == 0
                    ? 'Lanjut ke Pembersihan'
                    : _currentStep == 1
                        ? 'Saya Sudah Membersihkan'
                        : 'Lihat Hasil',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

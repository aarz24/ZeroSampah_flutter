import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/theme/app_theme.dart';
import '../cleanup_verification/cleanup_verification_screen.dart';
import 'report_service.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _formKey = GlobalKey<FormState>();

  String _wasteType = 'Plastik';
  final _amountController = TextEditingController();
  final _locationController = TextEditingController();
  CapturedPhotoMeta? _selectedImage;
  bool _isSubmitting = false;
  String _requestId = const Uuid().v4();

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_markChanged);
    _locationController.addListener(_markChanged);
  }

  void _markChanged() {
    _requestId = const Uuid().v4();
  }

  final List<String> _wasteCategories = [
    'Plastik',
    'Kertas',
    'Kaca',
    'Logam',
    'Organik',
    'Lainnya',
  ];

  Future<void> _pickImage() async {
    if (_isSubmitting) return;
    try {
      final photo = await ImageOptimizer.pickAndOptimizeImage(
        source: ImageSource.camera,
      );
      if (photo != null && mounted) {
        _markChanged();
        setState(() => _selectedImage = photo);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto belum dapat dibuka. Coba ambil ulang.'),
          ),
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    if (_isSubmitting) return;
    try {
      await _resolveLocation().timeout(const Duration(seconds: 20));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Lokasi belum tersedia. Isi alamat secara manual atau coba lagi.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _resolveLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Layanan lokasi belum aktif.')),
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Izin lokasi belum diberikan.')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aktifkan izin lokasi melalui pengaturan perangkat.'),
          ),
        );
      }
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _locationController.text = "${position.latitude}, ${position.longitude}";
    });
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate() || _selectedImage == null) {
      if (_selectedImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ambil foto terlebih dahulu.')),
        );
      }
      return;
    }

    final userId = ref.read(userProfileProvider).id;
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk sebelum mengirim laporan.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final imageUrl =
          'data:image/jpeg;base64,${base64Encode(_selectedImage!.bytes)}';

      await ref
          .read(reportServiceProvider)
          .submitReport(
            userId: userId,
            location: _locationController.text,
            wasteType: _wasteType,
            amount: _amountController.text,
            imageUrl: imageUrl,
            clientRequestId: _requestId,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan terkirim. Poin diberikan setelah validasi.'),
          ),
        );
        // The report screen is a bottom-nav tab, not a pushed route, so we must
        // NOT call Navigator.pop() here (that removed the /home route and left a
        // black screen). Instead, clear the form for the next report.
        setState(() {
          _selectedImage = null;
          _amountController.clear();
          _locationController.clear();
          _wasteType = 'Plastik';
          _requestId = const Uuid().v4();
        });
      }
    } on OfflineQueuedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan tersimpan di perangkat. Menunggu sinkronisasi; poin belum diberikan.',
            ),
          ),
        );
        setState(() {
          _selectedImage = null;
          _amountController.clear();
          _locationController.clear();
          _wasteType = 'Plastik';
          _requestId = const Uuid().v4();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Laporan belum terkirim. Periksa koneksi lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lapor sampah')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AI Cleanup Verification button
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                child: GradientButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CleanupVerificationScreen(),
                      ),
                    );
                  },
                  child: const Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Icon(Icons.smart_toy, size: 20),
                      SizedBox(width: 8),
                      Text('Verifikasi Pembersihan dengan AI'),
                    ],
                  ),
                ),
              ),
              const Text('Atau laporkan manual', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              // Image Picker
              InkWell(
                onTap: _pickImage,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 200),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _selectedImage!.bytes,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt,
                              size: 48,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Ketuk untuk mengambil foto sampah',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Jenis sampah Dropdown
              DropdownButtonFormField<String>(
                initialValue: _wasteType,
                decoration: const InputDecoration(
                  labelText: 'Jenis sampah',
                  border: OutlineInputBorder(),
                ),
                items: _wasteCategories.map((type) {
                  return DropdownMenuItem(value: type, child: Text(type));
                }).toList(),
                onChanged: (value) {
                  if (value != null && !_isSubmitting) {
                    _markChanged();
                    setState(() => _wasteType = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Perkiraan jumlah
              TextFormField(
                controller: _amountController,
                readOnly: _isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Perkiraan jumlah',
                  hintText: 'Contoh: 2 kantong sampah',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Isi perkiraan jumlah.'
                    : null,
              ),
              const SizedBox(height: 16),

              // Lokasi
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _locationController,
                      readOnly: _isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Isi alamat atau gunakan lokasi saat ini.'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _getCurrentLocation,
                    icon: const Icon(Icons.my_location),
                    tooltip: 'Gunakan lokasi saat ini',
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Submit Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.green700,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isSubmitting ? null : _submitReport,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Kirim laporan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _locationController.dispose();
    super.dispose();
  }
}

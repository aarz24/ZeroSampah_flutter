import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/widgets/ui_kit.dart';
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
  Position? _gps;
  bool _missingPhoto = false;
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
        setState(() {
          _selectedImage = photo;
          _missingPhoto = false;
        });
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
      _gps = position;
      _locationController.text = formatCoordinatesFriendly(
        position.latitude,
        position.longitude,
      );
    });
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate() || _selectedImage == null) {
      if (_selectedImage == null) {
        setState(() => _missingPhoto = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ambil foto lokasi sebelum mengirim laporan.'),
          ),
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
            location:
                _gps != null &&
                    _locationController.text ==
                        formatCoordinatesFriendly(
                          _gps!.latitude,
                          _gps!.longitude,
                        )
                ? '${_gps!.latitude}, ${_gps!.longitude}'
                : _locationController.text,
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
          _gps = null;
          _wasteType = 'Plastik';
          _requestId = const Uuid().v4();
        });
      }
    } on OfflineQueuedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan tersimpan di perangkat. Poin menunggu sinkronisasi dan validasi.',
            ),
          ),
        );
        setState(() {
          _selectedImage = null;
          _amountController.clear();
          _locationController.clear();
          _gps = null;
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
      body: Form(
        key: _formKey,
        child: PageLayout(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                AppSurfaceCard(
                  backgroundColor: context.semanticColors.surfaceTinted,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      const SectionHeader(
                        'Membersihkan lokasi ini?',
                        subtitle:
                            'Dokumentasikan kondisi sebelum dan sesudah untuk verifikasi.',
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CleanupVerificationScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.cleaning_services_outlined),
                        label: const Text('Buka verifikasi pembersihan'),
                      ),
                    ],
                  ),
                ),
                PhotoCaptureCard(
                  title: 'Foto lokasi sampah',
                  hint: 'Sertakan kondisi sekitar agar lokasi mudah dikenali.',
                  photo: _selectedImage?.bytes,
                  onCamera: _isSubmitting ? null : _pickImage,
                  onRemove: _isSubmitting
                      ? null
                      : () {
                          _markChanged();
                          setState(() => _selectedImage = null);
                        },
                ),
                if (_missingPhoto)
                  const InfoBanner(
                    'Foto lokasi diperlukan.',
                    tone: StatusTone.danger,
                    icon: Icons.photo_camera_outlined,
                  ),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      const SectionHeader('Jenis sampah dominan'),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final w in _wasteCategories)
                            ChoiceChip(
                              label: Text(w),
                              selected: _wasteType == w,
                              onSelected: _isSubmitting
                                  ? null
                                  : (_) {
                                      _markChanged();
                                      setState(() => _wasteType = w);
                                    },
                            ),
                        ],
                      ),
                      TextFormField(
                        controller: _amountController,
                        readOnly: _isSubmitting,
                        decoration: const InputDecoration(
                          labelText: 'Perkiraan jumlah',
                          hintText: 'Misalnya 2 kantong',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Isi perkiraan jumlah.'
                            : null,
                      ),
                      TextFormField(
                        controller: _locationController,
                        readOnly: _isSubmitting,
                        decoration: InputDecoration(
                          labelText: 'Lokasi',
                          suffixIcon: IconButton(
                            tooltip: 'Gunakan lokasi saat ini',
                            onPressed: _isSubmitting
                                ? null
                                : _getCurrentLocation,
                            icon: const Icon(Icons.my_location),
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Isi alamat atau gunakan lokasi saat ini.'
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: StickyBottomActionBar(
        child: BusyFilledButton(
          'Kirim laporan',
          busy: _isSubmitting,
          icon: Icons.send_outlined,
          onPressed: _submitReport,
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

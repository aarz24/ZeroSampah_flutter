import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/data/demo_scenario_controller.dart';

enum TourMode { warga, operator }

@immutable
class AppTourStep {
  const AppTourStep({
    required this.tabIndex,
    required this.tabLabel,
    required this.title,
    required this.summary,
    required this.actionTip,
    required this.icon,
  });

  final int tabIndex;
  final String tabLabel;
  final String title;
  final String summary;
  final String actionTip;
  final IconData icon;
}

const List<AppTourStep> kWargaTourSteps = [
  AppTourStep(
    tabIndex: 0,
    tabLabel: 'Beranda',
    title: 'Pantau dampak dan tiket aktif',
    summary:
        'Lihat total sampah yang sudah ditimbang, tabungan, saldo poin, tren tujuh minggu, serta tantangan mingguanmu di satu layar.',
    actionTip:
        'Ketuk Buka tiket untuk menampilkan QR aktif, atau pakai pintasan Pilah dengan AI.',
    icon: Icons.home_rounded,
  ),
  AppTourStep(
    tabIndex: 1,
    tabLabel: 'Pilah AI',
    title: 'Kenali jenis sampah sebelum disetor',
    summary:
        'Foto sampah rumah tangga atau pilih kategori manual untuk panduan pemilahan, estimasi nilai rupiah, dan perkiraan poin.',
    actionTip:
        'Coba ketuk Coba contoh demo atau Pilih manual, koreksi berat bila perlu, lalu lanjut buat tiket.',
    icon: Icons.center_focus_strong,
  ),
  AppTourStep(
    tabIndex: 2,
    tabLabel: 'Setor QR',
    title: 'Terbitkan tiket QR berlaku 24 jam',
    summary:
        'Pilih bank sampah atau TPST yang menerima jenis sampahmu, isi perkiraan berat, lalu simpan tiket QR sekali pakai.',
    actionTip:
        'Tunjukkan QR ini ke petugas saat menimbang. Berat dan poin akhir ditentukan dari timbangan petugas.',
    icon: Icons.qr_code_2,
  ),
  AppTourStep(
    tabIndex: 3,
    tabLabel: 'Peta',
    title: 'Cari drop-point dan cek tarif beli',
    summary:
        'Saring lokasi menurut Bank Sampah, TPST/KSM, atau bahan tertentu seperti Botol PET dan Organik untuk melihat harga per kilogram.',
    actionTip:
        'Ketuk penanda peta atau daftar tujuan terdekat, lalu pilih Setor ke sini.',
    icon: Icons.map_rounded,
  ),
  AppTourStep(
    tabIndex: 4,
    tabLabel: 'Komunitas',
    title: 'Peringkat, hadiah poin, dan agenda warga',
    summary:
        'Bandingkan capaian antarwilayah Banyumas, tukar poin dengan hadiah, ikuti kegiatan bersih warga, atau laporkan titik sampah liar.',
    actionTip:
        'Gunakan tab Peringkat, Hadiah, Kegiatan di atas, atau tombol Lapor untuk laporan dan verifikasi bersih.',
    icon: Icons.groups_rounded,
  ),
];

const List<AppTourStep> kOperatorTourSteps = [
  AppTourStep(
    tabIndex: 0,
    tabLabel: 'Scan Setoran',
    title: 'Pindai QR atau buka tiket menunggu',
    summary:
        'Arahkan kamera ke QR tiket warga, masukkan kode manual, atau pilih langsung tiket dari daftar menunggu penimbangan.',
    actionTip:
        'Masukkan berat aktual dari timbangan lalu konfirmasi sekali agar saldo dan poin warga langsung bertambah.',
    icon: Icons.qr_code_scanner,
  ),
  AppTourStep(
    tabIndex: 1,
    tabLabel: 'Rekap & Harga',
    title: 'Pantau rekap harian dan perbarui tarif',
    summary:
        'Cek jumlah setoran hari ini, komposisi bahan terkumpul, dan ubah daftar harga beli per kilogram untuk drop-point yang kamu kelola.',
    actionTip:
        'Ketuk ikon ubah pada kategori sampah mana saja untuk memperbarui tarif beli.',
    icon: Icons.receipt_long,
  ),
  AppTourStep(
    tabIndex: 2,
    tabLabel: 'Beranda Warga',
    title: 'Tinjau tampilan warga dan ganti peran',
    summary:
        'Buka kembali ringkasan dampak warga, pengaturan aksesibilitas, atau menu profil di kanan atas untuk berganti peran.',
    actionTip:
        'Ketuk avatar profil di pojok kanan atas untuk kembali ke Mode Warga atau mereset skenario demo.',
    icon: Icons.home_rounded,
  ),
];

@immutable
class AppTourState {
  const AppTourState({
    this.active = false,
    this.mode = TourMode.warga,
    this.stepIndex = 0,
  });

  final bool active;
  final TourMode mode;
  final int stepIndex;

  List<AppTourStep> get steps =>
      mode == TourMode.operator ? kOperatorTourSteps : kWargaTourSteps;

  AppTourStep get currentStep => steps[stepIndex.clamp(0, steps.length - 1)];

  bool get isFirst => stepIndex <= 0;
  bool get isLast => stepIndex >= steps.length - 1;

  AppTourState copyWith({bool? active, TourMode? mode, int? stepIndex}) =>
      AppTourState(
        active: active ?? this.active,
        mode: mode ?? this.mode,
        stepIndex: stepIndex ?? this.stepIndex,
      );
}

final appTourProvider = NotifierProvider<AppTourNotifier, AppTourState>(
  AppTourNotifier.new,
);

class AppTourNotifier extends Notifier<AppTourState> {
  bool _switchingRole = false;

  @override
  AppTourState build() {
    ref.listen<AppUserRole>(userRoleProvider, (_, role) {
      if (_switchingRole || !state.active) return;
      final expected = role == AppUserRole.operatorDropPoint
          ? TourMode.operator
          : TourMode.warga;
      if (state.mode != expected) {
        state = state.copyWith(active: false);
      }
    });
    ref.listen<int>(demoScenarioControllerProvider, (_, _) {
      if (state.active) {
        state = const AppTourState();
      }
    });
    final isOperator =
        ref.read(userRoleProvider) == AppUserRole.operatorDropPoint;
    return AppTourState(
      mode: isOperator ? TourMode.operator : TourMode.warga,
    );
  }

  void start({TourMode? mode, int stepIndex = 0}) {
    final currentRole = ref.read(userRoleProvider);
    final resolvedMode =
        mode ??
        (currentRole == AppUserRole.operatorDropPoint
            ? TourMode.operator
            : TourMode.warga);
    final steps = resolvedMode == TourMode.operator
        ? kOperatorTourSteps
        : kWargaTourSteps;
    final clamped = stepIndex.clamp(0, steps.length - 1);

    final needsRoleSwitch =
        EnvConfig.isDemoMode &&
        ((resolvedMode == TourMode.operator &&
                currentRole != AppUserRole.operatorDropPoint) ||
            (resolvedMode == TourMode.warga &&
                currentRole != AppUserRole.warga));

    if (needsRoleSwitch) {
      _switchingRole = true;
      try {
        ref.read(userRoleProvider.notifier).toggleDemoOperatorMode();
      } finally {
        _switchingRole = false;
      }
    }
    state = AppTourState(
      active: true,
      mode: resolvedMode,
      stepIndex: clamped,
    );
  }

  void goToStep(int index) {
    if (!state.active) return;
    final clamped = index.clamp(0, state.steps.length - 1);
    if (clamped == state.stepIndex) return;
    state = state.copyWith(stepIndex: clamped);
  }

  void next() {
    if (!state.active) return;
    if (state.isLast) {
      close();
    } else {
      state = state.copyWith(stepIndex: state.stepIndex + 1);
    }
  }

  void previous() {
    if (!state.active || state.isFirst) return;
    state = state.copyWith(stepIndex: state.stepIndex - 1);
  }

  /// Keeps the open tour aligned when the user taps a bottom navigation tab directly.
  void syncWithTab(int tabIndex) {
    if (!state.active) return;
    final match = state.steps.indexWhere((s) => s.tabIndex == tabIndex);
    if (match != -1 && match != state.stepIndex) {
      state = state.copyWith(stepIndex: match);
    }
  }

  void close() {
    if (!state.active) return;
    state = state.copyWith(active: false);
  }
}

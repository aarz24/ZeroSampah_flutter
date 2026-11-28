import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/user_role_provider.dart';
import '../../../core/config/env_config.dart';
import '../../../core/widgets/ui_kit.dart';
import '../app_tour_provider.dart';

Future<void> showAppHelpSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => const AppHelpSheet(),
    );

class AppHelpSheet extends ConsumerWidget {
  const AppHelpSheet({super.key});

  static const _flowStages = [
    (
      '1',
      'Pilah dari rumah',
      'Foto sampah di Pilah AI atau pilih manual untuk panduan pilah dan perkiraan nilai.',
    ),
    (
      '2',
      'Buat tiket QR 24 jam',
      'Pilih drop-point yang menerima jenis sampahmu lalu simpan tiket QR sekali pakai.',
    ),
    (
      '3',
      'Timbang bersama petugas',
      'Petugas memindai QR, menimbang berat aktual, dan memverifikasi setoran satu kali.',
    ),
    (
      '4',
      'Poin dan dampak tercatat',
      'Tabungan, saldo poin, peringkat komunitas, dan estimasi CO2e diperbarui otomatis.',
    ),
  ];

  static const _faqs = [
    (
      'Mengapa saldo poin baru masuk setelah ditimbang petugas?',
      'Estimasi di Pilah AI bersifat panduan awal. Nilai rupiah, poin, dan CO2e akhir dihitung di server dari berat aktual timbangan petugas agar tercatat akurat.',
    ),
    (
      'Bagaimana jika sinyal internet hilang saat membuat tiket atau laporan?',
      'Draf setoran dan laporan disimpan di antrean lokal perangkat (hingga 20 aksi) dan dikirim ulang otomatis saat koneksi kembali, atau melalui tombol Sinkronkan.',
    ),
    (
      'Apa fungsi Mode Simulasi di aplikasi ini?',
      'Mode Simulasi memakai profil Rina (185 poin dan 1 tiket PET 2,4 kg) agar kamu bisa mencoba alur Warga dan Operator tanpa koneksi internet maupun akun.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final isOperator =
        ref.watch(userRoleProvider) == AppUserRole.operatorDropPoint;
    final tour = ref.watch(appTourProvider);
    final demo = EnvConfig.isDemoMode;
    final currentMode = isOperator ? TourMode.operator : TourMode.warga;
    final currentSteps = isOperator ? kOperatorTourSteps : kWargaTourSteps;
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    final forest = colors.isHighContrast ? Colors.black : const Color(0xFF163D32);
    final onForest = colors.isHighContrast ? Colors.white : paper;
    final accentOnForest = colors.isHighContrast ? Colors.white : gold;

    void launchTour({TourMode? mode, int stepIndex = 0}) {
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      Navigator.of(context).pop();
      ref.read(appTourProvider.notifier).start(
        mode: mode ?? currentMode,
        stepIndex: stepIndex,
      );
    }

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  // Top bar row inside sheet
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Bantuan & panduan',
                            style: text.titleLarge!.copyWith(
                              fontFamily: 'DM Serif Text',
                              fontSize: 24,
                              fontWeight: FontWeight.w400,
                              color: colors.onSuccessContainer,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup bantuan',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  // Editorial Passbook Tour Launch Card
                  Material(
                    color: forest,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.circular(AppRadius.md),
                      side: colors.isHighContrast
                          ? BorderSide(color: colors.textPrimary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.sm,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: AppSpacing.xxs,
                            children: [
                              Icon(
                                Icons.explore_outlined,
                                size: 16,
                                color: accentOnForest,
                              ),
                              Flexible(
                                child: Text(
                                  isOperator
                                      ? 'TUR INTERAKTIF OPERATOR'
                                      : 'TUR INTERAKTIF WARGA',
                                  style: text.labelSmall!.copyWith(
                                    color: accentOnForest,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Kenali tiap fitur langsung di layarnya',
                            style: text.headlineSmall!.copyWith(
                              fontFamily: 'DM Serif Text',
                              fontSize: 24,
                              fontWeight: FontWeight.w400,
                              height: 1.15,
                              color: onForest,
                            ),
                          ),
                          Text(
                            isOperator
                                ? 'Ikuti 3 langkah singkat untuk memahami pemindaian QR warga, penimbangan, dan pembaruan tarif.'
                                : 'Ikuti 5 langkah singkat yang membuka tiap tab secara langsung, dari Pilah AI hingga Komunitas.',
                            style: text.bodyMedium!.copyWith(color: onForest),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              FilledButton.icon(
                                onPressed: () => launchTour(mode: currentMode),
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.isHighContrast
                                      ? Colors.white
                                      : colors.surfaceWarm,
                                  foregroundColor: colors.isHighContrast
                                      ? Colors.black
                                      : colors.onSuccessContainer,
                                ),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(
                                  tour.active
                                      ? 'Ulangi tur (${currentSteps.length} langkah)'
                                      : 'Mulai tur interaktif',
                                ),
                              ),
                              if (demo)
                                OutlinedButton.icon(
                                  onPressed: () => launchTour(
                                    mode: isOperator
                                        ? TourMode.warga
                                        : TourMode.operator,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: onForest,
                                    side: BorderSide(
                                      color: accentOnForest,
                                      width: colors.borderWidth,
                                    ),
                                  ),
                                  icon: Icon(
                                    isOperator
                                        ? Icons.person_outline
                                        : Icons.storefront_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    isOperator
                                        ? 'Coba tur Warga'
                                        : 'Coba tur Operator',
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4-stage circular flow overview
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Alur kerja ZeroSampah',
                          style: text.titleLarge!.copyWith(
                            fontFamily: 'DM Serif Text',
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                            color: colors.onSuccessContainer,
                          ),
                        ),
                      ),
                      Material(
                        color: colors.surfaceWarm,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular(AppRadius.md),
                          side: BorderSide(
                            color: colors.borderSubtle,
                            width: colors.borderWidth,
                          ),
                        ),
                        child: Column(
                          children: [
                            for (final (i, stage) in _flowStages.indexed) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: colors.borderSubtle,
                                ),
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: AppSpacing.sm,
                                  children: [
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: colors.onSuccessContainer,
                                        borderRadius: AppRadius.circular(
                                          AppRadius.xs,
                                        ),
                                      ),
                                      child: SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: Center(
                                          child: Text(
                                            stage.$1,
                                            style: tabularNumbers(
                                              text.labelLarge!,
                                            ).copyWith(color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: 2,
                                        children: [
                                          Text(
                                            stage.$2,
                                            style: text.titleSmall,
                                          ),
                                          Text(
                                            stage.$3,
                                            style: text.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Interactive feature shortcuts
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Lompat ke penjelasan fitur',
                          style: text.titleLarge!.copyWith(
                            fontFamily: 'DM Serif Text',
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                            color: colors.onSuccessContainer,
                          ),
                        ),
                      ),
                      Text(
                        'Ketuk salah satu menu untuk langsung membuka halamannya bersama panduan singkat.',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Material(
                        color: colors.surfaceCard,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular(AppRadius.md),
                          side: BorderSide(
                            color: colors.borderSubtle,
                            width: colors.borderWidth,
                          ),
                        ),
                        child: Column(
                          children: [
                            for (final (i, step) in currentSteps.indexed) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: colors.borderSubtle,
                                ),
                              InkWell(
                                onTap: () => launchTour(
                                  mode: currentMode,
                                  stepIndex: i,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  child: Row(
                                    spacing: AppSpacing.sm,
                                    children: [
                                      IconStamp(
                                        step.icon,
                                        size: 36,
                                        color: colors.onSuccessContainer,
                                        background: colors.surfaceTinted,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          spacing: 2,
                                          children: [
                                            Text(
                                              step.tabLabel,
                                              style: text.titleSmall,
                                            ),
                                            Text(
                                              step.title,
                                              style: text.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.arrow_forward,
                                        size: 18,
                                        color: colors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Product-specific real FAQs (R-28 compliant)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Pertanyaan umum',
                          style: text.titleLarge!.copyWith(
                            fontFamily: 'DM Serif Text',
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                            color: colors.onSuccessContainer,
                          ),
                        ),
                      ),
                      Material(
                        color: colors.surfaceCard,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular(AppRadius.md),
                          side: BorderSide(
                            color: colors.borderSubtle,
                            width: colors.borderWidth,
                          ),
                        ),
                        child: Column(
                          children: [
                            for (final (i, faq) in _faqs.indexed) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: colors.borderSubtle,
                                ),
                              ExpansionTile(
                                title: Text(faq.$1, style: text.titleSmall),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  0,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                ),
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      faq.$2,
                                      style: text.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

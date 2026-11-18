import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/accessibility/accessibility_settings_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_layout.dart';
import '../ai_scan/ai_scan_sort_screen.dart';
import '../cleanup_verification/cleanup_verification_screen.dart';
import '../deposit/deposit_hub_screen.dart';
import '../challenges/weekly_challenge_widget.dart';
import '../events/event_service.dart';
import '../events/events_screen.dart';
import '../maps/maps_screen.dart';
import '../reports/report_service.dart';
import '../reports/report_screen.dart';
import 'user_stats_service.dart';

class ImpactDashboard extends ConsumerWidget {
  const ImpactDashboard({
    super.key,
    this.profileMenu = const SizedBox.shrink(),
    this.onNavigate,
  });
  final Widget profileMenu;
  final ValueChanged<int>? onNavigate;
  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final stats = ref.watch(personalImpactProvider);
    final communities =
        ref.watch(communityImpactProvider).asData?.value ??
        const <CommunityImpactStats>[];
    final community = communities
        .where((c) => c.id == profile.communityId)
        .firstOrNull;
    final city = ref.watch(cityImpactProvider).asData?.value;
    final events = ref.watch(eventsProvider);
    final reports =
        ref.watch(reportsProvider).asData?.value ?? const <Report>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('ZeroSampah'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan aksesibilitas',
            onPressed: () =>
                _open(context, const AccessibilitySettingsScreen()),
            icon: const Icon(Icons.accessibility_new),
          ),
          profileMenu,
        ],
      ),
      body: PageLayout(
        maxWidth: 1000,
        children: [
          Text(
            'Halo, ${profile.name}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.green900,
            ),
          ),
          const Text(
            'Sampah terpilah, dampak terukur. Mulai dari kebiasaan sehari-hari.',
          ),
          if (EnvConfig.isDemoMode)
            const Chip(label: Text('Mode demo - data dan saldo simulasi')),
          const SizedBox(height: 16),
          stats.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const Text(
              'Dampak belum diperbarui. Data setoran tetap tersimpan.',
            ),
            data: (s) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (s.isFallback)
                  const Text(
                    'Menampilkan riwayat yang tersedia. Total live belum tersinkron.',
                  ),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final width = bounds.maxWidth >= 720
                        ? (bounds.maxWidth - 16) / 2
                        : bounds.maxWidth;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        _metric(
                          width,
                          'Sampah terkumpul',
                          '${s.totalDivertedKg.toStringAsFixed(2)} kg',
                          Icons.recycling,
                        ),
                        _metric(
                          width,
                          'Estimasi CO2e dihindari',
                          '${s.totalCo2eSavedKg.toStringAsFixed(2)} kg',
                          Icons.eco,
                        ),
                        _metric(
                          width,
                          'Tabungan sampah',
                          formatRupiah(s.rupiahBalance),
                          Icons.savings_outlined,
                        ),
                        _metric(
                          width,
                          'Poin aktif',
                          '${s.pointsBalance}',
                          Icons.stars_outlined,
                        ),
                      ],
                    );
                  },
                ),
                Text(
                  '${s.rankTitle} - ${s.weeklyStreak} minggu beruntun - ${s.depositsCount} setoran',
                ),
                TextButton.icon(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => const SafeArea(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Metodologi dampak',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(kEmissionMethodologyNote),
                            SizedBox(height: 12),
                            Text(
                              'SDG 12.3: kurangi sampah pangan dan kelola organik. SDG 12.5: kurangi, gunakan ulang, dan daur ulang. Sampah terkumpul dihitung dari penimbangan terverifikasi; hasil akhir pengolahan perlu audit lanjutan.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('Metodologi perhitungan'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => onNavigate != null
                          ? onNavigate!(1)
                          : _open(context, const AiScanSortScreen()),
                      icon: const Icon(Icons.document_scanner),
                      label: const Text('Foto & pilah AI'),
                    ),
                    FilledButton.icon(
                      onPressed: () => onNavigate != null
                          ? onNavigate!(2)
                          : _open(context, const DepositHubScreen()),
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Setor sampah QR'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => onNavigate != null
                          ? onNavigate!(3)
                          : _open(context, const MapsScreen()),
                      icon: const Icon(Icons.map),
                      label: const Text('Cari bank sampah'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _open(context, const CleanupVerificationScreen()),
                      icon: const Icon(Icons.cleaning_services),
                      label: const Text('Verifikasi bersih AI'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community?.communityName ?? 'Pilih komunitasmu',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (community != null) ...[
                        Text(
                          'Peringkat #${community.currentRank} - ${community.totalCommunityKg.toStringAsFixed(1)} kg terkumpul',
                        ),
                        Text(
                          '${community.kgPer100.toStringAsFixed(1)} kg per 100 penduduk - ${community.activeHouseholds} penyetor aktif',
                        ),
                        if (community.isDemo)
                          const Text('Statistik komunitas simulasi'),
                        _TrendChart(
                          organic: List.filled(7, 0),
                          recyclable: community.weeklyKgTrend,
                          label: 'Total komunitas, 7 minggu',
                        ),
                      ],
                    ],
                  ),
                ),
                if (city != null)
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Banyumas Zero Waste',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${city.totalKg.toStringAsFixed(1)} kg tercatat - ${city.co2eKg.toStringAsFixed(1)} kg CO2e (estimasi)',
                        ),
                        Text(
                          '${city.activeHouseholds} penyetor aktif dalam komunitas terdaftar',
                        ),
                        if (city.isDemo)
                          const Text(
                            'Agregat dataset simulasi; bukan statistik resmi kabupaten.',
                          ),
                      ],
                    ),
                  ),
                InfoCard(
                  child: _TrendChart(
                    organic: s.weeklyOrganicKg,
                    recyclable: s.weeklyRecyclableKg,
                    label: 'Setoranmu selama 7 minggu',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const WeeklyChallengeBanner(),
          const SizedBox(height: 16),
          const Text(
            'Panduan pemilahan cepat',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          for (final c in [
            WasteStreamCategory.organikSisaMakanan,
            WasteStreamCategory.plastikPet,
            WasteStreamCategory.b3Elektronik,
          ])
            ExpansionTile(
              leading: Icon(c.icon, color: c.color),
              title: Text(c.label),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(c.handlingInstruction),
                ),
              ],
            ),
          const SizedBox(height: 20),
          const Text(
            'Kegiatan mendatang',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          for (final event
              in events.where((e) => e.date.isAfter(DateTime.now())).take(3))
            ListTile(
              title: Text(event.title),
              subtitle: Text(event.location),
              onTap: () => _open(context, const EventsScreen()),
            ),
          OutlinedButton(
            onPressed: () => _open(context, const EventsScreen()),
            child: const Text('Lihat kegiatan komunitas'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Laporan terbaru',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          for (final report in reports.take(3))
            ListTile(
              title: Text('${report.wasteType} - ${report.amount}'),
              subtitle: Text(
                report.isDemo
                    ? 'Laporan simulasi'
                    : report.status == 'validated'
                    ? 'Sudah divalidasi'
                    : 'Menunggu validasi',
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _open(context, const ReportScreen()),
            icon: const Icon(Icons.add_location_alt),
            label: const Text('Laporkan sampah liar'),
          ),
        ],
      ),
    );
  }

  Widget _metric(double width, String label, String value, IconData icon) =>
      SizedBox(
        width: width,
        child: InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.green700),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.green900,
                ),
              ),
              Text(label),
            ],
          ),
        ),
      );
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({
    required this.organic,
    required this.recyclable,
    required this.label,
  });
  final List<double> organic, recyclable;
  final String label;
  @override
  Widget build(BuildContext context) {
    var maximum = 1.0;
    for (var i = 0; i < 7; i++) {
      final total = organic[i] + recyclable[i];
      if (total > maximum) maximum = total;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const Text('Hijau: organik - biru: daur ulang/total'),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Semantics(
                  label:
                      '${6 - i} minggu lalu: organik ${organic[i].toStringAsFixed(1)} kg, daur ulang atau total ${recyclable[i].toStringAsFixed(1)} kg',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      children: [
                        Container(
                          height: organic[i] / maximum * 100,
                          color: AppColors.green700,
                        ),
                        Container(
                          height: recyclable[i] / maximum * 100,
                          color: Colors.blue.shade700,
                        ),
                        Text(
                          i == 6 ? 'Kini' : '-${6 - i}',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

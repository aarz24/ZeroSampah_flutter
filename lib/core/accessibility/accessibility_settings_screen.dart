import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/ui_kit.dart';
import 'accessibility_settings_provider.dart';

class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilitySettingsProvider);
    final notifier = ref.read(accessibilitySettingsProvider.notifier);

    Future<void> reportSave(Future<bool> result) async {
      final saved = await result;
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pengaturan berlaku untuk sesi ini. Gagal menyimpan ke perangkat.',
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Aksesibilitas')),
      body: PageLayout(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: SwitchListTile(
                  title: const Text('Kontras tinggi'),
                  subtitle: const Text('Pertegas teks dan garis tepi.'),
                  value: settings.highContrast,
                  onChanged: (v) =>
                      reportSave(notifier.update(highContrast: v)),
                ),
              ),
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    const SectionHeader(
                      'Ukuran teks minimum',
                      subtitle:
                          'Ukuran teks sistem yang lebih besar tetap digunakan.',
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final scale in AccessibilitySettings.textScales)
                          ChoiceChip(
                            label: Text('${(scale * 100).round()}%'),
                            selected: settings.textScale == scale,
                            onSelected: (_) =>
                                reportSave(notifier.update(textScale: scale)),
                          ),
                      ],
                    ),
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: context.semanticColors.surfaceTinted,
                        borderRadius: AppRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            'Pratinjau teks',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const Text(
                            'Pisahkan botol plastik bersih dan kering sebelum disetor.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: SwitchListTile(
                  title: const Text('Bantuan suara otomatis'),
                  subtitle: const Text(
                    'Bacakan hasil pilah baru dalam bahasa Indonesia.',
                  ),
                  value: settings.autoSpeak,
                  onChanged: (v) => reportSave(notifier.update(autoSpeak: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/page_layout.dart';

class AccessibilitySettings {
  const AccessibilitySettings({
    this.highContrast = false,
    this.textScale = 1,
    this.autoSpeak = false,
  });
  final bool highContrast, autoSpeak;
  final double textScale;

  static const textScales = [1.0, 1.3, 1.6, 2.0];
}

final accessibilitySettingsProvider =
    NotifierProvider<AccessibilitySettingsNotifier, AccessibilitySettings>(
      AccessibilitySettingsNotifier.new,
    );

class AccessibilitySettingsNotifier extends Notifier<AccessibilitySettings> {
  AccessibilitySettingsNotifier([this._preferences]);

  static const _key = 'accessibility.settings.v1';
  final SharedPreferences? _preferences;
  Future<bool> _lastWrite = Future.value(true);

  @override
  AccessibilitySettings build() {
    final stored = _preferences?.get(_key);
    if (stored is String) {
      try {
        final data = jsonDecode(stored);
        if (data is Map<String, dynamic>) {
          final scale = data['textScale'];
          return AccessibilitySettings(
            highContrast: data['highContrast'] == true,
            textScale:
                scale is num && AccessibilitySettings.textScales.contains(scale)
                ? scale.toDouble()
                : 1.0,
            autoSpeak: data['autoSpeak'] == true,
          );
        }
      } on FormatException {
        // The settings screen stays usable if the local record is damaged.
      }
    }
    return const AccessibilitySettings();
  }

  Future<bool> update({
    bool? highContrast,
    double? textScale,
    bool? autoSpeak,
  }) {
    final next = AccessibilitySettings(
      highContrast: highContrast ?? state.highContrast,
      textScale: textScale ?? state.textScale,
      autoSpeak: autoSpeak ?? state.autoSpeak,
    );
    state = next;
    // Rapid changes must reach storage in the same order as the UI.
    return _lastWrite = _lastWrite.then((_) => _save(next));
  }

  Future<bool> _save(AccessibilitySettings settings) async {
    final preferences = _preferences;
    if (preferences == null) return false;
    try {
      return await preferences.setString(
        _key,
        jsonEncode({
          'highContrast': settings.highContrast,
          'textScale': settings.textScale,
          'autoSpeak': settings.autoSpeak,
        }),
      );
    } on Exception {
      return false;
    }
  }
}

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
          SwitchListTile(
            title: const Text('Kontras tinggi'),
            subtitle: const Text(
              'Teks dan tombol utama lebih mudah dibedakan.',
            ),
            value: settings.highContrast,
            onChanged: (v) => reportSave(notifier.update(highContrast: v)),
          ),
          const Text(
            'Ukuran teks minimum',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Text('Ukuran teks sistem yang lebih besar tetap dihormati.'),
          Wrap(
            spacing: 8,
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
          SwitchListTile(
            title: const Text('Bantuan suara otomatis'),
            subtitle: const Text(
              'Bacakan hasil scan baru dalam Bahasa Indonesia.',
            ),
            value: settings.autoSpeak,
            onChanged: (v) => reportSave(notifier.update(autoSpeak: v)),
          ),
          const SizedBox(height: 16),
          const Text(
            'Contoh: Pisahkan botol plastik bersih dan kering sebelum disetor.',
          ),
        ],
      ),
    );
  }
}

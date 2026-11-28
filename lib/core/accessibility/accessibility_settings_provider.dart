import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
export 'accessibility_settings_screen.dart';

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

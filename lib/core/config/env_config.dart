import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public client configuration from .env, falling back to --dart-define.
/// Neither source is secure storage: values can be extracted from the app.
abstract final class EnvConfig {
  static String get clerkPublishableKey => _read(
    'CLERK_PUBLISHABLE_KEY',
    const String.fromEnvironment('CLERK_PUBLISHABLE_KEY'),
  );

  static String get supabaseUrl =>
      _read('SUPABASE_URL', const String.fromEnvironment('SUPABASE_URL'));

  static String get supabaseAnonKey => _read(
    'SUPABASE_ANON_KEY',
    const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  static String get mapboxAccessToken => _read(
    'MAPBOX_ACCESS_TOKEN',
    const String.fromEnvironment('MAPBOX_ACCESS_TOKEN'),
  );

  /// Development only until the AI proxy is available. Clear before release,
  /// including in .env assets and --dart-define build arguments.
  static String get geminiApiKey =>
      _read('GEMINI_API_KEY', const String.fromEnvironment('GEMINI_API_KEY'));

  static String get _demoSetting => _read(
    'DEMO_MODE',
    const String.fromEnvironment('DEMO_MODE'),
  ).toLowerCase();

  static bool get explicitlyDemo => _demoSetting == 'true';

  static bool get isDemoMode {
    return switch (_demoSetting) {
      'true' => true,
      'false' => false,
      _ => supabaseUrl.isEmpty,
    };
  }

  static String _read(String key, String fallback) {
    final value = dotenv.isInitialized ? dotenv.env[key]?.trim() : null;
    return value == null || value.isEmpty ? fallback.trim() : value;
  }
}

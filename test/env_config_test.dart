import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/config/env_config.dart';

void main() {
  setUp(dotenv.clean);
  tearDown(dotenv.clean);

  void expectCompileTimeFallbacks() {
    expect(
      EnvConfig.clerkPublishableKey,
      const String.fromEnvironment('CLERK_PUBLISHABLE_KEY').trim(),
    );
    expect(
      EnvConfig.supabaseUrl,
      const String.fromEnvironment('SUPABASE_URL').trim(),
    );
    expect(
      EnvConfig.supabaseAnonKey,
      const String.fromEnvironment('SUPABASE_ANON_KEY').trim(),
    );
    expect(
      EnvConfig.mapboxAccessToken,
      const String.fromEnvironment('MAPBOX_ACCESS_TOKEN').trim(),
    );
    expect(
      EnvConfig.geminiApiKey,
      const String.fromEnvironment('GEMINI_API_KEY').trim(),
    );
  }

  test('configuration works before dotenv has been initialized', () {
    expect(dotenv.isInitialized, isFalse);
    expectCompileTimeFallbacks();
    expect(EnvConfig.isDemoMode, isTrue);
  });

  test('missing dotenv keys fall back to compile-time configuration', () {
    dotenv.loadFromString(envString: '# No local configuration');
    expectCompileTimeFallbacks();
  });

  test('blank dotenv values fall back to compile-time configuration', () {
    dotenv.loadFromString(
      envString: '''
CLERK_PUBLISHABLE_KEY="   "
SUPABASE_URL=
SUPABASE_ANON_KEY=" "
MAPBOX_ACCESS_TOKEN=
GEMINI_API_KEY="  "
''',
    );
    expectCompileTimeFallbacks();
  });

  test('nonblank dotenv values take precedence and are trimmed', () {
    dotenv.loadFromString(
      envString: '''
CLERK_PUBLISHABLE_KEY="  pk_test_local  "
SUPABASE_URL="  https://example.supabase.co  "
SUPABASE_ANON_KEY="  local-anon  "
MAPBOX_ACCESS_TOKEN="  local-map-token  "
GEMINI_API_KEY="  local-dev-key  "
''',
    );

    expect(EnvConfig.clerkPublishableKey, 'pk_test_local');
    expect(EnvConfig.supabaseUrl, 'https://example.supabase.co');
    expect(EnvConfig.supabaseAnonKey, 'local-anon');
    expect(EnvConfig.mapboxAccessToken, 'local-map-token');
    expect(EnvConfig.geminiApiKey, 'local-dev-key');
  });

  test('demo mode defaults to enabled when Supabase URL is absent', () {
    dotenv.loadFromString(envString: 'SUPABASE_URL=');
    expect(EnvConfig.isDemoMode, isTrue);
  });

  test('demo mode defaults to disabled when Supabase URL is configured', () {
    dotenv.loadFromString(
      envString: 'SUPABASE_URL=https://example.supabase.co',
    );
    expect(EnvConfig.isDemoMode, isFalse);
  });

  test('explicit demo mode overrides the URL-based default', () {
    dotenv.loadFromString(
      envString: 'SUPABASE_URL=https://example.supabase.co\nDEMO_MODE=" TrUe "',
    );
    expect(EnvConfig.isDemoMode, isTrue);

    dotenv.loadFromString(envString: 'SUPABASE_URL=\nDEMO_MODE=" FaLsE "');
    expect(EnvConfig.isDemoMode, isFalse);
  });

  test('invalid demo mode falls back safely to presence of Supabase URL', () {
    dotenv.loadFromString(envString: 'DEMO_MODE=not-a-boolean');
    expect(EnvConfig.isDemoMode, isTrue);

    dotenv.loadFromString(
      envString: 'SUPABASE_URL=https://example.supabase.co\nDEMO_MODE=invalid',
    );
    expect(EnvConfig.isDemoMode, isFalse);
  });
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/accessibility/accessibility_settings_provider.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/router.dart';
import 'core/auth/clerk_config.dart';
import 'features/home/home_screen.dart';
import 'core/auth/user_role_provider.dart';
import 'core/config/env_config.dart';
import 'core/supabase/supabase_client_provider.dart';
import 'core/supabase/scan_request_timing.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  runApp(await initializeApp());
}

Future<ProviderScope> initializeApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } on Exception {
    // The controls still apply for the session if device storage is unavailable.
  }
  ProviderScope withProviders(Widget child, {SupabaseClient? client}) =>
      ProviderScope(
        overrides: [
          initializedSupabaseClientProvider.overrideWithValue(client),
          accessibilitySettingsProvider.overrideWith(
            () => AccessibilitySettingsNotifier(preferences),
          ),
        ],
        child: child,
      );

  // Keep dotenv initialized for existing services even when the optional
  // asset is unavailable. EnvConfig also supports --dart-define values.
  try {
    await dotenv.load(fileName: '.env', isOptional: true);
  } catch (_) {
    dotenv.loadFromString(envString: '', isOptional: true);
  }

  final publishableKey = EnvConfig.clerkPublishableKey;

  // The local launcher is independent of Clerk initialization and its network.
  if (EnvConfig.isDemoMode) {
    return withProviders(
      DemoEntryApp(
        authenticatedAppBuilder: publishableKey.isEmpty
            ? null
            : () => _buildClerkApplication(
                publishableKey,
                null,
                ClerkSupabaseAuthHelper(),
              ),
      ),
    );
  }

  // Clerk derives its backend domain from the publishable key and throws a
  // FormatException when the key is empty/invalid. Show a clear setup screen
  // instead of letting the app crash on launch.
  if (publishableKey.isEmpty) {
    return withProviders(const _SetupNeededApp());
  }

  final authHelper = ClerkSupabaseAuthHelper();
  SupabaseClient? supabaseClient;
  if (!EnvConfig.isDemoMode &&
      EnvConfig.supabaseUrl.isNotEmpty &&
      EnvConfig.supabaseAnonKey.isNotEmpty) {
    try {
      final supabase = await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        publishableKey: EnvConfig.supabaseAnonKey,
        accessToken: ScanRequestTiming.enabled
            ? () => ScanRequestTiming.readToken(authHelper.accessToken)
            : authHelper.accessToken,
        authOptions: const FlutterAuthClientOptions(
          autoRefreshToken: false,
          persistSession: false,
          detectSessionInUri: false,
        ),
        debug: false,
      );
      supabaseClient = supabase.client;
    } catch (_) {
      // Keep startup usable when backend configuration or platform setup fails.
      // Avoid printing exception details that might contain credentials.
      if (kDebugMode) {
        debugPrint('Supabase belum tersedia; menggunakan fallback lokal.');
      }
    }
  }

  return withProviders(
    _buildClerkApplication(publishableKey, supabaseClient, authHelper),
    client: supabaseClient,
  );
}

Widget _buildClerkApplication(
  String publishableKey,
  SupabaseClient? supabaseClient,
  ClerkSupabaseAuthHelper authHelper,
) {
  final config = createClerkAuthConfig(publishableKey: publishableKey);
  return ClerkAuth(
    config: config,
    child: ClerkSupabaseAuthBridge(
      helper: authHelper,
      client: supabaseClient,
      child: const ClerkUserRoleBridge(child: MyApp()),
    ),
  );
}

const _appLocales = [Locale('id', 'ID'), Locale('en')];
const _appLocalizations = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Widget _accessibleContent(
  BuildContext context,
  Widget? child,
  AccessibilitySettings settings,
) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: settings.textScale == 1
          ? media.textScaler
          : TextScaler.linear(
              math.max(settings.textScale, media.textScaler.scale(16) / 16),
            ),
    ),
    child: child!,
  );
}

/// A cold start in demo mode never waits for an authentication request.
class DemoEntryApp extends StatefulWidget {
  const DemoEntryApp({super.key, this.authenticatedAppBuilder});
  final Widget Function()? authenticatedAppBuilder;
  @override
  State<DemoEntryApp> createState() => _DemoEntryAppState();
}

class _DemoEntryAppState extends State<DemoEntryApp> {
  bool _demo = false;
  Widget? _authenticatedApp;
  void _startDemo() => setState(() {
    _demo = true;
    _authenticatedApp = null;
  });
  void _leaveDemo() => setState(() => _demo = false);

  @override
  Widget build(BuildContext context) {
    if (_demo) {
      return ProviderScope(child: OfflineDemoApp(onExit: _leaveDemo));
    }
    if (widget.authenticatedAppBuilder == null) {
      return _SetupNeededApp(onStartDemo: _startDemo);
    }
    return _EntryMaterialApp(
      home: _authenticatedApp != null
          ? Scaffold(
              body: _authenticatedApp,
              bottomNavigationBar: SafeArea(
                child: TextButton.icon(
                  onPressed: _startDemo,
                  icon: const Icon(Icons.offline_bolt_outlined),
                  label: const Text('Buka demo tanpa internet'),
                ),
              ),
            )
          : Scaffold(
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.eco,
                          size: 64,
                          color: AppColors.green700,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ZeroSampah',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Pilah dari rumah, dampaknya terukur.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _startDemo,
                          icon: const Icon(Icons.offline_bolt_outlined),
                          label: const Text('Coba demo tanpa internet'),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Profil Rina dan seluruh transaksi demo adalah simulasi lokal.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => setState(
                            () => _authenticatedApp =
                                widget.authenticatedAppBuilder!(),
                          ),
                          icon: const Icon(Icons.login),
                          label: const Text('Masuk dengan Clerk'),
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

/// Its ProviderScope is separate from the Clerk session. No login is invented
/// and no live Supabase client is exposed by this route.
class OfflineDemoApp extends ConsumerWidget {
  const OfflineDemoApp({super.key, this.onExit});
  final VoidCallback? onExit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilitySettingsProvider);
    return MaterialApp(
      title: 'ZeroSampah - Demo',
      debugShowCheckedModeBanner: false,
      theme: settings.highContrast ? AppTheme.highContrast : AppTheme.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: _appLocales,
      localizationsDelegates: _appLocalizations,
      builder: (context, child) => _accessibleContent(context, child, settings),
      home: HomeScreen(offlineDemo: true, onLeaveDemo: onExit),
    );
  }
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = ClerkAuth.of(context);
    _router ??= createAppRouter(
      sessionChanges: auth,
      isSignedIn: () => auth.isSignedIn,
    );
  }

  @override
  void dispose() {
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(accessibilitySettingsProvider);
    return MaterialApp.router(
      title: 'ZeroSampah',
      debugShowCheckedModeBanner: false,
      theme: settings.highContrast ? AppTheme.highContrast : AppTheme.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: _appLocales,
      localizationsDelegates: _appLocalizations,
      builder: (context, child) => ClerkErrorListener(
        child: _accessibleContent(context, child, settings),
      ),
      routerConfig: _router!,
    );
  }
}

/// Shown when the required public authentication configuration is missing.
class _SetupNeededApp extends StatelessWidget {
  const _SetupNeededApp({this.onStartDemo});
  final VoidCallback? onStartDemo;

  @override
  Widget build(BuildContext context) {
    return _EntryMaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.settings_suggest,
                    size: 64,
                    color: AppColors.green700,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Konfigurasi diperlukan',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  if (onStartDemo != null) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onStartDemo,
                      icon: const Icon(Icons.offline_bolt_outlined),
                      label: const Text('Coba demo tanpa internet'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Salin .env.example ke .env, isi konfigurasi publik, lalu '
                    'mulai ulang aplikasi. Nilai juga dapat diberikan melalui '
                    '--dart-define=NAMA_VARIABEL=nilai.\n\n'
                    'Wajib untuk masuk:\n'
                    '\u2022 CLERK_PUBLISHABLE_KEY (autentikasi Clerk)\n\n'
                    'Konfigurasi backend:\n'
                    '\u2022 SUPABASE_URL\n'
                    '\u2022 SUPABASE_ANON_KEY (key publik)\n'
                    '\u2022 DEMO_MODE=true untuk pengembangan mode demo; '
                    'default aktif jika SUPABASE_URL kosong.\n\n'
                    'Opsional:\n'
                    '\u2022 MAPBOX_ACCESS_TOKEN (peta)\n'
                    '\u2022 GEMINI_API_KEY (hanya pengembangan lokal jika '
                    'Edge Function belum aktif; kosongkan sebelum build release).\n\n'
                    'Jangan simpan secret server dalam konfigurasi aplikasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.5),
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

class _EntryMaterialApp extends StatelessWidget {
  const _EntryMaterialApp({required this.home});
  final Widget home;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: Consumer(
      builder: (context, ref, _) {
        final settings = ref.watch(accessibilitySettingsProvider);
        return MaterialApp(
          title: 'ZeroSampah',
          debugShowCheckedModeBanner: false,
          theme: settings.highContrast ? AppTheme.highContrast : AppTheme.light,
          locale: const Locale('id', 'ID'),
          supportedLocales: _appLocales,
          localizationsDelegates: _appLocalizations,
          builder: (context, child) =>
              _accessibleContent(context, child, settings),
          home: home,
        );
      },
    ),
  );
}

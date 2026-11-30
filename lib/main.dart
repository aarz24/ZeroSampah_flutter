import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/accessibility/accessibility_settings_provider.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb, visibleForTesting;
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/router.dart';
import 'core/auth/clerk_config.dart';
import 'features/auth/widgets/login_panel.dart';
import 'features/home/home_screen.dart';
import 'features/home/widgets/demo_passbook.dart';
import 'core/auth/user_role_provider.dart';
import 'core/config/env_config.dart';
import 'core/supabase/supabase_client_provider.dart';
import 'core/supabase/scan_request_timing.dart';
import 'core/widgets/ui_kit.dart';
import 'core/widgets/responsive_content_shell.dart';

Future<void> main() async {
  runApp(await initializeApp());
  // Flutter Web chooses its editing strategy on first use. Expose the
  // accessible inputs before typing starts so enabling a screen reader
  // mid-edit keeps the same password, selection and keyboard connection.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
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
            : () => LazyLiveAccountApp(
                publishableKey: publishableKey,
                preferences: preferences,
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

final _sharedLiveAuthHelper = ClerkSupabaseAuthHelper();
Future<SupabaseClient?>? _inFlightLiveSupabaseInit;

Future<SupabaseClient?> _ensureLiveSupabaseClient() {
  if (EnvConfig.supabaseUrl.isEmpty || EnvConfig.supabaseAnonKey.isEmpty) {
    return Future.value(null);
  }
  return _inFlightLiveSupabaseInit ??= () async {
    try {
      final supabase = await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        publishableKey: EnvConfig.supabaseAnonKey,
        accessToken: ScanRequestTiming.enabled
            ? () => ScanRequestTiming.readToken(
                _sharedLiveAuthHelper.accessToken,
              )
            : _sharedLiveAuthHelper.accessToken,
        authOptions: const FlutterAuthClientOptions(
          autoRefreshToken: false,
          persistSession: false,
          detectSessionInUri: false,
        ),
        debug: false,
      );
      return supabase.client;
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Supabase live belum tersedia; menggunakan mode lokal.');
      }
      return null;
    } finally {
      _inFlightLiveSupabaseInit = null;
    }
  }();
}

/// Lazily initializes the live Supabase client only when the user explicitly
/// enters "Masuk ke akun saya" from the demo launcher, so offline cold start
/// stays zero-network while signed-in accounts can call live AI Edge Functions.
class LazyLiveAccountApp extends StatefulWidget {
  const LazyLiveAccountApp({
    super.key,
    required this.publishableKey,
    this.preferences,
    @visibleForTesting this.clientLoader,
    @visibleForTesting this.appBuilder,
  });

  final String publishableKey;
  final SharedPreferences? preferences;
  final Future<SupabaseClient?> Function()? clientLoader;
  final Widget Function(SupabaseClient? client, ClerkSupabaseAuthHelper helper)?
  appBuilder;

  @override
  State<LazyLiveAccountApp> createState() => _LazyLiveAccountAppState();
}

class _LazyLiveAccountAppState extends State<LazyLiveAccountApp> {
  ProviderContainer? _liveContainer;
  SupabaseClient? _liveClient;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initLiveScope();
  }

  Future<void> _initLiveScope() async {
    final client =
        await (widget.clientLoader?.call() ?? _ensureLiveSupabaseClient());
    if (!mounted) return;
    // Use an independent root ProviderContainer via UncontrolledProviderScope.
    // A nested ProviderScope hoists non-overridden providers such as
    // supabaseClientProvider and geminiServiceProvider up to the root demo
    // ProviderScope, leaving client == null inside signed-in screens.
    final container = ProviderContainer(
      overrides: [
        liveAccountSessionProvider.overrideWithValue(client != null),
        initializedSupabaseClientProvider.overrideWithValue(client),
        accessibilitySettingsProvider.overrideWith(
          () => AccessibilitySettingsNotifier(widget.preferences),
        ),
      ],
    );
    setState(() {
      _liveContainer = container;
      _liveClient = client;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _liveContainer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final container = _liveContainer;
    if (!_ready || container == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return UncontrolledProviderScope(
      container: container,
      child:
          widget.appBuilder?.call(_liveClient, _sharedLiveAuthHelper) ??
          _buildClerkApplication(
            widget.publishableKey,
            _liveClient,
            _sharedLiveAuthHelper,
          ),
    );
  }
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
  bool _accountCanPop = false;
  Widget? _authenticatedApp;
  void _startDemo() => setState(() {
    _demo = true;
    _accountCanPop = false;
    _authenticatedApp = null;
  });
  void _leaveDemo() => setState(() => _demo = false);

  bool _onAccountNavigation(NavigationNotification event) {
    if (_accountCanPop != event.canHandlePop) {
      setState(() => _accountCanPop = event.canHandlePop);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_demo) {
      return ProviderScope(child: OfflineDemoApp(onExit: _leaveDemo));
    }
    return _EntryMaterialApp(
      childHandlesNavigation: _authenticatedApp != null,
      home: _authenticatedApp != null
          ? Scaffold(
              body: _authenticatedApp,
              bottomNavigationBar: Builder(
                builder: (context) {
                  if (_accountCanPop ||
                      MediaQuery.viewInsetsOf(context).bottom > 0) {
                    return const SizedBox.shrink();
                  }
                  final colors = context.semanticColors;
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(16) >= 24;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.isHighContrast
                          ? colors.canvas
                          : colors.surfaceWarm,
                      border: Border(
                        top: BorderSide(color: colors.borderSubtle),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: TextButton.icon(
                        onPressed: _startDemo,
                        icon: const Icon(Icons.offline_bolt_outlined, size: 18),
                        label: Text(
                          largeText ? 'Buka demo' : 'Buka demo tanpa internet',
                          semanticsLabel: 'Buka demo tanpa internet',
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          : _WelcomeScreen(
              onDemo: _startDemo,
              onLogin: widget.authenticatedAppBuilder == null
                  ? null
                  : () => setState(
                      () =>
                          _authenticatedApp = widget.authenticatedAppBuilder!(),
                    ),
            ),
    );
  }
}

class _WelcomeScreen extends StatelessWidget {
  const _WelcomeScreen({required this.onDemo, this.onLogin});
  final VoidCallback onDemo;
  final VoidCallback? onLogin;
  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final start = FilledButton.icon(
      onPressed: onDemo,
      icon: const Icon(Icons.arrow_forward_rounded),
      iconAlignment: IconAlignment.end,
      label: const Text('Coba demo tanpa internet'),
    );
    return Scaffold(
      bottomNavigationBar: largeText
          ? StickyBottomActionBar(child: start)
          : null,
      body: LoginPanel(
        title: onLogin == null ? 'Coba setoran warga' : 'Buka buku setoranmu',
        description: onLogin == null
            ? 'Coba menimbang setoran dan menukar poin dengan data simulasi.'
            : 'Cek saldo poinmu atau coba demo dengan data simulasi.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!largeText) start,
            if (onLogin != null) ...[
              if (!largeText) const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: onLogin,
                icon: const Icon(Icons.person_outline_rounded),
                label: const Text('Masuk ke akun saya'),
              ),
            ],
            if (!largeText || onLogin != null)
              const SizedBox(height: AppSpacing.xl),
            const DemoPassbook(),
            if (onLogin == null && !EnvConfig.explicitlyDemo) ...[
              const SizedBox(height: AppSpacing.md),
              const _SetupDetails(),
            ],
          ],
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
    final launcher = context.findAncestorStateOfType<_DemoEntryAppState>();
    return MaterialApp.router(
      title: 'ZeroSampah',
      debugShowCheckedModeBanner: false,
      theme: settings.highContrast ? AppTheme.highContrast : AppTheme.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: _appLocales,
      localizationsDelegates: _appLocalizations,
      builder: (context, child) {
        final content = _accessibleContent(context, child, settings);
        if (launcher == null) return content;
        // Keep the demo shortcut outside the focus order while an account
        // dialog or a secondary page owns navigation.
        return NotificationListener<NavigationNotification>(
          onNotification: launcher._onAccountNavigation,
          child: content,
        );
      },
      routerConfig: _router!,
    );
  }
}

/// Shown when the required public authentication configuration is missing.
class _SetupNeededApp extends StatelessWidget {
  const _SetupNeededApp();
  @override
  Widget build(BuildContext context) => const _EntryMaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.cardPadding,
            child: ResponsiveContentShell(
              maxWidth: 440,
              child: _SetupDetails(),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SetupDetails extends StatelessWidget {
  const _SetupDetails();
  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const IconStamp(Icons.settings_outlined),
        const SectionHeader('Konfigurasi diperlukan'),
        Text(
          'Untuk mengaktifkan akun, isi konfigurasi publik di .env atau melalui --dart-define, lalu mulai ulang aplikasi.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const Text(
          'CLERK_PUBLISHABLE_KEY\nSUPABASE_URL\nSUPABASE_ANON_KEY\nDEMO_MODE',
        ),
      ],
    ),
  );
}

class _EntryMaterialApp extends StatelessWidget {
  const _EntryMaterialApp({
    required this.home,
    this.childHandlesNavigation = false,
  });
  final Widget home;
  final bool childHandlesNavigation;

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
          // Clerk's recovery and provider dialogs use the root navigator. When
          // the account app is open, its navigator must own those dialogs.
          builder: (context, child) =>
              _accessibleContent(context, child ?? home, settings),
          home: childHandlesNavigation ? null : home,
        );
      },
    ),
  );
}

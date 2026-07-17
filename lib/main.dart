import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'core/api/router.dart';
import 'core/auth/clerk_web_stores.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A missing or unreadable .env should not crash the app with a cryptic
  // error, so we fail gracefully and let the config check below handle it.
  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {
    // dotenv.env stays empty; handled below.
  }

  final String publishableKey = dotenv.env['CLERK_PUBLISHABLE_KEY'] ?? '';

  // Clerk derives its backend domain from the publishable key and throws a
  // FormatException when the key is empty/invalid. Show a clear setup screen
  // instead of letting the app crash on launch.
  if (publishableKey.isEmpty) {
    runApp(const _SetupNeededApp());
    return;
  }

  // Clerk's default session store uses path_provider/dart:io, which is not
  // available on the web. Swap in web-safe in-memory stores there so the app
  // can run on Chrome; native platforms keep Clerk's defaults.
  final ClerkAuthConfig config = kIsWeb
      ? ClerkAuthConfig(
          publishableKey: publishableKey,
          persistor: InMemoryPersistor(),
          fileCache: NoopFileCache(),
        )
      : ClerkAuthConfig(publishableKey: publishableKey);

  runApp(
    ProviderScope(
      child: ClerkAuth(
        config: config,
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClerkErrorListener(
      child: MaterialApp.router(
        title: 'ZeroSampah',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: goRouter,
      ),
    );
  }
}

/// Shown when required configuration (e.g. CLERK_PUBLISHABLE_KEY) is missing
/// from the .env file, so the app degrades gracefully instead of crashing.
class _SetupNeededApp extends StatelessWidget {
  const _SetupNeededApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ZeroSampah',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.settings_suggest,
                    size: 64, color: Color(0xFF2E7D32)),
                SizedBox(height: 16),
                Text(
                  'Configuration needed',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                Text(
                  'Add your API keys to the .env file, then fully restart the app.\n\n'
                  'Required:\n'
                  '\u2022 CLERK_PUBLISHABLE_KEY  (login/auth)\n\n'
                  'Recommended:\n'
                  '\u2022 GEMINI_API_KEY  (AI chat)\n'
                  '\u2022 MAPBOX_ACCESS_TOKEN  (waste map tiles)\n'
                  '\u2022 API_BASE_URL  (backend, e.g. http://10.0.2.2:3000)',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

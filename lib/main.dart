import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'core/api/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  final String publishableKey = dotenv.env['CLERK_PUBLISHABLE_KEY'] ?? '';

  runApp(
    ProviderScope(
      child: ClerkAuth(
        config: ClerkAuthConfig(publishableKey: publishableKey),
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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          useMaterial3: true,
        ),
        routerConfig: goRouter,
      ),
    );
  }
}

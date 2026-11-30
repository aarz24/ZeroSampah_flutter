import 'dart:convert';

import 'package:clerk_flutter/clerk_flutter.dart' show ClerkAuth;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zerosampah_flutter/core/supabase/supabase_client_provider.dart';
import 'package:zerosampah_flutter/core/theme/app_theme.dart';
import 'package:zerosampah_flutter/features/ai_chat/gemini_service.dart';
import 'package:zerosampah_flutter/main.dart' as app;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    dotenv.clean();
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      null,
    );
    dotenv.clean();
    rootBundle.clear();
  });

  void stubAssets(String? env) {
    final fontAssets = <String, Object?>{
      for (final weight in [
        'Thin',
        'ExtraLight',
        'Light',
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
        'Black',
      ])
        'fonts/Inter-$weight.ttf': [
          {'asset': 'fonts/Inter-$weight.ttf'},
        ],
    };
    // Startup tests check layout without loading credentials or downloading fonts.
    binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (
      message,
    ) async {
      final asset = utf8.decode(
        message!.buffer.asUint8List(
          message.offsetInBytes,
          message.lengthInBytes,
        ),
      );
      if (asset == '.env') {
        return env == null ? null : ByteData.sublistView(utf8.encode(env));
      }
      if (asset == 'AssetManifest.bin') {
        return const StandardMessageCodec().encodeMessage(fontAssets);
      }
      if (fontAssets.containsKey(asset)) return ByteData(0);
      return null;
    });
  }

  for (final missingEnv in [true, false]) {
    testWidgets(
      'startup shows setup with ${missingEnv ? 'missing' : 'empty'} configuration at 200% text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        stubAssets(missingEnv ? null : '');

        await app.main();
        await tester.pumpAndSettle();

        expect(dotenv.isInitialized, isTrue);
        expect(find.text('Konfigurasi diperlukan'), findsOneWidget);
        expect(find.textContaining('CLERK_PUBLISHABLE_KEY'), findsOneWidget);
        expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
        expect(find.textContaining('SUPABASE_ANON_KEY'), findsOneWidget);
        expect(find.textContaining('DEMO_MODE'), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'live startup provides the initialized client to the photo scanner',
    () async {
      final clerkDomain = base64Encode(utf8.encode('clerk.example.invalid\$'));
      stubAssets(
        'DEMO_MODE=false\nCLERK_PUBLISHABLE_KEY=pk_test_$clerkDomain\n'
        'SUPABASE_URL=https://example.invalid\nSUPABASE_ANON_KEY=sb_publishable_fixture\n',
      );
      // Inspect the actual startup configuration before Clerk opens native storage.
      final root = await app.initializeApp();
      addTearDown(Supabase.instance.dispose);
      expect(root.child, isA<ClerkAuth>());
      final container = ProviderContainer.test(overrides: root.overrides);
      final installed = container.read(initializedSupabaseClientProvider);
      final scanner = container.read(geminiServiceProvider);
      expect(installed, same(Supabase.instance.client));
      expect(scanner.client, same(installed));
    },
  );

  testWidgets(
    'accessibility choices survive restarting from the demo launcher',
    (tester) async {
      stubAssets('DEMO_MODE=true\n');
      Future<void> openSettings() async {
        final start = find.text('Coba demo tanpa internet').hitTestable();
        expect(start, findsOneWidget);
        await tester.tap(start);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Profil dan skenario demo'), findsOneWidget);
        await tester.tap(find.byTooltip('Pengaturan aksesibilitas'));
        await tester.pumpAndSettle();
      }

      await app.main();
      await tester.pumpAndSettle();
      await openSettings();
      await tester.tap(find.text('Kontras tinggi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('200%'));
      await tester.pumpAndSettle();
      final voiceSwitch = find.text('Bantuan suara otomatis').hitTestable();
      await tester.dragUntilVisible(
        voiceSwitch,
        find.byType(Scrollable).first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      await tester.tap(voiceSwitch);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await (await SharedPreferences.getInstance()).reload();
      await app.main();
      await tester.pumpAndSettle();
      final launcher = tester.element(find.text('Coba demo tanpa internet'));
      expect(
        Theme.of(launcher).colorScheme.primary,
        AppTheme.highContrast.colorScheme.primary,
      );
      expect(MediaQuery.textScalerOf(launcher).scale(10), 20);

      await openSettings();
      expect(
        tester
            .widgetList<SwitchListTile>(find.byType(SwitchListTile))
            .map((tile) => tile.value),
        [true, true],
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '200%'))
            .selected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Masuk ke akun saya inside DemoEntryApp wires live SupabaseClient to geminiServiceProvider',
    timeout: const Timeout(Duration(seconds: 15)),
    (tester) async {
      final clerkDomain = base64Encode(utf8.encode('clerk.example.invalid\$'));
      stubAssets(
        'DEMO_MODE=true\nCLERK_PUBLISHABLE_KEY=pk_test_$clerkDomain\n'
        'SUPABASE_URL=https://example.invalid\nSUPABASE_ANON_KEY=sb_publishable_fixture\n',
      );
      await dotenv.load(fileName: '.env', isOptional: true);
      final prefs = await SharedPreferences.getInstance();
      final liveClient = (await tester.runAsync(
        () async => SupabaseClient(
          'https://example.invalid',
          'sb_publishable_fixture',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          accessToken: () async => null,
        ),
      ))!;

      SupabaseClient? observedSupabaseClient;
      SupabaseClient? observedScannerClient;
      bool? observedLiveSession;

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initializedSupabaseClientProvider.overrideWithValue(null),
            ],
            child: app.DemoEntryApp(
              authenticatedAppBuilder: () => app.LazyLiveAccountApp(
                publishableKey: 'pk_test_$clerkDomain',
                preferences: prefs,
                clientLoader: () async => liveClient,
                appBuilder: (client, helper) => Consumer(
                  builder: (context, ref, _) {
                    observedLiveSession = ref.watch(liveAccountSessionProvider);
                    observedSupabaseClient = ref.watch(supabaseClientProvider);
                    observedScannerClient = ref
                        .watch(geminiServiceProvider)
                        .client;
                    return const MaterialApp(
                      home: Scaffold(body: Text('Live account mounted')),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Masuk ke akun saya'));
        await tester.pumpAndSettle();

        expect(find.text('Live account mounted'), findsOneWidget);
        expect(observedLiveSession, isTrue);
        expect(observedSupabaseClient, same(liveClient));
        expect(observedScannerClient, same(liveClient));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        await tester.runAsync(liveClient.dispose);
      }
    },
  );
}

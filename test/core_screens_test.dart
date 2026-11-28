import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:zerosampah_flutter/features/operator/widgets/qr_scanner_viewfinder.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/community/community_hub_screen.dart';
import 'package:zerosampah_flutter/features/events/create_event_screen.dart';
import 'package:zerosampah_flutter/features/events/event_detail_screen.dart';
import 'package:zerosampah_flutter/features/auth/login_screen.dart';
import 'package:zerosampah_flutter/features/ai_chat/ai_chat_screen.dart';
import 'package:zerosampah_flutter/features/ai_chat/gemini_service.dart';
import 'package:zerosampah_flutter/features/maps/maps_screen.dart';
import 'package:zerosampah_flutter/features/maps/widgets/atlas_directory.dart';
import 'package:zerosampah_flutter/features/maps/widgets/drop_point_detail_sheet.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/features/leaderboard/leaderboard_screen.dart';
import 'package:zerosampah_flutter/features/challenges/weekly_challenge_widget.dart';
import 'package:zerosampah_flutter/features/ai_scan/ai_scan_sort_screen.dart';
import 'package:zerosampah_flutter/features/ai_scan/widgets/scan_result_item_card.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_hub_screen.dart';
import 'package:zerosampah_flutter/features/operator/operator_scan_screen.dart';
import 'package:zerosampah_flutter/features/operator/operator_dashboard_screen.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/home/impact_dashboard.dart';
import 'package:zerosampah_flutter/features/home/widgets/impact_trend_chart.dart';
import 'package:zerosampah_flutter/features/home/widgets/quick_sort_guide_section.dart';
import 'package:zerosampah_flutter/features/impact/impact_models.dart';
import 'package:zerosampah_flutter/features/rewards/rewards_screen.dart';
import 'package:zerosampah_flutter/features/events/events_screen.dart';
import 'package:zerosampah_flutter/features/cleanup_verification/cleanup_verification_screen.dart';
import 'package:zerosampah_flutter/features/reports/report_screen.dart';
import 'package:zerosampah_flutter/core/accessibility/accessibility_settings_provider.dart';

void main() {
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);
  final screens = <String, Widget>{
    'AI': const AiScanSortScreen(),
    'Dashboard': const ImpactDashboard(),
    'Peringkat': const LeaderboardScreen(),
    'Tantangan': const Scaffold(
      body: PageLayout(children: [WeeklyChallengeBanner()]),
    ),
    'Hadiah': const RewardsScreen(),
    'Kegiatan': const EventsScreen(),
    'Komunitas': const CommunityHubScreen(),
    'Buat kegiatan': const CreateEventScreen(),
    'Detail kegiatan': EventDetailScreen(eventId: banyumasEvents.first.id),
    'Form masuk': const Scaffold(
      body: LoginPanel(
        child: TextField(
          decoration: InputDecoration(labelText: 'Alamat email'),
        ),
      ),
    ),
    'Percakapan': const AiChatScreen(),
    'Peta titik': const MapsScreen(),
    'Verifikasi bersih': const CleanupVerificationScreen(),
    'Laporan': const ReportScreen(),
    'Aksesibilitas': const AccessibilitySettingsScreen(),
    'Setoran': const DepositHubScreen(),
    'Pemindai operator': const OperatorScanScreen(),
    'Rekap operator': const OperatorDashboardScreen(),
  };
  for (final entry in screens.entries) {
    testWidgets('${entry.key} fits 320dp with 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (ref) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: entry.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (entry.key == 'AI') {
        for (
          var attempt = 0;
          attempt < 12 &&
              find.text('Coba contoh demo').hitTestable().evaluate().isEmpty;
          attempt++
        ) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
        }
        expect(find.text('Coba contoh demo').hitTestable(), findsOneWidget);
        await tester.tap(find.text('Coba contoh demo'));
        await tester.pumpAndSettle();
        await revealText(tester, 'Contoh simulasi');
        expect(find.text('Contoh simulasi').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      if (entry.key == 'Peringkat') {
        await revealText(tester, 'Warga individu');
        await tester.tap(find.text('Warga individu'));
        await tester.pumpAndSettle();
        expect(find.textContaining('nama samaran'), findsOneWidget);
      }
      if (entry.key == 'AI' ||
          entry.key == 'Tantangan' ||
          entry.key == 'Peringkat' ||
          entry.key == 'Kegiatan') {
        // Exercise cards below the first viewport, including lazily built items.
        for (var attempt = 0; attempt < 45; attempt++) {
          final scroll = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          if (scroll.position.pixels >= scroll.position.maxScrollExtent) break;
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }

  for (final name in [
    'Dashboard',
    'AI',
    'Setoran',
    'Kegiatan',
    'Detail kegiatan',
    'Buat kegiatan',
    'Verifikasi bersih',
    'Pemindai operator',
  ]) {
    testWidgets('$name uses the high contrast palette at 200%', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (ref) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.highContrast,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: screens[name],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(
          tester.element(find.byType(Scaffold).first),
        ).extension<AppSemanticColors>()?.isHighContrast,
        isTrue,
      );
      if (name == 'Setoran') {
        final activeTicket = find.bySemanticsLabel(RegExp(r'^Buka QR aktif'));
        expect(activeTicket, findsOneWidget);
        await tester.ensureVisible(activeTicket);
        await tester.pumpAndSettle();
        await tester.tap(activeTicket);
        await tester.pumpAndSettle();
        expect(find.byType(DepositTicketScreen), findsOneWidget);
        final code = tester.getRect(find.bySemanticsLabel('QR tiket setoran'));
        expect(code.top, greaterThanOrEqualTo(kToolbarHeight));
        expect(code.bottom, lessThanOrEqualTo(640));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'weekly details show the weights for the selected scope at 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.highContrast,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ImpactTrendChart(
                personal: const PersonalImpactStats(
                  weeklyOrganicKg: [0, 0, 0, 0, 0, 0, 1.25],
                  weeklyRecyclableKg: [0, 0, 0, 0, 0, .5, 2],
                ),
                community: const CommunityImpactStats(
                  id: 'rt05',
                  communityName: 'Karangpucung',
                  totalCommunityKg: 8,
                  totalCommunityCo2eKg: 0,
                  organicKg: 0,
                  memberCount: 2,
                  activeHouseholds: 1,
                  weeklyKgTrend: [0, 0, 0, 0, 0, 0, 8],
                  isDemo: true,
                ),
                city: null,
                onCommunity: () {},
              ),
            ),
          ),
        ),
      );
      final detail = find.text('Rincian per minggu');
      await tester.ensureVisible(detail);
      expect(find.bySemanticsLabel('Rincian per minggu'), findsOneWidget);
      await tester.tap(detail);
      await tester.pumpAndSettle();
      expect(find.text('3,25 kg'), findsOneWidget);
      expect(find.text('Organik 1,25 kg • Daur ulang 2,00 kg'), findsOneWidget);
      expect(find.text('0,50 kg'), findsOneWidget);
      expect(find.text('0,00 kg'), findsNWidgets(5));
      expect(
        find.bySemanticsLabel(
          'Minggu ini. Total 3,25 kg. Organik 1,25 kg. Daur ulang 2,00 kg',
        ),
        findsOneWidget,
      );

      final community = find.widgetWithText(ChoiceChip, 'Komunitas');
      await tester.ensureVisible(community);
      await tester.tap(community);
      await tester.pumpAndSettle();
      expect(find.text('8,00 kg'), findsOneWidget);
      expect(find.textContaining('Organik 1,25 kg'), findsNothing);
      expect(
        find.bySemanticsLabel('Minggu ini. Total 8,00 kg'),
        findsOneWidget,
      );
      expect(find.text('Agregat simulasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the home guide covers every waste category once at 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.highContrast,
        home: const Scaffold(
          body: PageLayout(children: [QuickSortGuideSection()]),
        ),
      ),
    );
    final covered = <WasteStreamCategory>[];
    for (final (group, example) in [
      ('Organik', WasteStreamCategory.organikKebun),
      ('Daur ulang', WasteStreamCategory.minyakJelantah),
      ('B3 & residu', WasteStreamCategory.residuSachet),
    ]) {
      final title = find.text(group);
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();
      for (final category in WasteStreamCategory.values) {
        if (find.text(category.handlingInstruction).evaluate().isNotEmpty) {
          covered.add(category);
          expect(find.text(category.label), findsOneWidget);
        }
      }
      final instruction = find.text(example.handlingInstruction);
      await tester.ensureVisible(instruction);
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(find.byType(Scaffold))
            .contains(tester.getCenter(instruction)),
        isTrue,
        reason: example.label,
      );
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(instruction, findsNothing);
      expect(tester.takeException(), isNull);
    }
    expect(covered, unorderedEquals(WasteStreamCategory.values));
  });

  testWidgets('offline EcoBot retries the same question and keeps the draft', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        geminiServiceProvider.overrideWithValue(GeminiService(apiKey: '')),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const AiChatScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bagaimana dengan kardus?');
    await tester.tap(find.text('Cara olah minyak jelantah'));
    await tester.pumpAndSettle();
    final messages = container.read(chatMessagesProvider);
    expect(messages, hasLength(3));
    expect(
      messages.last.text,
      WasteStreamCategory.minyakJelantah.handlingInstruction,
    );
    expect(messages.last.retryFor, same(messages[1]));
    expect(find.text('Panduan offline'), findsOneWidget);
    final retry = find.text('Coba kirim ulang');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    final retried = container.read(chatMessagesProvider);
    expect(retried, hasLength(3));
    expect(retried.last.retryFor, same(messages[1]));
    expect(retried.last, isNot(same(messages.last)));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bagaimana dengan kardus?',
    );
  });

  testWidgets(
    'manual scan can be saved at 320dp and 200% with the keyboard open',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearestDropPointsProvider.overrideWith(
              (ref) async => [banyumasDropPoints.first],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.highContrast,
            home: const AiScanSortScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await revealText(tester, 'Pilih manual');
      await tester.tap(find.text('Pilih manual'));
      await tester.pumpAndSettle();

      final field = find.byType(TextFormField);
      await tester.ensureVisible(field);
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      await tester.enterText(field, '0,75');
      expect(find.text('Simpan').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Simpan'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await revealText(tester, '0,75 kg');
      expect(find.text('0,75 kg').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('undo restores the deleted scan item and its estimate', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nearestDropPointsProvider.overrideWith(
            (ref) async => [banyumasDropPoints.first],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AiScanSortScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await revealText(tester, 'Coba contoh demo');
    await tester.tap(find.text('Coba contoh demo'));
    await tester.pumpAndSettle();
    final remove = find.byTooltip('Hapus Botol Air Mineral PET');
    await tester.ensureVisible(remove);
    void expectBottleEstimate() {
      final card = find.ancestor(
        of: remove,
        matching: find.byType(ScanResultItemCard),
      );
      for (final value in ['0,40 kg', 'Rp1.200', '8 poin']) {
        expect(
          find.descendant(of: card, matching: find.text(value)),
          findsOneWidget,
        );
      }
    }

    expectBottleEstimate();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(remove, findsNothing);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(remove, findsOneWidget);
    expectBottleEstimate();
  });

  testWidgets('atlas filters keep map and directory numbers in sync', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bank = banyumasDropPoints.firstWhere(
      (p) => p.id == demoDropPointId(5),
    );
    final processor = banyumasDropPoints.firstWhere(
      (p) => p.id == demoDropPointId(4),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nearestDropPointsProvider.overrideWith(
            (ref) async => [bank, processor],
          ),
          currentLocationProvider.overrideWith(
            (ref) async => kPurwokertoFallbackPosition,
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const MapsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final bankPin = find.byTooltip(bank.name);
    final processorPin = find.byTooltip(processor.name);
    final rows = find.byType(AtlasDestinationRow);
    final processorRow = find.ancestor(
      of: find.descendant(of: rows, matching: find.text(processor.name)),
      matching: rows,
    );
    Future<void> tapLabel(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(bankPin, findsOneWidget);
    expect(processorPin, findsOneWidget);
    expect(rows, findsNWidgets(2));
    expect(find.textContaining('2 lokasi ·'), findsOneWidget);
    await tapLabel('Bank sampah');
    expect(bankPin, findsNothing);
    expect(rows, findsOneWidget);
    expect(find.textContaining('1 lokasi ·'), findsOneWidget);
    for (final entry in [processorPin, processorRow]) {
      expect(
        find.descendant(of: entry, matching: find.text('02')),
        findsOneWidget,
      );
    }

    await tapLabel('Pengolahan');
    expect(processorPin, findsNothing);
    expect(rows, findsNothing);
    expect(find.textContaining('0 lokasi ·'), findsOneWidget);
    await tapLabel('Reset filter');
    expect(bankPin, findsOneWidget);
    expect(processorPin, findsOneWidget);
    expect(rows, findsNWidgets(2));
    expect(find.textContaining('2 lokasi ·'), findsOneWidget);
    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    controller.move(kPurwokertoFallbackPosition, 19);
    await tester.pumpAndSettle();
    expect(processorPin, findsNothing);
    await tapLabel('Semua bahan');
    await tapLabel('Organik Kebun');
    expect(rows, findsOneWidget);
    expect(bankPin, findsNothing);
    expect(processorPin, findsOneWidget);
    expect(
      find.descendant(of: processorRow, matching: find.text('Rp200/kg')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: processorRow, matching: find.text('02')),
      findsOneWidget,
    );
    await tapLabel('Pengolahan');
    expect(find.text('Tidak ada tujuan yang cocok'), findsOneWidget);
    await tapLabel('Reset filter');
    expect(find.text('Semua bahan'), findsOneWidget);
    expect(rows, findsNWidgets(2));
    await tester.tap(processorRow);
    await tester.pumpAndSettle();
    final sheet = find.byType(DropPointDetailSheet);
    expect(
      find.descendant(of: sheet, matching: find.text(processor.name)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('02')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('map details keep the selected destination at 320dp and 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final point = banyumasDropPoints.firstWhere(
      (p) => p.id == demoDropPointId(5),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nearestDropPointsProvider.overrideWith((ref) async => [point]),
          currentLocationProvider.overrideWith(
            (ref) async => kPurwokertoFallbackPosition,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.highContrast,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: const MapsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    final initialZoom = controller.camera.zoom;
    for (final (command, expectedZoom) in [
      ('Perbesar peta', initialZoom + 1),
      ('Perkecil peta', initialZoom),
    ]) {
      final options = find.byTooltip('Pilih tampilan peta');
      await Scrollable.ensureVisible(tester.element(options), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(options);
      await tester.pumpAndSettle();
      await tester.tap(find.text(command));
      await tester.pumpAndSettle();
      expect(controller.camera.zoom, closeTo(expectedZoom, .0001));
    }
    final pin = find.byTooltip(point.name);
    await tester.ensureVisible(pin);
    await tester.pumpAndSettle();
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(find.text('Harga beli sampah'), findsOneWidget);
    expect(find.text('Setor ke sini').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Setor ke sini'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DepositHubScreen>(find.byType(DepositHubScreen))
          .initialDropPointId,
      point.id,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'narrow ticket gives the QR space and keeps its full manual code accessible',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer.test();
      final ticket = container
          .read(depositsProvider)
          .firstWhere((entry) => entry.status == DepositStatus.pending);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: DepositTicketScreen(ticket: ticket),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final qr = tester.getSize(find.bySemanticsLabel('QR tiket setoran'));
      expect(qr.width, greaterThanOrEqualTo(230));
      expect(qr.height, qr.width);
      final destination = tester.getSemantics(find.text(ticket.dropPointName));
      expect(destination.label, ticket.dropPointName);
      expect(destination.headingLevel, 3);
      final manual = find.text('Kode manual');
      await revealText(tester, 'Kode manual');
      expect(find.byTooltip('Salin kode QR'), findsNothing);
      expect(find.bySemanticsLabel('Kode manual'), findsOneWidget);
      await tester.tap(manual);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Salin kode QR'), findsOneWidget);
      expect(
        tester.widget<CodeCopyBox>(find.byType(CodeCopyBox)).code,
        ticket.qrToken,
      );
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = call.arguments['text'] as String;
          }
          return null;
        },
      );
      final copy = find.byTooltip('Salin kode QR');
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, ticket.qrToken);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets(
    'Beranda replaces an expired QR shortcut with the latest verified receipt',
    (tester) async {
      var offset = Duration.zero;
      DateTime now() => tester.binding.clock.now().add(offset);
      final container = ProviderContainer.test(
        overrides: [depositClockProvider.overrideWithValue(now)],
      );
      final tickets = container.read(depositsProvider);
      final pending = tickets.firstWhere(
        (t) => t.status == DepositStatus.pending,
      );
      final latest = tickets
          .where((t) => t.status == DepositStatus.verified)
          .reduce((a, b) => a.verifiedAt!.isAfter(b.verifiedAt!) ? a : b);
      offset =
          pending.expiresAt.difference(now()) - const Duration(seconds: 10);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ImpactDashboard(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final open = find.bySemanticsLabel(RegExp('^Buka tiket,'));
      expect(open, findsOneWidget);
      await tester.pump(pending.expiresAt.difference(now()));
      await tester.pumpAndSettle();
      expect(open, findsNothing);
      final receipt = find.bySemanticsLabel(RegExp('^Lihat struk,'));
      await tester.ensureVisible(receipt);
      await tester.tap(receipt);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DepositTicketScreen>(find.byType(DepositTicketScreen))
            .ticket
            .id,
        latest.id,
      );
      expect(find.bySemanticsLabel('QR tiket setoran'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets('ticket expires in the open pass and history without a refresh', (
    tester,
  ) async {
    var clockOffset = Duration.zero;
    DateTime now() => tester.binding.clock.now().add(clockOffset);
    final container = ProviderContainer.test(
      overrides: [
        depositClockProvider.overrideWithValue(now),
        nearestDropPointsProvider.overrideWith(
          (ref) async => [banyumasDropPoints.first],
        ),
      ],
    );
    final ticket = container
        .read(depositsProvider)
        .firstWhere((entry) => entry.status == DepositStatus.pending);
    clockOffset =
        ticket.expiresAt.difference(now()) - const Duration(seconds: 30);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const DepositHubScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await revealText(tester, 'Riwayat');
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    final row = find.byKey(ValueKey(ticket.id));
    await tester.ensureVisible(row);
    expect(
      find.descendant(of: row, matching: find.text('Menunggu penimbangan')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('QR tiket setoran'), findsOneWidget);
    expect(find.textContaining('Sisa 0 menit'), findsOneWidget);
    await revealText(tester, 'Kode manual');
    await tester.tap(find.text('Kode manual'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Salin kode QR'), findsOneWidget);

    await tester.pump(ticket.expiresAt.difference(now()));
    await tester.pumpAndSettle();
    expect(find.text('Kedaluwarsa'), findsOneWidget);
    expect(find.bySemanticsLabel('QR tiket setoran'), findsNothing);
    expect(find.byTooltip('Salin kode QR'), findsNothing);
    expect(find.text('Simulasikan scan operator'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Buka QR aktif'), findsNothing);
    await tester.ensureVisible(row);
    expect(
      find.descendant(of: row, matching: find.text('Kedaluwarsa')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    await revealText(tester, 'Buat tiket baru');
    await tester.tap(find.text('Buat tiket baru'));
    await tester.pumpAndSettle();
    await revealText(tester, 'Tambah jenis sampah');
    expect(find.byType(DepositTicketScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'illustrated materials use the selected drop-point catalog and open the weight field',
    (tester) async {
      final point = banyumasDropPoints[4];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearestDropPointsProvider.overrideWith((ref) async => [point]),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: DepositHubScreen(initialDropPointId: point.id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pet = WasteStreamCategory.plastikPet;
      final label =
          'Tambah ${pet.label}, ${formatRupiah(point.pricePerKg[pet]!)}/kg';
      final choice = find.bySemanticsLabel(label);
      expect(choice, findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Tambah Organik')), findsNothing);
      final assets = (await AssetManifest.loadFromAssetBundle(
        rootBundle,
      )).listAssets();
      for (final category in WasteStreamCategory.values) {
        expect(
          assets,
          contains('assets/images/deposit-materials/${category.id}.webp'),
        );
      }
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
      final field = find.byKey(ValueKey('deposit-weight-${pet.id}'));
      expect(field, findsOneWidget);
      await tester.enterText(field, '0,75');
      await tester.pumpAndSettle();
      expect(find.text('Rp2.250'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'deposit draft keeps the corrected weight across history visits',
    (tester) async {
      final point = banyumasDropPoints.first;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearestDropPointsProvider.overrideWith((ref) async => [point]),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: DepositHubScreen(
              initialDropPointId: point.id,
              initialItems: const [
                DepositTicketItem(
                  category: WasteStreamCategory.plastikPet,
                  estimatedWeightKg: .1 + .2,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byType(TextFormField);
      expect(tester.widget<TextFormField>(field).controller!.text, '0,30');
      await tester.ensureVisible(field);
      await tester.enterText(field, '0,45');
      await tester.scrollUntilVisible(
        find.text('Riwayat'),
        -220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      await revealText(tester, 'Setoran baru');
      await tester.tap(find.text('Setoran baru'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(field).controller!.text, '0,45');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'scanner torch follows hardware state and disables unavailable controls',
    (tester) async {
      var requests = 0;
      final state = ValueNotifier(const MobileScannerState.uninitialized());
      addTearDown(state.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.highContrast,
          home: Scaffold(
            body: ValueListenableBuilder<MobileScannerState>(
              valueListenable: state,
              builder: (_, value, _) => ScannerTorchButton(
                state: value,
                onToggle: () async {
                  requests++;
                },
              ),
            ),
          ),
        ),
      );
      final button = find.byType(TextButton);
      expect(tester.widget<TextButton>(button).onPressed, isNull);
      state.value = state.value.copyWith(
        isRunning: true,
        isInitialized: true,
        torchState: TorchState.off,
      );
      await tester.pump();
      await tester.tap(find.text('Nyalakan lampu'));
      await tester.pump();
      expect(requests, 1);
      expect(find.byIcon(Icons.flash_off), findsOneWidget);
      state.value = state.value.copyWith(torchState: TorchState.on);
      await tester.pump();
      expect(find.byIcon(Icons.flash_on), findsOneWidget);
      await tester.tap(find.text('Matikan lampu'));
      expect(requests, 2);
      state.value = state.value.copyWith(torchState: TorchState.unavailable);
      await tester.pump();
      expect(find.text('Tanpa lampu'), findsOneWidget);
      expect(tester.widget<TextButton>(button).onPressed, isNull);
    },
  );

  testWidgets('operator checks the payout before confirming a weigh-in', (
    tester,
  ) async {
    final container = ProviderContainer.test();
    final ticket = container
        .read(depositsProvider)
        .firstWhere((t) => t.status == DepositStatus.pending);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: WeightVerificationScreen(ticket: ticket),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi & kirim saldo/poin'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2,40 kg'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('Rp7.200'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(
      container
          .read(depositsProvider)
          .firstWhere((t) => t.id == ticket.id)
          .status,
      DepositStatus.pending,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'saving a corrected estimate updates the item and the deposit form',
    (tester) async {
      final bank = banyumasDropPoints.firstWhere(
        (p) => p.type == 'bank_sampah',
      );
      final destination = banyumasDropPoints.first.withPrice(
        WasteStreamCategory.plastikPet,
        4200,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearestDropPointsProvider.overrideWith(
              (ref) async => [bank, destination],
            ),
          ],
          child: const MaterialApp(home: AiScanSortScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await revealText(tester, 'Coba contoh demo');
      await tester.tap(find.text('Coba contoh demo'));
      await tester.pumpAndSettle();

      final edit = find.byTooltip('Koreksi Botol Air Mineral PET');
      await tester.scrollUntilVisible(edit, 220);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final weight = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(weight, '0,65');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Botol Air Mineral PET'), findsOneWidget);
      expect(find.text('Botol Plastik PET'), findsOneWidget);
      final correctedCard = find.ancestor(
        of: edit,
        matching: find.byType(ScanResultItemCard),
      );
      for (final value in ['0,65 kg', 'Rp2.730', '13 poin']) {
        expect(
          find.descendant(of: correctedCard, matching: find.text(value)),
          findsOneWidget,
        );
      }
      await revealText(tester, 'Lanjut buat tiket setoran');
      await tester.tap(find.text('Lanjut buat tiket setoran'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DepositHubScreen>(find.byType(DepositHubScreen))
            .initialDropPointId,
        destination.id,
      );
      final field = find.byKey(
        ValueKey('deposit-weight-${WasteStreamCategory.plastikPet.id}'),
      );
      await tester.scrollUntilVisible(
        field,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<TextFormField>(field).controller!.text, '0,65');
      await revealText(
        tester,
        'Berat dan nilai akhir ditentukan setelah penimbangan operator.',
      );
      expect(find.text('Rp3.705'), findsOneWidget);
      await revealText(tester, 'Buat QR setoran');
      await tester.tap(find.text('Buat QR setoran'));
      await tester.pumpAndSettle();
      final ticket = tester
          .widget<DepositTicketScreen>(find.byType(DepositTicketScreen))
          .ticket;
      expect(ticket.dropPointId, destination.id);
      expect(
        ticket.items
            .where((i) => i.category == WasteStreamCategory.plastikPet)
            .single
            .estimatedWeightKg,
        .65,
      );
      expect(find.bySemanticsLabel('QR tiket setoran'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final row = find.byKey(ValueKey(ticket.id));
      await tester.ensureVisible(row);
      expect(
        find.descendant(of: row, matching: find.text('Menunggu penimbangan')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Future<void> revealText(WidgetTester tester, String label) async {
  for (var attempt = 0; attempt < 25; attempt++) {
    if (find.text(label).hitTestable().evaluate().isNotEmpty) return;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
  fail('Could not reveal $label through scrolling');
}

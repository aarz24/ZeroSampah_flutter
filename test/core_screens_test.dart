import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/features/leaderboard/leaderboard_screen.dart';
import 'package:zerosampah_flutter/features/challenges/weekly_challenge_widget.dart';
import 'package:zerosampah_flutter/core/widgets/page_layout.dart';
import 'package:zerosampah_flutter/features/ai_scan/ai_scan_sort_screen.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_hub_screen.dart';
import 'package:zerosampah_flutter/features/operator/operator_scan_screen.dart';
import 'package:zerosampah_flutter/features/operator/operator_dashboard_screen.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/home/impact_dashboard.dart';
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
          entry.key == 'Peringkat') {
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
      expect(
        find.text('0.65 kg - Rp2.730 - 13 poin (estimasi)'),
        findsOneWidget,
      );
      await revealText(tester, 'Lanjut buat tiket setoran');
      await tester.tap(find.text('Lanjut buat tiket setoran'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DepositHubScreen>(find.byType(DepositHubScreen))
            .initialDropPointId,
        destination.id,
      );
      final field = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Botol Plastik PET (kg)',
      );
      await tester.scrollUntilVisible(
        field,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<TextField>(field).controller!.text, '0.65');
      await revealText(
        tester,
        'Berat dan nilai akhir ditentukan setelah penimbangan operator.',
      );
      expect(find.textContaining('Estimasi Rp3.705'), findsOneWidget);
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

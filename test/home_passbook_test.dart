import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/home/impact_dashboard.dart';
import 'package:zerosampah_flutter/features/home/user_stats_service.dart';
import 'package:zerosampah_flutter/features/rewards/rewards_screen.dart';

const _scalePrint = 'assets/images/setoran-scale.webp';

void main() {
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  /// Pumps Beranda and runs [body] with the resident's impact figures. The
  /// container is disposed inside the test so provider timers do not outlive it.
  Future<void> withDashboard(
    WidgetTester tester,
    Future<void> Function(PersonalImpactStats stats) body, {
    Size size = const Size(390, 844),
    double textScale = 1,
    ValueChanged<int>? onNavigate,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: ImpactDashboard(onNavigate: onNavigate),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await body(container.read(personalImpactProvider).requireValue);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  }

  String savings(PersonalImpactStats s) =>
      'Tabungan sampah, ${formatRupiah(s.rupiahBalance)}';
  String points(PersonalImpactStats s) =>
      'Saldo poin, ${formatPoints(s.pointsBalance)}';

  testWidgets('the passbook reads the weight, savings and points aloud', (
    tester,
  ) async {
    // The test font sets every glyph one em wide, so give the figure room
    // to sit beside the print.
    await withDashboard(tester, size: const Size(700, 900), (stats) async {
      final weight = formatKg(stats.totalDivertedKg);
      expect(
        find.bySemanticsLabel(
          'Berat terverifikasi, $weight, dari ${stats.depositsCount} setoran',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(savings(stats)), findsOneWidget);
      expect(find.bySemanticsLabel(points(stats)), findsOneWidget);
      expect(find.byTooltip('Cara menghitung'), findsOneWidget);
      expect(find.image(const AssetImage(_scalePrint)), findsOneWidget);
      final assets = await tester.runAsync(
        () => AssetManifest.loadFromAssetBundle(rootBundle),
      );
      expect(assets!.listAssets(), contains(_scalePrint));
    });
  });

  testWidgets('savings open Setor QR and points open the reward catalog', (
    tester,
  ) async {
    int? tab;
    await withDashboard(tester, onNavigate: (i) => tab = i, (stats) async {
      await tester.tap(find.bySemanticsLabel(savings(stats)));
      await tester.pumpAndSettle();
      expect(tab, 2);

      await tester.tap(find.bySemanticsLabel(points(stats)));
      await tester.pumpAndSettle();
      expect(find.byType(RewardsScreen), findsOneWidget);
    });
  });

  testWidgets('enlarged text drops the print and keeps every figure', (
    tester,
  ) async {
    await withDashboard(tester, size: const Size(320, 640), textScale: 2, (
      stats,
    ) async {
      expect(find.image(const AssetImage(_scalePrint)), findsNothing);
      expect(find.text('Berat terverifikasi'), findsOneWidget);
      for (final label in [savings(stats), points(stats)]) {
        final entry = find.bySemanticsLabel(label);
        await tester.ensureVisible(entry);
        await tester.pumpAndSettle();
        expect(entry.hitTestable(), findsOneWidget);
      }
    });
  });
}

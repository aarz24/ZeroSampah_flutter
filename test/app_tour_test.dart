import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/data/demo_scenario_controller.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/home/home_screen.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/tour/app_tour_provider.dart';
import 'package:zerosampah_flutter/features/tour/widgets/app_help_sheet.dart';
import 'package:zerosampah_flutter/features/tour/widgets/app_tour_dock.dart';
import 'package:zerosampah_flutter/features/tour/widgets/help_action_button.dart';

void main() {
  setUp(() {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(dotenv.clean);

  test('appTourProvider advances, syncs tabs, switches demo roles, and closes cleanly', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(appTourProvider.notifier);
    expect(container.read(appTourProvider).active, isFalse);

    notifier.start();
    var state = container.read(appTourProvider);
    expect(state.active, isTrue);
    expect(state.mode, TourMode.warga);
    expect(state.stepIndex, 0);
    expect(state.steps.length, 5);

    notifier.next();
    expect(container.read(appTourProvider).stepIndex, 1);
    notifier.previous();
    expect(container.read(appTourProvider).stepIndex, 0);

    notifier.syncWithTab(3);
    expect(container.read(appTourProvider).stepIndex, 3);
    expect(container.read(appTourProvider).currentStep.tabLabel, 'Peta');

    // Cross-role handoff into Operator tour in Demo Mode.
    notifier.start(mode: TourMode.operator);
    state = container.read(appTourProvider);
    expect(state.active, isTrue);
    expect(state.mode, TourMode.operator);
    expect(state.steps.length, 3);
    expect(container.read(userRoleProvider), AppUserRole.operatorDropPoint);

    // Stepping past final step closes the tour.
    notifier.goToStep(2);
    expect(container.read(appTourProvider).isLast, isTrue);
    notifier.next();
    expect(container.read(appTourProvider).active, isFalse);

    // Demo scenario reset closes any active tour.
    notifier.start(mode: TourMode.warga, stepIndex: 2);
    expect(container.read(appTourProvider).active, isTrue);
    container
        .read(demoScenarioControllerProvider.notifier)
        .resetToJudgeDemoPreset();
    expect(container.read(appTourProvider).active, isFalse);
  });

  testWidgets(
    'Bantuan sheet launches full Warga 5-step tour and hands off to Operator 3-step tour',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (_) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(offlineDemo: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );

      // Open Bantuan sheet from top AppBar.
      expect(find.byType(HelpActionButton), findsOneWidget);
      await tester.tap(find.byTooltip('Bantuan dan tur fitur'));
      await tester.pumpAndSettle();

      expect(find.byType(AppHelpSheet), findsOneWidget);
      expect(find.text('Bantuan & panduan'), findsOneWidget);
      expect(find.text('Alur kerja ZeroSampah'), findsOneWidget);
      expect(find.text('Mulai tur interaktif'), findsOneWidget);

      // Expand one FAQ item inside sheet to confirm interactive accordion works.
      final faqQuestion = find.text(
        'Mengapa saldo poin baru masuk setelah ditimbang petugas?',
      );
      await tester.ensureVisible(faqQuestion);
      await tester.tap(faqQuestion);
      await tester.pumpAndSettle();
      expect(find.textContaining('berat aktual timbangan petugas'), findsOneWidget);

      // Scroll back up to launch CTA and start Warga interactive tour.
      final startTourBtn = find.text('Mulai tur interaktif');
      await tester.ensureVisible(startTourBtn);
      await tester.tap(startTourBtn);
      await tester.pumpAndSettle();

      expect(find.byType(AppHelpSheet), findsNothing);
      expect(find.byType(AppTourDock), findsOneWidget);
      expect(container.read(tabIndexProvider), 0);
      expect(find.text(kWargaTourSteps[0].title), findsOneWidget);

      // Step through all 5 Warga tabs live.
      for (var step = 1; step < kWargaTourSteps.length; step++) {
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(container.read(tabIndexProvider), kWargaTourSteps[step].tabIndex);
        expect(find.text(kWargaTourSteps[step].title), findsOneWidget);
      }

      // Go back one step then forward again to verify Previous button.
      await tester.tap(find.text('Sebelumnya'));
      await tester.pumpAndSettle();
      expect(container.read(tabIndexProvider), 3);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(container.read(tabIndexProvider), 4);

      // On the final Warga step in Demo Mode, hand off directly to Operator tour.
      expect(find.text('Tur Operator'), findsOneWidget);
      await tester.tap(find.text('Tur Operator'));
      await tester.pumpAndSettle();

      expect(container.read(userRoleProvider), AppUserRole.operatorDropPoint);
      expect(container.read(tabIndexProvider), 0);
      expect(find.text(kOperatorTourSteps[0].title), findsOneWidget);

      // Step through all 3 Operator steps and finish.
      for (var step = 1; step < kOperatorTourSteps.length; step++) {
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(
          container.read(tabIndexProvider),
          kOperatorTourSteps[step].tabIndex,
        );
        expect(find.text(kOperatorTourSteps[step].title), findsOneWidget);
      }

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(container.read(appTourProvider).active, isFalse);
      expect(find.text(kOperatorTourSteps.last.title), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'desktop feature jump syncs with manual tab taps and Escape closes tour',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (_) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(offlineDemo: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );

      // Open Bantuan and jump directly to Peta step.
      await tester.tap(find.text('Bantuan'));
      await tester.pumpAndSettle();
      final petaJump = find.text(kWargaTourSteps[3].title);
      await tester.ensureVisible(petaJump);
      await tester.tap(petaJump);
      await tester.pumpAndSettle();

      expect(container.read(tabIndexProvider), 3);
      expect(container.read(appTourProvider).stepIndex, 3);

      // Manually tap Setor QR tab in bottom navbar -> tour syncs to step 2.
      await tester.tap(find.text('Setor QR').last);
      await tester.pumpAndSettle();
      expect(container.read(tabIndexProvider), 2);
      expect(container.read(appTourProvider).stepIndex, 2);

      // Press Escape -> tour dock closes cleanly.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(container.read(appTourProvider).active, isFalse);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    '320dp high contrast at 200% text scale renders Bantuan button, sheet, and tour dock without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentLocationProvider.overrideWith(
              (_) async => kPurwokertoFallbackPosition,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.highContrast,
            home: const HomeScreen(offlineDemo: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Help button collapses cleanly to IconButton on 320dp / 200%, and
      // BrandLogo stays a crisp 28dp mark without stretching horizontally.
      final helpIcon = find.byTooltip('Bantuan dan tur fitur');
      expect(helpIcon, findsOneWidget);
      expect(find.text('Bantuan'), findsNothing);
      final logoSize = tester.getSize(find.byType(BrandLogo));
      expect(logoSize.width, lessThanOrEqualTo(32));
      expect(tester.takeException(), isNull);

      await tester.tap(helpIcon);
      await tester.pumpAndSettle();
      expect(find.byType(AppHelpSheet), findsOneWidget);
      expect(tester.takeException(), isNull);

      final startBtn = find.text('Mulai tur interaktif');
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(find.text(kWargaTourSteps[0].title), findsOneWidget);
      expect(tester.takeException(), isNull);

      final nextBtn = find.text('Lanjut');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text(kWargaTourSteps[1].title), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}

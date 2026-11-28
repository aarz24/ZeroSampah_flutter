import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerosampah_flutter/core/accessibility/accessibility_settings_provider.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/core/data/demo_scenario_controller.dart';
import 'package:zerosampah_flutter/core/services/points_ledger_service.dart';
import 'package:zerosampah_flutter/features/ai_chat/gemini_service.dart';
import 'package:zerosampah_flutter/features/ai_scan/scan_models.dart';
import 'package:zerosampah_flutter/features/challenges/weekly_challenge_service.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/events/event_service.dart';
import 'package:zerosampah_flutter/features/home/home_screen.dart';
import 'package:zerosampah_flutter/features/home/user_stats_service.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/reports/report_service.dart';
import 'package:zerosampah_flutter/main.dart';

void main() {
  setUp(() {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(dotenv.clean);

  test(
    'reset restores the judge scenario after a complete transaction loop',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final ticket = container
          .read(depositsProvider)
          .firstWhere((t) => t.status == DepositStatus.pending);
      await container
          .read(depositsProvider.notifier)
          .verifyTicketByQr(
            qrToken: ticket.qrToken,
            actualWeights: {WasteStreamCategory.plastikPet: 2.4},
            simulateAsOperator: true,
          );
      await container
          .read(pointsLedgerProvider.notifier)
          .redeem('v_gopay_10', idempotencyKey: 'demo-test');
      expect(container.read(pointsBalanceProvider), 133);
      container
          .read(selectedCommunityProvider.notifier)
          .select(demoCommunityId(1), 'Komunitas lain');
      await container
          .read(dropPointsProvider.notifier)
          .updatePrice(
            demoDropPointId(5),
            WasteStreamCategory.plastikPet,
            9000,
          );
      await container
          .read(scanHistoryProvider.notifier)
          .recordResult(SmartSortScanResult.demo());
      container
          .read(chatMessagesProvider.notifier)
          .addMessage(ChatMessage(text: 'Sampel percakapan', isUser: true));
      final event = container.read(eventsProvider).first;
      await container
          .read(eventsProvider.notifier)
          .joinEvent(event.id, 'demo-rina');
      final reportsBefore = await container.read(reportsProvider.future);
      await container
          .read(reportServiceProvider)
          .submitReport(
            userId: 'demo-rina',
            location: '-7.4353,109.2491',
            wasteType: 'Plastik',
            amount: 'Sedikit',
            imageUrl: 'data:image/jpeg;base64,AA==',
          );
      container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
      container.read(tabIndexProvider.notifier).set(2);
      container
          .read(accessibilitySettingsProvider.notifier)
          .update(highContrast: true);

      container
          .read(demoScenarioControllerProvider.notifier)
          .resetToJudgeDemoPreset();

      expect(container.read(pointsBalanceProvider), 185);
      expect(container.read(pointsLedgerProvider).vouchers, isEmpty);
      expect(container.read(userRoleProvider), AppUserRole.warga);
      expect(container.read(userProfileProvider).id, 'demo-rina');
      expect(
        container.read(userProfileProvider).communityId,
        demoCommunityId(2),
      );
      expect(container.read(tabIndexProvider), 0);
      expect(
        container.read(accessibilitySettingsProvider).highContrast,
        isTrue,
      );
      expect(container.read(chatMessagesProvider), isEmpty);
      expect(container.read(scanHistoryProvider), isEmpty);
      expect(
        container.read(eventsProvider).first.isJoined('demo-rina'),
        isFalse,
      );
      expect(
        (await container.read(reportsProvider.future)).length,
        reportsBefore.length,
      );
      final pending = container
          .read(depositsProvider)
          .where((t) => t.status == DepositStatus.pending)
          .single;
      expect(pending.qrToken, isNot(ticket.qrToken));
      expect(pending.items.single.estimatedWeightKg, 2.4);
      expect(
        pending.expiresAt.difference(pending.createdAt),
        const Duration(hours: 24),
      );
      final points = await container.read(dropPointsProvider.future);
      expect(
        points
            .firstWhere((p) => p.id == demoDropPointId(5))
            .pricePerKg[WasteStreamCategory.plastikPet],
        3000,
      );
      final communities = await container.read(communityImpactProvider.future);
      final mine = communities.firstWhere((c) => c.id == demoCommunityId(2));
      final second = communities.firstWhere((c) => c.currentRank == 2);
      expect(mine.currentRank, 3);
      expect(
        second.totalCommunityKg - mine.totalCommunityKg,
        closeTo(1.5, .001),
      );
      container
          .read(demoScenarioControllerProvider.notifier)
          .resetToJudgeDemoPreset();
      expect(container.read(pointsBalanceProvider), 185);
    },
  );

  test('live mode cannot reset data', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final before = container.read(depositsProvider);
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    expect(
      () => container
          .read(demoScenarioControllerProvider.notifier)
          .resetToJudgeDemoPreset(),
      throwsStateError,
    );
    expect(container.read(depositsProvider), same(before));
    expect(container.read(demoScenarioControllerProvider), 0);
  });

  testWidgets(
    'demo opens without constructing Clerk and retains an accessible profile menu',
    (tester) async {
      var clerkBuilds = 0;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        DemoEntryApp(
          authenticatedAppBuilder: () {
            clerkBuilds++;
            return const SizedBox.shrink();
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Buku tabungan simulasi'), findsOneWidget);
      expect(find.text(UserProfile.demo.communityName!), findsOneWidget);
      expect(find.text('185 poin'), findsOneWidget);
      expect(find.text('1 tiket'), findsOneWidget);
      await tester.ensureVisible(find.text('Coba demo tanpa internet'));
      await tester.tap(find.text('Coba demo tanpa internet'));
      await tester.pumpAndSettle();
      expect(clerkBuilds, 0);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byTooltip('Profil dan skenario demo'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(container.read(pointsBalanceProvider), 185);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Profil dan skenario demo'));
      await tester.pumpAndSettle();
      expect(find.text('Reset ke Skenario Demo Juri'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/core/services/points_ledger_service.dart';
import 'package:zerosampah_flutter/features/ai_scan/scan_models.dart';
import 'package:zerosampah_flutter/features/challenges/weekly_challenge_service.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/home/user_stats_service.dart';

void main() {
  late ProviderContainer container;
  setUp(() {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    container = ProviderContainer();
  });
  tearDown(() {
    container.dispose();
    dotenv.clean();
  });
  WeeklyChallenge challenge(String id) =>
      container.read(weeklyChallengesProvider).firstWhere((c) => c.id == id);

  test('week boundary follows Monday WIB regardless of device timezone', () {
    expect(
      weekStart(DateTime.parse('2026-11-15T16:59:59Z')),
      DateTime.parse('2026-11-08T17:00:00Z'),
    );
    expect(
      weekStart(DateTime.parse('2026-11-15T17:00:00Z')),
      DateTime.parse('2026-11-15T17:00:00Z'),
    );
    expect(
      challengeWeekKey(DateTime.parse('2026-11-15T17:00:00Z')),
      '2026-11-16',
    );
  });
  test(
    'only distinct packaging scans count; fallback and oil do not qualify',
    () async {
      final history = container.read(scanHistoryProvider.notifier);
      await history.recordResult(SmartSortScanResult.fallback());
      expect(challenge('packaging').progress, 0);
      SmartSortScanResult scan(List<WasteStreamCategory> categories) =>
          SmartSortScanResult(
            items: categories
                .map(
                  (c) => DetectedWasteItem(
                    itemName: c.label,
                    category: c,
                    estimatedWeightKg: 1,
                  ),
                )
                .toList(),
            confidence: 90,
            summaryTip: 'Uji',
          );
      await history.recordResult(
        scan([
          WasteStreamCategory.plastikPet,
          WasteStreamCategory.plastikPet,
          WasteStreamCategory.minyakJelantah,
        ]),
      );
      expect(challenge('packaging').progress, 1);
      await expectLater(
        container.read(weeklyChallengeServiceProvider).claim('packaging'),
        throwsStateError,
      );
      await history.recordResult(
        scan([WasteStreamCategory.kertasKarton, WasteStreamCategory.kacaBotol]),
      );
      expect(challenge('packaging').eligible, true);
      final balance = container.read(pointsBalanceProvider);
      await container.read(weeklyChallengeServiceProvider).claim('packaging');
      expect(container.read(pointsBalanceProvider), balance + 40);
      await expectLater(
        container.read(weeklyChallengeServiceProvider).claim('packaging'),
        throwsStateError,
      );
      expect(container.read(pointsBalanceProvider), balance + 40);
    },
  );
  test(
    'food challenge counts actual verified food weight, not estimates or garden waste',
    () async {
      final deposits = container.read(depositsProvider.notifier);
      final food = await deposits.createTicket(
        dropPointId: demoDropPointId(1),
        items: [
          const DepositTicketItem(
            category: WasteStreamCategory.organikSisaMakanan,
            estimatedWeightKg: 20,
          ),
        ],
      );
      expect(challenge('food').progress, 0);
      await deposits.verifyTicketByQr(
        qrToken: food.qrToken,
        actualWeights: {WasteStreamCategory.organikSisaMakanan: 2},
        simulateAsOperator: true,
      );
      expect(challenge('food').progress, 2);
      expect(challenge('community').eligible, true);
      final balance = container.read(pointsBalanceProvider);
      await container.read(weeklyChallengeServiceProvider).claim('food');
      expect(container.read(pointsBalanceProvider), balance + 50);
    },
  );
}

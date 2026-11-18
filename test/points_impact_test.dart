import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/core/services/points_ledger_service.dart';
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
  test(
    'verified deposit updates points, personal impact, and community rank',
    () async {
      expect(container.read(pointsBalanceProvider), 185);
      final before = await container.read(personalImpactProvider.future);
      final beforeCommunity = (await container.read(
        communityImpactProvider.future,
      )).firstWhere((c) => c.id == demoCommunityId(2));
      expect(before.totalDivertedKg, 4.5);
      expect(beforeCommunity.currentRank, 3);
      final pending = container
          .read(depositsProvider)
          .firstWhere((t) => t.status == DepositStatus.pending);
      await container
          .read(depositsProvider.notifier)
          .verifyTicketByQr(
            qrToken: pending.qrToken,
            actualWeights: {WasteStreamCategory.plastikPet: 2.4},
            simulateAsOperator: true,
          );
      expect(container.read(pointsBalanceProvider), 233);
      final after = await container.read(personalImpactProvider.future);
      expect(after.totalDivertedKg, closeTo(6.9, .001));
      expect(after.rupiahBalance - before.rupiahBalance, 7200);
      final community = (await container.read(
        communityImpactProvider.future,
      )).firstWhere((c) => c.id == demoCommunityId(2));
      expect(community.currentRank, 2);
    },
  );
  test(
    'redemption debits exactly once, refuses insufficient balance and mismatched retry',
    () async {
      final ledger = container.read(pointsLedgerProvider.notifier);
      final requests = await Future.wait([
        ledger.redeem('v_gopay_10', idempotencyKey: 'one'),
        ledger.redeem('v_gopay_10', idempotencyKey: 'one'),
      ]);
      expect(requests[0].code, requests[1].code);
      expect(container.read(pointsBalanceProvider), 85);
      expect(
        (await ledger.redeem('v_gopay_10', idempotencyKey: 'one')).code,
        requests[0].code,
      );
      await expectLater(
        ledger.redeem('p_botol', idempotencyKey: 'new'),
        throwsStateError,
      );
      await expectLater(
        ledger.redeem('d_tanam_pohon', idempotencyKey: 'one'),
        throwsStateError,
      );
      expect(container.read(pointsBalanceProvider), 85);
      expect(
        container
            .read(pointsLedgerProvider)
            .entries
            .where((e) => e.source == 'reward_redeem'),
        hasLength(1),
      );
      expect(
        (await container.read(personalImpactProvider.future)).pointsBalance,
        85,
      );
    },
  );
  test(
    'validated event references are idempotent and live clients cannot mint points',
    () {
      final ledger = container.read(pointsLedgerProvider.notifier);
      for (var i = 0; i < 2; i++) {
        ledger.earnPoints(
          points: 10,
          source: 'waste_report',
          referenceId: 'report1',
          description: 'Laporan divalidasi',
        );
      }
      expect(container.read(pointsBalanceProvider), 195);
      dotenv.loadFromString(envString: 'DEMO_MODE=false');
      expect(
        () => ledger.earnPoints(
          points: 999,
          source: 'waste_report',
          referenceId: 'fake',
          description: 'fake',
        ),
        throwsStateError,
      );
    },
  );
}

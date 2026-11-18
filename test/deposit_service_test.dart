import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';

void main() {
  late ProviderContainer container;
  late DateTime now;
  setUp(() {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    now = DateTime.utc(2026, 11, 16, 8);
    container = ProviderContainer(
      overrides: [depositClockProvider.overrideWithValue(() => now)],
    );
  });
  tearDown(() {
    container.dispose();
    dotenv.clean();
  });
  const pet = WasteStreamCategory.plastikPet;
  const items = [DepositTicketItem(category: pet, estimatedWeightKg: 2.4)];
  test(
    'quotes and receipts use the same decimal weight and half-up rates',
    () async {
      final point = banyumasDropPoints.firstWhere(
        (p) => p.id == demoDropPointId(5),
      );
      final service = container.read(depositsProvider.notifier);
      final quote = point.estimate({pet: 0.335}, allowLocalRates: true)!;
      expect(quote.weightKg, 0.34);
      expect(quote.rupiah, 1020);
      expect(quote.points, 7);
      expect(
        point.estimate({pet: 1.005}, allowLocalRates: true)!.weightKg,
        1.01,
      );
      expect(
        point.estimate({pet: 1.0049999}, allowLocalRates: true)!.weightKg,
        1.00,
      );

      final ticket = await service.createTicket(
        dropPointId: point.id,
        items: const [
          DepositTicketItem(category: pet, estimatedWeightKg: 1.005),
        ],
      );
      expect(ticket.items.single.estimatedWeightKg, 1.01);
      await container
          .read(dropPointsProvider.notifier)
          .updatePrice(point.id, pet, 50);
      final updatedQuote = point.withPrice(pet, 50).estimate({
        pet: 0.57,
      }, allowLocalRates: true)!;
      expect(updatedQuote.rupiah, 29);
      final receipt = await service.verifyTicketByQr(
        qrToken: ticket.qrToken,
        actualWeights: {pet: 0.57},
        simulateAsOperator: true,
      );
      expect(receipt.totalRp, updatedQuote.rupiah);
      expect(receipt.totalPoints, updatedQuote.points);
      expect(receipt.totalCo2eKg, updatedQuote.co2eKg);
    },
  );
  test('ticket roundtrip uses once, preserves prices and impacts', () async {
    final service = container.read(depositsProvider.notifier);
    final ticket = await service.createTicket(
      dropPointId: demoDropPointId(5),
      items: items,
    );
    expect(
      ticket.expiresAt.difference(ticket.createdAt),
      const Duration(hours: 24),
    );
    expect((await service.lookupTicketByQr(ticket.qrToken)).id, ticket.id);
    await expectLater(
      service.verifyTicketByQr(
        qrToken: ticket.qrToken,
        actualWeights: {pet: 2.4},
      ),
      throwsA(isA<DepositException>()),
    );
    final verified = await service.verifyTicketByQr(
      qrToken: ticket.qrToken,
      actualWeights: {pet: 2.4},
      simulateAsOperator: true,
    );
    expect(verified.totalRp, 7200);
    expect(verified.totalPoints, 48);
    expect(verified.totalCo2eKg, closeTo(2.804, .001));
    await expectLater(
      service.verifyTicketByQr(
        qrToken: ticket.qrToken,
        actualWeights: {pet: 2.4},
        simulateAsOperator: true,
      ),
      throwsA(isA<DepositException>()),
    );
  });
  test(
    'expiry, malformed QR, invalid weight, duplicate categories are rejected',
    () async {
      final service = container.read(depositsProvider.notifier);
      final ticket = await service.createTicket(
        dropPointId: demoDropPointId(5),
        items: items,
      );
      now = now.add(const Duration(hours: 24));
      await expectLater(
        service.verifyTicketByQr(
          qrToken: ticket.qrToken,
          actualWeights: {pet: 2.4},
          simulateAsOperator: true,
        ),
        throwsA(isA<DepositException>()),
      );
      await expectLater(
        service.lookupTicketByQr('ZSDEP|DEMO|1|broken'),
        throwsA(isA<DepositException>()),
      );
      await expectLater(
        service.createTicket(
          dropPointId: demoDropPointId(5),
          items: [...items, ...items],
        ),
        throwsA(isA<DepositException>()),
      );
      await expectLater(
        service.createTicket(
          dropPointId: demoDropPointId(5),
          items: const [
            DepositTicketItem(category: pet, estimatedWeightKg: double.nan),
          ],
        ),
        throwsA(isA<DepositException>()),
      );
    },
  );
  test(
    'idempotency and changed operator price apply only to future verification',
    () async {
      final service = container.read(depositsProvider.notifier);
      final a = await service.createTicket(
        dropPointId: demoDropPointId(5),
        items: items,
        clientRequestId: 'retry',
      );
      final b = await service.createTicket(
        dropPointId: demoDropPointId(5),
        items: items,
        clientRequestId: 'retry',
      );
      expect(a.id, b.id);
      await container
          .read(dropPointsProvider.notifier)
          .updatePrice(demoDropPointId(5), pet, 3500);
      final result = await service.verifyTicketByQr(
        qrToken: a.qrToken,
        actualWeights: {pet: 2.4},
        simulateAsOperator: true,
      );
      expect(result.totalRp, 8400);
      container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
      expect(
        container.read(depositsProvider).firstWhere((t) => t.id == a.id).status,
        DepositStatus.verified,
      );
    },
  );
  test('live backend absence never creates a fake successful ticket', () async {
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    container
        .read(authenticatedUserProfileProvider.notifier)
        .update(const UserProfile(id: 'user_1', name: 'Rina', email: ''));
    await expectLater(
      container
          .read(depositsProvider.notifier)
          .createTicket(dropPointId: demoDropPointId(5), items: items),
      throwsA(isA<DepositException>()),
    );
    expect(container.read(depositsProvider), isEmpty);
  });
}

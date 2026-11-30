import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/operator/operator_scan_screen.dart';

void main() {
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  Future<ProviderContainer> pumpCounter(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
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
          home: const OperatorScanScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  /// Scrolls the lazy page until [finder] is built, then into view.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final page = find.byType(Scrollable).first;
    if (finder.evaluate().isEmpty) {
      tester.state<ScrollableState>(page).position.jumpTo(0);
      await tester.pumpAndSettle();
    }
    for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
      await tester.drag(page, const Offset(0, -240));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the counter ledger counts the queue and its estimate', (
    tester,
  ) async {
    final container = await pumpCounter(tester);
    final pending = container
        .read(depositsProvider)
        .where((t) => t.status == DepositStatus.pending)
        .toList();
    final kg = pending.fold<double>(0, (n, t) => n + t.totalEstimatedWeightKg);
    expect(find.text('Pindai tiket warga'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Antrean, ${pending.length} tiket'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Perkiraan, ${formatKg(kg)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Hari ini, 0 ditimbang'), findsOneWidget);
    expect(find.text(UserProfile.demo.managedDropPointName!), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a queued ticket opens the weigh-in with a live receipt', (
    tester,
  ) async {
    await pumpCounter(tester);
    final row = find.bySemanticsLabel(
      RegExp('^Timbang setoran ${UserProfile.demo.name},'),
    );
    await reveal(tester, row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(WeightVerificationScreen), findsOneWidget);
    expect(find.text('TIKET WARGA'), findsOneWidget);

    final field = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(field).controller!.text, '2,40');
    final receipt = find.bySemanticsLabel(
      'Saldo warga Rp7.200, poin warga 48 poin',
    );
    await reveal(tester, receipt);
    expect(receipt, findsOneWidget);

    final step = find.text('+0,5 kg');
    await reveal(tester, step);
    await tester.tap(step);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field).controller!.text, '2,90');
    expect(
      find.bySemanticsLabel('Saldo warga Rp8.700, poin warga 58 poin'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('enlarged text keeps the counter readable without the print', (
    tester,
  ) async {
    await pumpCounter(tester, size: const Size(320, 640), textScale: 2);
    expect(
      find.image(const AssetImage('assets/images/setor-counter.webp')),
      findsNothing,
    );
    expect(find.text('Meja timbang'), findsOneWidget);
    final open = find.text('Buka kamera pemindai');
    await reveal(tester, open);
    expect(open.hitTestable(), findsOneWidget);
    final row = find.bySemanticsLabel(RegExp('^Timbang setoran '));
    await reveal(tester, row);
    expect(row, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

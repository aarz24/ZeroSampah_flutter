import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/services/points_ledger_service.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/rewards/rewards_screen.dart';
import 'package:zerosampah_flutter/features/rewards/rewards_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, asset) in [
      (AppTheme.fontFamily, 'PlusJakartaSans.ttf'),
      ('DM Serif Text', 'DMSerifText-Regular.ttf'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$asset'))).load();
    }
  });
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  final gopay = rewardCatalog.firstWhere((r) => r.id == 'v_gopay_10');
  final badge = rewardCatalog.firstWhere((r) => r.id == 'b_eco_warrior');

  testWidgets('wide catalog keeps paired redemption actions aligned', (
    tester,
  ) async {
    final tree = rewardCatalog.firstWhere((r) => r.id == 'd_tanam_pohon');
    await openRewards(
      tester,
      ProviderContainer(
        overrides: [
          rewardsCatalogProvider.overrideWith((_) async => [gopay, tree]),
        ],
      ),
      size: const Size(1280, 840),
    );
    Rect action(Reward reward) => tester.getRect(
      find.descendant(
        of: find.byKey(ValueKey(reward.id)),
        matching: find.text('Tukar sekarang'),
      ),
    );
    expect(action(tree).right, lessThan(action(gopay).left));
    expect(action(tree).bottom, closeTo(action(gopay).bottom, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('category filters and point shortfalls fit 320dp at 200%', (
    tester,
  ) async {
    await openRewards(
      tester,
      ProviderContainer(
        overrides: [
          rewardsCatalogProvider.overrideWith((_) async => [gopay, badge]),
        ],
      ),
      size: const Size(320, 640),
      enlargeText: true,
    );
    await tapLabel(tester, RewardCategory.badge.label);
    await reveal(tester, find.text(badge.title));
    expect(find.text(gopay.title), findsNothing);
    await reveal(tester, find.textContaining('15 poin'));
    expect(find.text('Tukar sekarang'), findsNothing);
    await tapLabel(tester, 'Semua');
    await reveal(tester, find.text(gopay.title));
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmed redemption updates points, wallet and history', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        rewardsCatalogProvider.overrideWith((_) async => [gopay]),
      ],
    );
    await openRewards(
      tester,
      container,
      size: const Size(320, 640),
      enlargeText: true,
    );
    await tapLabel(tester, 'Tukar sekarang');
    await tapLabel(tester, 'Batal');
    expect(container.read(pointsLedgerProvider).balance, 185);
    await tapLabel(tester, 'Tukar sekarang');
    await tapLabel(tester, 'Tukar poin');
    expect(find.text('Penukaran berhasil'), findsOneWidget);
    final ledger = container.read(pointsLedgerProvider);
    expect(ledger.balance, 85);
    final voucher = ledger.vouchers.single;
    expect(voucher.rewardId, gopay.id);
    await tapLabel(tester, 'Selesai');
    await tapLabel(tester, 'Voucher saya');
    await reveal(tester, find.text(voucher.code));
    final copy = find.byTooltip('Salin kode');
    await reveal(tester, copy);
    String? copiedText;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copiedText, voucher.code);
    expect(find.text('Kode disalin ke papan klip'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Riwayat poin');
    final debit = ledger.entries.singleWhere(
      (e) => e.source == 'reward_redeem',
    );
    await reveal(tester, find.text(debit.description));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed redemption can retry using the same request key', (
    tester,
  ) async {
    final ledger = DelayedLedger();
    final container = ProviderContainer(
      overrides: [
        pointsLedgerProvider.overrideWith(() => ledger),
        rewardsCatalogProvider.overrideWith((_) async => [gopay]),
      ],
    );
    await openRewards(tester, container);
    await tapLabel(tester, 'Tukar sekarang');
    await tester.tap(find.text('Tukar poin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ledger.requestedKeys, hasLength(1));
    expect(container.read(pointsLedgerProvider).vouchers, isEmpty);
    final busyAction = find.widgetWithText(TextButton, 'Sedang menukar…');
    expect(tester.widget<TextButton>(busyAction).onPressed, isNull);
    ledger.firstAttempt.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(container.read(pointsLedgerProvider).balance, 185);
    await tapLabel(tester, 'Tukar sekarang');
    await tapLabel(tester, 'Tukar poin');
    expect(ledger.requestedKeys, [
      ledger.requestedKeys.first,
      ledger.requestedKeys.first,
    ]);
    expect(container.read(pointsLedgerProvider).vouchers, hasLength(1));
    expect(find.text('Penukaran berhasil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('live catalog error can retry to the server catalog', (
    tester,
  ) async {
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    var attempts = 0;
    const liveReward = Reward(
      id: 'new-listed-reward',
      title: 'Tas kebun komunitas',
      pointsCost: 70,
      category: RewardCategory.eco,
      description: 'Tas untuk membawa hasil kebun.',
      emoji: '🛍',
    );
    final container = ProviderContainer(
      overrides: [
        pointsLedgerProvider.overrideWith(FundedLedger.new),
        rewardsCatalogProvider.overrideWith((_) async {
          if (++attempts == 1) throw StateError('offline');
          return [liveReward];
        }),
      ],
    );
    await openRewards(tester, container);
    expect(find.text('Tukar sekarang'), findsNothing);
    expect(find.text(gopay.title), findsNothing);
    await tapLabel(tester, 'Coba lagi');
    await reveal(tester, find.text(liveReward.title));
    expect(find.text(gopay.title), findsNothing);
    await tapLabel(tester, 'Tukar sekarang');
    expect(find.text('Tukar poin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> openRewards(
  WidgetTester tester,
  ProviderContainer container, {
  Size size = const Size(390, 844),
  bool enlargeText = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: enlargeText ? AppTheme.highContrast : AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(enlargeText ? 2 : 1),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const RewardsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    final vertical = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
        )
        .last;
    final position = tester.state<ScrollableState>(vertical).position;
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 240, scrollable: vertical);
    }
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  await reveal(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

class DelayedLedger extends PointsLedgerService {
  final firstAttempt = Completer<RewardVoucher>();
  final requestedKeys = <String>[];

  @override
  Future<RewardVoucher> redeem(
    String rewardId, {
    required String idempotencyKey,
  }) {
    requestedKeys.add(idempotencyKey);
    if (requestedKeys.length == 1) return firstAttempt.future;
    return super.redeem(rewardId, idempotencyKey: idempotencyKey);
  }
}

class FundedLedger extends PointsLedgerService {
  @override
  PointsLedgerState build() => const PointsLedgerState(serverBalance: 185);
}

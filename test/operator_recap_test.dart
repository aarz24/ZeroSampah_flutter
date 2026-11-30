import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_models.dart';
import 'package:zerosampah_flutter/features/deposit/deposit_service.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_service.dart';
import 'package:zerosampah_flutter/features/operator/operator_dashboard_screen.dart';
import 'package:zerosampah_flutter/features/operator/widgets/counter_palette.dart';

void main() {
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  final managed = UserProfile.demo.managedDropPointId!;

  /// Weighs the waiting demo ticket (2,4 kg PET) and one mixed delivery at
  /// the operator's own drop-point.
  Future<void> weighDay(ProviderContainer container) async {
    final deposits = container.read(depositsProvider.notifier);
    final waiting = container
        .read(depositsProvider)
        .firstWhere((t) => t.status == DepositStatus.pending);
    await deposits.verifyTicketByQr(
      qrToken: waiting.qrToken,
      actualWeights: {
        for (final i in waiting.items) i.category: i.estimatedWeightKg,
      },
      simulateAsOperator: true,
    );
    final mixed = await deposits.createTicket(
      dropPointId: managed,
      items: const [
        DepositTicketItem(
          category: WasteStreamCategory.kertasKarton,
          estimatedWeightKg: 3,
        ),
        DepositTicketItem(
          category: WasteStreamCategory.kacaBotol,
          estimatedWeightKg: 1.5,
        ),
        DepositTicketItem(
          category: WasteStreamCategory.logamKaleng,
          estimatedWeightKg: .8,
        ),
      ],
    );
    await deposits.verifyTicketByQr(
      qrToken: mixed.qrToken,
      actualWeights: const {
        WasteStreamCategory.kertasKarton: 3.2,
        WasteStreamCategory.kacaBotol: 1.5,
        WasteStreamCategory.logamKaleng: .8,
      },
      simulateAsOperator: true,
    );
  }

  Future<ProviderContainer> pumpRecap(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool weighed = true,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
    if (weighed) await tester.runAsync(() => weighDay(container));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const OperatorDashboardScreen(),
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

  testWidgets('the day book totals the weigh-ins and splits them by material', (
    tester,
  ) async {
    await pumpRecap(tester);
    expect(find.text('Operasional hari ini'), findsOneWidget);
    expect(find.text('REKAP HARIAN'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/banyumas-passbook.webp')),
      findsOneWidget,
    );
    // 2,4 kg PET + 3,2 kg paper, 1,5 kg glass and 0,8 kg cans.
    expect(find.bySemanticsLabel('Setoran, 2 tiket'), findsOneWidget);
    expect(find.bySemanticsLabel('Berat, 7,9 kg'), findsOneWidget);
    expect(find.bySemanticsLabel('Disalurkan, Rp16.750'), findsOneWidget);

    final bar = find.bySemanticsLabel(
      'Komposisi 7,90 kg, Kertas dan Karton 41 persen, '
      'Botol Plastik PET 30 persen, Botol Kaca 19 persen, '
      'Logam dan Kaleng 10 persen',
    );
    await reveal(tester, bar);
    expect(bar, findsOneWidget);
    // The bar is drawn: full-height segments in weight order and proportion.
    final segments = find.descendant(
      of: bar,
      matching: find.byType(ColoredBox),
    );
    expect(segments, findsNWidgets(4));
    final widths = [
      for (var i = 0; i < 4; i++) tester.getSize(segments.at(i)).width,
    ];
    for (var i = 0; i < 4; i++) {
      expect(tester.getSize(segments.at(i)).height, 16);
    }
    final drawn = widths.reduce((a, b) => a + b);
    for (final (i, kg) in [3.2, 2.4, 1.5, .8].indexed) {
      expect(widths[i] / drawn, closeTo(kg / 7.9, .01));
    }
    expect(
      tester.widget<ColoredBox>(segments.first).color,
      WasteStreamCategory.kertasKarton.color,
    );
    final swatches = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == 10 && w.height == 10,
    );
    expect(swatches, findsNWidgets(4));
    expect(find.text('7,90 kg dari 2 setoran terverifikasi.'), findsOneWidget);
    for (final (label, kg, share) in [
      ('Kertas dan Karton', '3,20 kg', '41%'),
      ('Botol Plastik PET', '2,40 kg', '30%'),
      ('Botol Kaca', '1,50 kg', '19%'),
      ('Logam dan Kaleng', '0,80 kg', '10%'),
    ]) {
      final row = find
          .ancestor(of: find.text(share), matching: find.byType(MergeSemantics))
          .first;
      await reveal(tester, row);
      expect(
        find.descendant(of: row, matching: find.text(label)),
        findsOneWidget,
      );
      expect(find.descendant(of: row, matching: find.text(kg)), findsOneWidget);
    }
    expect(find.text('Belum ada setoran hari ini'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a quiet day shows the empty intake and zero totals', (
    tester,
  ) async {
    await pumpRecap(tester, weighed: false);
    expect(find.bySemanticsLabel('Setoran, 0 tiket'), findsOneWidget);
    expect(find.bySemanticsLabel('Berat, 0,0 kg'), findsOneWidget);
    expect(find.bySemanticsLabel('Disalurkan, Rp0'), findsOneWidget);
    final empty = find.text('Belum ada setoran hari ini');
    await reveal(tester, empty);
    expect(find.text('Berat terverifikasi per bahan.'), findsOneWidget);
    expect(
      find.text('Setoran terverifikasi akan masuk ke rekap lokasi ini.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'^Komposisi \d')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a rate edit checks the range and saves the new rate', (
    tester,
  ) async {
    final container = await pumpRecap(tester, weighed: false);
    final edit = find.byTooltip('Ubah harga Botol Plastik PET');
    await reveal(tester, edit);
    expect(find.text('Rp3.000/kg'), findsOneWidget);
    await tester.tap(edit);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Harga Botol Plastik PET'),
      ),
      findsOneWidget,
    );
    expect(find.text('Tarif sekarang Rp3.000/kg'), findsOneWidget);
    final field = find.byType(TextFormField);
    await tester.enterText(field, '20000000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Isi harga 0 sampai 10.000.000.'), findsOneWidget);

    await tester.enterText(field, '3500');
    await tester.pump();
    expect(
      find.descendant(of: dialog, matching: find.text('Rp3.500/kg')),
      findsOneWidget,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(
      find.text('Harga Botol Plastik PET diperbarui ke Rp3.500/kg'),
      findsOneWidget,
    );
    final point = container
        .read(dropPointsProvider)
        .requireValue
        .firstWhere((p) => p.id == managed);
    expect(point.pricePerKg[WasteStreamCategory.plastikPet], 3500);
    await reveal(tester, edit);
    expect(find.text('Rp3.500/kg'), findsOneWidget);
    expect(find.text('Rp3.000/kg'), findsNothing);

    // Let the snack bar and the field controller's disposal run out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the demo picker moves the book to another drop-point', (
    tester,
  ) async {
    await pumpRecap(tester);
    final target = banyumasDropPoints.firstWhere((p) => p.id != managed);
    final change = find.bySemanticsLabel(
      'Drop-point simulasi, ${UserProfile.demo.managedDropPointName}',
    );
    expect(change, findsOneWidget);
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(
      find.text('Pilih lokasi yang rekap dan tarifnya ingin dilihat.'),
      findsOneWidget,
    );
    final selected = tester.widget<ListTile>(
      find.ancestor(
        of: find.text(UserProfile.demo.managedDropPointName!).last,
        matching: find.byType(ListTile),
      ),
    );
    expect(selected.selected, isTrue);
    await tester.tap(find.text(target.name));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(
      find.bySemanticsLabel('Drop-point simulasi, ${target.name}'),
      findsOneWidget,
    );
    // The weigh-ins belong to the operator's own point, not this one.
    expect(find.bySemanticsLabel('Setoran, 0 tiket'), findsOneWidget);
    final last = find.byTooltip(
      'Ubah harga ${target.acceptedCategories.last.label}',
    );
    await reveal(tester, last);
    expect(last, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    '320dp at 200% in high contrast drops the prints and stays usable',
    (tester) async {
      await pumpRecap(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.highContrast,
      );
      expect(
        find.image(const AssetImage('assets/images/banyumas-passbook.webp')),
        findsNothing,
      );
      expect(find.text('Rekap harian'), findsOneWidget);
      expect(find.text('REKAP HARIAN'), findsNothing);
      expect(find.bySemanticsLabel('Berat, 7,9 kg'), findsOneWidget);
      // One ink for every material, split by the gaps, and no colour legend.
      final bar = find.bySemanticsLabel(RegExp(r'^Komposisi \d'));
      await reveal(tester, bar);
      final ink = AppTheme.highContrast.extension<AppSemanticColors>()!;
      final segments = find.descendant(
        of: bar,
        matching: find.byType(ColoredBox),
      );
      expect(segments, findsNWidgets(4));
      for (final box in tester.widgetList<ColoredBox>(segments)) {
        expect(box.color, ink.textPrimary);
      }
      final share = find.text('41%');
      await reveal(tester, share);
      expect(share.hitTestable(), findsOneWidget);
      final swatch = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 10 && w.height == 10,
      );
      expect(swatch, findsNothing);
      expect(find.byType(CounterMaterialTile), findsNothing);
      final last = find.byTooltip('Ubah harga Minyak Jelantah');
      await reveal(tester, last);
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

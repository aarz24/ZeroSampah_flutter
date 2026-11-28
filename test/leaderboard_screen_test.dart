import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/community/community_hub_screen.dart';
import 'package:zerosampah_flutter/features/home/user_stats_service.dart';
import 'package:zerosampah_flutter/features/leaderboard/leaderboard_screen.dart';
import 'package:zerosampah_flutter/features/leaderboard/leaderboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, file) in [
      (AppTheme.fontFamily, 'PlusJakartaSans.ttf'),
      ('DM Serif Text', 'DMSerifText-Regular.ttf'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$file'))).load();
    }
  });
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  testWidgets('keyboard navigation keeps focus on the selected ranking tab', (
    tester,
  ) async {
    setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                TextButton(onPressed: () {}, child: const Text('Sebelum')),
                const Expanded(child: LeaderboardScreen(embedded: true)),
                TextButton(onPressed: () {}, child: const Text('Sesudah')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    FocusNode focusOf(String label) =>
        Focus.of(tester.element(find.text(label)));
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    focusOf('Sebelum').requestFocus();
    await tester.pump();
    await press(LogicalKeyboardKey.tab);
    expect(focusOf('Komunitas').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowRight);
    expect(focusOf('Warga individu').hasPrimaryFocus, isTrue);
    expect(find.textContaining('nama samaran'), findsOneWidget);
    await press(LogicalKeyboardKey.arrowRight);
    expect(focusOf('Komunitas').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(focusOf('Warga individu').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.home);
    expect(focusOf('Komunitas').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.end);
    expect(focusOf('Warga individu').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.tab);
    expect(focusOf('Sesudah').hasPrimaryFocus, isTrue);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(LogicalKeyboardKey.tab);
    expect(focusOf('Warga individu').hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(focusOf('Sebelum').hasPrimaryFocus, isTrue);
    await tester.tap(find.text('Warga individu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Komunitas'));
    await tester.pumpAndSettle();
    expect(focusOf('Komunitas').hasPrimaryFocus, isTrue);
    expect(find.textContaining('Berat setoran per 100 warga'), findsOneWidget);
  });

  testWidgets(
    'a podium place opens its metrics and confirms a membership change',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CommunityHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final winner = find.bySemanticsLabel(
        RegExp(r'^Peringkat 1, RT 04 RW 01 Bancarkembar, '),
      );
      expect(winner, findsOneWidget);
      expect(find.text('Bancarkembar'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Peringkat 3, .*Karangpucung, .*Komunitas saya'),
        ),
        findsOneWidget,
      );
      await tester.tap(winner);
      await tester.pumpAndSettle();
      expect(find.text('80,00 kg'), findsOneWidget);
      expect(find.text('120 warga'), findsOneWidget);
      expect(find.textContaining('CO₂e'), findsOneWidget);

      await tester.tap(find.text('Gabung komunitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Gabung komunitas'), findsOneWidget);
      await tester.tap(find.text('Gabung komunitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gabung'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tutup rincian'), findsNothing);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Peringkat 1, .*Bancarkembar, .*Komunitas saya'),
        ),
        findsOneWidget,
      );
      expect(find.text('Bancarkembar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a pending join disables submission and a failed join can retry in the same sheet',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      final gate = Completer<void>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            communityMembershipServiceProvider.overrideWith(
              (ref) => DelayedMembership(ref, gate),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LeaderboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bancarkembar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gabung komunitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gabung'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final sending = find.widgetWithText(FilledButton, 'Sedang bergabung…');
      expect(tester.widget<FilledButton>(sending).onPressed, isNull);
      gate.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(
        find.text('Komunitas belum berubah. Periksa koneksi dan coba lagi.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Gabung komunitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gabung'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tutup rincian'), findsNothing);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Peringkat 1, .*Bancarkembar, .*Komunitas saya'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'at 200% the full name, own rank shortcut and normalized score remain reachable',
    (tester) async {
      setViewport(tester, const Size(320, 640));
      final rows = [
        for (int rank = 4; rank >= 1; rank--)
          CommunityImpactStats(
            id: rank == 4 ? UserProfile.demo.communityId! : 'community-$rank',
            communityName: rank == 4
                ? 'RT 11 RW 02 Karangpucung'
                : 'Kelompok Pengelola Sampah Kampus Purwokerto $rank',
            currentRank: rank,
            memberCount: rank == 4 ? 0 : 100,
            totalCommunityKg: 8,
            totalCommunityCo2eKg: 2,
            organicKg: 3,
            activeHouseholds: 1,
            isDemo: rank == 4,
          ),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [communityImpactProvider.overrideWith((_) async => rows)],
          child: MaterialApp(
            theme: AppTheme.highContrast,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const LeaderboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final shortcut = find.text('Komunitas saya · #4');
      await tester.scrollUntilVisible(shortcut, 240);
      await tester.pumpAndSettle();
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      expect(find.text('RT 11 RW 02 Karangpucung'), findsOneWidget);
      expect(find.text('Peringkat 4 · Data simulasi'), findsOneWidget);
      expect(find.text('0,0 kg'), findsWidgets);
      await tester.ensureVisible(find.text('Perkiraan penduduk'));
      await tester.pumpAndSettle();
      expect(find.text('Gabung komunitas'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a failed community load can retry to an empty board; private aliases stay unmarked',
    (tester) async {
      setViewport(tester, const Size(1024, 768));
      var attempts = 0;
      var individualLoads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            communityImpactProvider.overrideWith((_) async {
              if (++attempts == 1) throw StateError('offline');
              return <CommunityImpactStats>[];
            }),
            leaderboardProvider.overrideWith((_) async {
              individualLoads++;
              return [
                for (var i = 0; i < 100; i++)
                  LeaderboardEntry(
                    userName: 'Warga $i',
                    points: 200 - i,
                    isDemo: i == 1,
                  ),
              ];
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LeaderboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(individualLoads, 0);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada komunitas'), findsOneWidget);
      await tester.tap(find.text('Warga individu'));
      await tester.pumpAndSettle();
      expect(individualLoads, 1);
      expect(find.textContaining('nama samaran'), findsOneWidget);
      expect(find.text('Simulasi'), findsOneWidget);
      expect(find.text('Kamu'), findsNothing);
      final last = find.bySemanticsLabel('Peringkat 100, Warga 99, 101 poin');
      expect(last, findsNothing);
      await tester.scrollUntilVisible(last, 500);
      await tester.pumpAndSettle();
      expect(last, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class DelayedMembership extends CommunityMembershipService {
  DelayedMembership(super.ref, this.firstAttempt);
  final Completer<void> firstAttempt;
  @override
  Future<void> join(String id, String name) =>
      firstAttempt.isCompleted ? super.join(id, name) : firstAttempt.future;
}

void setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

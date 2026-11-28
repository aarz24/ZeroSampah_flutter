import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/theme/app_theme.dart';
import 'package:zerosampah_flutter/features/home/home_screen.dart';

void main() {
  tearDown(dotenv.clean);

  test('role changes reset navigation and invalid indices are ignored', () {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(tabIndexProvider.notifier).set(4);
    expect(container.read(tabIndexProvider), 4);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
    expect(container.read(tabIndexProvider), 0);
    container.read(tabIndexProvider.notifier).set(4);
    expect(container.read(tabIndexProvider), 0);
    container.read(tabIndexProvider.notifier).set(2);
    expect(container.read(tabIndexProvider), 2);
  });

  for (final isOperator in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('navigation fits 360dp: operator=$isOperator, scale=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        int? selected;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                bottomNavigationBar: HomeNavigationBar(
                  isOperator: isOperator,
                  selectedIndex: 0,
                  pendingCount: 2,
                  onDestinationSelected: (index) => selected = index,
                ),
              ),
            ),
          ),
        );
        expect(
          find.byType(NavigationDestination),
          findsNWidgets(isOperator ? 3 : 5),
        );
        final lastLabel = find.text(isOperator ? 'Beranda Warga' : 'Komunitas');
        await tester.ensureVisible(lastLabel);
        await tester.pumpAndSettle();
        final paragraph = tester.renderObject<RenderParagraph>(lastLabel);
        expect(paragraph.didExceedMaxLines, isFalse);
        await tester.tap(lastLabel);
        expect(selected, isOperator ? 2 : 4);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'desktop navigation docks cleanly without stretching edge-to-edge ($isOperator)',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 840);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              bottomNavigationBar: HomeNavigationBar(
                isOperator: isOperator,
                selectedIndex: 0,
                pendingCount: 1,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        );
        final navShellRect = tester.getRect(find.byType(HomeNavigationBar));
        expect(navShellRect.height, lessThan(110));
        final barRect = tester.getRect(find.byType(NavigationBar));
        expect(barRect.width, lessThanOrEqualTo(680));
        expect(barRect.left, greaterThan(200));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('high contrast 320dp 200% navigation scrolls without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.highContrast,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            bottomNavigationBar: HomeNavigationBar(
              isOperator: false,
              selectedIndex: 2,
              pendingCount: 1,
              onDestinationSelected: (index) => selected = index,
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Komunitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Komunitas'));
    expect(selected, 4);
    expect(tester.takeException(), isNull);
  });
}

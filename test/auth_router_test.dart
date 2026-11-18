import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zerosampah_flutter/core/api/router.dart';

void main() {
  testWidgets('signed-out deep links never build the protected page', (
    tester,
  ) async {
    final session = ValueNotifier(false);
    var protectedBuilds = 0;
    final router = createAppRouter(
      sessionChanges: session,
      isSignedIn: () => session.value,
      initialLocation: '/home?tab=deposits',
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Sign in')),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) {
            protectedBuilds++;
            return const Scaffold(body: Text('Private account'));
          },
        ),
      ],
    );
    addTearDown(session.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(protectedBuilds, 0);
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('login and session loss refresh the current route', (
    tester,
  ) async {
    final session = ValueNotifier(false);
    final router = createAppRouter(
      sessionChanges: session,
      isSignedIn: () => session.value,
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Sign in')),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Private account')),
        ),
      ],
    );
    addTearDown(session.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    session.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Private account'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/home');

    router.go('/login');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/home');

    session.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Private account'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(tester.takeException(), isNull);
  });
}

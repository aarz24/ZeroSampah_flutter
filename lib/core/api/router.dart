import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';

GoRouter createAppRouter({
  required Listenable sessionChanges,
  required bool Function() isSignedIn,
  String initialLocation = '/login',
  List<RouteBase>? routes,
}) => GoRouter(
  initialLocation: initialLocation,
  refreshListenable: sessionChanges,
  redirect: (context, state) {
    final onLogin = state.matchedLocation == '/login';
    if (!isSignedIn()) return onLogin ? null : '/login';
    return onLogin ? '/home' : null;
  },
  routes:
      routes ??
      [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) =>
              const ClerkErrorListener(child: HomeScreen()),
        ),
      ],
);

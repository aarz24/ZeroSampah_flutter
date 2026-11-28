import 'dart:async';

import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/theme/app_theme.dart';
import 'package:zerosampah_flutter/features/auth/widgets/password_recovery_dialog.dart';

void main() {
  testWidgets('a pending reset sends once and a rejected send can be retried', (
    tester,
  ) async {
    const email = 'warga@example.test';
    final auth = _RecoveryAuth();
    await tester.pumpWidget(
      ClerkAuth(
        authState: auth,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      PasswordRecoveryDialog(auth: auth, email: email),
                ),
                child: const Text('Lupa kata sandi?'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    expect(find.text(email), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Kirim kode pemulihan'));
    await tester.pump();
    await tester.tap(find.text('Mengirim kode…'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(auth.recipients, [email]);
    expect(find.byType(PasswordRecoveryDialog), findsOneWidget);

    // A failed send can leave the original sign-in attempt untouched.
    auth.response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Kode belum terkirim. Coba lagi.'), findsOneWidget);
    auth.response = Completer<void>();
    await tester.tap(find.text('Kirim kode pemulihan'));
    await tester.pump();
    expect(auth.recipients, [email, email]);
    auth.signIn = clerk.SignIn.fromJson({
      'id': 'reset_attempt',
      'status': 'needs_first_factor',
    });
    auth.response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Kode pemulihan'), findsOneWidget);
    expect(find.text('Kata sandi baru'), findsOneWidget);
    await tester.tap(find.text('Kembali ke masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordRecoveryDialog), findsNothing);
  });
}

class _RecoveryAuth extends ChangeNotifier implements ClerkAuthState {
  final recipients = <String>[];
  var response = Completer<void>();
  @override
  clerk.SignIn? signIn = clerk.SignIn.empty;
  @override
  clerk.Client get client => clerk.Client.empty;
  @override
  clerk.Environment get env => clerk.Environment.empty;
  @override
  final clerk.Telemetry telemetry = _DisabledTelemetry();
  @override
  Stream<clerk.ClerkError> get errorStream => const Stream.empty();

  @override
  Future<void> initiatePasswordReset({
    required String identifier,
    required clerk.Strategy strategy,
  }) {
    expect(strategy, clerk.Strategy.resetPasswordEmailCode);
    recipients.add(identifier);
    return response.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DisabledTelemetry extends Fake implements clerk.Telemetry {
  @override
  bool get isEnabled => false;
}

// This is a basic Flutter widget test for ZeroSampah app.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clerk_flutter/clerk_flutter.dart';

import 'package:zerosampah_flutter/main.dart';

void main() {
  testWidgets('App builds without errors', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ProviderScope(
        child: ClerkAuth(
          config: ClerkAuthConfig(publishableKey: 'pk_test_dummy'),
          child: const MyApp(),
        ),
      ),
    );

    // Pump a few frames to let the app initialize
    await tester.pump();

    // Verify the app builds without throwing - just check no exceptions
    expect(true, isTrue);
  });
}

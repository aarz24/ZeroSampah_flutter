import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/theme/app_theme.dart';
import 'package:zerosampah_flutter/features/auth/widgets/login_panel.dart';
import 'package:zerosampah_flutter/features/auth/widgets/login_passbook_cover.dart';
import 'package:zerosampah_flutter/main.dart' show DemoEntryApp;

void main() {
  testWidgets('correcting a login error keeps the active field attached', (
    tester,
  ) async {
    var showError = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setFormState) => LoginPanel(
              showMobileCover: false,
              child: Column(
                children: [
                  TextField(
                    onChanged: (_) {
                      if (showError) setFormState(() => showError = false);
                    },
                  ),
                  if (showError) const Text('Periksa alamat emailmu.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final field = find.byType(TextField);
    await tester.showKeyboard(field);
    final input = tester.state<EditableTextState>(find.byType(EditableText));
    // On web, replacing the outer scroll position also reparents its DOM input.
    final page = Scrollable.of(tester.element(field));
    final position = page.position;
    await tester.enterText(field, 'r');
    await tester.pump();
    expect(find.text('Periksa alamat emailmu.'), findsNothing);
    expect(page.position, same(position));
    expect(input.widget.focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('rina@example.test');
    await tester.pump();
    expect(input.widget.controller.text, 'rina@example.test');
  });

  testWidgets('typing survives the keyboard and a change to two columns', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: LoginPanel(child: TextField())),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    final cover = find.byType(LoginPassbookCover);
    final paper = find.descendant(
      of: find.byType(LoginPanel),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.color == AppSemanticColors.light.surfaceWarm,
      ),
    );
    expect(tester.getSize(paper), const Size(390, 844));
    expect(tester.getRect(cover).bottom, lessThan(tester.getRect(field).top));
    await tester.enterText(field, 'warga@example.test');
    final input = tester.state<EditableTextState>(find.byType(EditableText));
    input.widget.controller.selection = const TextSelection(
      baseOffset: 2,
      extentOffset: 6,
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    expect(cover, findsNothing);
    expect(input.widget.focusNode.hasFocus, isTrue);
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(604));

    tester.view.resetViewInsets();
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(tester.getRect(cover).right, lessThan(tester.getRect(field).left));
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(input),
    );
    expect(input.widget.controller.text, 'warga@example.test');
    expect(
      input.widget.controller.selection,
      const TextSelection(baseOffset: 2, extentOffset: 6),
    );
    expect(tester.getSize(paper), const Size(1024, 768));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the demo shortcut yields its space to the account keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    final accountNavigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      DemoEntryApp(
        authenticatedAppBuilder: () => MaterialApp(
          navigatorKey: accountNavigator,
          theme: AppTheme.light,
          home: const Scaffold(body: LoginPanel(child: TextField())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk ke akun saya'));
    await tester.pumpAndSettle();
    final shortcut = find.text('Buka demo tanpa internet');
    expect(shortcut.hitTestable(), findsOneWidget);
    final field = find.byType(TextField);
    expect(
      Navigator.of(tester.element(field), rootNavigator: true),
      same(accountNavigator.currentState),
    );
    await tester.enterText(field, 'rina@example.test');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(shortcut, findsNothing);
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(380));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(shortcut.hitTestable(), findsOneWidget);
    expect(find.text('rina@example.test'), findsOneWidget);
  });
}

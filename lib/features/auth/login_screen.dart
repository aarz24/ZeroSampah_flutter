import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/ui_kit.dart';
import 'widgets/account_access_form.dart';
import 'widgets/login_panel.dart';
export 'widgets/login_panel.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    return Theme(
      data: theme.copyWith(
        extensions: [
          ...theme.extensions.values,
          ClerkThemeExtension(
            colors: ClerkThemeColors(
              background: colors.surfaceCard,
              altBackground: colors.surfaceTinted,
              borderSide: colors.textMuted,
              text: colors.textPrimary,
              icon: colors.textMuted,
              lightweightText: colors.textMuted,
              error: colors.danger,
              accent: colors.onSuccessContainer,
            ),
            stylesBuilder: (palette) =>
                _AccountTextStyles(palette, theme.textTheme),
          ),
        ],
      ),
      child: Scaffold(
        body: ClerkAuthBuilder(
          signedInBuilder: (_, _) => const LoginPanel(
            title: 'Membuka beranda…',
            showMobileCover: false,
            child: LinearProgressIndicator(),
          ),
          signedOutBuilder: (_, auth) => AccountAccessForm(auth: auth),
        ),
      ),
    );
  }
}

class _AccountTextStyles extends ClerkThemeStyles {
  _AccountTextStyles(this.palette, this.type) : super(colors: palette);
  final ClerkThemeColors palette;
  final TextTheme type;
  @override
  TextStyle get heading => type.titleMedium!;
  @override
  TextStyle get subheading => type.bodyMedium!;
  @override
  TextStyle get inputText => type.bodyLarge!;
  @override
  TextStyle get text => type.bodyMedium!;
  @override
  TextStyle get button => type.labelLarge!;
  @override
  TextStyle get clickableText =>
      type.labelLarge!.copyWith(color: palette.accent);
  @override
  TextStyle get error => type.bodySmall!.copyWith(color: palette.error);
}

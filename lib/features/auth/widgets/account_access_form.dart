import 'dart:ui' show SemanticsValidationResult;

import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
// The pinned Flutter SDK exposes its combined card publicly. Its panels keep
// account recovery, registration and additional factors inside the same flow.
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/authentication/clerk_forgotten_password_panel.dart';
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/authentication/clerk_sign_in_panel.dart';
// ignore: implementation_imports
import 'package:clerk_flutter/src/widgets/authentication/clerk_sign_up_panel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// Render the Google and Clerk marks shipped with clerk_flutter using its own
// bundled SVG renderer, including when the device has no image connection.
// ignore: depend_on_referenced_packages
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/widgets/ui_kit.dart';
import 'login_panel.dart';
import 'password_recovery_dialog.dart';

enum _Step { email, password, requestCode, code }

enum _Action { submit, changeMode, sendCode, resend, reconnect, recover }

class AccountAccessForm extends StatefulWidget {
  const AccountAccessForm({super.key, required this.auth});
  final ClerkAuthState auth;

  @override
  State<AccountAccessForm> createState() => _AccountAccessFormState();
}

class _AccountAccessFormState extends State<AccountAccessForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  final _code = TextEditingController();
  Key _passwordInputKey = UniqueKey();
  bool _register = false;
  bool _preferPassword = false;
  bool _showPassword = false;
  bool _resent = false;
  // A local action or the specific social provider that the user selected.
  Object? _pending;
  bool get _busy => _pending != null;
  String? _error;
  String? _fieldError;
  ClerkAuthState get auth => widget.auth;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    _code.dispose();
    super.dispose();
  }

  _Step? get _step {
    final ids = auth.env.identificationStrategies;
    if (ids.length != 1 ||
        ids.first != clerk.Strategy.emailAddress ||
        (auth.env.supportsPasskeys &&
            auth.env.user.passkeySettings.showSignInButton)) {
      return null;
    }
    final attempt = auth.signIn;
    if (attempt == null ||
        attempt.status.isUnknown ||
        attempt.status == clerk.Status.needsIdentifier) {
      return _Step.email;
    }
    if (!attempt.needsFirstFactor ||
        attempt.factors.any(
          (factor) =>
              !factor.strategy.isPassword &&
              factor.strategy != clerk.Strategy.emailCode &&
              !factor.strategy.isPasswordResetter,
        )) {
      return null;
    }
    if (!_preferPassword &&
        attempt.isVerifying(clerk.Stage.first, clerk.Strategy.emailCode)) {
      return _Step.code;
    }
    if (attempt.canUsePassword) return _Step.password;
    if (attempt.factorFor(clerk.Strategy.emailCode) != null) {
      return _Step.requestCode;
    }
    return null;
  }

  void _authError(BuildContext context, clerk.ClerkError error) {
    final code = error.errors?.errors?.firstOrNull?.code;
    final fieldError = switch ((_step, code)) {
      (_Step.password, 'form_password_incorrect') =>
        'Kata sandi belum cocok. Periksa lalu coba lagi.',
      (_Step.code, 'form_code_incorrect') =>
        'Kode belum cocok. Periksa angka di email terbarumu.',
      (_Step.code, 'verification_expired') =>
        'Kode sudah kedaluwarsa. Minta kode baru.',
      (_Step.email, 'form_identifier_not_found') =>
        'Periksa alamat emailmu atau pilih Daftar akun.',
      _ => null,
    };
    setState(() {
      _fieldError = fieldError;
      _resent = false;
      _error = fieldError != null
          ? null
          : switch (code) {
              'too_many_retries' || 'too_many_requests' =>
                'Terlalu banyak percobaan. Tunggu sebentar sebelum mencoba lagi.',
              'socket_exception' || 'unknown_exception' =>
                'Periksa koneksi internetmu, lalu coba lagi.',
              _ => 'Permintaan belum berhasil. Periksa isianmu dan coba lagi.',
            };
    });
  }

  Future<void> _run(Object action, Future<void> Function() request) async {
    if (_busy) return;
    setState(() {
      _pending = action;
      _error = null;
      _fieldError = null;
      _resent = false;
    });
    try {
      await request();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Permintaan belum selesai. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  Future<void> _submit(_Step step) async {
    if (_busy) return;
    final message = _validateInput(step);
    if (message != null) {
      setState(() {
        _fieldError = message;
        _error = null;
      });
      return;
    }
    await _run(_Action.submit, () async {
      switch (step) {
        case _Step.email:
          _preferPassword = false;
          await auth.attemptSignIn(
            strategy: clerk.Strategy.password,
            identifier: _email.text.trim(),
          );
          if (!mounted) return;
          final attempt = auth.signIn;
          if (attempt != null && attempt.needsFirstFactor) {
            if (attempt.factors.any(
              (factor) => factor.strategy.isEnterpriseSSO,
            )) {
              await auth.ssoSignIn(context, clerk.Strategy.enterpriseSSO);
            } else if (attempt.factors.length == 1 &&
                attempt.factors.single.strategy == clerk.Strategy.emailCode) {
              await auth.attemptSignIn(strategy: clerk.Strategy.emailCode);
            }
          }
        case _Step.password:
          await auth.attemptSignIn(
            strategy: clerk.Strategy.password,
            password: _password.text,
          );
        case _Step.requestCode:
          await _sendCode();
        case _Step.code:
          await auth.attemptSignIn(
            strategy: clerk.Strategy.emailCode,
            code: _code.text,
          );
      }
    });
  }

  String? _validateInput(_Step step) {
    return switch (step) {
      _Step.email
          when !RegExp(
            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
          ).hasMatch(_email.text.trim()) =>
        'Isi alamat email lengkap, misalnya nama@contoh.id.',
      _Step.password when _password.text.isEmpty => 'Isi kata sandi akunmu.',
      _Step.code when _code.text.length != clerk.Strategy.numericalCodeLength =>
        'Isi ${clerk.Strategy.numericalCodeLength} angka dari emailmu.',
      _ => null,
    };
  }

  Future<void> _sendCode() async {
    _preferPassword = false;
    _showPassword = false;
    _password.clear();
    _code.clear();
    await auth.attemptSignIn(strategy: clerk.Strategy.emailCode);
  }

  Future<void> _resendCode() => _run(_Action.resend, () async {
    final response = await auth.resendCode(clerk.Strategy.emailCode);
    if (!mounted || !response.isOkay) return;
    _code.clear();
    setState(() => _resent = true);
  });

  Future<void> _switchMode(bool register) => _run(_Action.changeMode, () async {
    if (auth.isSigningIn || auth.isSigningUp) await auth.resetClient();
    if (!mounted) return;
    _password.clear();
    _code.clear();
    _preferPassword = _showPassword = false;
    _register = register;
  });

  Future<void> _recoverPassword(BuildContext context, String identifier) async {
    final strategies = auth.env.config.firstFactors.where(
      (strategy) => strategy.isPasswordResetter,
    );
    if (strategies.length != 1 ||
        strategies.first != clerk.Strategy.resetPasswordEmailCode ||
        identifier.isEmpty) {
      await ClerkForgottenPasswordPanel.show(context);
      return;
    }
    final originalAttempt = auth.signIn;
    await _run(_Action.recover, () async {
      final continued = await showDialog<bool>(
        context: context,
        builder: (_) => PasswordRecoveryDialog(auth: auth, email: identifier),
      );
      if (!mounted || continued == true || auth.isSignedIn) return;
      // Sending a reset code creates a distinct sign-in attempt. If the
      // resident cancels, keep their address and start a fresh normal sign-in.
      if (auth.signIn != originalAttempt) {
        _email.text = identifier;
        _password.clear();
        _code.clear();
        _showPassword = _preferPassword = false;
        await auth.resetClient();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final env = auth.env;
    final available =
        !auth.isNotAvailable &&
        (env.hasIdentificationStrategies ||
            env.hasOauthStrategies ||
            env.supportsPasskeys);
    final register = auth.isSigningUp || (!auth.isSigningIn && _register);
    final step = register ? null : _step;
    final identify = !auth.isSigningIn && !auth.isSigningUp;
    final (title, description) = switch (step) {
      _ when auth.isNotAvailable => (
        'Masuk perlu internet',
        'Sambungkan perangkat ke internet, lalu coba lagi.',
      ),
      _ when !available => (
        'Masuk belum tersedia',
        'Belum ada metode masuk yang aktif untuk aplikasi ini.',
      ),
      _ when register => (
        'Daftar akun',
        'Catat setoran pertamamu di bank sampah.',
      ),
      _Step.password => ('Masukkan kata sandi', null),
      _Step.code => (
        'Verifikasi email',
        'Masukkan ${clerk.Strategy.numericalCodeLength} angka dari email terbarumu.',
      ),
      _Step.requestCode => (
        'Verifikasi email',
        'Kami akan mengirim kode masuk ke alamat berikut.',
      ),
      _ => (
        'Masuk ke akunmu',
        identify ? 'Cek setoran dan saldo poinmu.' : auth.signIn?.identifier,
      ),
    };
    final text = Theme.of(context).textTheme;
    final panel = LoginPanel(
      title: title,
      description: description,
      showMobileCover: available && identify && !register,
      footer: available && (step == _Step.email || step == null)
          ? Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xxs,
              children: [
                Text(
                  register ? 'Sudah punya akun?' : 'Belum punya akun?',
                  style: text.bodyMedium,
                ),
                TextButton(
                  onPressed: _busy ? null : () => _switchMode(!register),
                  child: Text(
                    register ? 'Masuk' : 'Daftar akun',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!available)
            BusyFilledButton(
              'Coba lagi',
              busy: _pending == _Action.reconnect,
              busyLabel: 'Menyambungkan…',
              icon: Icons.refresh_rounded,
              onPressed: () => _run(_Action.reconnect, () async {
                if (auth.client.isEmpty) {
                  await auth.resetClient();
                } else {
                  await auth.refreshClient();
                }
                await auth.refreshEnvironment();
              }),
            )
          else ...[
            if (register)
              const ClerkSignUpPanel()
            else if (step != null)
              Builder(builder: (context) => _fields(context, step))
            else
              const ClerkSignInPanel(),
            if (identify && env.socialConnections.isNotEmpty) ...[
              if (env.hasIdentificationStrategies || register)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      const Expanded(child: Divider()),
                      Text('atau', style: text.bodySmall),
                      const Expanded(child: Divider()),
                    ],
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xs,
                children: [
                  for (final connection in env.socialConnections)
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              connection.strategy,
                              () => register
                                  ? auth.ssoSignUp(context, connection.strategy)
                                  : auth.ssoSignIn(
                                      context,
                                      connection.strategy,
                                    ),
                            ),
                      icon: _pending == connection.strategy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : connection.strategy == clerk.Strategy.oauthGoogle
                          ? SvgPicture.asset(
                              'assets/google-logo-color.svg',
                              package: 'clerk_flutter',
                              width: AppSpacing.lg,
                              excludeFromSemantics: true,
                            )
                          : const Icon(Icons.login_rounded),
                      label: Text(
                        _pending == connection.strategy
                            ? 'Membuka ${connection.name}…'
                            : 'Lanjut dengan ${connection.name}',
                      ),
                    ),
                ],
              ),
            ],
          ],
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: InfoBanner(error, tone: StatusTone.danger),
            ),
          ],
          if (available &&
              (env.display.branded || env.display.showDevmodeWarning)) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              children: [
                if (env.display.branded)
                  SvgPicture.asset(
                    'assets/secured-by-clerk.svg',
                    package: 'clerk_flutter',
                    height: 14,
                    semanticsLabel: 'Autentikasi oleh Clerk',
                  ),
                if (env.display.showDevmodeWarning)
                  Text('Lingkungan uji', style: text.bodySmall),
              ],
            ),
          ],
        ],
      ),
    );
    return ClerkErrorListener(
      // SDK-driven panels and recovery dialogs display their own localized errors.
      handler: _pending == _Action.recover
          ? (_, _) {} // The email recovery dialog presents its own errors.
          : available && step != null && ModalRoute.isCurrentOf(context) == true
          ? _authError
          : null,
      child: panel,
    );
  }

  Widget _fields(BuildContext context, _Step step) {
    final password = step == _Step.password;
    final code = step == _Step.code;
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final inputTheme = Theme.of(context).inputDecorationTheme;
    final identifier = auth.signIn?.identifier ?? _email.text.trim();
    final canRecover =
        password &&
        auth.env.config.firstFactors.any((s) => s.isPasswordResetter);
    final (label, controller, keyboard, autofill, icon) = switch (step) {
      _Step.email => (
        'Alamat email',
        _email,
        TextInputType.emailAddress,
        AutofillHints.email,
        Icons.mail_outline_rounded,
      ),
      _Step.password => (
        'Kata sandi',
        _password,
        TextInputType.visiblePassword,
        AutofillHints.password,
        Icons.lock_outline_rounded,
      ),
      _Step.requestCode || _Step.code => (
        'Kode email',
        _code,
        TextInputType.number,
        AutofillHints.oneTimeCode,
        Icons.pin_outlined,
      ),
    };
    final input = Semantics(
      key: password ? _passwordInputKey : ValueKey(step),
      label: label,
      hint: _fieldError,
      validationResult: _fieldError == null
          ? SemanticsValidationResult.none
          : SemanticsValidationResult.invalid,
      child: TextField(
        controller: controller,
        focusNode: password ? _passwordFocus : null,
        autofocus: password || code,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: [autofill],
        keyboardType: keyboard,
        style: code
            ? tabularNumbers(text.titleLarge!).copyWith(letterSpacing: 4)
            : text.bodyLarge,
        inputFormatters: [
          // Keep the submitted value stable without detaching the active IME.
          if (_busy) TextInputFormatter.withFunction((previous, _) => previous),
          if (code) ...[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(
              clerk.Strategy.numericalCodeLength,
            ),
          ],
        ],
        textInputAction: TextInputAction.done,
        obscureText: password && !_showPassword,
        decoration: InputDecoration(
          enabledBorder: _fieldError == null ? null : inputTheme.errorBorder,
          focusedBorder: _fieldError == null
              ? null
              : inputTheme.focusedErrorBorder,
          hint: step == _Step.email
              ? const ExcludeSemantics(child: Text('nama@contoh.id'))
              : null,
          prefixIcon: Icon(icon),
        ),
        onChanged: (_) {
          if (_fieldError != null) setState(() => _fieldError = null);
        },
        onSubmitted: (_) => _submit(step),
      ),
    );
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (step != _Step.email) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceTinted,
                border: BorderDirectional(
                  start: BorderSide(color: colors.onSuccessContainer, width: 2),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      Icon(
                        Icons.mail_outline_rounded,
                        size: 18,
                        color: colors.onSuccessContainer,
                      ),
                      Flexible(child: Text(identifier, style: text.titleSmall)),
                    ],
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _switchMode(false),
                    child: const Text('Ganti alamat email'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (step != _Step.requestCode) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                ExcludeSemantics(child: Text(label, style: text.titleMedium)),
                if (password) TextFieldTapRegion(child: _passwordVisibility()),
              ],
            ),
            if (!password) const SizedBox(height: AppSpacing.xs),
            input,
            if (_fieldError case final error?)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: colors.onDangerContainer,
                      ),
                      Expanded(
                        child: Text(error, style: inputTheme.errorStyle),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_resent && code)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Kode baru sudah dikirim. Gunakan email yang paling baru.',
                  style: text.bodyMedium,
                ),
              ),
            ),
          BusyFilledButton(
            switch (step) {
              _Step.email => 'Lanjut dengan email',
              _Step.password => 'Masuk',
              _Step.requestCode => 'Kirim kode email',
              _Step.code => 'Verifikasi kode',
            },
            icon: Icons.arrow_forward_rounded,
            busy: _pending == _Action.submit,
            busyLabel: switch (step) {
              _Step.email => 'Memeriksa email…',
              _Step.requestCode => 'Mengirim kode…',
              _Step.password || _Step.code => 'Memverifikasi…',
            },
            onPressed: _busy ? null : () => _submit(step),
          ),
          if (password &&
              auth.signIn?.factorFor(clerk.Strategy.emailCode) != null) ...[
            const SizedBox(height: AppSpacing.sm),
            BusyFilledButton(
              'Gunakan kode email',
              outlined: true,
              icon: Icons.mark_email_read_outlined,
              busyLabel: 'Mengirim kode…',
              busy: _pending == _Action.sendCode,
              onPressed: _busy ? null : () => _run(_Action.sendCode, _sendCode),
            ),
          ],
          if (canRecover)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _recoverPassword(context, identifier),
                child: const Text('Lupa kata sandi?'),
              ),
            ),
          if (code) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: _busy ? null : _resendCode,
                  child: Text(
                    _pending == _Action.resend
                        ? 'Mengirim ulang…'
                        : 'Kirim ulang kode',
                  ),
                ),
                if (auth.signIn?.canUsePassword == true)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _preferPassword = true;
                            _code.clear();
                            _fieldError = _error = null;
                            _resent = false;
                          }),
                    child: const Text('Gunakan kata sandi'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _passwordVisibility() {
    final action = _showPassword ? 'Sembunyikan' : 'Tampilkan';
    return TextButton.icon(
      icon: Icon(
        _showPassword
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
        size: AppSpacing.lg,
      ),
      label: Text(action, semanticsLabel: '$action kata sandi'),
      onPressed: _busy
          ? null
          : () {
              setState(() {
                _showPassword = !_showPassword;
                // Chrome's accessibility input detaches on blur. Reconnect it
                // when its type changes, including if accessibility just began.
                if (kIsWeb && WidgetsBinding.instance.semanticsEnabled) {
                  _passwordInputKey = UniqueKey();
                }
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _step == _Step.password) {
                  _passwordFocus.requestFocus();
                }
              });
            },
    );
  }
}

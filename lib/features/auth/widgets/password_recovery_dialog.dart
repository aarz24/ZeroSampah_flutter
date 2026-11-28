import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/ui_kit.dart';

enum _Request { send, resend, save }

class PasswordRecoveryDialog extends StatefulWidget {
  const PasswordRecoveryDialog({
    super.key,
    required this.auth,
    required this.email,
  });

  final ClerkAuthState auth;
  final String email;

  @override
  State<PasswordRecoveryDialog> createState() => _PasswordRecoveryDialogState();
}

class _PasswordRecoveryDialogState extends State<PasswordRecoveryDialog> {
  static const _strategy = clerk.Strategy.resetPasswordEmailCode;
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  _Request? _pending;
  bool _codeSent = false;
  bool _showPassword = false;
  bool _resent = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onError(BuildContext _, clerk.ClerkError error) {
    if (!mounted) return;
    final code = error.errors?.errors?.firstOrNull?.code;
    setState(
      () => _error = switch (code) {
        'form_code_incorrect' =>
          'Kode belum cocok. Periksa enam angka di email terbarumu.',
        'verification_expired' || 'verification_failed' =>
          'Kode sudah tidak berlaku. Kirim ulang untuk mendapat kode baru.',
        'too_many_requests' || 'too_many_retries' =>
          'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
        'form_password_pwned' || 'form_password_not_strong_enough' =>
          'Pilih kata sandi lain yang lebih kuat.',
        _ => 'Permintaan belum berhasil. Periksa koneksi lalu coba lagi.',
      },
    );
  }

  Future<void> _request(_Request action) async {
    if (_pending != null) return;
    final auth = widget.auth;
    if (action == _Request.save) {
      final message = _code.text.length != clerk.Strategy.numericalCodeLength
          ? 'Isi enam angka dari emailmu.'
          : _password.text.isEmpty
          ? 'Isi kata sandi baru.'
          : auth.checkPassword(_password.text, _password.text, context);
      if (message != null) {
        setState(() => _error = message);
        return;
      }
    }
    setState(() {
      _pending = action;
      _error = null;
      _resent = false;
    });
    try {
      if (action == _Request.save) {
        await auth.attemptSignIn(
          strategy: _strategy,
          identifier: widget.email,
          password: _password.text,
          code: _code.text,
        );
        if (!mounted) return;
        if (auth.isSignedIn || auth.signIn?.needsSecondFactor == true) {
          // The login router owns the active session and any further factors.
          if (ModalRoute.of(context)?.isCurrent == true) {
            Navigator.pop(context, true);
          }
        } else {
          _error ??= 'Kata sandi belum tersimpan. Periksa kode lalu coba lagi.';
        }
      } else {
        final previous = auth.signIn;
        await auth.initiatePasswordReset(
          identifier: widget.email,
          strategy: _strategy,
        );
        if (!mounted) return;
        // The SDK reports failures on its error stream and can leave the
        // earlier password sign-in in needsFirstFactor after a failed send.
        if (!identical(previous, auth.signIn) &&
            auth.signIn?.needsFirstFactor == true) {
          _code.clear();
          _codeSent = true;
          _resent = action == _Request.resend;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _codeFocus.requestFocus();
          });
        } else {
          _error ??= 'Kode belum terkirim. Coba lagi.';
        }
      }
    } on clerk.ClerkError catch (error) {
      if (mounted) _onError(context, error);
    } catch (_) {
      _error ??= 'Periksa koneksi internetmu lalu coba lagi.';
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  void _editing(String _) {
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final type = Theme.of(context).textTheme;
    final title = _codeSent ? 'Buat kata sandi baru' : 'Pulihkan kata sandi';
    final busy = _pending != null;
    final visibility = _showPassword ? 'Sembunyikan' : 'Tampilkan';
    return ClerkErrorListener(
      handler: _onError,
      child: PopScope(
        canPop: !busy,
        child: Dialog(
          backgroundColor: colors.surfaceWarm,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xl,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.circular(AppRadius.sm),
            side: BorderSide(
              color: colors.borderSubtle,
              width: colors.borderWidth,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: type.headlineMedium!.copyWith(
                        fontFamily: 'DM Serif Text',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _codeSent
                        ? 'Kode pemulihan dikirim ke'
                        : 'Kami akan mengirim kode pemulihan ke',
                  ),
                  Text(widget.email, style: type.titleMedium),
                  const SizedBox(height: AppSpacing.lg),
                  if (_codeSent) ...[
                    ExcludeSemantics(
                      child: Text('Kode pemulihan', style: type.titleMedium),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Semantics(
                      label: 'Kode pemulihan',
                      child: TextField(
                        key: const ValueKey('recovery-code'),
                        controller: _code,
                        focusNode: _codeFocus,
                        readOnly: busy,
                        autofocus: true,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onEditingComplete: _passwordFocus.requestFocus,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(
                            clerk.Strategy.numericalCodeLength,
                          ),
                        ],
                        onChanged: _editing,
                        autocorrect: false,
                        enableSuggestions: false,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            'Kata sandi baru',
                            style: type.titleMedium,
                          ),
                        ),
                        TextFieldTapRegion(
                          child: TextButton.icon(
                            label: Text(visibility, semanticsLabel: '$visibility kata sandi baru'),
                            onPressed: busy
                                ? null
                                : () {
                                    setState(() => _showPassword = !_showPassword);
                                    _passwordFocus.requestFocus();
                                  },
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: AppSpacing.lg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Semantics(
                      label: 'Kata sandi baru',
                      child: TextField(
                        controller: _password,
                        focusNode: _passwordFocus,
                        readOnly: busy,
                        obscureText: !_showPassword,
                        enableSuggestions: false,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.newPassword],
                        keyboardType: TextInputType.visiblePassword,
                        textInputAction: TextInputAction.done,
                        onChanged: _editing,
                        onSubmitted: (_) => _request(_Request.save),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_error != null || _resent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _error ?? 'Kode baru sudah dikirim.',
                          style: type.bodyMedium!.copyWith(
                            color: _error == null
                                ? colors.onSuccessContainer
                                : colors.onDangerContainer,
                          ),
                        ),
                      ),
                    ),
                  BusyFilledButton(
                    _codeSent ? 'Simpan kata sandi' : 'Kirim kode pemulihan',
                    autofocus: !_codeSent,
                    busy:
                        _pending == _Request.save || _pending == _Request.send,
                    busyLabel: _codeSent ? 'Menyimpan…' : 'Mengirim kode…',
                    onPressed: busy
                        ? null
                        : () => _request(
                            _codeSent ? _Request.save : _Request.send,
                          ),
                  ),
                  if (_codeSent)
                    TextButton(
                      onPressed: busy ? null : () => _request(_Request.resend),
                      child: Text(
                        _pending == _Request.resend
                            ? 'Mengirim ulang…'
                            : 'Kirim ulang kode',
                      ),
                    ),
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: const Text('Kembali ke masuk'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../responsive_content_shell.dart';

class BusyFilledButton extends StatelessWidget {
  const BusyFilledButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
    this.busy = false,
    this.busyLabel = 'Memproses…',
    this.outlined = false,
    this.autofocus = false,
  });
  final String label, busyLabel;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool busy, outlined, autofocus;
  @override
  Widget build(BuildContext context) {
    final leading = busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: 19);
    final title = Text(busy ? busyLabel : label, textAlign: TextAlign.center);
    return outlined
        ? OutlinedButton.icon(
            autofocus: autofocus,
            onPressed: busy ? null : onPressed,
            icon: leading,
            label: title,
          )
        : FilledButton.icon(
            autofocus: autofocus,
            onPressed: busy ? null : onPressed,
            icon: leading,
            label: title,
          );
  }
}

class CodeCopyBox extends StatelessWidget {
  const CodeCopyBox(
    this.code, {
    super.key,
    this.label = 'Salin kode',
    this.maxLines,
    this.onCopied,
    this.onCopyFailed,
  });
  static const copiedMessage = 'Kode disalin ke papan klip';
  static const copyFailedMessage =
      'Gagal menyalin. Pilih kode dan salin secara manual.';
  final String code, label;
  final int? maxLines;
  final VoidCallback? onCopied, onCopyFailed;

  Future<void> _copy(BuildContext context) async {
    var copied = false;
    try {
      await Clipboard.setData(ClipboardData(text: code));
      copied = true;
    } catch (_) {
      // Clipboard access may be unavailable or denied by the platform.
    }
    if (!context.mounted) return;
    final callback = copied ? onCopied : onCopyFailed;
    if (callback != null) {
      callback();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copied ? copiedMessage : copyFailedMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 12),
    decoration: BoxDecoration(
      color: context.semanticColors.surfaceTinted,
      borderRadius: AppRadius.circular(10),
    ),
    child: Row(
      children: [
        Expanded(
          child: SelectableText(
            code,
            maxLines: maxLines,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(fontFamily: 'monospace'),
          ),
        ),
        IconButton(
          tooltip: label,
          icon: const Icon(Icons.content_copy_outlined, size: 18),
          onPressed: () => _copy(context),
        ),
      ],
    ),
  );
}

class StickyBottomActionBar extends StatelessWidget {
  const StickyBottomActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.semanticColors.surfaceCard,
      border: Border(
        top: BorderSide(color: context.semanticColors.borderSubtle),
      ),
      boxShadow: AppShadows.stickyBar(context),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ResponsiveContentShell(child: child),
      ),
    ),
  );
}

Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  IconData icon = Icons.check_circle_outline,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        icon: Icon(
          icon,
          color: destructive
              ? context.semanticColors.danger
              : Theme.of(context).colorScheme.primary,
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: context.semanticColors.danger,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;

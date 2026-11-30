import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/accessibility/accessibility_settings_provider.dart';
import '../../../core/widgets/responsive_content_shell.dart';
import '../../../core/widgets/ui_kit.dart';
import 'login_passbook_cover.dart';

class LoginPanel extends StatefulWidget {
  const LoginPanel({
    super.key,
    this.title = 'Masuk ke akunmu',
    this.description,
    required this.child,
    this.footer,
    this.showMobileCover = true,
  });

  final String title;
  final String? description;
  final Widget child;
  final Widget? footer;
  final bool showMobileCover;

  @override
  State<LoginPanel> createState() => _LoginPanelState();
}

class _LoginPanelState extends State<LoginPanel> {
  static const _ink = Color(0xFF173E30);
  static const _leaf = Color(0xFFFFFEF9);
  static const _pageEdge = Color(0xFFD9D3BF);
  late ThemeData _panelTheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A new theme resets descendant scroll positions and can detach the
    // focused browser input. Form validation only changes the panel content.
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final paper = colors.isHighContrast ? colors.canvas : colors.surfaceWarm;
    final ink = colors.isHighContrast ? colors.onSuccessContainer : _ink;
    final outline = Color.alphaBlend(
      colors.textMuted.withValues(alpha: colors.isHighContrast ? 1 : .75),
      paper,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: AppRadius.circular(AppRadius.xs),
      borderSide: BorderSide(color: outline, width: colors.borderWidth),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: fieldBorder.borderRadius,
    );
    final button = ButtonStyle(
      shape: WidgetStatePropertyAll(shape),
      minimumSize: const WidgetStatePropertyAll(Size(48, 54)),
      textStyle: WidgetStatePropertyAll(
        theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
      ),
      // A solid outline stays visible when navigating the paper by keyboard.
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: colors.textPrimary, width: 2)
            : null,
      ),
    );
    final filled =
        FilledButton.styleFrom(
              backgroundColor: ink,
              foregroundColor: theme.colorScheme.onPrimary,
              iconAlignment: IconAlignment.end,
            )
            .merge(button)
            .copyWith(
              side: WidgetStateBorderSide.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(color: colors.rewardGoldContainer, width: 3)
                    : null,
              ),
            );
    final outlined =
        OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: colors.textPrimary,
            )
            .merge(button)
            .copyWith(
              side: WidgetStateBorderSide.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(color: ink, width: 2)
                    : BorderSide(color: outline, width: colors.borderWidth),
              ),
            );
    _panelTheme = theme.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: filled.merge(theme.filledButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: outlined.merge(theme.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: theme.textButtonTheme.style?.copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : ink,
          ),
          side: button.side,
        ),
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        fillColor: colors.surfaceCard,
        constraints: const BoxConstraints(minHeight: 54),
        errorStyle: theme.textTheme.bodySmall!.copyWith(
          color: colors.onDangerContainer,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: ink, width: 2),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(
            color: colors.danger,
            width: colors.borderWidth,
          ),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.danger, width: 2),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Theme(
      data: _panelTheme,
      child: SizedBox.expand(
        child: Material(
          color: colors.isHighContrast ? colors.canvas : colors.surfaceWarm,
          child: SafeArea(child: LayoutBuilder(builder: _page)),
        ),
      ),
    );
  }

  Widget _page(BuildContext context, BoxConstraints viewport) {
    final scaledText = MediaQuery.textScalerOf(context).scale(16);
    // A resizing Scaffold has already consumed the MediaQuery keyboard inset.
    final keyboardOpen = View.of(context).viewInsets.bottom > 0;
    // Leave enough room for a full-width form before opening the book flat.
    final wide = viewport.maxWidth >= 800 && scaledText < 23;
    final compactCover =
        widget.showMobileCover &&
        !wide &&
        !keyboardOpen &&
        scaledText < 22 &&
        viewport.maxHeight >= 520;
    final margin = wide
        ? AppSpacing.xxl
        : viewport.maxWidth < 360
        ? AppSpacing.md
        : AppSpacing.lg;
    final width = math.min(
      wide ? 1120.0 : 480.0,
      viewport.maxWidth - 2 * margin,
    );
    final coverWidth = wide ? (width * .48).roundToDouble() : 0.0;
    final pageInset = wide ? ((width - 600) * .13).clamp(24.0, 64.0) : 0.0;
    final minHeight = wide ? (width * .53).clamp(444.0, 592.0) : 0.0;
    final colors = context.semanticColors;
    final top = wide ? AppSpacing.lg : AppSpacing.xs;
    final bottom = wide ? AppSpacing.xxl : AppSpacing.xl;

    final content = Container(
      key: const ValueKey('account-page-content'),
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.fromLTRB(
        pageInset,
        wide
            ? AppSpacing.xxl
            : compactCover && viewport.maxHeight >= 700
            ? AppSpacing.xl
            : AppSpacing.sm,
        pageInset,
        wide ? AppSpacing.xxl : 0,
      ),
      child: _content(context, wide: wide),
    );
    final spread = DecoratedBox(
      decoration: wide
          ? BoxDecoration(
              color: colors.isHighContrast ? colors.surfaceCard : _leaf,
              borderRadius: LoginPassbookCover.pageShape,
              border: Border.all(
                color: colors.isHighContrast ? colors.borderSubtle : _pageEdge,
                width: colors.borderWidth,
              ),
              boxShadow: colors.isHighContrast
                  ? null
                  : const [
                      BoxShadow(color: _pageEdge, offset: Offset(0, 3)),
                      BoxShadow(
                        color: Color(0x170F291E),
                        blurRadius: 24,
                        offset: Offset(0, 12),
                      ),
                    ],
            )
          : const BoxDecoration(),
      child: Stack(
        children: [
          if (wide)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: coverWidth,
              child: const LoginPassbookCover(tall: true),
            ),
          Padding(
            padding: EdgeInsets.only(left: coverWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (compactCover) const LoginPassbookCover(),
                // Keep the focused form mounted when the keyboard hides the cover.
                content,
              ],
            ),
          ),
        ],
      ),
    );

    const mastheadHeight = 48 + AppSpacing.xs + 1;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(margin, top, margin, bottom),
      child: ResponsiveContentShell(
        maxWidth: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Masthead(
              showLabel: width >= 320 && scaledText <= 20,
              wordmarkOnly: width < 320 && scaledText >= 24,
            ),
            if (wide) ...[
              const SizedBox(height: AppSpacing.xs),
              const Divider(),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: wide
                    ? math.max(
                        0,
                        viewport.maxHeight - top - bottom - mastheadHeight,
                      )
                    : 0,
              ),
              child: Align(
                alignment: wide ? Alignment.center : Alignment.topCenter,
                heightFactor: 1,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: wide ? AppSpacing.xxl : AppSpacing.sm,
                  ),
                  child: spread,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool wide}) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            widget.title,
            style: text.headlineMedium!.copyWith(
              fontFamily: 'DM Serif Text',
              fontWeight: FontWeight.w400,
              fontSize: wide
                  ? 42
                  : MediaQuery.sizeOf(context).width < 360
                  ? 30
                  : 34,
              height: 1.12,
              letterSpacing: -.65,
            ),
          ),
        ),
        if (widget.description case final detail?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            detail,
            style: text.bodyLarge!.copyWith(
              fontSize: 16,
              color: context.semanticColors.textMuted,
            ),
          ),
        ],
        SizedBox(
          height: widget.description == null ? AppSpacing.sm : AppSpacing.xl,
        ),
        widget.child,
        if (widget.footer case final bottom?) ...[
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.xxs),
          bottom,
        ],
      ],
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.showLabel, required this.wordmarkOnly});
  final bool showLabel;
  final bool wordmarkOnly;

  @override
  Widget build(BuildContext context) {
    void openSettings() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AccessibilitySettingsScreen(),
      ),
    );
    const icon = Icon(Icons.accessibility_new_rounded, size: 20);
    return Row(
      children: [
        Expanded(
          child: wordmarkOnly
              ? const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: BrandWordmark(size: 18),
                )
              : const BrandLogo(wordmark: true, size: 32),
        ),
        if (showLabel)
          TextButton.icon(
            onPressed: openSettings,
            icon: icon,
            label: const Text(
              'Aksesibilitas',
              semanticsLabel: 'Pengaturan aksesibilitas',
            ),
          )
        else
          IconButton(
            tooltip: 'Pengaturan aksesibilitas',
            icon: icon,
            onPressed: openSettings,
          ),
      ],
    );
  }
}

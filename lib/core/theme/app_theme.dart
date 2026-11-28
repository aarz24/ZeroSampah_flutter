import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_semantic_colors.dart';
import 'design_tokens.dart';

export 'app_colors.dart';
export 'app_semantic_colors.dart';
export 'design_tokens.dart';

TextStyle tabularNumbers(TextStyle style) =>
    style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

abstract final class AppTheme {
  static const fontFamily = 'Plus Jakarta Sans';
  static final light = _build(AppSemanticColors.light);
  static final highContrast = _build(AppSemanticColors.highContrast);

  static ThemeData _build(AppSemanticColors colors) {
    final highContrast = colors.isHighContrast;
    final primary = highContrast ? AppColors.green900 : AppColors.green700;
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      contrastLevel: highContrast ? 1 : 0,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: colors.successContainer,
      onPrimaryContainer: colors.onSuccessContainer,
      secondary: colors.chartInorganic,
      onSecondary: highContrast ? Colors.white : AppColors.ink,
      secondaryContainer: colors.infoContainer,
      onSecondaryContainer: colors.onInfoContainer,
      tertiary: colors.warning,
      surface: colors.surfaceCard,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textMuted,
      outline: colors.textMuted,
      outlineVariant: colors.borderSubtle,
      error: colors.danger,
      onError: Colors.white,
      errorContainer: colors.dangerContainer,
      onErrorContainer: colors.onDangerContainer,
    );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: const ['Roboto'],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final text = _buildTextTheme(
      base.textTheme,
      colors.textPrimary,
      colors.textMuted,
    );
    final border = BorderSide(
      color: colors.borderSubtle,
      width: colors.borderWidth,
    );
    final controlRadius = AppRadius.circular(AppRadius.sm);
    final buttonShape = RoundedRectangleBorder(borderRadius: controlRadius);
    const controlPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: 14,
    );
    final button = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: const WidgetStatePropertyAll(controlPadding),
      shape: WidgetStatePropertyAll(buttonShape),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    );
    final input = OutlineInputBorder(
      borderRadius: controlRadius,
      borderSide: border,
    );
    return base.copyWith(
      extensions: [colors],
      textTheme: text,
      scaffoldBackgroundColor: colors.canvas,
      appBarTheme: AppBarThemeData(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: colors.canvas,
        foregroundColor: colors.textPrimary,
        titleTextStyle: text.titleLarge,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.md),
          side: border,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceCard,
        contentPadding: controlPadding,
        border: input,
        enabledBorder: input,
        focusedBorder: input.copyWith(
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: input.copyWith(
          borderSide: BorderSide(
            color: colors.danger,
            width: colors.borderWidth,
          ),
        ),
        focusedErrorBorder: input.copyWith(
          borderSide: BorderSide(color: colors.danger, width: 2),
        ),
        errorMaxLines: 4,
      ),
      filledButtonTheme: FilledButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button.merge(
          ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: scheme.onPrimary,
            elevation: 0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: button),
      textButtonTheme: TextButtonThemeData(style: button),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        backgroundColor: colors.surfaceCard,
        selectedColor: colors.surfaceTinted,
        secondarySelectedColor: colors.surfaceTinted,
        checkmarkColor: primary,
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium,
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: primary, width: colors.borderWidth)
              : border,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: buttonShape,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 6,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: primary,
        collapsedIconColor: primary,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.lg),
        ),
        backgroundColor: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.headlineSmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        backgroundColor: colors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.borderSubtle,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: buttonShape,
        backgroundColor: colors.textPrimary,
        contentTextStyle: text.bodyMedium!.copyWith(color: colors.surfaceCard),
        actionTextColor: colors.successContainer,
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: colors.borderSubtle,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: text.labelLarge,
        labelColor: primary,
        unselectedLabelColor: colors.textMuted,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        borderRadius: AppRadius.circular(AppRadius.pill),
        linearMinHeight: 8,
        linearTrackColor: colors.surfaceTinted,
      ),
      dividerTheme: DividerThemeData(
        color: colors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceCard,
        indicatorColor: colors.successContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
      ),
    );
  }

  static TextTheme _buildTextTheme(TextTheme base, Color ink, Color muted) {
    TextStyle role(
      TextStyle source,
      double size,
      FontWeight weight,
      double height, {
      double spacing = 0,
      Color? color,
    }) => source.copyWith(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? ink,
    );

    return base.copyWith(
      displaySmall: tabularNumbers(
        role(base.displaySmall!, 28, FontWeight.w700, 1.2, spacing: -0.5),
      ),
      headlineMedium: role(
        base.headlineMedium!,
        24,
        FontWeight.w700,
        1.25,
        spacing: -0.4,
      ),
      headlineSmall: role(
        base.headlineSmall!,
        20,
        FontWeight.w700,
        1.3,
        spacing: -0.2,
      ),
      titleLarge: role(base.titleLarge!, 18, FontWeight.w700, 1.3),
      titleMedium: role(base.titleMedium!, 15, FontWeight.w600, 1.35),
      titleSmall: role(base.titleSmall!, 14, FontWeight.w600, 1.35),
      bodyLarge: role(base.bodyLarge!, 15, FontWeight.w400, 1.5),
      bodyMedium: role(base.bodyMedium!, 14, FontWeight.w400, 1.45),
      bodySmall: role(
        base.bodySmall!,
        12.5,
        FontWeight.w400,
        1.4,
        color: muted,
      ),
      labelLarge: role(
        base.labelLarge!,
        14,
        FontWeight.w600,
        1.35,
        spacing: 0.1,
      ),
      labelMedium: role(
        base.labelMedium!,
        12,
        FontWeight.w600,
        1.35,
        spacing: 0.2,
      ),
      labelSmall: role(
        base.labelSmall!,
        11,
        FontWeight.w600,
        1.35,
        spacing: 0.2,
      ),
    );
  }
}

/// A rounded button using the brand gradient — matches the web's primary CTA.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.busy = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.radius = AppRadius.sm,
    this.gradient = AppColors.brandGradient,
  });
  factory GradientButton.icon({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) => GradientButton(
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        Icon(icon, size: 20),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
  final Widget child;
  final VoidCallback? onPressed;
  final bool busy;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient gradient;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy,
        scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: enabled ? scheme.primary : context.semanticColors.surfaceTinted,
        gradient: enabled && !context.semanticColors.isHighContrast
            ? gradient
            : null,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          minimumSize: const Size(48, 50),
          padding: padding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        onPressed: enabled ? onPressed : null,
        child: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : child,
      ),
    );
  }
}

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Brand palette mirroring the ZeroSampah web app
/// (Tailwind green / emerald / teal / lime).
class AppColors {
  AppColors._();

  static const green50 = Color(0xFFF0FDF4);
  static const green100 = Color(0xFFDCFCE7);
  static const green400 = Color(0xFF4ADE80);
  static const green500 = Color(0xFF22C55E);
  static const green600 = Color(0xFF16A34A);
  static const green700 = Color(0xFF15803D);
  static const green800 = Color(0xFF166534);
  static const green900 = Color(0xFF14532D);

  static const emerald50 = Color(0xFFECFDF5);
  static const emerald400 = Color(0xFF34D399);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);

  static const teal50 = Color(0xFFF0FDFA);
  static const teal500 = Color(0xFF14B8A6);

  static const lime500 = Color(0xFF84CC16);

  /// Primary CTA / brand gradient (green-600 -> emerald-500 -> teal-500).
  static const brandGradient = LinearGradient(
    colors: [green800, emerald700, Color(0xFF115E59)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Logo tile gradient (emerald-500 -> green-600).
  static const logoGradient = LinearGradient(
    colors: [emerald500, green600],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Page background gradient (green-50 -> emerald-50 -> teal-50).
  static const pageGradient = LinearGradient(
    colors: [green50, emerald50, teal50],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Thin top accent bar (green-400 -> emerald-500 -> teal-500).
  static const accentGradient = LinearGradient(
    colors: [green400, emerald500, teal500],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppTheme {
  AppTheme._();
  static ThemeData get highContrast => light.copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green900,
      contrastLevel: 1,
      primary: AppColors.green900,
      onPrimary: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.green600,
      primary: AppColors.green700,
      secondary: AppColors.emerald700,
      tertiary: AppColors.teal500,
      brightness: Brightness.light,
    );

    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: kIsWeb ? 'Roboto' : null,
    );

    return base.copyWith(
      textTheme: base.textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.green900,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.green100),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.green50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.emerald500, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: AppColors.green700,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.green100,
        elevation: 3,
        surfaceTintColor: Colors.white,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// A rounded button using the brand gradient — matches the web's primary CTA.
class GradientButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient gradient;

  const GradientButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
    this.radius = 14,
    this.gradient = AppColors.brandGradient,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? gradient : null,
        color: enabled ? null : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.green600.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: Center(
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
                child: IconTheme.merge(
                  data: const IconThemeData(color: Colors.white, size: 20),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

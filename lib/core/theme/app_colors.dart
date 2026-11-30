import 'package:flutter/material.dart';

abstract final class AppColors {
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
  static const teal600 = Color(0xFF0D9488);
  static const teal700 = Color(0xFF0F766E);
  static const lime500 = Color(0xFF84CC16);
  static const amber600 = Color(0xFFD97706);
  static const amber100 = Color(0xFFFEF3C7);
  static const silverInk = Color(0xFF475569);
  static const silverTint = Color(0xFFF1F5F9);
  static const bronzeInk = Color(0xFF7C462C);
  static const bronzeTint = Color(0xFFFAE6D7);

  static const canvas = Color(0xFFF6F8F5);
  static const surfaceTinted = Color(0xFFEDF6F0);
  static const surfaceWarm = Color(0xFFFAF7F0);
  static const borderSubtle = Color(0xFFE2EBE4);
  static const ink = Color(0xFF112217);
  static const slateMuted = Color(0xFF4B6053);

  // Inks of the ZeroSampah mark and launcher icon, shared with the passbook
  // panels: forest cloth, cream paper and gold foil.
  static const brandForest = Color(0xFF163D32);
  static const brandCream = Color(0xFFFFF8E8);
  static const brandGold = Color(0xFFF3D18D);
  static const brandGoldDeep = Color(0xFFD6A24A);
  static const markGradient = RadialGradient(
    center: Alignment(-.4, -.56),
    radius: .95,
    colors: [Color(0xFF1F5243), brandForest, Color(0xFF102E25)],
    stops: [0, .6, 1],
  );

  static const heroGradient = LinearGradient(
    colors: [green900, green800, teal700],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const goldGradient = LinearGradient(
    colors: [Color(0xFF85420C), Color(0xFFA65108)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const brandGradient = LinearGradient(
    colors: [green800, emerald700, Color(0xFF115E59)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
  static const logoGradient = LinearGradient(
    colors: [emerald500, green600],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const pageGradient = LinearGradient(
    colors: [green50, emerald50, teal50],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const accentGradient = LinearGradient(
    colors: [green400, emerald500, teal500],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
